function varargout = D01_SepStiffnessIdent(varargin)
%D01_SepStiffnessIdent Identify impedance model and provide live biofeedback
%Prerequisite Trials: A01 or A05 (set initial angle/torque)
%Required Online Achilles Signals: 1) Measured Position; 2) Measured Velocity; 3) Measured Torque
%   System identification is used to identify a joint impedance model based
%   on two parallel paths (also called parallel-cascade model). The model
%   contains an intrinsic path, identifying a 2nd-order rotation spring(K),
%   damper(B), inertia(I) system, and a reflexive path identifying the
%   gain (G) of the impulse response function IRF.
%
%   The trial contains an online implementation of the system
%   identification technique based on filters and least-squares methods.
%   The online implementation offers the possibility to provide subjects
%   with direct feedback over the K or G parameters. This feedback is
%   provided on a 2D screen with torque on the y-axis and one of the system
%   identification parameters on the x-axis. A simpler option with just
%   torque feedback is also available. Finally, the 2D-feedback can also be
%   provided via Motek's MonkeyBusiness game.
%
%   Post-trial analysis script is available providing direct feedback on
%   three data types: mechanical, EMG and system identification. Use the
%   analysis to a.o. check data quality for things like level of reflex
%   activity, correct alignment of all dorsiflexion stretches and sampling
%   time consistency.
% Note: See the papers “Voluntary modulation of human stretch reflexes” and
% “Real-Time Estimation of Intrinsic and Reflex Stiffness” by Daniel Ludvig
% from 2007 for more details about algorithm and procedure.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'D01: Separate Stiffness Identification'; % Trial description
        TrialSettings.Session = 1;                                            % Session number {0, 1}, dictates feedback/procedures
        TrialSettings.pertAmplitude = 0.035;                                  % Amplitude of perturbation [rad]
        TrialSettings.numPert = 1000;                                         % Number of perturbations per trial [-]
        TrialSettings.pspTStep = 0.46;                                        % Duration of step, different for able-bodied and spastic subjects [s]
        TrialSettings.visFiltSetting = 0.1;                                   % Visual feedback cut-off frequency [Hz] (double)
        TrialSettings.isLocalTqNorm = 0;                                      % Flag to normalize torque at start trial (if true) or with initialTorque of session (if false)
        TrialSettings.torqueTarget = 0;                                       % Torque target (for Session 0 only) [Nm]
        TrialSettings.subjectScreen = 'Reflexive';                            % Variable(s) to be displayed on subject screen (for Session 1 only) {'Reflexive' or 'Intrinsic'}
        TrialSettings.leaderScreen = 'None';                                  % Variable to be displayed on experiment leader screen (for Session 1 only) {'None' or 'ReflexiveIntrinsic'}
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
        TrialSettings.pspTEdge = round(0.04/dt)*dt; % Duration of single (rising or falling) edge [s]
        TrialSettings.pspFiltFc = 30; % Cut-off frequency for filtered perturbation [Hz]
        TrialSettings.pspSeed = round(rand*10e6); % Seed of random number generator used to generate perturbation [-]
        
        % Create drivefile signal and save into file
        posSignal = pulseStepPerturbation(TrialSettings.numPert,dt,TrialSettings.pertAmplitude,TrialSettings.pspSeed,TrialSettings.pspTEdge,TrialSettings.pspTStep,TrialSettings.pspFiltFc);
        y1 = posSignal + SessionSettings.InitialAngle;
        save('pos','y1');
        
        % Store drivefile settings
        Drivefile = 'pos.mat';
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
        ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle-TrialSettings.pertAmplitude/2,3);
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
        % Analogue port setting for synchronization, rescaled output for digital trigger
        Set('analogue_1','output_signal_type','measPos','enabled','true');
        Set('analogue_1','output_signal_minimum',SessionSettings.InitialAngle-3/2*TrialSettings.pertAmplitude,'output_signal_maximum',SessionSettings.InitialAngle+TrialSettings.pertAmplitude/2)
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,5);
        
        %% Prepare Data Acquisition
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            % Refresh subject view to black screen
            ProtocolPlayer.SubjectView.fcnInitAxes();
            % Provide subject feedback on trial status
            ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        end
        if (TrialSettings.LiveSignalMonitor.IsEnabled)
            % Initiate instance of LiveSignalMonitor
            LiveMonitor = AchillesGUI.LiveSignalMonitor(ProtocolPlayer);
        end
        
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            % Initialize empty timer object, required for Session 1
            holdTimer = handleTimer();
            % Initialize biofeedback screen based on selected session
            if (TrialSettings.Session == 0)
                Screen = torqueTaskScreen('initialize',TrialSettings);
            else
                Screen = taskScreen('initialize',TrialSettings);
            end
            if (TrialSettings.Session == 1)
                % Randomize the new torque target either -5 or 0Nm for Session 1
                if (rand <= 0.5)
                    Screen = taskScreen('editTarget',Screen,-5);
                else
                    Screen = taskScreen('editTarget',Screen,0);
                end
                % Leader control (Hold button to start period of 60s in which
                % subject is requested to keep her/his behavior steady; Target
                % button to change the torque target between 0 and -5 Nm)
                ButtonFigure = figure('MenuBar','none','NumberTitle','off','Position',[300,300,50,50],'Units','normalized');
                uicontrol('Parent',ButtonFigure,'Style','pushbutton','String','Start Hold','Units','normalized','Position',[0 0 0.5 1],...
                    'Callback',{@setHoldTimer,holdTimer});
                uicontrol('Parent',ButtonFigure,'Style','pushbutton','String','Change Target','Units','normalized','Position',[0.5 0 0.5 1],...
                    'Callback',{@changeTarget,TrialSettings,Screen});
            end
        end
        % Initialize system identification parameters
        [~,~,~,States,Settings] = LudvigStiffness(SessionSettings.InitialAngle,TrialSettings.pspTStep,TrialSettings.visFiltSetting);
        % Allocate space for system identification paramters to be stored
        tqStore = zeros(2048*(round(TrialSettings.maxDuration*1.1)),1);
        kbiStore = zeros(2048*(round(TrialSettings.maxDuration*1.1)),3);
        gStore = zeros(2048*(round(TrialSettings.maxDuration*1.1)),1);
        holdStates = [];
        holdEndIndices = [];
        
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            if (TrialSettings.Session == 1)
                if (any(regexp(TrialSettings.subjectScreen,'Intrinsic')) && (isfield(SessionSettings,'holdStatesIntr')))
                    for ii = 1:size(SessionSettings.holdStatesIntr,1)
                        Screen = taskScreen('addState',TrialSettings,Screen,SessionSettings.holdStatesIntr(ii,:));
                    end
                elseif (any(regexp(TrialSettings.subjectScreen,'Reflexive')) && (isfield(SessionSettings,'holdStatesRefl')))
                    for ii = 1:size(SessionSettings.holdStatesRefl,1)
                        Screen = taskScreen('addState',TrialSettings,Screen,SessionSettings.holdStatesRefl(ii,:));
                    end
                end
            end
        end
        % Avoid Matlab to display rank deficiency warning at start of trail
        % when all filters are initialized
        warning('off','MATLAB:rankDeficientMatrix');
        
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            ProtocolPlayer.fcnAddInfo('Protocol is ready to start...',0);
            % Ask user for feedback on trial status
            ProtocolPlayer.fcnPromptButtons('Press OK when relaxed & ready to continue',{'OK'});
        else
            % Start TCP connection to D-Flow
            ProtocolPlayer.fcnConnectTCP();
            perturbation = 0;
            % Retrieve header (not used) and all float values
            read(ProtocolPlayer.TCPDataServer, 272, 'uint8');
            tcpData = swapbytes(read(ProtocolPlayer.TCPDataServer, ProtocolPlayer.maxNrTCPChannels, 'single'));
            oldTCPData = tcpData;
            % Write empty header and send custom float values
            write(ProtocolPlayer.TCPDataServer, uint8(zeros(1,272)))
            write(ProtocolPlayer.TCPDataServer, swapbytes(single(zeros(1,256))));
            ProtocolPlayer.fcnAddInfo('Protocol is ready to start...',0);
            % Hold trial execution in while loop, until 'Start' button is pressed
            while (oldTCPData(11) == tcpData(11))
                pause(0.05)
                % Retrieve header (not used) and all float values
                read(ProtocolPlayer.TCPDataServer, 272, 'uint8');
                tcpData = swapbytes(read(ProtocolPlayer.TCPDataServer, ProtocolPlayer.maxNrTCPChannels, 'single'));
                % Write empty header and send custom float values
                write(ProtocolPlayer.TCPDataServer, uint8(zeros(1,272)))
                write(ProtocolPlayer.TCPDataServer, swapbytes(single(zeros(1,256))));
            end
            oldTCPData = tcpData;
            % Normalization parameters for MonkeyBusiness Game
            minResponse = 0; maxResponse = 10;
            minTorque = -3 + TrialSettings.torqueTarget; 
            maxTorque = 3 + TrialSettings.torqueTarget;
            isTrialPaused = 0;
        end
        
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
        
        % Provide user and subjects feedback on trial status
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
                pause(0.01)
                flushDataAch = Get('dataloggerFlush');
                flushIdxAch  = size(flushDataAch,1);
            else
                % Allocate empty Achilles flush variable
                flushDataAch = {};
            end
            
            if (TrialSettings.isLocalTqNorm)
                % Remove torque bias (in rest) due to inertial effects
                % (Trial measurement)
                trueTq = flushDataAch(:,3) - TrialSettings.initialTorque;
            else
                % Remove torque bias (in rest) due to inertial effects
                % (Session measurement)
                trueTq = flushDataAch(:,3) - SessionSettings.InitialTorque;
            end
            
            % Allocate local data matrix and fill first column with sampling time
            if ((ProtocolPlayer.MainWindow.monkeyBusinessMode == 0) || ...
                    (~isTrialPaused))
                data = zeros(flushIdxAch,3);
                % Compute intrinisic and reflexive gain with system identification
                % (only when trial is not paused)
                [kbi,g,tqLp,States,~] = LudvigStiffness(flushDataAch(:,1),flushDataAch(:,2),trueTq,States,Settings);
                % Store system identification parameters ('data' is used for
                % visualization on the screen; '*Store' are used for further processing)
                data(:,1) = tqLp;
                data(:,2) = -kbi(1,:)';
                data(:,3) = -g;
                tqStore(AchIdx:AchIdx+flushIdxAch-1) = tqLp;
                kbiStore(AchIdx:AchIdx+flushIdxAch-1,:) = kbi';
                gStore(AchIdx:AchIdx+flushIdxAch-1) = g;
            else
                tqStore(AchIdx:AchIdx+flushIdxAch-1) = zeros(flushIdxAch,1);
                kbiStore(AchIdx:AchIdx+flushIdxAch-1,:) = zeros(flushIdxAch,3);
                gStore(AchIdx:AchIdx+flushIdxAch-1) = zeros(flushIdxAch,1);                
            end
            
            if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 1)
                % Retrieve header (not used) and all float values
                read(ProtocolPlayer.TCPDataServer, 272, 'uint8');
                tcpData = swapbytes(read(ProtocolPlayer.TCPDataServer, ProtocolPlayer.maxNrTCPChannels, 'single'));
                % Stop trial if requested by user via 'Finish' button
                if (tcpData(9) > oldTCPData(9))
                    % Update running EMG and Achilles indices before breaking while loop
                    if (TrialSettings.EMGEnabled), EMGIdx = EMGIdx + flushIdxEMG; end
                    if (~(Achilles.matrixFlushColumnCount == 0)), AchIdx = AchIdx + flushIdxAch; end
                    break;
                end
                % Increment perturbation counter every 5 seconds
                if ((toc(recordStart)-20)/5 > perturbation), perturbation = perturbation + 1; end
                
                if (isTrialPaused)
                    if (tcpData(11) > oldTCPData(11))
                        % Un-pause trial if requested by user via 'Start' button
                        oldTCPData = tcpData;
                        Set('drivefile gain',1);
                        isTrialPaused = 0;
                    end
                    % Hold trial paused and send dummy values over TCP
                    pause(0.01)
                    % Write empty header and send custom float values
                    write(ProtocolPlayer.TCPDataServer, uint8(zeros(1,272)))
                    write(ProtocolPlayer.TCPDataServer, swapbytes(single(zeros(1,256))));
                else
                    if (tcpData(12) > oldTCPData(12))
                        % Pause trial if requested by user via 'Pause' button
                        oldTCPData = tcpData;
                        Set('drivefile gain',0);
                        isTrialPaused = 1;
                    end
                    % Write empty header and send custom float values
                    write(ProtocolPlayer.TCPDataServer, uint8(zeros(1,272)))
                    normResponse = min(1,max(0,(-g(end) - minResponse)/(maxResponse - minResponse)));
                    normTorque = min(1,max(0,(tqLp(end) - minTorque)/(maxTorque - minTorque)));
                    write(ProtocolPlayer.TCPDataServer, swapbytes(single([normResponse,normTorque,perturbation,zeros(1,253)])));
                end
            else
                if (~isempty(holdTimer.tic))
                    % Update biofeedback screen with obtained data
                    Screen = taskScreen('update',TrialSettings,Screen,data,round(toc(holdTimer.tic)));
                    if (toc(holdTimer.tic) >= 60)
                        % Hold period is finished after 60 seconds
                        % Empty the timer and save current index
                        holdTimer.tic = [];
                        holdEndIndices = [holdEndIndices; AchIdx+flushIdxAch-1]; %#ok<AGROW>
                        % Compute average torque, intrinsic stiffness and
                        % reflexive gain over entire hold period
                        tqState = mean(tqStore((AchIdx+flushIdxAch-60*2048):(AchIdx+flushIdxAch-1)));
                        kState = -mean(kbiStore((AchIdx+flushIdxAch-60*2048):(AchIdx+flushIdxAch-1),1));
                        gState = -mean(gStore((AchIdx+flushIdxAch-60*2048):(AchIdx+flushIdxAch-1)));
                        % Store values and provide user feedback that values are added
                        newState = [tqState, kState, gState];
                        holdStates = [holdStates; newState]; %#ok<AGROW>
                        ProtocolPlayer.fcnAddInfo({'New hold state added'},0);
                        % Update the feedback screen with the new state
                        Screen = taskScreen('addState',TrialSettings,Screen,newState);
                        if (TrialSettings.Session == 1)
                            % Randomize the new torque target either -5 or 0Nm
                            if (rand <= 0.5)
                                Screen = taskScreen('editTarget',Screen,-5);
                            else
                                Screen = taskScreen('editTarget',Screen,0);
                            end
                        end
                    end
                else
                    % Update biofeedback screen with obtained data
                    if (TrialSettings.Session == 0)
                        Screen = torqueTaskScreen('update',Screen,data(end,1));
                    else
                        Screen = taskScreen('update',TrialSettings,Screen,data,[]);
                    end
                end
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
        
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            % Close biofeedback window and leader control buttons (Hold, Target)
            if (TrialSettings.Session == 0)
                torqueTaskScreen('close',Screen);            
            else
                taskScreen('close',Screen);
                close(ButtonFigure);
            end
        end
        
        % Fill processed data variable with signals used by PostSignalMonitor
        ProcessData = {tqStore(1:size(AchData,1)); kbiStore(1:size(AchData,1),1); gStore(1:size(AchData,1))};
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('Joint stiffness recorded',0);
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = y1;
        OutputData.EMGData = EMGData;
            % Create seperate structure for all system identification results
            SysID.Intrinsic = kbiStore(1:AchIdx-1,:);
            SysID.Reflexive = gStore(1:AchIdx-1,:);
            SysID.Settings = Settings;
            if (TrialSettings.Session == 1)
                SysID.holdStates = holdStates;
                SysID.holdEndIndices = holdEndIndices;
            end
            OutputData.SysID = SysID;
            if (TrialSettings.Session == 1)
                if (regexp(TrialSettings.subjectScreen,'Intrinsic'))
                    if (isfield(SessionSettings,'holdStatesIntr'))
                        SessionSettings.holdStatesIntr = [SessionSettings.holdStatesIntr; holdStates];
                    else
                        SessionSettings.holdStatesIntr = holdStates;
                    end
                elseif (regexp(TrialSettings.subjectScreen,'Reflexive'))
                    if (isfield(SessionSettings,'holdStatesRefl'))
                        SessionSettings.holdStatesRefl = [SessionSettings.holdStatesRefl; holdStates];
                    else
                        SessionSettings.holdStatesRefl = holdStates;
                    end
                end
            end
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end