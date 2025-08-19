function varargout = D02_OfflineTVIdent(varargin)
%D02_OfflineTVIdent Time-varying stiffness/impedance trials
%Prerequisite Trials: A01 or A05 (set initial angle/torque)
%Required Online Achilles Signals: 1) Measured Torque or 1) Measured Position {Task-dependent}
%   Trial runs perturbations signals in combination with subject tasks
%   related to identification of time-varying stiffness/impedance models
%   based on EMG-driven modelling or system identification techniques.
%   Currently, only a pseudo-random binary sequency (PRBS) is available as
%   perturbation.
%
%   Subjects are asked to perform a torque or position task, to induce the
%   time-varying behavior. These two tasks will have position and torque
%   perturbations respectively. The shape of taks can be selected either as
%   a constant (=time-invariant reference), stair-like or sinusoidal
%   pattern. The selected task in combination with the perturbation signal
%   determine which analysis methods are valid during post-trial analysis.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'D02: Offline Time-Varying Identification'; % Trial description
        TrialSettings.drivefile = 'PRBS';                                       % Disturbance file {'PRBS'}
        TrialSettings.task = 'Torque';                                          % Task type {'Torque' or 'Position'}
        TrialSettings.taskShape = 'Stair';                                      % Shape of task {'Constant', 'Stair' or 'Sinus'}
        TrialSettings.trialDuration = 120;                                      % Total maximum duration of trial [s]
        TrialSettings.perturbation = 'Yes';                                     % Perturbation {'Yes' or 'No'}
        TrialSettings.paramEstimation = 'No';                                   % Trial for biomechanical parameter estimation (imposed movement) {'Yes' or 'No'}
        TrialSettings.inertia = 1;                                              % Haptic inertia [kg m^2] (only influences position tasks)
        TrialSettings.dampCoef = 2.5;                                           % Haptic damping coefficient [Nms/rad] (only influences position tasks)
        TrialSettings.stiffCoef = 60;                                           % Haptic stiffness coefficient [Nms/rad/s] (only influences position tasks)
        TrialSettings.pertAmplitude = 0.03;                                     % Amplitude of perturbation [rad]
        TrialSettings.taskAmplitude = 20;                                       % Amplitude of task [Nm or rad]
        TrialSettings.taskVelocity = 0.6;                                       % Velocity of the task in Hz.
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
        % General drivefile settings
        dt = Achilles.dt; % Sampling time [s]
        Tmax = TrialSettings.trialDuration; % Maximum duration of drivefile [s]
        t = (0:dt:Tmax-dt)'; % Time vector [s]
        TrialSettings.prbsSwitchTime = 0.15; %  Switching Time of PRBS [s]
        TrialSettings.prbsSeed = round(rand*10e6); % Seed of random number generator used to generate perturbation [-]
        
        if (strcmp(TrialSettings.paramEstimation, 'Yes'))
            % Create basic sinusoidal movement, needed to estimate the
            % passive paramteres of the leg throughout the movement.
            posSine = 0.15*sin(2*pi*TrialSettings.taskVelocity*t);
            if (strcmp(TrialSettings.perturbation, 'No'))
                y1 = posSine + SessionSettings.InitialAngle;
            else
                % Also generate a PRBS to add to the basic sinusoidal movement
                posPRBS = prbsPerturbation(Tmax,dt,TrialSettings.pertAmplitude,TrialSettings.prbsSeed,TrialSettings.prbsSwitchTime);
                y1 = posSine + posPRBS(1:numel(posSine)) + SessionSettings.InitialAngle;
            end
            save('pos','y1');
        else
            % Generate specific drivefile depending on trial settings and save to file
            if (strcmp(TrialSettings.perturbation, 'Yes'))
                if (strcmp(TrialSettings.task,'Torque'))
                    % Torque task, thus position disturbance
                    if (regexp(TrialSettings.drivefile,'PRBS'))
                        % Generate the position PRBS perturbation
                        posSignal = prbsPerturbation(Tmax,dt,TrialSettings.pertAmplitude,TrialSettings.prbsSeed,TrialSettings.prbsSwitchTime);
                    end
                    y1 = posSignal + SessionSettings.InitialAngle;
                    save('pos','y1');
                elseif (strcmp(TrialSettings.task,'Position'))
                    % Position task, thus torque disturbance
                    if (regexp(TrialSettings.drivefile,'PRBS'))
                        % Generate the position PRBS perturbation
                        posSignal = prbsPerturbation(Tmax,dt,TrialSettings.pertAmplitude,TrialSettings.prbsSeed,TrialSettings.prbsSwitchTime);
                        % Convert PRBS position perturbation to torque
                        % equivalent, as task is position related.
                        y1 = prbsTorqueConversion(posSignal,dt,TrialSettings.inertia,TrialSettings.dampCoef,TrialSettings.stiffCoef);
                    end
                    save('torq','y1');
                end
            else
                % 'Constant' zero drivefiles, if no perturbations are required
                if (strcmp(TrialSettings.task,'Torque'))
                    y1 = zeros(TrialSettings.trialDuration/dt,1) + SessionSettings.InitialAngle;
                    save('pos','y1');
                elseif (strcmp(TrialSettings.task,'Position'))
                    y1 = zeros(TrialSettings.trialDuration/dt,1);
                    save('torq','y1');
                end
            end
        end
        
        % Create the target levels for either torque or position task:
        % Constant, Stair or Sinusoidal
        if (strcmp(TrialSettings.task,'Torque'))
            if (strcmp(TrialSettings.taskShape,'Constant'))
                % Constant target at task amplitude
                target = TrialSettings.taskAmplitude*ones(numel(t),1);
            elseif (strcmp(TrialSettings.taskShape,'Stair'))
                % Amplitude pattern: 20s hold, 5s transitions in general with 
                % 30s and 10s addition hold at start/end to avoid transients
                target = [-TrialSettings.taskAmplitude*ones(50*2048,1);   linspace(-TrialSettings.taskAmplitude,-TrialSettings.taskAmplitude/2,5*2048)';...
                          -TrialSettings.taskAmplitude/2*ones(20*2048,1); linspace(-TrialSettings.taskAmplitude/2,0,5*2048)';...
                           0*ones(20*2048,1);                             linspace(0,TrialSettings.taskAmplitude/2,5*2048)';...
                           TrialSettings.taskAmplitude/2*ones(20*2048,1); linspace(TrialSettings.taskAmplitude/2,TrialSettings.taskAmplitude,5*2048)';...
                           TrialSettings.taskAmplitude*ones(30*2048,1)];
            elseif (strcmp(TrialSettings.taskShape,'Sinus'))
                % Sinusoidal target at task amplitude and with task velocity
                target = TrialSettings.taskAmplitude*sin(2*pi*TrialSettings.taskVelocity*t);
            end
            % Add session initial torque to all targets
            target = target + SessionSettings.InitialTorque;
        elseif (strcmp(TrialSettings.task,'Position'))
            if (strcmp(TrialSettings.taskShape,'Constant'))
                % Constant target at task amplitude wrt initial angle
                target = TrialSettings.taskAmplitude*ones(numel(t),1) + SessionSettings.InitialAngle;
            elseif (strcmp(TrialSettings.taskShape,'Stair'))
                % Amplitude depends on ROM (workspace) and is set 10 degrees inside of the workspace limits
                workspaceAch = Get('workspace');
                targetPos = linspace(workspaceAch(1)+10/180*pi,workspaceAch(2)-10/180*pi,5);
                % Target pattern: 20s hold, 5s transitions in general with 
                % 30s and 10s addition hold at start/end to avoid transients
                target = [targetPos(1)*ones(50*2048,1); linspace(targetPos(1),targetPos(2),5*2048)';...
                          targetPos(2)*ones(20*2048,1); linspace(targetPos(2),targetPos(3),5*2048)';...
                          targetPos(3)*ones(20*2048,1); linspace(targetPos(3),targetPos(4),5*2048)';...
                          targetPos(4)*ones(20*2048,1); linspace(targetPos(4),targetPos(5),5*2048)';...
                          targetPos(5)*ones(30*2048,1)];
            elseif (strcmp(TrialSettings.taskShape,'Sinus'))
                % Sinusoidal target at task amplitude and with task velocity wrt initial angle
                target = TrialSettings.taskAmplitude*sin(2*pi*TrialSettings.taskVelocity*t) + SessionSettings.InitialAngle;
            end
        end
        
        % Store drivefile settings
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        % Set trial maximum duration [sec]
        TrialSettings.maxDuration = (length(y1))/2048+1;
        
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
        if (strcmp(TrialSettings.task,'Torque'))
            % Drivefile settings
            Set('drivefile','pos.mat','position',...
                'drivefile gain',Drivefilegain,...
                'drivefile fadingduration',Drivefilefadingduration,...
                'state','position');
        elseif (strcmp(TrialSettings.task,'Position'))
            % Create haptic renderer settings for position task
            Remove('all');
            Create('spring','MySpring');
            Create('damper','MyDamper');
            Set('torquecompensation','disable');

            % Select settings for haptic renderer elements
            Set('MySpring','pos',SessionSettings.InitialAngle,'stiffness',TrialSettings.stiffCoef,'effectmaxtorque',100,'dampfactor',0);
            Set('MyDamper','dampcoef',TrialSettings.dampCoef,'coulombthreshold',10);
            Set('inertia',TrialSettings.inertia);
            Set('maxtorque',150);
            
            % Start haptic renderer elements
            Start('MySpring','MyDamper');
            % Drivefile settings
            Set('drivefile','torq.mat','torque',...
                'drivefile gain',Drivefilegain,...
                'drivefile fadingduration',Drivefilefadingduration,...
                'state','torque');
        end
        % Analogue port setting for synchronization
        Set('analogue_1','output_signal_type','measPos','enabled','true');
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
        
        % Initialize biofeedback screen
        Screen = taskScreen('initialize',TrialSettings);
        % Create low-pass filter settings for feedback visualization
        nLpFilt = 2; % [-]
        fcLpFilt = 1; % [Hz]
        [filtLow.b,filtLow.a] = butter(nLpFilt,(fcLpFilt*2*dt),'low');
        filtStates = [];
        % Add 1 second preview to target value and update biofeedback screen accordingly
        data = [zeros(2048,1), target(1:2048)];
        Screen = taskScreen('update',Screen,data);
        
        %% Start Recording
        % Provide user feedback on trial status
        ProtocolPlayer.fcnAddInfo('Recording...',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Start tracking task','Start volgtaak'});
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
            
            % Allocate local data matrix with low-pass filtered feedback signal
            [filtSignal,filtStates] = filter(filtLow.b,filtLow.a,flushDataAch(:,1),filtStates);
            if (AchIdx+2048+flushIdxAch-1 <= numel(target))
                % Target value has 1 second preview
                data = [filtSignal, target(AchIdx+2048:AchIdx+2048+flushIdxAch-1)];
            else
                % Target value without preview
                data = [filtSignal, zeros(flushIdxAch,1)];
            end
            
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
        end
        
        % Close biofeedback window
        taskScreen('close',Screen);
        
        % Allocate empty processed data variable
        ProcessData = {};
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('Tracking task completed',0);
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