function varargout = E02_HMRecruitment(varargin)
%E02_HMRecruitment Obtain H-M recruitement curve
%Prerequisite Trials: n.a.
%Across-Session Data: MVC, boundsBackSol, [hReflexWindow/mWaveWindow/stimIntensities]
%Required Online Achilles Signals: n.a.
%   Obtain a H-M recruitement curve using the Digitimer-DS7A electrical
%   stimulation device. Before execution of this trial, it is adviced to
%   use the stimulus test trial (E01) for correct eliciation of H-reflexes.
%   The H-M recruitment elicited using 4 repetitions of each stimulation
%   level, executed with increasing stimulation intensity (current).
%   Feedback is provided to the subject on the Soleus background activation
%   as %MVC, while TA is checked to be relaxed.
%
%   The H-M recruitement curve is part of across-session EMG research, for
%   data normalization. Therefore, subject-dependent across-session are
%   used for several trial settings. MVC and Soleus %MVC background bounds
%   are required for trial execution, Subject-dependent stimulation
%   intensities can be provided, otherwise trial default values are used (0
%   to 60mA in steps of 5mA).
%
%   Post-trial analysis is available to plot ensemble averages over the 4
%   repetitions for all stimulation levels as well as the resulting H-M
%   recruitment curve and Mmax result. The recruitement curve can only be
%   shown, if subject M-wave and H-reflex window locations are provided.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'E02: H-M Recruitment Curve'; % Trial description
        TrialSettings.screenRefreshCyle = 0.1;                    % [s] Duration before screen refresh
        TrialSettings.backHoldDuration = 2;                       % [s] Duration of required stable background activity
        TrialSettings.minStimInterval = 5;                        % [s] Minimum interval for stimulus test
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
        TrialSettings.maxDuration = 1000;
        
        %% Initialize Achilles & EMG
        % Load TMSi library, initialize EMG device and sampler
        [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer);
        if (isStopTrial)
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end
        
        % Analogue port setting for syncronization, unscaled output
        Set('analogue_1','output_signal_type','constant','enabled','true','constant_value',0);
        Set('analogue_1','output_signal_minimum',-5,'output_signal_maximum',5)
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
        
        % Create high-pass filter for online filtering
        TrialSettings.filtHP = 5;
        TrialSettings.filtOrder = 2;
        [filtHigh.b,filtHigh.a] = butter(TrialSettings.filtOrder,TrialSettings.filtHP/(TrialSettings.fsEMG/2),'high');
        
        % Initialize feedback screen
        TrialSettings.reflexWindow = [-0.02 0.1]; % [s] Duration of feedback window
        TrialSettings.boundsBackSol = SessionSettings.AcrossSession.boundsBackSol; % [%MVC] Feedback window bounds
        TrialSettings.boundsBackTA = [0 7.5]; % [\muV] Feedback window bounds (antagonist, unseen)
        % [mA] Stimulation intensities required
        if (isfield(SessionSettings.AcrossSession,'stimIntensities'))
            stimIntensities = SessionSettings.AcrossSession.stimIntensities;
        else
            stimIntensities = (0:5:60)';
        end
        % Four repetitions per intensity are required
        TrialSettings.stimIntensities = reshape(repmat(stimIntensities,1,4)',[],1);
        Screen = taskScreen('initialize',TrialSettings,SessionSettings);
        % Set stimulation interval
        stimInterval = TrialSettings.minStimInterval + rand*2;
        
        % Pre-allocate variables
        stateHighSol = [];
        stateHighTA  = [];
        solHpEMG = zeros(size(EMGData,2),1);
        solRectEMG = zeros(size(EMGData,2),1);
        taHpEMG = zeros(size(EMGData,2),1);
        taRectEMG = zeros(size(EMGData,2),1);
        backCheck = zeros(round(TrialSettings.maxDuration/TrialSettings.screenRefreshCyle*1.1),1);
        stimIdx = 0;
        trialCounter = 0;
        backCheckCounter = 0;
        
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
            
            % High-pass filter and rectify EMG
            [solHpEMG(EMGIdx:EMGIdx+flushIdxEMG-1),solRectEMG(EMGIdx:EMGIdx+flushIdxEMG-1),stateHighSol] = fcnLiveProcEMG('HR',EMGData(1,EMGIdx:EMGIdx+flushIdxEMG-1)',stateHighSol,filtHigh);
            [taHpEMG(EMGIdx:EMGIdx+flushIdxEMG-1),taRectEMG(EMGIdx:EMGIdx+flushIdxEMG-1),stateHighTA]    = fcnLiveProcEMG('HR',EMGData(2,EMGIdx:EMGIdx+flushIdxEMG-1)',stateHighTA,filtHigh);
            
            % Compute indices at which background has to be checked/refreshed
            oldBackCheckIdx = ceil(backCheckCounter*(TrialSettings.fsEMG*TrialSettings.screenRefreshCyle))+1;
            newBackCheckIdx = ceil((backCheckCounter+1)*(TrialSettings.fsEMG*TrialSettings.screenRefreshCyle));
            % Compute background EMG over last window at check wrt thresholds
            if (EMGIdx >= newBackCheckIdx)
                % Compute average over last window
                solMean = mean(solRectEMG(oldBackCheckIdx:newBackCheckIdx));
                taMean  = mean(taRectEMG(oldBackCheckIdx:newBackCheckIdx));
                % Check against agonist/antagonist bounds
                backCheck(backCheckCounter+1) = (solMean > TrialSettings.boundsBackSol(1)*SessionSettings.AcrossSession.MVC && ...
                                                    solMean < TrialSettings.boundsBackSol(2)*SessionSettings.AcrossSession.MVC && ...
                                                    taMean > TrialSettings.boundsBackTA(1) && ...
                                                    taMean < TrialSettings.boundsBackTA(2));
                % Update background activity feedback
                backCheckCounter = backCheckCounter + 1;
                Screen = taskScreen('updateBackground',Screen,[solMean backCheck(backCheckCounter)]);
            end
            
            % Wait for at least min. stimulation interval
            if (backCheckCounter > round(stimInterval/TrialSettings.screenRefreshCyle)+stimIdx)
                % End trial when all stretches are completed
                if (trialCounter == numel(TrialSettings.stimIntensities))
                    break;
                end
                % Check if background criterion has been met for sufficient time
                if (sum(backCheck(backCheckCounter-round(TrialSettings.backHoldDuration/TrialSettings.screenRefreshCyle)+1:backCheckCounter)) == round(TrialSettings.backHoldDuration/TrialSettings.screenRefreshCyle))
                    % Trigger via analogue port
                    Set('analogue_1','constant_value',3);
                    % Refresh indices
                    stimIdx = backCheckCounter;
                    trialCounter = trialCounter + 1;
                    % Reset trigger
                    Set('analogue_1','constant_value',0);
                    % Renew stimulation interval
                    stimInterval = TrialSettings.minStimInterval + rand*2;
                end
            end
            
            % Update Sol and TA EMG measurements (reflexes), once enough
            % data has been gathered
            if ((Screen.trialCounter < trialCounter) && ...
                (any(EMGData(5,(EMGIdx:EMGIdx+flushIdxEMG-1)-numel(Screen.t)) == 6)))
                % Get exact simulation index
                [~,lastStimIdx] = find(EMGData(5,(EMGIdx:EMGIdx+flushIdxEMG-1)-numel(Screen.t)) == 6,1,'first');
                lastStimIdx = lastStimIdx + EMGIdx - numel(Screen.t) - 1;
                % Retrieve Sol and TA data
                solData = solHpEMG(lastStimIdx+(floor(TrialSettings.reflexWindow(1)*TrialSettings.fsEMG):ceil(TrialSettings.reflexWindow(2)*TrialSettings.fsEMG)));
                taData = taHpEMG(lastStimIdx+(floor(TrialSettings.reflexWindow(1)*TrialSettings.fsEMG):ceil(TrialSettings.reflexWindow(2)*TrialSettings.fsEMG)));
                % Update screen
                Screen = taskScreen('updateResponse',Screen,[solData,taData]);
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
        
        % Perform direct post-processing on data
        % Note: not required, hence try-catch block for data safety
        try
            DataHM = calcHMCurve(EMGData,TrialSettings,SessionSettings);
            plotHMCurve(DataHM,TrialSettings,SessionSettings);
        catch matlabException
            ProtocolPlayer.fcnAddInfo({'--- ERROR --- (End Recording)','Post-Processing: ',['Identifier: ' matlabException.identifier],['Message: ' matlabException.message]},0);
        end
        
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
        OutputData.Drivefile = [];
        OutputData.EMGData = EMGData;
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end