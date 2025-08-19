function varargout = R03_QuadraticAsymROM(varargin)
%R03_QuadraticAsymROM 
%Prerequisite Trials: n.a.
%Required Online Achilles Signals: 1) Measured Torque
%   TODO

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description      = 'R03: QuadraticAsymROM'; % Trial description
        TrialSettings.isSRS            = 0;                       % Flag to test for Short-Range Stiffness (SRS) effects (if true)
        TrialSettings.maxVelocity      = 150;                     % Maximum velocity of trajectories [deg/s]
        TrialSettings.numTrajectories  = 1;                       % Number of trajectories executed [-]
        TrialSettings.timeTrajBefore   = 1;                       % Time before ramp start [s]
        TrialSettings.timeTrajTop      = 1;                       % Time before ramp start [s]
        TrialSettings.timeTrajBetween  = 20;                      % Time between trajectories (if multiple) [s]
        TrialSettings.torqueTarget     = -4;                      % Torque target [Nm]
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
        % General signal settings
        dt = Achilles.dt; % Sampling time [s]
        % Load default values if ROM is not present
        if (~isfield(SessionSettings,'ROM'))
            % Measure the current position and get Achilles workspace,
            % store all relevant parameters in session settings
            workspaceAch = Get('workspace');
            SessionSettings.ZeroPosition = Get('measpos');
            SessionSettings.ROM(1) = workspaceAch(1);
            SessionSettings.ROM(2) = workspaceAch(2);
            SessionSettings.InitialAngle = mean(workspaceAch);
            SessionSettings.InitialTorque = 0;
        end
        
        % Set trial range-of-motion (2 degrees within actual ROM)
        ROM(1) = SessionSettings.ROM(1) + 2*(pi/180);
        ROM(2) = SessionSettings.ROM(2) - 2*(pi/180);
        
        % Select starting position of trajectories
        chooseStartingPosition = ProtocolPlayer.fcnPromptButtons('From what angle do you want the trajectory to start?',{'Initial angle from settings','Percentage of ROM'});
        chooseStartingPosition = chooseStartingPosition(2);
        if (chooseStartingPosition == 2)
            percentROM = inputdlg('Enter Percentage, 100% is trajectory from lower bound ROM');
            startingAngle = ROM(2) - str2double(percentROM)/100*(ROM(2)-ROM(1)) ;
        else
            startingAngle = SessionSettings.InitialAngle;
        end
        
        % Generate polynomial-based step perturbation
        holdVector = [TrialSettings.timeTrajBefore,TrialSettings.timeTrajTop,TrialSettings.timeTrajBetween];
        posSignal = polyStepPerturbation(TrialSettings.numTrajectories,dt,ROM(2)-startingAngle,TrialSettings.maxVelocity/180*pi,holdVector);
        y1 = posSignal + startingAngle;
        save('pos','y1');
        
        % Store drivefile settings
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        % Set trial maximum duration [sec]
        TrialSettings.maxDuration = numel(y1)/2048 + 1 + 40; % 40 Additional seconds to allow voluntary torque during SRS trials
        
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
        ProtocolPlayer.fcnSetPosCos(startingAngle,3);
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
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
        
        if (TrialSettings.isSRS)
            % Initialize biofeedback screen
            Screen = taskScreen('initialize',TrialSettings);
        end
        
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
        % Set analogue port to 'ON'
        pause(0.05); Set('analogue_1','constant_value',5);
        % Store time at which recording started
        recordStart = tic;
        srsTimer = [];
        drivefileTimer = handleTimer();
        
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
            
            if (TrialSettings.isSRS)
                % Provide subject feedback on SRS voluntary torque instructions
                ProtocolPlayer.SubjectView.fcnSetText({'Duw tegen de voetplaat','No foot in foot fixation. Please sit as still as possible ...'});
                if (isempty(srsTimer))
                    % Initialize SRS-timer, to renew feedback after 5 seconds
                    srsTimer = tic;
                    % Initialize user button to proceed with perturbations, once desired
                    ButtonFigure = figure('MenuBar','none','NumberTitle','off','Position',[300,300,150,50],'Units','normalized');
                    uicontrol('Parent',ButtonFigure,'Style','pushbutton','String','Continue: Ankle is relaxed','Units','normalized','Position',[0 0 1 1],...
                        'Callback',{@startDrivefile,drivefileTimer});
                end
                % Renew subject feedback after 5 seconds
                if (srsTimer <= 5)
                    pause(0.01)
                else
                    ProtocolPlayer.SubjectView.fcnSetText({'Ontspan je voet','No foot in foot fixation. Please sit as still as possible ...'});
                end
                % Update biofeedback screen with obtained data
                Screen = taskScreen('update',Screen,flushDataAch(end,1));
            else
                if (isempty(drivefileTimer.tic))
                    % Start the drivefile
                    Start('drivefile');
                    drivefileTimer.tic = tic;
                end
            end
            
            % Stop trial once the drivefile should be finished (compensate
            % for the 40 additional seconds given to subjects for SRS instructions)
            if ((~isempty(drivefileTimer.tic)) && (toc(drivefileTimer.tic) > TrialSettings.maxDuration-40))
                break;
            end
                        
            % Check for drift in the position signal, break trial execution if necessary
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
        
        if (TrialSettings.isSRS)
            % Close biofeedback window
            taskScreen('close',Screen);
            close(ButtonFigure)
        end
        
        % Allocate empty processed data variable
        ProcessData = {};
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('Range-of-motion perturbations recorded',0);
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