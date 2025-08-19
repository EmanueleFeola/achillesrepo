function varargout = E04_ConditioningTrials(varargin)
%E04_ConditioningTrials Conditioning trials of stretch reflex conditioning
%Prerequisite Trials: A01 or A05 (set initial angle/torque) and E03 or E04 (set reflex target)
%Across-Session Data: M1Baseline, {M1Window, MVC, boundsBackSol for 'EMG'}, {boundsBackTq for 'SysID'}
%Required Online Achilles Signals: 1) Measured Position; 2) Measured Velocity; 3) Measured Torque {'SysID'}
%   The operant reflex conditioning paradigm consist of control (E03) and
%   conditioning blocks (E04), here the stretch reflex variant of the
%   protocol is impelemented. The conditioning blocks are aimed at training
%   subjects to modulated the magnitude of the elicited reflexes. The
%   paradigm is implementeed for two types of feedback, EMG and system
%   identification, see D01 for more info. Feedback is provided to the
%   subject on Soleus background activation as %MVC or background torque,
%   respectively, for both the TA is checked to be relaxed. Moreover, the
%   subjet is provided feedback on reflex magnitude in order to succesfully
%   achieve the reflex modulation task. Finally, feedback can be provided
%   via the typical scientific feedback screen (EPOCS-inspired) or Motek's
%   MonkeyBusiness game.
%
%   The conditioning paradigm is part of across-session EMG research.
%   Therefore, subject-dependent across-session are used for several trial
%   settings. MVC and Soleus %MVC background bounds or torque background
%   bounds are required for trial execution. Moreover, the 66%-percentile
%   reflex target of the EMG-based version can only be computed, if subject
%   M1-window locations are provided. Last, for the EPOCS-inspired feedback
%   the conditioning blocks always show the M1 baseline average.
%
%   Post-trial analysis is available to plot ensemble averages over all
%   dorsiflexion stretches in all muscles as well as the position-based
%   synchronization signal. Use analysis to check EMG data quality as well
%   as correct alignment of all stretches.
% Note: See the paper “Acquisition of a Simple Motor Skill: Task-Dependent
% Adaptation Plus Long-Term Change in the Human Soleus H-Reflex” by Aiko
% Thompson from 2009 for more details about the paradigm. As well as the
% EPOCS software available and more broadly used across science.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'E04: Conditioning Trials'; % Trial description
        TrialSettings.feedbackMode = 'SysID';                   % Flag to provide feedback on 'EMG' or 'SysID'
        TrialSettings.screenRefreshCyle = 0.1;                  % [s] Duration before screen refresh
        TrialSettings.backHoldDuration = 2;                     % [s] Duration of required stable background activity
        TrialSettings.minStimInterval = 5;                      % [s] Minimum interval for stimulus test
        TrialSettings.numStretches = 75;                        % [-] Total number of conditioning stretches
        TrialSettings.targetPercentile = 66;                    % [%] Percentile to compute M1 threshold for next block
        TrialSettings.isLocalTqNorm = 1;                        % Flag to normalize torque at start trial (if true) or with initialTorque of session (if false)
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
        TrialSettings.maxDuration = 780;
        dt = Achilles.dt; % Sampling time [s]
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            % General signal settings
            TrialSettings.numPert = round(TrialSettings.maxDuration/0.6);
            TrialSettings.pertAmplitude = 0.035; % Amplitude of perturbation [rad]
            TrialSettings.pspSeed = round(rand*10e6); % Seed of random number generator used to generate perturbation [-]
            TrialSettings.pspTEdge = round(0.04/dt)*dt; % Duration of single (rising or falling) edge [s]
            TrialSettings.pspTStep = 0.46; % Duration of step, different for able-bodied and spastic subjects [s]
            TrialSettings.pspFiltFc = 30; % Cut-off frequency for filtered perturbation [Hz]

            % Create drivefile signal and save into file
            posSignal = pulseStepPerturbation(TrialSettings.numPert,dt,TrialSettings.pertAmplitude,TrialSettings.pspSeed,TrialSettings.pspTEdge,TrialSettings.pspTStep,TrialSettings.pspFiltFc);
        else
            % Generate sine-based step perturbation
            TrialSettings.pertAmplitude = 0.14;
            TrialSettings.maxVel = 3.3;
            TrialSettings.maxAcc = 140;
            TrialSettings.holdDuration = 0.3;
            posSignal = sineStepPerturbation(dt,TrialSettings.pertAmplitude,TrialSettings.maxVel,TrialSettings.maxAcc,TrialSettings.holdDuration);
        end
        posSignal = posSignal + SessionSettings.InitialAngle;
        save('pos','posSignal')
        
        % Store drivefile settings
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        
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
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle-TrialSettings.pertAmplitude/2,3);
        else
            ProtocolPlayer.fcnSetPosCos(SessionSettings.InitialAngle,3);
        end
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
        % Analogue port setting for syncronization, rescaled output for digital trigger
        Set('analogue_1','output_signal_type','measPos','enabled','true');
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            Set('analogue_1','output_signal_minimum',SessionSettings.InitialAngle-3/2*TrialSettings.pertAmplitude,'output_signal_maximum',SessionSettings.InitialAngle+TrialSettings.pertAmplitude/2)
        else
            Set('analogue_1','output_signal_minimum',SessionSettings.InitialAngle-TrialSettings.pertAmplitude,'output_signal_maximum',SessionSettings.InitialAngle+TrialSettings.pertAmplitude)
        end
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,3);
        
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
        
        % Retrieve all the across-session data for specific subject
        if (~isfield(SessionSettings,'AcrossSession'))
            % Provide subject ID
            answerID = inputdlg('Provide subject ID:','Subject ID');
            % Convert user input (string) into string with leading zeros (3 digits total)
            answerID = sprintf('%03d',str2double(answerID{:}));
            if (exist([cd '\Data\AcrossSession\E_Conditioning\Subject' answerID '.mat'],'file'))
                % Load across-session data
                SessionSettings.AcrossSession = load([cd '\Data\AcrossSession\E_Conditioning\Subject' answerID '.mat']);
            else
                ProtocolPlayer.fcnAddInfo({'--- WARNING ---','SubjectID Unknown, Trial stopped'},0);
                % Provide empty output and return function
                OutputData = struct.empty;
                varargout = {OutputData,SessionSettings};
                return;
            end
        end

        % Initialize feedback screen & other processing parameters
        TrialSettings.filtHP = 5; % [Hz] Online high-pass filter settings
        TrialSettings.filtOrder = 2; % [-] Online filter order
        [filtHigh.b,filtHigh.a] = butter(TrialSettings.filtOrder,TrialSettings.filtHP/(TrialSettings.fsEMG/2),'high'); % Create high-pass filter coefficients
        stimInterval = TrialSettings.minStimInterval + rand*2; % [s] Stimulation interval
        TrialSettings.boundsBackTA = [0 7.5]; % [\muV] Feedback window bounds (antagonist, unseen)
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            TrialSettings.visFiltSetting = 0.1; % Visual feedback cut-off frequency [Hz] (double)
            [filtLow.b,filtLow.a] = butter(TrialSettings.filtOrder,TrialSettings.visFiltSetting/(TrialSettings.fsEMG/2),'low'); % Create low-pass filter coefficients
            TrialSettings.boundsBackTq = SessionSettings.AcrossSession.boundsBackTq; % [Nm] Feedback window bounds
            [~,~,~,sysIdStates,sysIdSettings] = LudvigStiffness(SessionSettings.InitialAngle,TrialSettings.pspTStep,TrialSettings.visFiltSetting); % System identification settings
        else
            TrialSettings.feedbackDelay = round(0.15*TrialSettings.fsEMG); % [s] Reflex feedback delay
            TrialSettings.boundsBackSol = SessionSettings.AcrossSession.boundsBackSol; % [%MVC] Feedback window bounds
        end
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            Screen = taskScreen('initialize',TrialSettings,SessionSettings);
        else
            Screen.trialCounter = 0;
        end

        % Pre-allocate variables
        stateHighTA = [];
        backCheck = zeros(round(TrialSettings.maxDuration/TrialSettings.screenRefreshCyle*1.1),1);
        backCheckCounter = 0;
        stimIdx = 0;
        trialCounter = 0;
        reflexCheck = zeros(TrialSettings.numStretches,1);
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            stateLowTA = [];
            taFiltEMG = zeros(size(EMGData,2),1);
            trialIdxs = zeros(TrialSettings.numStretches,1);
            kbiStore = zeros(2048*(round(TrialSettings.maxDuration*1.1)),3);
            gStore = zeros(2048*(round(TrialSettings.maxDuration*1.1)),1);
            if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 1)
                ankleG = 0;
            end
        else
            stateHighSol = [];
            solRectEMG = zeros(size(EMGData,2),1);
            taRectEMG = zeros(size(EMGData,2),1);
            if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 1)
                solMean = 0;
                solM1 = 0;
            end
        end
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 1)
            successRate = 0;
        end
        
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            if (strcmp(TrialSettings.feedbackMode,'SysID'))
                ProtocolPlayer.fcnAddInfo('Protocol is ready to start...',0);
                % Ask user for feedback on trial status
                ProtocolPlayer.fcnPromptButtons('Press OK when relaxed & ready to continue',{'OK'});
            end
        else
            % Start TCP connection to D-Flow
            ProtocolPlayer.fcnConnectTCP();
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
            minResponse = 0;
            maxResponse = 2*SessionSettings.reflexTarget;
            if (strcmp(TrialSettings.feedbackMode,'SysID'))
                minBack = TrialSettings.boundsBackTq(1) - 0.35/0.3*(TrialSettings.boundsBackTq(2) - TrialSettings.boundsBackTq(1));
                maxBack = TrialSettings.boundsBackTq(2) + 0.35/0.3*(TrialSettings.boundsBackTq(2) - TrialSettings.boundsBackTq(1));
            else
                minBack = (TrialSettings.boundsBackSol(1) - 0.35/0.3*(TrialSettings.boundsBackSol(2) - TrialSettings.boundsBackSol(1)))*SessionSettings.AcrossSession.MVC; 
                maxBack = (TrialSettings.boundsBackSol(2) + 0.35/0.3*(TrialSettings.boundsBackSol(2) - TrialSettings.boundsBackSol(1)))*SessionSettings.AcrossSession.MVC;
            end
            isTrialPaused = 0;
        end
        
        %% Start Recording
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            % Take 100 samples to measure the current torque
            nBuffer = 100;
            tBuffer = zeros(1,nBuffer);
            for ii = 1:nBuffer
                pause(0.01);
                tBuffer(ii) = Get('meastorque');
            end
            % Store the mean of the 100 samples as initial torque
            TrialSettings.initialTorque = mean(tBuffer);
        end
        
        % Provide user feedback on trial status
        ProtocolPlayer.fcnAddInfo('Recording...',0);
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 1)
            ProtocolPlayer.fcnAddInfo(['#Stretches: ' num2str(Screen.trialCounter) '/' num2str(TrialSettings.numStretches) '; Success Rate: ' num2str(successRate,2) '%; BackCheck: '],0);
        end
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
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            % Start the drivefile
            Start('drivefile');
        end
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
                pause(0.05) % Smooth screen refresh frequency
                % Update Achilles measurements
                flushDataAch = Get('dataloggerFlush');
                flushIdxAch  = size(flushDataAch,1);
            else
                % Allocate empty Achilles flush variable
                flushDataAch = {};
            end
            
            if (strcmp(TrialSettings.feedbackMode,'SysID'))
                if (TrialSettings.isLocalTqNorm)
                    % Remove torque bias (in rest) due to inertial effects
                    % (Trial measurement)
                    trueTq = flushDataAch(:,3) - TrialSettings.initialTorque;
                else
                    % Remove torque bias (in rest) due to inertial effects
                    % (Session measurement)
                    trueTq = flushDataAch(:,3) - SessionSettings.InitialTorque;
                end
            end
            
            if (strcmp(TrialSettings.feedbackMode,'SysID'))
                % Compute intrinisic and reflexive gain with system identification
                [kbi,g,tqLp,sysIdStates,~] = LudvigStiffness(flushDataAch(:,1),flushDataAch(:,2),trueTq,sysIdStates,sysIdSettings);
                kbiStore(AchIdx:AchIdx+flushIdxAch-1,:) = kbi';
                gStore(AchIdx:AchIdx+flushIdxAch-1) = g;
                % Process TA EMG
                [~,~,taFiltEMG(EMGIdx:EMGIdx+flushIdxEMG-1),stateHighTA,stateLowTA] = fcnLiveProcEMG('HRL',EMGData(2,EMGIdx:EMGIdx+flushIdxEMG-1)',stateHighTA,filtHigh,stateLowTA,filtLow);
            else
                % High-pass filter and rectify EMG
                [~,solRectEMG(EMGIdx:EMGIdx+flushIdxEMG-1),stateHighSol] = fcnLiveProcEMG('HR',EMGData(1,EMGIdx:EMGIdx+flushIdxEMG-1)',stateHighSol,filtHigh);
                [~,taRectEMG(EMGIdx:EMGIdx+flushIdxEMG-1),stateHighTA]   = fcnLiveProcEMG('HR',EMGData(2,EMGIdx:EMGIdx+flushIdxEMG-1)',stateHighTA,filtHigh);
            end
            
            % Compute indices at which background has to be checked/refreshed
            oldBackCheckIdx = ceil(backCheckCounter*(TrialSettings.fsEMG*TrialSettings.screenRefreshCyle))+1;
            newBackCheckIdx = ceil((backCheckCounter+1)*(TrialSettings.fsEMG*TrialSettings.screenRefreshCyle));
            % Compute background EMG over last window at check wrt thresholds
            if (EMGIdx+flushIdxEMG-1 >= newBackCheckIdx)
                if (strcmp(TrialSettings.feedbackMode,'SysID'))
                    % Check against agonist/antagonist bounds
                    backCheck(backCheckCounter+1) = (-tqLp(end) > TrialSettings.boundsBackTq(1) && ...
                                                        -tqLp(end) < TrialSettings.boundsBackTq(2) && ...
                                                        taFiltEMG(newBackCheckIdx) > TrialSettings.boundsBackTA(1) && ...
                                                        taFiltEMG(newBackCheckIdx) < TrialSettings.boundsBackTA(2));
                else
                    % Compute average over last window
                    solMean = mean(solRectEMG(oldBackCheckIdx:newBackCheckIdx));
                    taMean  = mean(taRectEMG(oldBackCheckIdx:newBackCheckIdx));
                    % Check against agonist/antagonist bounds
                    backCheck(backCheckCounter+1) = (solMean > TrialSettings.boundsBackSol(1)*SessionSettings.AcrossSession.MVC && ...
                                                        solMean < TrialSettings.boundsBackSol(2)*SessionSettings.AcrossSession.MVC && ...
                                                        taMean > TrialSettings.boundsBackTA(1) && ...
                                                        taMean < TrialSettings.boundsBackTA(2));
                end
                % Update background activity feedback
                backCheckCounter = backCheckCounter + 1;
                if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
                    if (strcmp(TrialSettings.feedbackMode,'SysID'))
                        Screen = taskScreen('updateBackground',Screen,[-tqLp(end) backCheck(backCheckCounter)]);                        
                    else
                        Screen = taskScreen('updateBackground',Screen,[solMean backCheck(backCheckCounter)]);
                    end
                else
                    if (backCheck(backCheckCounter))
                        ProtocolPlayer.fcnAddInfo(['#Stretches: ' num2str(Screen.trialCounter) '/' num2str(TrialSettings.numStretches) '; Success Rate: ' num2str(successRate,2) '%; BackCheck: Pass'],1);
                    else
                        if (((strcmp(TrialSettings.feedbackMode,'SysID')) && (taFiltEMG(newBackCheckIdx) < TrialSettings.boundsBackTA(2))) || ...
                            ((strcmp(TrialSettings.feedbackMode,'EMG')) && (taMean < TrialSettings.boundsBackTA(2))))
                            ProtocolPlayer.fcnAddInfo(['#Stretches: ' num2str(Screen.trialCounter) '/' num2str(TrialSettings.numStretches) '; Success Rate: ' num2str(successRate,2) '%; BackCheck: Fail'],1);
                        else
                            ProtocolPlayer.fcnAddInfo(['#Stretches: ' num2str(Screen.trialCounter) '/' num2str(TrialSettings.numStretches) '; Success Rate: ' num2str(successRate,2) '%; BackCheck: Fail (TA)'],1);
                        end
                    end
                end
            end
            
            if ((strcmp(TrialSettings.feedbackMode,'EMG')) || (toc(recordStart) > 30))
                if ((ProtocolPlayer.MainWindow.monkeyBusinessMode == 0) || ...
                        (~isTrialPaused))
                    % Wait for at least min. stimulation interval
                    if (backCheckCounter > round(stimInterval/TrialSettings.screenRefreshCyle)+stimIdx)
                        % End trial when all stretches are completed
                        if (trialCounter == TrialSettings.numStretches)
                            % Update running EMG and Achilles indices before breaking while loop
                            if (TrialSettings.EMGEnabled), EMGIdx = EMGIdx + flushIdxEMG; end
                            if (~(Achilles.matrixFlushColumnCount == 0)), AchIdx = AchIdx + flushIdxAch; end
                            break;
                        end
                        % Check if background criterion has been met for sufficient time
                        if (sum(backCheck(backCheckCounter-round(TrialSettings.backHoldDuration/TrialSettings.screenRefreshCyle)+1:backCheckCounter)) == round(TrialSettings.backHoldDuration/TrialSettings.screenRefreshCyle))
                            Start('drivefile');
                            stimIdx = backCheckCounter;
                            trialCounter = trialCounter + 1;
                            % Renew stimulation interval
                            stimInterval = TrialSettings.minStimInterval + rand*2;
                        end
                    end

                    % Update Sol and TA EMG measurements (reflexes), once enough
                    % data has been gathered
                    if (Screen.trialCounter < trialCounter)
                        if (strcmp(TrialSettings.feedbackMode,'SysID'))
                            trialIdxs(Screen.trialCounter+1) = AchIdx+flushIdxAch-1;
                            ankleG = -gStore(trialIdxs(Screen.trialCounter+1));
                            % Check against M1 target
                            reflexCheck(trialCounter) = (ankleG < SessionSettings.reflexTarget);
                            successRate = sum(reflexCheck)/trialCounter*100;
                            % Update screen
                            if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
                                Screen = taskScreen('updateResponse',Screen,[ankleG,reflexCheck(trialCounter),successRate]);
                            else
                                Screen.trialCounter = Screen.trialCounter + 1;
                            end
                        else
                            syncPosEMG = EMGData(5,(EMGIdx:EMGIdx+flushIdxEMG-1)-TrialSettings.feedbackDelay);
                            if (any(syncPosEMG == 6))
                                % Get exact perturbation onset index
                                lastStretchIdx = find(syncPosEMG == 6,1,'first') - 60;
                                lastStretchIdx = lastStretchIdx + EMGIdx - TrialSettings.feedbackDelay - 1;
                                % Retrieve Sol reflex magnitude
                                solReflexWindow = solRectEMG(lastStretchIdx+(SessionSettings.AcrossSession.M1Window(1):SessionSettings.AcrossSession.M1Window(2)));
                                solBackWindow = solRectEMG(lastStretchIdx+(-round(TrialSettings.screenRefreshCyle*TrialSettings.fsEMG):-1));
                                solM1 = rms(max(solReflexWindow - mean(solBackWindow),0));
                                % Check against M1 target
                                reflexCheck(trialCounter) = (solM1 < SessionSettings.reflexTarget);
                                successRate = sum(reflexCheck)/trialCounter*100;
                                % Update screen
                                if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
                                    Screen = taskScreen('updateResponse',Screen,[solM1,reflexCheck(trialCounter),successRate]);
                                else
                                    Screen.trialCounter = Screen.trialCounter + 1;
                                end
                            end
                        end
                    end
                end
            end
            
            if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 1)
                if (strcmp(TrialSettings.feedbackMode,'EMG'))
                    pause(1/60) % Smooth screen refresh frequency
                end
                % Retrieve header (not used) and all float values
                read(ProtocolPlayer.TCPDataServer, 272, 'uint8');
                tcpData = swapbytes(read(ProtocolPlayer.TCPDataServer, ProtocolPlayer.maxNrTCPChannels, 'single'));
                % Stop trial if requested by user via 'Finish' button
%                 if (tcpData(9) > oldTCPData(9)), break; end
                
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
                    if (strcmp(TrialSettings.feedbackMode,'SysID'))
                        normResponse = min(1,max(0,(ankleG - minResponse)/(maxResponse - minResponse)));
                        normBack = min(1,max(0,(-tqLp(end) - minBack)/(maxBack - minBack)));
                    else
                        normResponse = min(1,max(0,(solM1 - minResponse)/(maxResponse - minResponse)));
                        normBack = min(1,max(0,(solMean - minBack)/(maxBack - minBack)));
                    end
                    write(ProtocolPlayer.TCPDataServer, swapbytes(single([normResponse,normBack,Screen.trialCounter,zeros(1,253)])));
                end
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
        
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            % Close feedback screen
            taskScreen('close',Screen);
        end
        
        % Create temporary save to avoid data loss
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            save('tempSave.mat','AchData','posSignal','EMGData','kbiStore','gStore','trialIdxs','sysIdSettings','TrialSettings','SessionSettings','-v7.3');
        else
            save('tempSave.mat','AchData','posSignal','EMGData','TrialSettings','SessionSettings','-v7.3');
        end
        % Perform direct post-processing on data
        EMGEns = processBlocktoEnsemble(EMGData,TrialSettings);
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            EMGEns = trimEMGEnsemble(EMGEns,AchData,EMGData,TrialSettings,trialIdxs);
            ankleG = -gStore(trialIdxs);
            SessionSettings.reflexTarget = prctile(ankleG,TrialSettings.targetPercentile);
        else
            solM1 = rms(max(EMGEns.rise.solReflex((SessionSettings.AcrossSession.M1Window(1):SessionSettings.AcrossSession.M1Window(2))+1,:) - mean(EMGEns.rise.solBack),0));
            SessionSettings.reflexTarget = prctile(solM1,TrialSettings.targetPercentile);
        end
        % Note: not required, hence try-catch block for data safety
        try
            % Plot stretch ensembles
            plotStretchEnsembles(EMGEns,TrialSettings,SessionSettings);
        catch matlabException
            ProtocolPlayer.fcnAddInfo({'--- ERROR --- (End Recording)','Post-Processing: ',['Identifier: ' matlabException.identifier],['Message: ' matlabException.message]},0);
        end
        
        % Allocate empty processed data variable
        ProcessData = {}; % Directly put actual data in variable, if used in PostSignalMonitor
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('... recorded',0);
        if (ProtocolPlayer.MainWindow.monkeyBusinessMode == 0)
            ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        end
        
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        OutputData.AchData = AchData;
        OutputData.Drivefile = posSignal;
        OutputData.EMGData = EMGData;
        if (strcmp(TrialSettings.feedbackMode,'SysID'))
            % Create seperate structure for all system identification results
            SysID.Intrinsic = kbiStore(1:AchIdx-1,:);
            SysID.Reflexive = gStore(1:AchIdx-1,:);
            SysID.Settings = sysIdSettings;
            SysID.trialIdxs = trialIdxs;
            OutputData.SysID = SysID;
        end
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end