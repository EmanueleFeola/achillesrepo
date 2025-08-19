function varargout = A06_EMGMVC(varargin)
%A06_EMGMVC EMG-based MVC measurement in external setup
%Prerequisite Trials: n.a.
%Required Online Achilles Signals: n.a.
%   EMG-based MVC measurement in external setup (i.e. the Achilles
%   perturbator is not involved). The subject is asked to gradually
%   contract to maximum effort and afterwards hold this effort for several
%   seconds. Repeat the trial several times to check reliability and
%	variability of the MVC executed. MVC measurements can be used
%	afterwards for EMG data normalization. The trial is inherently works
%	for all EMG devices with post-trial analysis available for both TMSi
%   devices (Porti/Refa) ran by the AchillesGUI.

    % Define global variables
    global Achilles Set Get Start Stop Create Remove %#ok<NUSED>
    
    %% Default Settings
    if (nargin == 0)
        TrialSettings.Description = 'A06: EMG MVC'; % Trial description
        TrialSettings.relaxTime = 3;                % Duration before max. effort [s]
        TrialSettings.contractTime = 6;             % Duration to build-up and hold max. effort [s]
        TrialSettings.filtHP = 5;                   % Cut-off frequency high-pass filter [Hz]
        TrialSettings.filtOrder = 2;                % Filter order [-]
        TrialSettings.movAvgWindow = 0.1;           % Window length of moving average filter [s]
        TrialSettings.filtLP = 2;                   % Cut-off frequency low-pass filter [Hz]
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
        TrialSettings.maxDuration = TrialSettings.relaxTime + TrialSettings.contractTime + 1;
        
        %% Initialize Achilles & EMG
        % Load TMSi library, initialize EMG device and sampler
        [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer);
        if (isStopTrial)
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end
        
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
        
        % Convert all time settings to samples
        contractStart = TrialSettings.relaxTime;
        contractEnd = contractStart + TrialSettings.contractTime;
        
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
            
            % Subject instructons (with a 0.5s delay, to account for human reaction time)
            if (toc(recordStart) > contractEnd)
                subjectENG = 'Well done! You can relax now...';
                subjectNED = 'Goed gedaan! Je kunt nu ontspannen...';
            elseif ((toc(recordStart)-2.5) > contractStart)
                subjectENG = 'Hold contraction at maximum!';
                subjectNED = 'Houd the maximale aanspanning vast!';
            elseif ((toc(recordStart)-1.5) > contractStart)
                subjectENG = 'Gradually contact. Reach maximum effort in... 1s';
                subjectNED = 'Bouw geleidelijk spanning op. Maximale aanspanning in... 1s';
            elseif ((toc(recordStart)-0.5) > contractStart)
                subjectENG = 'Gradually contact. Reach maximum effort in... 2s';
                subjectNED = 'Bouw geleidelijk spanning op. Maximale aanspanning in... 2s';
            elseif ((toc(recordStart)+0.5) > contractStart)
                subjectENG = 'Gradually contact. Reach maximum effort in... 3s';
                subjectNED = 'Bouw geleidelijk spanning op. Maximale aanspanning in... 3s';
            elseif (toc(recordStart) < contractStart)
                subjectENG = 'Relax, but prepare to start contracting... and counting!';
                subjectNED = 'Ontspan, maar bereid je voor om aan te spannen... en te tellen!';
            end
            ProtocolPlayer.SubjectView.fcnSetText({subjectNED,subjectENG});
            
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
        
        % Perform direct post-processing on data
        % Note: try-catch block for data safety
        try
            if (strcmp(ProtocolPlayer.MainWindow.EMGSystem,'Porti'))
                [SessionSettings.MVC,movMeanSol] = calcMVC(EMGData,TrialSettings);
                % Directly put actual data in variable, if used in PostSignalMonitor
                ProcessData = {movMeanSol}; 
            else
                [SessionSettings.MVC,lowPassTA] = calcMVC(EMGData,TrialSettings,SessionSettings);
                % Directly put actual data in variable, if used in PostSignalMonitor
                ProcessData = {lowPassTA};
            end
            % Provide user feedback on trial status
            ProtocolPlayer.fcnAddInfo(['MVC recorded: ' num2str(SessionSettings.MVC)],0);
        catch matlabException
            % Provide user feedback on trial status
            ProtocolPlayer.fcnAddInfo({'--- ERROR --- (End Recording)','Post-Processing: ',['Identifier: ' matlabException.identifier],['Message: ' matlabException.message]},0);        
            % Allocate empty processed data variable
            ProcessData = {};
        end
        
        % Provide user and subject feedback on trial status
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