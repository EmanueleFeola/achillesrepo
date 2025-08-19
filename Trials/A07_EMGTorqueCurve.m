function varargout = A07_EMGTorqueCurve(varargin)
%A07_EMGTorqueCurve Acquire EMG vs. Torque relationship
%Prerequisite Trials: A01 or A05 (set initial angle/torque)
%Required Online Achilles Signals: 1) Measured Torque
%   Acquire EMG vs. Torque relationship via a standardized torque-task in
%   either plantar- or dorsiflexion direction. Torque taks is defined as
%   stair-case profile increasing to a sub-maximal level. Subjects should
%   start the measurement completely relaxed.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'A07: EMG-Torque Curve'; % Trial description
        TrialSettings.transientTime = 3;                     % Duration before max. effort [s]
        TrialSettings.contractTime = 3;                      % Duration to build-up and hold max. effort [s]
        TrialSettings.torqueDirection = 1;                   % Torque direction "1" = dorsiflexion; "-1" = plantarflexion
        TrialSettings.torqueMax = 10;                        % Maximum torque requested [Nm]
        TrialSettings.torqueSteps = 6;                       % Total number of steps taken to reach maximum [-]
        TrialSettings.isLocalTqNorm = 1;                     % Flag to normalize torque at start trial (if true) or with initialTorque of session (if false)
        TrialSettings.movAvgWindow = 0.2;                    % Window length of moving average filter [s] (Torque feedback)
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
        % Set trial maximum duration [sec]
        TrialSettings.maxDuration = (TrialSettings.transientTime + TrialSettings.contractTime)*TrialSettings.torqueSteps + 1; 
        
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
        ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle,3);
        
        % Analogue port setting for syncronization, unscaled output
        Set('analogue_1','output_signal_type','constant','enabled','true','constant_value',0);
        Set('analogue_1','output_signal_minimum',-5,'output_signal_maximum',5);
                
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,16);
        
        %% Prepare Data Acquisition
        % Refresh subject view to black screen
        ProtocolPlayer.SubjectView.fcnInitAxes();
        % Provide subject feedback on trial status
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        if (TrialSettings.LiveSignalMonitor.IsEnabled)
            % Initiate instance of LiveSignalMonitor
            LiveMonitor = AchillesGUI.LiveSignalMonitor(ProtocolPlayer);
        end
        
        % Create torque target signal with transient+contract time for each torque step
        targetMatrix = linspace(0,TrialSettings.torqueMax,TrialSettings.torqueSteps).*ones((TrialSettings.transientTime + TrialSettings.contractTime)*TrialSettings.fsEMG,1);
        % Transform to vector and pad with maximum torque at end
        targetTorque = TrialSettings.torqueDirection*[targetMatrix(:); ones(3*TrialSettings.fsEMG,1)*targetMatrix(end)];
        
        % Initialize biofeedback screen
        Screen = taskScreen('initialize',TrialSettings);
        trueTq = zeros(round(TrialSettings.maxDuration*TrialSettings.fsAch*1.1),1);
        fbTq = zeros(round(TrialSettings.maxDuration*TrialSettings.fsAch*1.1),1);
        movAvgWindow = round(TrialSettings.movAvgWindow*TrialSettings.fsAch);
        movAvgState = [];
        
        %% Start Recording
        % Take 100 samples to measure the current torque
        nBuffer = 100;
        tBuffer = zeros(1,nBuffer);
        for ii = 1:nBuffer
            pause(0.01);
            tBuffer(ii) = Get('meastorque');
        end
        % Store the mean of the 100 samples as initial torque
        TrialSettings.initialTorque = mean(tBuffer);
        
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
        % Set analogue port to 'ON'
        pause(0.05); Set('analogue_1','constant_value',5);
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
            
            if (TrialSettings.isLocalTqNorm)
                % Remove torque bias (in rest) due to inertial effects
                % (Trial measurement)
                trueTq(AchIdx:AchIdx+flushIdxAch-1) = flushDataAch(:,1) - TrialSettings.initialTorque;
            else
                % Remove torque bias (in rest) due to inertial effects
                % (Session measurement)
                trueTq(AchIdx:AchIdx+flushIdxAch-1) = flushDataAch(:,1) - SessionSettings.InitialTorque;
            end
            
            % Apply moving average window for feedback of torque
            [fbTq(AchIdx:AchIdx+flushIdxAch-1),movAvgState] = fcnLiveMovingAvgFilt(trueTq(AchIdx:AchIdx+flushIdxAch-1),movAvgState,movAvgWindow);
            
            % Target value has 1 second preview
            data = [fbTq(AchIdx:AchIdx+flushIdxAch-1), targetTorque(AchIdx+TrialSettings.fsAch:AchIdx+TrialSettings.fsAch+flushIdxAch-1)];
            
            % Update biofeedback screen with obtained data
            Screen = taskScreen('update',Screen,data);
            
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
        % Set analogue port to 'OFF'
        Set('analogue_1','constant_value',0); pause(0.5);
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
        end
        
        % Close feedback screen
        taskScreen('close',Screen);
        
        % Allocate empty processed data variable
        ProcessData = {};
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('... recorded',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = [];
        OutputData.EMGData = EMGData;
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end