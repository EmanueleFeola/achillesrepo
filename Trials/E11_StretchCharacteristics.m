function varargout = E11_StretchCharacteristics(varargin)
%E11_StretchCharacteristics Characterisation of the muscle stretch reflex
%Prerequisite Trials: A01 or A05 (set initial angle/torque)
%Required Online Achilles Signals: 1) Measured Torque; 2) Model Position
%   Perform a series of ramp-and-hold perturbations with set maximum
%   acceleration/velocity and varying duration to characterize the muscle
%   stretch reflex. The fixed time of the hold period and interval between
%   perturbations can be set. Torque feedback is provided to the subject to
%   sustain a constant effort, morover the trial can be run without
%   perturbations enabled to let subjects acclimatize to the torque task.
%
%   Post-trial analysis script is available providing direct feedback on
%   both mechanical and EMG data. Use the analysis to a.o. check data
%   quality for things like level of reflex activity of both M1 and M2,
%   correct alignment of all  stretches and sampling time consistency.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'E11: Stretch Reflex Characteristics'; % Trial description
        TrialSettings.isPert = 1;                                          % Flag if perturbations are enabled (Note, length of trial depends on perturbation settings!)
        TrialSettings.maxAccLevels = [140 175];                            % Levels of maximum accelerations reached [rad/s^2]
        TrialSettings.maxVelLevels = [2.0 2.5 3.0];                        % Levels of maximum velocities reached [rad/s]
        TrialSettings.durationLevels = 0.03:0.005:0.075;                   % Levels of durations of pertubation [s]
        TrialSettings.waitInterval = [3 5];                                % Interval of wait period range between pertubations [s]
        TrialSettings.torqueTarget = -3;                                   % Target background torque [Nm]
        TrialSettings.isLocalTqNorm = 1;                                   % Flag to normalize torque at start trial (if true) or with initialTorque of session (if false)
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
        if (TrialSettings.isPert)
            % General signal settings
            dt = Achilles.dt; % Sampling time [s]
            TrialSettings.holdDuration = 0.45; % Duration of 'hold' period at top of ramp [s]
            allDurationCond = repmat(TrialSettings.durationLevels',numel(TrialSettings.maxVelLevels)*numel(TrialSettings.maxAccLevels),1);
            allVelCond = repmat(reshape(repmat(TrialSettings.maxVelLevels',1,numel(TrialSettings.durationLevels))',[],1),numel(TrialSettings.maxAccLevels),1);
            allAccCond = reshape(repmat(TrialSettings.maxAccLevels',1,numel(TrialSettings.durationLevels)*numel(TrialSettings.maxVelLevels))',[],1);
            allCond = [allDurationCond,allVelCond,allAccCond];
            TrialSettings.condSeed = round(rand*10e6);
            rng(TrialSettings.condSeed);
            condOrder = allCond(randperm(size(allCond,1)),:);
            % Create and store drivefile with correct order of perturbations
            [posSignal,TrialSettings.redCondOrder] = sineStepSeriesPerturbation(dt,condOrder,TrialSettings.holdDuration,TrialSettings.waitInterval);
            % Pad drivefile with zeros at start and end of trial
            posSignal = posSignal + SessionSettings.InitialAngle;
        else
            posSignal = SessionSettings.InitialAngle*ones(180*2048,1);
        end
        save('pos','posSignal')
        
        % Store drivefile settings
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        % Set trial maximum duration [s]
        TrialSettings.maxDuration = numel(posSignal)/2048 + 1;      
        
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
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
        % Analogue port setting for syncronization, rescaled output for digital trigger
        Set('analogue_1','output_signal_type','driveFile','enabled','true');
        Set('analogue_1','output_signal_minimum',-max(TrialSettings.maxAccLevels)*Achilles.I_virt,'output_signal_maximum',max(TrialSettings.maxAccLevels)*Achilles.I_virt);
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,6);
        
        %% Prepare Data Acquisition
        % Refresh subject view to black screen
        ProtocolPlayer.SubjectView.fcnInitAxes();
        % Provide subject feedback on trial status
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        if (TrialSettings.LiveSignalMonitor.IsEnabled)
            % Initiate instance of LiveSignalMonitor
            LiveMonitor = AchillesGUI.LiveSignalMonitor(ProtocolPlayer);
        end
        
        % Initialize biofeedback screen
        TrialSettings.movAvgWindow = 0.2; % Moving average window length [s] (Torque feedback)
        Screen = taskScreen('initialize',TrialSettings.torqueTarget);
        clipTq = zeros(round(TrialSettings.maxDuration*TrialSettings.fsAch*1.1),1);
        fbTq = zeros(round(TrialSettings.maxDuration*TrialSettings.fsAch*1.1),1);
        movAvgWindow = round(TrialSettings.movAvgWindow*TrialSettings.fsAch);
        movAvgState = [];
        
        ProtocolPlayer.fcnAddInfo('Protocol is ready to start...',0);
        % Ask user for feedback on trial status
        ProtocolPlayer.fcnPromptButtons('Press OK when relaxed & ready to continue',{'OK'});
        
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
        ProtocolPlayer.SubjectView.fcnSetText({'Start volgtaak','Start tracking task'});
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
                pause(0.02) % Smooth screen refresh frequency
                flushDataAch = Get('dataloggerFlush');
                flushIdxAch  = size(flushDataAch,1);
            else
                % Allocate empty Achilles flush variable
                flushDataAch = {};
            end
            
            if (TrialSettings.isLocalTqNorm)
                % Remove torque bias (in rest) due to inertial effects
                % (Trial measurement)
                trueTq = flushDataAch(:,1) - TrialSettings.initialTorque;
            else
                % Remove torque bias (in rest) due to inertial effects
                % (Session measurement)
                trueTq = flushDataAch(:,1) - SessionSettings.InitialTorque;
            end
            centeredModelPos = flushDataAch(:,2) - SessionSettings.InitialAngle;
            % Clip the torque to mitigate disturbance effect of
            % perturbations on torque task
            trueTq(trueTq < TrialSettings.torqueTarget-1) = TrialSettings.torqueTarget-1;
            trueTq(trueTq > TrialSettings.torqueTarget+1) = TrialSettings.torqueTarget+1;
            for ii = 1:flushIdxAch
                if (centeredModelPos(ii) < 5e-5) % Take actual torque outside perturbations
                    clipTq(AchIdx+ii-1) = trueTq(ii);
                else % Fix torque value to constant value during perturbations
                    clipTq(AchIdx+ii-1) = clipTq(AchIdx+ii-2);
                end
            end

            % Apply moving average window for feedback of torque
            [fbTq(AchIdx:AchIdx+flushIdxAch-1),movAvgState] = fcnLiveMovingAvgFilt(clipTq(AchIdx:AchIdx+flushIdxAch-1),movAvgState,movAvgWindow);
            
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
        % Ensure that the motor is off directly (especially if stop button is pressed)
        Set('state','off');
        % Stop drivefile (if still on)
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
        end
        
        % Close feedback screen
        taskScreen('close',Screen);
        
        % Allocate empty processed data variable
        ProcessData = {}; % Directly put actual data in variable, if used in PostSignalMonitor
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('... recorded',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = posSignal;
        OutputData.EMGData = EMGData;
        OutputData.fbTq = fbTq(1:AchIdx-1);
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end