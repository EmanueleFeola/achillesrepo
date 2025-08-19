function varargout = A01_SetZero(varargin)
%A01_SetZero Set initial angle and measure initial torque
%Prerequisite Trials: A02 (for slack-length based option)
%Required Online Achilles Signals: n.a.
%   This trial is used to set subject's ankle angle into a specific initial
%   position to be used by other trials within the session. Moreover, the
%   trial measures the initial torque at this angle, which can also be used
%   by other trials within the session.
% Note: LiveSignalMonitor not supported due to lack of recording loop

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'A01: Record Initial Angle and Torque'; % Trial description
        varargout = {TrialSettings};
    end
    
    %% Trial Code
    if (nargin == 3)
        %% Get Trial & Monitor Settings
        % Get variables from function input provided by GUI
        TrialSettings = varargin{1};
        SessionSettings = varargin{2};
        ProtocolPlayer = varargin{3};
        % Provide user feedback that trial has started
        ProtocolPlayer.fcnAddInfo([TrialSettings.Description ' Started'],0);
        % Date/Time at which experiment is executed
        TrialSettings.TimeStamp = datestr(now);
        % Provide user feedback on trial status
        ProtocolPlayer.fcnAddInfo({'--- INFO ---','Initializing Trial'},0);
        % Create complete randomized environment based on time/date
        TrialSettings.trialSeed = round(mod(floor(now*8640000),2^31-1));
        rng(TrialSettings.trialSeed);
        
        %% Drivefile Generation
        % No drivefile required, static trial, set trial maximum duration [sec]
        TrialSettings.maxDuration = 0;
        
        %% Initialize Achilles & EMG
        % Load TMSi library, initialize EMG device and sampler
        [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer);
        if (isStopTrial)
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end

        % Ensure that Achilles is set off
        Set('state','off');
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,16);
        
        %% Prepare Data Acquisition
        % Refresh subject view to black screen
        ProtocolPlayer.SubjectView.fcnInitAxes();
        % Provide subject feedback on trial status
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan en wacht tot de enkel in de beginstand is gezet...','Relax and wait until ankle has placed at initial angle...'});
        
        %% Start Recording
        % Provide user feedback on trial status
        ProtocolPlayer.fcnAddInfo('Recording...',0);
        if (~(Achilles.matrixThreadColumnCount == 0))
            % Start dataloggerThread, if any signals need to be recorded
            Start('dataloggerThread');
            % Ensure that datalogger has started before drivefile is started,
            % as such the data set always contains the drivefile start/stop
            pause(0.5);
        end
        % If enabled flush EMG device, which already started sampling, until it is empty
        if (TrialSettings.EMGEnabled)
            % Store EMG channels to be used
            channelsEMG = [TrialSettings.EMGLibrary{:,3}];
            % Allocate flush index, used for while loop
            flushIdx = 101;
            while (flushIdx > 100)
                try
                    % Set running EMG index and flush sampler
                    EMGIdx = 1;
                    flushDataEMG = Sampler.sample();
                    flushIdx = size(flushDataEMG,2);
                catch matlabException
                    % Stop and disconnect sampler, if an error occurs
                    ProtocolPlayer.fcnAddInfo({'--- ERROR --- (Prepare Data Acquisition)','While trying to sample: ',['Identifier: ' matlabException.identifier],['Message: ' matlabException.message]},0);
                    Sampler.stop();
                    Sampler.disconnect();
                end
            end
        end
        
        %% Recording Loop
        % For this trial, the 'loop' isn't actually a loop! Active
        % interface with user is provided to set the initial angles
        
        % Flag to run through 'loop' in case a cancellation is desired,
        % instead of Stop-button
        set(ProtocolPlayer.ButStop,'Enable','off');
        isCancelled = 0;
        %%% Initial angle measurement
        setMethodPosition = ProtocolPlayer.fcnPromptButtons('How should the initial position be set?',{'Motorized','Manual','Cancel'});
        setMethodPosition = setMethodPosition(2);
        % If user answers 'Motorized', buttonPressed = 1
        % else            'Manual',  buttonPressed = 2
        if (setMethodPosition == 3)
            isCancelled = 1;
        else
            if (setMethodPosition == 1)
                if (isfield(SessionSettings,'tqSlack')) % If slack-length based measurements are available
                    setMethodPosition = ProtocolPlayer.fcnPromptButtons('Where should the initial position be set?',{'Mid-Workspace','Specified Angle','Slack-length based','Cancel'});
                    setMethodPosition = setMethodPosition(2);
                    if (setMethodPosition == 4), isCancelled = 1; end
                else
                    setMethodPosition = ProtocolPlayer.fcnPromptButtons('Where should the initial position be set?',{'Mid-Workspace','Specified Angle','Cancel'});
                    setMethodPosition = setMethodPosition(2);
                    if (setMethodPosition == 3), isCancelled = 1; end
                end
                if (~isCancelled)
                    workspaceAch = Get('workspace');
                    if (setMethodPosition == 1)
                        % Set initial angle to mean (middle) of the workspace
                        SessionSettings.InitialAngle = mean(workspaceAch);
                    elseif (setMethodPosition == 2)
                        % Set initial angle to user-specified value
                        angleInput = inputdlg(['Enter angle between [' num2str(workspaceAch) ']'],'Initial Angle');
                        if (isempty(angleInput))
                            isCancelled = 1;
                        else
                            SessionSettings.InitialAngle = str2double(angleInput);
                        end
                    elseif (setMethodPosition == 3)
                        % Set initial angle based on slack-length (A02)
                        % Apply low-pass filter to corrected torque
                        [b,a] = butter(4,20/(TrialSettings.fsAch/2),'low');
                        SessionSettings.tqSlack(:,3) = filtfilt(b,a,SessionSettings.tqSlack(:,2));
                        % Visualize the filtered corrected torque
                        figure(111);        
                            plot(SessionSettings.tqSlack(:,3))
                            ylabel('Corrected Torque [Nm]')

                        % Find initial angle for desired slack length
                        initialTorque = inputdlg('What torque do you want to apply? (Nm)');
                        close(111);
                        % Find numerical index for requested torque level
                        if (isempty(initialTorque))
                            % Provide user feedback on failed input dialog
                           ProtocolPlayer.fcnAddInfo({'--- WARNING ---','No data entered: Foot returns to default position'},0);
                           index = [];
                        else
                            % Switch find method based on sign of requested torque
                            if (str2double(initialTorque) < 0)
                                index = find(SessionSettings.tqSlack(:,3) < str2double(initialTorque),1);
                            else
                                index = find(SessionSettings.tqSlack(:,3) > str2double(initialTorque),1);
                            end 
                        end

                        if (isempty(index))
                            % Provide user feedback on failed input dialog
                            ProtocolPlayer.fcnAddInfo({'--- WARNING --- ','Desired slack length is not in this range of motion'},0);
                            ProtocolPlayer.SubjectView.fcnSetText({'Voet keert terug naar midden van workspace','Foot will return to mid-workspace'});
                            SessionSettings.InitialAngle = mean(workspaceAch);
                        else
                            % Convert torque level index to actual initial angle
                            SessionSettings.InitialAngle = SessionSettings.tqSlack(index,1);
                            ProtocolPlayer.fcnAddInfo({'Initial ankle angle: ' num2str(SessionSettings.InitialAngle) ' rad '},0);
                        end
                        SessionSettings.InitialTorque = initialTorque;
                    end
                    if (~isCancelled)
                        % Direct footplate to set initial angle
                        ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle,3);
                    end
                end
            elseif (setMethodPosition == 2)
                % Ask user for feedback on trial status
                setMethodPosition = ProtocolPlayer.fcnPromptButtons('Press OK when ankle is in initial position',{'OK','Cancel'});
                if (setMethodPosition(2) == 2)
                    isCancelled = 1;
                else
                    % Measure the current position and get Achilles workspace
                    SessionSettings.InitialAngleMeasured = Get('measpos');
                    workspaceAch = Get('workspace');
                    % Provide user feedback if current position is outside of workspace
                    if ((Get('measpos') < workspaceAch(1)) || (Get('measpos') > workspaceAch(2)))
                       while ((Get('measpos') < workspaceAch(1)) || (Get('measpos') > workspaceAch(2)))
                            ProtocolPlayer.fcnPromptButtons('Initial angle exceeds workspace, rotate ankle into workspace and press OK',{'OK'});
                       end
                       ProtocolPlayer.fcnAddInfo('Initial angle set to workspace limit',0);
                       % Set current position to endpoint of workspace
                       if ((Get('measpos') - workspaceAch(1)) < (workspaceAch(2) - Get('measpos')))
                           ProtocolPlayer.fcnSetPosCos(workspaceAch(1),3);
                       else
                           ProtocolPlayer.fcnSetPosCos(workspaceAch(2),3);
                       end
                    end
                    % Measure the initial angle to be stored
                    SessionSettings.InitialAngle = Get('measpos');
                    % Set Achilles in position mode to keep angle constant
                    Set('state','position');
                end
            end
        end
        
        if (~isCancelled)
            %%% Initial torque measurement
            % Provide subject feedback on trial status
            ProtocolPlayer.SubjectView.fcnSetText({'Ontspan en wacht...','Relax and wait...'});
            % Ask user and provide subject on feedback of trial status
            setMethodPosition = ProtocolPlayer.fcnPromptButtons('Press OK to start initial torque measurement',{'OK','Cancel'});
            if (setMethodPosition(2) == 1)
                ProtocolPlayer.SubjectView.fcnSetText({'Ontspan en wacht, er wordt nu een meting gedaan...','Relax and wait, measurement in progress...'});

                % Take 100 samples to measure the current torque
                nBuffer = 100;
                tBuffer = zeros(1,nBuffer);
                for ii = 1:nBuffer
                    pause(0.01);
                    tBuffer(ii) = Get('meastorque');
                end
                % Store the mean of the 100 samples as initial torque
                SessionSettings.InitialTorque = mean(tBuffer);
            end
        end
        
        %% End Recording
        % Ensure that the motor is off directly (especially if stop button is pressed)
        Set('state','off');
        % If enabled flush EMG device until it is empty
        if (TrialSettings.EMGEnabled)
            % Allocate flush index, used for while loop
            flushIdx = 101;
            while (flushIdx > 100)
                try
                    % Get data from the sampler and only store relevant channels
                    flushDataEMG = Sampler.sample();
                    flushIdx = size(flushDataEMG,2);
                    EMGData(:,EMGIdx:EMGIdx+flushIdx-1) = flushDataEMG(channelsEMG,:);
                    EMGIdx = EMGIdx + flushIdx;
                catch matlabException
                    % Stop and disconnect sampler, if an error occurs
                    ProtocolPlayer.fcnAddInfo({'--- ERROR --- (End Recording)','While trying to sample: ',['Identifier: ' matlabException.identifier],['Message: ' matlabException.message]},0);
                    Sampler.stop();
                    Sampler.disconnect();
                end
            end
            % Remove all pre-allocated samples
            EMGData = EMGData(:,1:EMGIdx-1);
        end
        if (TrialSettings.EMGEnabled)
            % Stop and disconnect sampler at end of trial
            Sampler.stop();
            Sampler.disconnect();
        end
        if (~(Achilles.matrixThreadColumnCount == 0))
            % Always stop dataloggerThread and save data logged, if thread has been started
            Stop('dataloggerThread');
            AchData = load(TrialSettings.logname);
        else
            AchData = [];
        end
        
        % Allocate empty processed data variable
        ProcessData = {};
        
        % Provide user and subject feedback on trial status
        if (isCancelled)
            ProtocolPlayer.fcnAddInfo('Cancelled recording',0);
        else
            ProtocolPlayer.fcnAddInfo('Initial angle & torque recorded',0);
        end
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        % Reinstate Stop button
        set(ProtocolPlayer.ButStop,'Enable','on');
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = [];
        OutputData.EMGData = EMGData;
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end