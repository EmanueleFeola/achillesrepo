function varargout = E02_PlantarStretches(varargin)
%E02_PlantarStretches Characterisation of the muscle stretch reflex
%Prerequisite Trials: A01 (set initial angle and torque)
%   Trial performs a series of ramp-and-hold perturbations with set maximum
%   acceleration and varying duration to characterise the muscle stretch
%   reflex. The fixed time of the hold period and interval between
%   perturbations can be set. Morover, the latin square method is
%   incorporate to properly randomize the varying durations over multiple
%   repetitions of the trial. Torque feedback is provided to the subject to
%   sustain a constant effort, morover the trial can be run without
%   perturbations enabled to let subjects acclimatize to the torque task.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'E02: Plantar Stretches'; % Trial description
        TrialSettings.percAcc = 1;                            % Percentage acceleration [%]
        TrialSettings.addDuration = 0;                        % Additional constant velocity samples of pertubation [s]
        TrialSettings.numRep = 15;                            % Total number of repetitions per strech over experiment [-]
        TrialSettings.torqueTarget = -3;                      % Target background torque [Nm]h
        TrialSettings.movAvgWindow = 0.2;                     % Moving average window length [s] (Torque feedback)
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
        
        %% Drivefile Generation
        if (~isfield(SessionSettings,'latsqSeed'))
            % Get Latin square seed for specific session
            rng('shuffle')
            SessionSettings.latsqSeed = round(abs(randn*1e6));
        end
        TrialSettings.pspSeed = round(rand*10e6); % Seed of random number generator used to generate perturbation [-]
        % Create and store drivefile with correct order of perturbations
        posSignal = polyPerturbationUtku(TrialSettings.numRep,6,Achilles.dt,TrialSettings.percAcc,TrialSettings.addDuration,round(0.4/Achilles.dt));
        save('pos','posSignal')
        
        % Store drivefile settings
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        % Set trial maximum duration [s]
        TrialSettings.maxDuration = numel(posSignal)/2048 + 1;      
        
        %% Initialize Achilles & EMG
        % Load TMSi library, initialize EMG device and sampler
        [Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer);
        if (isStopTrial)
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end
        
        % Set initial position of Achilles
        ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle + posSignal(1),3);
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
        % Analogue port setting
        Set('analogue_1','output_signal_type','measPos','enabled','true');
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings);
        
        %% Prepare Data Acquisition
        % Provide subject feedback on trial status
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        if (TrialSettings.LiveSignalMonitor.IsEnabled)
            % Initiate instance of LiveSignalMonitor
            LiveMonitor = AchillesGUI.LiveSignalMonitor(ProtocolPlayer);
        end
        
        % Initialize biofeedback screen
        Screen = taskScreen('initialize',TrialSettings.torqueTarget);
        clipTq = zeros(round(TrialSettings.maxDuration*TrialSettings.fsAch*1.1),1);
        fbTq = zeros(round(TrialSettings.maxDuration*TrialSettings.fsAch*1.1),1);
        movAvgWindow = round(TrialSettings.movAvgWindow*TrialSettings.fsAch);
        
        %% Start Recording
        % Provide user feedback on trial status
        ProtocolPlayer.fcnAddInfo('Recording...',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Start volgtaak','Start tracking task'});
        % Always start dataloggerThread
        Start('dataloggerThread');
        % Ensure that datalogger has started before drivefile is started,
        % as such the data set always contains the drivefile start/stop
        pause(0.5);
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
                    ProtocolPlayer.fcnAddInfo(sprintf('--- ERROR --- (Prepare Data Acquisition)\n While trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message),0)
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
        % Start drivefile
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
                    ProtocolPlayer.fcnAddInfo(sprintf('--- ERROR --- (Recording Loop)\n While trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message),0);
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
            
            % Remove torque bias (in rest) due to inertial effects
            trueTq = flushDataAch(:,1) - SessionSettings.InitialTorque;
            % Clip the torque to mitigate disturbance effect of
            % perturbations on torque task
            trueTq(trueTq < TrialSettings.torqueTarget-1) = TrialSettings.torqueTarget-1; 
            trueTq(trueTq > TrialSettings.torqueTarget+1) = TrialSettings.torqueTarget+1;
            clipTq(AchIdx:AchIdx+flushIdxAch-1) = trueTq;
            % Apply moving average window for feedback of torque
            for j = 1:flushIdxAch
                i = AchIdx + j - 1;
                if (i > movAvgWindow)
                    fbTq(i) = fbTq(i-1)+(clipTq(i)-clipTq(i-movAvgWindow))/movAvgWindow;
                elseif (i > 1)
                    fbTq(i) = fbTq(i-1)+(clipTq(i)/movAvgWindow);
                else
                    fbTq(i) = clipTq(i)/movAvgWindow;
                end
            end
            
            % Update biofeedback screen with obtained data
            if (AchIdx > movAvgWindow)
                Screen = taskScreen('update',Screen,fbTq(AchIdx:AchIdx+flushIdxAch-1));
            end
            
            % Allocate empty processed data flush variable
            flushDataProcess = {}; % Directly put actual data in variable if used in LiveSignalMonitor
            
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
        % Optionally stop drivefile, depends on trial code
        Set('drivefile gain',0);
        pause(0.1);
        Stop('drivefile');
        % Stop dataloggerFlush, under same condition as it started
        if (~(Achilles.matrixFlushColumnCount == 0))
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
                catch matlabException
                    % Stop and disconnect sampler, if an error occurs
                    ProtocolPlayer.fcnAddInfo(sprintf('--- ERROR --- (End Recording)\n While trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message),0);
                    Sampler.stop();
                    Sampler.disconnect();
                end
            end
        end
        if (TrialSettings.EMGEnabled)
            % Stop and disconnect sampler at end of trial
            Sampler.stop();
            Sampler.disconnect();
        end
        % Always stop dataloggerThread and save data logged
        Stop('dataloggerThread');
        AchData = load(TrialSettings.logname);
        
        % Check whether stop button was pressed by user during trial
        if (get(ProtocolPlayer.ButStop,'value') == 1)
            % Release stop button and provide user feedback
            set(ProtocolPlayer.ButStop,'value',0);
            ProtocolPlayer.fcnAddInfo({'--- WARNING --- ','Stop button pressed, recording interupted'},0);
        end
        
        taskScreen('close',Screen);
        
        % Allocate empty processed data variable
        ProcessData = {}; % Directly put actual data in variable, if used in PostSignalMonitor
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('... recorded',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        % Re-set position of Achilles to default initial angle
        ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle,3);
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = posSignal;
        OutputData.EMGData = EMGData;
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
     end    
end