function varargout = A00_TrialExplanation(varargin)
%A00_TrialExplanation Template to explain how to build new trials for AchillesGUI
%Prerequisite Trials: <identifier> (<reason>) e.g. A01 (set initial angle)
%Required Online Achilles Signals: n.a.
%   This trial template offers a detailed explanation on how to build new
%   trials to be used with the AchillesGUI. The template offers a detailed
%   overview for each code section combined with additional comments per
%   line and indications where trial specific code can be added. See the
%   "A00_TrialTemplate.m" file for a concise template to use as a starting
%   point for coding your trials.

	% Note, in general it is good coding practice to place self-contained
    % parts of code in separate function files to keep the trial files
    % limited, readable and clear. General functionality, reused by many
    % trials should be included in the 'Functions/General' directory, e.g.
    % "fcnInitAchilles.m", which is always included by the AchillesGUI
    % while running the interface. Functions specific to a single trial
    % should be included in a sub-directory of 'Functions/Trials', named
    % equal to the trial file. This and only this! directory is
    % automatically included by the AchillesGUI, while executing a specific
    % trial. Thus, for this example additional functions should be placed
    % in the 'Functions/Trials/A00_TrialExplanation' directory. Finally,
    % the public methods of the ProtocolPlayer object, see `help
    % AchillesGUI.ProtocolPlayer`, are also accessible during each trial,
    % e.g. using the `ProtocolPlayer.fcnSetPosCos(initialAngle,3);`
    % command.

    % Define global variables defined by the MOOG initialization function
    % used to communicate with the real-time computer of the Achilles. See
    % the Achilles wiki and search for the "Programming Reference Manual"
    % on the home page to have detailed explanations about use of the Moog
    % API and Matlab programming.
    global Achilles Set Get Start Stop Create Remove
    
    %% Default Settings
    % This part of the function is executed when the function is called
    % without inputs, used by the protocol editor of the GUI. This list
    % should define all variables that you want to include in the list of
    % trial settings as well as their default value. Please add a
    % describing comment including things like units and setting options.
    % After a variable has been added to the list here, open the protocol
    % editor, remove and re-add your trial and the variable should be
    % available as trial setting. When developing a protocol with multiple
    % conditions, you can set the desired value of the setting in the
    % protocol editor.
    if (nargin == 0)
        TrialSettings.Description = 'A00: Trial Template'; % Trial description
        %%% ADD SPECIFIC TRIAL SETTINGS %%%
        varargout = {TrialSettings};
    end
    
    %% Trial Code
    % This part of the function contains the actual trial code and is
    % executed when the function is called with exactly 3 inputs. This type
    % of function call is performed within the protocol player, which
    % ensures that the correct inputs are passed to the function.
    if (nargin == 3)
        %% Get Trial & Monitor Settings
        % This section of the trial code gets the general trial and monitor
        % settings, which are simply provided by the function inputs.
        % Moreover, this section provides the user with feedback which
        % specific trial has started and stores a date/time stamp at which
        % the trial was executed. 
        % Get variables from function input provided by GUI
        TrialSettings = varargin{1};   % Contains settings that just apply to current trial
        SessionSettings = varargin{2}; % Contains settings that apply to all trials within session
        ProtocolPlayer = varargin{3};  % GUI object used as interface between code and user/subject
        % Provide user feedback that trial has started
        ProtocolPlayer.fcnAddInfo([TrialSettings.Description ' Started'],0);
        % Date/Time at which experiment is executed
        TrialSettings.TimeStamp = datestr(now);
        % Provide user feedback on trial status
        ProtocolPlayer.fcnAddInfo({'--- INFO ---','Initializing Trial'},0);
        % Create complete randomized environment based on time/date
        % Ensuring that all randomness is repeatable and controlled based
        % on time/date instead of matlab startup procedure (which is equal
        % every time)
        TrialSettings.trialSeed = round(mod(floor(now*8640000),2^31-1));
        rng(TrialSettings.trialSeed);
        
        %% Drivefile Generation
        % This section generates the drivefile to be used by the Achilles. 
        % Example implementations for this section can be as follows: 1) 
        % the trial does not contain a drivefile; 2) a drivefile is 
        % generated for the entire duration of the trial; 3) a drivefile is 
        % generated, which is repeated within the trial using the Achilles' 
        % Start('drivefile') and Stop('drivefile') commands. Always ensure 
        % that the "TrialSettings.maxDuration" variable is defined at this
        % stage of the code!
        
        %%% ADD SPECIFIC DRIVEFILE GENERATION %%%
        
        % Set trial maximum duration [sec]
        TrialSettings.maxDuration = 0;
        
        %% Initialize Achilles & EMG
        % This section initializes the Achilles and EMG devices. The TMSi 
        % library is loaded and the device and sampler are connected. With 
        % respect to the Achilles the dataloggerThread, dataloggerFlush and 
        % drivefile settings are send to Achilles real-time computer. 
        % Moreover, in general the Achilles is set in an initial position 
        % and fixed at that point.
        
        % Load TMSi library, initialize EMG device and sampler, ensures
        % that "EMGData" variable is allocated
        [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer);
        if (isStopTrial)
            % Provide empty output and return function
            OutputData = struct.empty;
            varargout = {OutputData,SessionSettings};
            return;
        end
        
        %%% TORQUE PERTURBATION SPECIFIC CODE %%%
            % Remove all exisiting haptic renderer elements and create new
            % elements. Note, the AchillesGUI assumes that the elements are
            % called 'MyBias','MyDamper','MyShaker' and 'MySpring'. Signal 
            % measurement is automatically integrated into the GUI with and
            % only with these variable names. Check 'help AchillesInit' or
            % the Moog 'Programming Reference Manual' for all details and
            % available options for haptic renderer elements. Note, several
            % options are listed below, you don't need to use all together
            % and the system will still work if you remove elements that
            % you don't use.
            Remove('all')
            Create('biastorque','MyBias');
            Create('damper','MyDamper');
            Create('shaker','MyShaker');
            Create('spring','MySpring');
            Set('torquecompensation','disable')
            % Example of selecting settings for haptic renderer elements,
            % initialize all parameters as constants or as variables to the
            % trialsettings structure.
            Set('MyBias','torque',biasTorque);
            Set('MySpring','pos',initialAngle,'stiffness',springStiffness,'effectmaxtorque',springMaxTorque,'dampfactor',springDampingFactor);
            Set('MyDamper','dampcoef',dampingCoeff,'coulombthreshold',dampingThreshold);
            Set('inertia',inertia);
            Set('maxtorque',maximumTorque);
            % Start haptic renderer elements
            Start('MyBias','MyDamper','MyShaker','MySpring');
            % Example drivefile settings, initialize all parameters in 
            % "%% Drivefile Generation" section
            Set('drivefile',Drivefile,'torque',...
                'drivefile gain',Drivefilegain,...
                'drivefile fadingduration',Drivefilefadingduration,...
                'state','torque');
        %%% POSITION PERTURBATION SPECIFIC CODE %%%
            % Set initial position of Achilles
            ProtocolPlayer.fcnSetPosCos(initialAngle,3);
            % Example drivefile settings, initialize all parameters in 
            % "%% Drivefile Generation" section
            Set('drivefile',Drivefile,'position',...
                'drivefile gain',Drivefilegain,...
                'drivefile fadingduration',Drivefilefadingduration,...
                'state','position');
        %%% END OF TORQUE/POSITION PERTURBATION SPECIFIC CODE %%%

        % Optional analogue port setting, if required for synchronization
        % Multiple options exist, e.g. the use of the measured/model
        % position, velocity, torque or the drivefile, see 'help
        % AchillesInit' or the Moog 'Programming Reference Manual' for all
        % details and available options.
        Set('analogue_1','output_signal_type','measPos','enabled','true');
        % Also check if it is desired to set the minimum/maximum scaling of
        % the analogue port to control mapping from signal to Voltage. The
        % output signal minimum or maximum indicate which digital value
        % corresponds to the output channel voltage of -5 and +5V.
        Set('analogue_1','output_signal_minimum',-5,'output_signal_maximum',5);
        % Initialize dataloggerThread and dataloggerFlush
        fcnInitAchilles(TrialSettings,16);
        % Note, in case missed samples are experienced during a trial which 
        % uses the datalogger flush, try lowering the second input to 
        % fcnInitAchilles "addFlushUpTo", which will limit the number of
        % signals measured by the flush. However, lowering this number does
        % increase the chance that the Get('dataloggerFlush') function call
        % takes a long time (40ms instead of 1-2ms).
        
        %% Prepare Data Acquisition
        % This section prepares the data acquisition before the recording 
        % is actually started. In general, the subject is provided with 
        % info to relax. All code that has to be executed before the trial
        % starts can be added here. Moreover, parts of the code that only 
        % have to be executed once can potentially be placed here. This 
        % ensures that the recording section is as clean (and fast!) as 
        % possible.
        
        % Refresh subject view to black screen
        % Note, you can comment/remove this line, if you don't want the subject view to pop-up
        ProtocolPlayer.SubjectView.fcnInitAxes();
        % Provide subject feedback on trial status
        % Note that the fcnSetText requires a 1x2 cell input in which the
        % first cell provides the Dutch text and the second cell provides
        % the English text.
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        % Initiate instance of LiveSignalMonitor, if enabled. For trials 
        % without a recording loop, e.g. A01_SetZero the live signal 
        % monitor currently does not work yet.
        if (TrialSettings.LiveSignalMonitor.IsEnabled)
            % Initiate instance of LiveSignalMonitor
            LiveMonitor = AchillesGUI.LiveSignalMonitor(ProtocolPlayer);
        end
        
        %%% ADD SPECIFIC PREPARATIONS REQUIRED %%%
        
        %% Start Recording
        % This section actually starts the data recording process for the
        % Achilles devices. In general the dataloggerThread is always
        % started and a stopwatch timer is set at starting time. Morover,
        % if used during the trial also the dataloggerFlush and/or
        % drivefile can directly be started. Morover, the (already started)
        % EMG sampler is flushed to ensure an empty flush at the start of 
        % the recording. Also the current structure ensures that the
        % Achilles synchornization signal (connected to EMG device) is
        % measured by all systems for post-trial synchronization.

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
        % Start the drivefile, if the drivefile contains the continuous 
        % perturbation signal for the entire trial (see option 2) in 
        % "%% Drivefile Generation" section. For some short, perturbation 
        % signals the Start('drivefile') and Stop('drivefile') commands can
        % be used (repetitively) within the "%% Recording Loop" section.
        Start('drivefile');
        % Store time at which recording started
        recordStart = tic;
        
        %% Recording Loop
        % This section contains a repeating loop in which the EMG data is
        % continuously sampled and stored, if enabled. Moreover, this
        % section continously gets the Achilles dataloggerFlush, if
        % desired. A running count of the amount of processed EMG/Achilles
        % samples is included. Finally, depending on the trial the user can
        % add specific code performing, e.g. data processing or showing
        % feedback to the subject.
        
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
            
            % Note that gravity can mess up the point defined as 0Nm torque
            % within the datalogger measurement. Therefore, if necessary
            % execute the A01_SetZero trial and compensate the measured
            % torque using -SessionSettings.InitialTorque or perform a 0Nm
            % torque measurement at start of the trial (like in
            % D01_SepStiffnessIdent.m)
            if (~(Achilles.matrixFlushColumnCount == 0))
                % Update Achilles measurements
                flushDataAch = Get('dataloggerFlush');
                flushIdxAch  = size(flushDataAch,1);
            else
                % Allocate empty Achilles flush variable
                flushDataAch = {};
            end
            
            %%% ADD SPECIFIC DATA PROCESSING/LIVE SUBJECT FEEDBACK CODE %%%
            % N.B. check out the fcnLiveProcEMG and fcnLiveMovingAvgFilt
            % for easy simple and fast filter implementations. If they
            % don't suffice, build your filters around the built-in
            % 'filter' function which provides simple and fast filter
            % implementation useable within this context, see
            % D02_OfflineTVIdent.m for an example.
            
            % Provide processed variables in Mx1 cell format with the order
            % of signals equivalent as depicted in the LiveSignalMonitor
            % and the number of samples equivalent to the size of the EMG
            % or Achilles flush, depending on the origin selected.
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
        % This section ends the recording part of the trial, stopping and
        % disconnect the EMG and Achilles devices. Thus, all devices that
        % have been initialized/started somewhere before have to be closed
        % here. Moreover, the dataloggerThread of the Achilles can now be
        % loaded as the trial has finished. Finally, various user and
        % subject feedback info texts are provided and the original
        % position of the Achilles is restored. Any post-processing or
        % closing additional subject/experiment leader windows can be done
        % within this section.
        
        % Ensure that the motor is off directly. Especially if stop button
        % is pressed during perturbations, the motor should stop
        % immediately to prevent the motor from continuing with high
        % velocities/accelerations.
        % NB: Can be removed with trials that do not use Achilles motor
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
            % The while loop ensures that the entire flush is read
            % properly, not leaving out blocks of samples at end of trial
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
        
        %%% ADD SPECIFIC TRIAL ENDING CODE %%%
        % Provide processed variables in Mx1 cell format with the order
        % of signals equivalent as depicted in the PostSignalMonitor
        % and the number of samples equivalent to the size of the EMG
        % or Achilles data, depending on the origin selected.
        ProcessData = {};
        
        % Provide user and subject feedback on trial status
        ProtocolPlayer.fcnAddInfo('... recorded',0);
        ProtocolPlayer.SubjectView.fcnSetText({'Ontspan...','Relax...'});
        
        % Initiate instance of PostSignalMonitor and plot data. Ensure that
        % the post-trial signal monitor is always called with four inputs
        % within the trial files, including the 3 EMG/Achilles/Processed
        % data matrices. If there isn't any data, just provide an empty
        % input.
        if (TrialSettings.PostSignalMonitor.IsEnabled)
            % Initiate instance of PostSignalMonitor and plot data
            AchillesGUI.PostSignalMonitor(ProtocolPlayer,EMGData,AchData,ProcessData);
        end
        
        %% Output Generation
        % This section stores all the data within the OutputData structure,
        % the standard fields are already provided. Additional, fields can
        % be added as desired.
        OutputData.AchData = AchData;
        OutputData.Drivefile = []; % Replace brackets with variable name, if available!
        OutputData.EMGData = EMGData;
        %%% ADD SPECIFIC TRIAL DATA %%%
         % NB, after adding trial-specific data, try to avoid keeping
         % empty pre-allocations in store data, but remove first
        OutputData.TrialSettings = TrialSettings;
        OutputData.SessionSettings = SessionSettings;
        varargout = {OutputData,SessionSettings};
    end
end