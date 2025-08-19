function varargout = A02_MeasureSlack(varargin)
%A02_MeasureSlack Measure passive torque generated around the ankle
%Prerequisite Trials: A05 (gravitational torque footplate)
%Required Online Achilles Signals: 1) Measured Torque
%   Measure the passive torque generated around the ankle of the subject
%   over the entire workspace. The trial corrects for the gravitational
%   effects of the foot as well as the footplate, with the latter based on
%   the A05 trial.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description    = 'A02: Measure Slack length'; % Trial description
        TrialSettings.VelocityRamp   = 10;                          % Angular velocity of ramp during calibration [deg/s]
        TrialSettings.TimebeforeRamp = 0;                           % Time before ramp start [s]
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
        if (~isfield(SessionSettings,'ROM'))
            % Provide user feedback, if A05 trial hasn't been run yet
            ProtocolPlayer.fcnAddInfo({'--- WARNING ---','Cannot execute trial before "A05: Calibration trial Achilles"'},0);
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end
        
        % Range of motion parameters
        rommin1 = -SessionSettings.ROM(1) - 1*(pi/180);  
        rommax1 = -SessionSettings.ROM(2); 
        % Signal parameters
        params.ydotreturn2 = TrialSettings.VelocityRamp;
        params.Signal = {'Constant' 'RampHoldReturn' 'RampHoldReturn' 'Constant'};
        params.Mode = {'Position'};
        params.tend1 = 0.1; 
        params.value1 = 0;
        params.ydot2 = 0.2; 
        params.ydotreturn2 = -TrialSettings.VelocityRamp*pi/180;
        params.hold2 = TrialSettings.TimebeforeRamp; 
        params.ymax2 = 0;
        params.ydot3 = -TrialSettings.VelocityRamp*pi/180;
        params.ydotreturn3 = TrialSettings.VelocityRamp*pi/180;
        params.hold3 = TrialSettings.TimebeforeRamp;
        params.ymax3 = rommax1 - rommin1 + 1*(pi/180);
        params.tend4 = 0.1;
        params.value4 = 0;
        % Filter parameters
        params.initialcond = rommin1;
        params.filter.filtertype = '2ndorder'; % 2ndorder or butter
        params.filter.filterfunc = 'filter'; % filtfilt or filter
        params.filter.freq = 2;
        params.filter.damping = 0.99;
        
        % Create drivefile signal and save into file
        Signal = CreateSignal(params);
        y1 = -1*Signal.Signal;
        y1 = y1(1:ceil(length(y1)/2));
        save('pos','y1')
        
        % Store drivefile settings
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        % Set trial maximum duration [s]
        TrialSettings.maxDuration = numel(y1)/2048 + 1;
        
        %% Initialize Achilles & EMG
        % Load TMSi library, initialize EMG device and sampler
        [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer);
        if (isStopTrial)
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end
        
        % Set initial position of Achilles
        ProtocolPlayer.fcnSetPosCos((SessionSettings.ROM(1)+1*(pi/180)),3);
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,16);
        
        %% Prepare Data Acquisition
        % Refresh subject view to black screen
        ProtocolPlayer.SubjectView.fcnInitAxes();
        % Provide subject feedback on trial status
        ProtocolPlayer.SubjectView.fcnSetText({'Plaats de voet op de voetplaat. Ontspan en probeer zo stil mogelijk te zitten...','Attach foot to foot fixation. Relax and please sit as still as possible ...'});
        if (TrialSettings.LiveSignalMonitor.IsEnabled)
            % Initiate instance of LiveSignalMonitor
            LiveMonitor = AchillesGUI.LiveSignalMonitor(ProtocolPlayer);
        end
        
        % Fill in the subjects bodyweight and foot length  
        if (~isfield(SessionSettings,'bodyWeightInput') || ...
                (SessionSettings.bodyWeightInput == 0) || (SessionSettings.footlengthInput == 0))
            SessionSettings.bodyWeightInput = inputdlg('What is the subjects bodyweight? (kg)');
            SessionSettings.footlengthInput = inputdlg('What is the subjects footlength? (cm)');
            if (isempty(SessionSettings.bodyWeightInput) || isempty(SessionSettings.footlengthInput))
               SessionSettings.bodyWeightInput = '0';
               SessionSettings.footlengthInput = '0';
               ProtocolPlayer.fcnAddInfo({'--- WARNING ---','No data entered: Bodyweight and Footlength set to 0'},0);
            end
        end
        
        % Initialize maximum and minimum torques
        if (~isfield(SessionSettings,'maxTorque'))
            SessionSettings.maxTorque = [];
            while (isempty(SessionSettings.maxTorque) || isnan(SessionSettings.maxTorque))
                % Provide max. torque allowance
                answerTorque = inputdlg(sprintf('%s\n%s','Provide max. allowed torque','(20Nm young subjects; 40Nm older subjects)'),'Max. Torque');
                SessionSettings.maxTorque = round(str2double(answerTorque));
            end
        end
        tqMax = SessionSettings.maxTorque + SessionSettings.InitialTorque;
        tqMin = -SessionSettings.maxTorque + SessionSettings.InitialTorque;
        
        ProtocolPlayer.fcnPromptButtons('Press OK when ankle is in the footplate',{'OK'});
        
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
        % Start dataloggerFlush, if it contains any columns
        if (~(Achilles.matrixFlushColumnCount == 0))
            Start('dataloggerFlush');
            AchIdx = 1;
        end
        % Start the drivefile
        Start('drivefile');
        % Store time at which recording started
        recordStart = tic;
        
        %% Recording Loop
        % Record while the trial has lasted shorter than the maximum
        % duration and GUI stop button has not been pressed
        while ((toc(recordStart) < TrialSettings.maxDuration)...
                && (get(ProtocolPlayer.ButStop,'value') == 0))
            % Update waitbar in protocol player
            dum = get(ProtocolPlayer.ProgressBar,'Position');
            dum(3) = toc(recordStart)/TrialSettings.maxDuration;
            set(ProtocolPlayer.ProgressBar,'Position',dum);
            
            if (TrialSettings.EMGEnabled)
                % Update EMG measurements
                try
                    % Get data from the sampler and only store relevant channels
                    flushDataEMG = Sampler.sample();
                    flushDataEMG = flushDataEMG(channelsEMG,:);
                    flushIdxEMG  = size(flushDataEMG,2);
                    EMGData(:,EMGIdx:EMGIdx+flushIdxEMG-1) = flushDataEMG;
                catch matlabException
                    % Stop and disconnect sampler, if an error occurs
                    ProtocolPlayer.fcnAddInfo({'--- ERROR --- (Recording Loop)','While trying to sample: ',['Identifier: ' matlabException.identifier],['Message: ' matlabException.message]},0);
                    Sampler.stop();
                    Sampler.disconnect();
                end
            else
                % Allocate empty EMG flush variable
                flushDataEMG = {};
            end
            
            if (~(Achilles.matrixFlushColumnCount == 0))
                % Update Achilles measurements
                flushDataAch = Get('dataloggerFlush');
                flushIdxAch  = size(flushDataAch,1);
            else
                % Allocate empty Achilles flush variable
                flushDataAch = {};
            end
            
            % Check exerted torque signal, break trial execution if necessary
            if (any(flushDataAch(:,1) > tqMax) || any(flushDataAch(:,1) < tqMin))
                ProtocolPlayer.fcnAddInfo('tqMax exceeded, measurement terminated',0);
                break;
            end
            
            % Allocate empty processed data flush variable
            flushDataProcess = {};
            
            % Update the plots within the signal monitor with data in flushes
            if (TrialSettings.LiveSignalMonitor.IsEnabled)
                LiveMonitor.fcnUpdatePlot(flushDataEMG,flushDataAch,flushDataProcess);
            end
            
            % Update running EMG and Achilles indices
            if (TrialSettings.EMGEnabled)
                EMGIdx = EMGIdx + flushIdxEMG;
            end
            if (~(Achilles.matrixFlushColumnCount == 0))
                AchIdx = AchIdx + flushIdxAch;
            end
            
            % Update visualization
            drawnow;
        end
        
        %% End Recording
        % Ensure that the motor is off directly (especially if stop button is pressed)
        Set('state','off');
        % Optionally stop drivefile, depends on trial code
        Stop('drivefile');
        if (~(Achilles.matrixFlushColumnCount == 0))
            % Stop dataloggerFlush, under same condition as it started
            Stop('dataloggerFlush');
        end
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
        
        % Check whether stop button was pressed by user during trial
        if (get(ProtocolPlayer.ButStop,'value') == 1)
            % Release stop button and provide user feedback
            set(ProtocolPlayer.ButStop,'value',0);
            ProtocolPlayer.fcnAddInfo({'--- WARNING --- ','Stop button pressed, recording interupted'},0);
        else
            % Re-set position of Achilles to default initial angle, if
            % trial was actually executed
            ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle,3);
        end
        
        %%% Calculate passive torque: Correction for gravity of the footplate & foot
         % General filter settings
        [b,a] = butter(4,10/(TrialSettings.fsAch/2),'low');
        
         % Load last calibration trial
        caliDir = dir([ProtocolPlayer.pathSession '\A05_CaliAchilles']);
        caliDir = caliDir(end).name;
        CaliData = load([ProtocolPlayer.pathSession '\A05_CaliAchilles\' caliDir]);
        
         % Equalize length of calibration dataset and slack measurement
        tqFootplate(1:min([length(AchData) length(CaliData.OutputData.AchData)])) = CaliData.OutputData.AchData(1:min([length(AchData) length(CaliData.OutputData.AchData)]),4);
        tqFootplate(1:min([length(AchData) length(CaliData.OutputData.AchData)])) = filtfilt(b,a,tqFootplate(1:min([length(AchData) length(CaliData.OutputData.AchData)])));
        tqMeasured(1:min([length(AchData) length(CaliData.OutputData.AchData)])) = AchData(1:min([length(AchData) length(CaliData.OutputData.AchData)]),4);

         % Estimate the gravitational torque of the foot
        footWeight = 0.0143 * str2double(SessionSettings.bodyWeightInput);
        r = str2double(SessionSettings.footlengthInput) * 0.01 * 0.45;
        tqFootGravity(1:min([length(AchData) length(CaliData.OutputData.AchData)])) = r * footWeight * 9.81 * -sin(AchData(1:min([length(AchData) length(CaliData.OutputData.AchData)]),2));
        
         % Correct measured torque with footplate and foot gravity torque
        SessionSettings.tqSlack = [];
        SessionSettings.tqSlack(:,2) = tqMeasured  - tqFootplate - tqFootGravity;
        SessionSettings.tqSlack(:,1) = AchData(1:min([length(AchData) length(CaliData.OutputData.AchData)]),2); 
        
         % Show corrected torque
        figure;
        plot(SessionSettings.tqSlack(:,1),SessionSettings.tqSlack(:,2));
        xlabel('Angle [rad]');
        ylabel('Torque [Nm]');
        
        % Allocate empty processed data variable
        ProcessData = {};
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('Passive torque recorded',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = y1;
        OutputData.EMGData = EMGData;
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end