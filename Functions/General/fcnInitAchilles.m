function fcnInitAchilles(TrialSettings,addFlushUpTo)
%fcnInitAchilles Initializes the Achilles dataloggers
%   Function initializes the Achilles dataloggers to be used within a
%   specific trial. The dataloggerThread is always initialized as it is
%   always used within every trial. The dataloggerFlush is only initialized
%   if at least 1 signal is requested by the user. All channels within the
%   dataloggers are selected via the GUI.
%
%	SYNTAX
%   fcnInitAchilles(TrialSettings)
%
%	INPUTS
%	TrialSettings = Settings of the trial being executed (struct)
%   addFlushUpTo  = Number up to which dummy signals are added to flush (int)

    % Get global variables
    global Set Achilles %#ok<NUSED>
    % DataloggerThread settings
    % Reset Achilles matrix column count (in case flush remains empty)
    Achilles.matrixThreadColumnCount = 0;
    % Build the dataloggerThread string used to send proper command,
    % including all selected signals to Achilles real-time computer
    dataloggerThread = ['Set(''dataloggerThread'',' num2str(2048/TrialSettings.fsAch) ',TrialSettings.logname'];
    for ii = 1:size(TrialSettings.AchLibrary,1)
        dataloggerThread = [dataloggerThread ',''' TrialSettings.AchLibrary{ii,3} '''']; %#ok<AGROW>
    end
    dataloggerThread = [dataloggerThread ');'];
    % Evaluate string containing dataloggerThread command
    eval(dataloggerThread);

    % DataloggerFlush Settings
    % Reset Achilles matrix column count (in case flush remains empty)
    Achilles.matrixFlushColumnCount = 0;
    % Build the dataloggerFlush string used to send proper command,
    % including all selected signals to Achilles real-time computer
    dataloggerFlush = ['Set(''dataloggerFlush'',512,' num2str(2048/TrialSettings.fsAch)];
    % Keep track of amount of signal columns attached to flush
    matrixColumnCount = 0;
    % Online library contains signals requested by the user to be
    % used for data processing within the trial
    for ii = 1:size(TrialSettings.AchOnlineLibrary,1)
        dataloggerFlush = [dataloggerFlush ',''' TrialSettings.AchOnlineLibrary{ii,3} '''']; %#ok<AGROW>
        matrixColumnCount = matrixColumnCount + 1;
    end
    % Achilles library contains signals to be displayed in the live
    % signal monitor, only added if monitor is enabled
    if (TrialSettings.LiveSignalMonitor.IsEnabled)
        for ii = 1:size(TrialSettings.LiveSignalMonitor.AchLibrary,1)
            if (~ismember(TrialSettings.LiveSignalMonitor.AchLibrary{ii,1},TrialSettings.AchOnlineLibrary))
                dataloggerFlush = [dataloggerFlush ',''' TrialSettings.LiveSignalMonitor.AchLibrary{ii,3} '''']; %#ok<AGROW>
                matrixColumnCount = matrixColumnCount + 1;
            end
        end
    end
    % Continue further processing only if at least 1 channel is requested
    if (matrixColumnCount > 0)
        % Load default full X-channel flush library (as bug in Achilles
        % causes a full flush to effectively be processed fastest, however
        % on the other hand a full flush may cause missed samples)
        AchFlushLibrary = load('AchFlushLibrary.mat'); 
        AchFlushLibrary = AchFlushLibrary.AchFlushLibrary;
        % Set loop counter to run through default flush library
        ii = 1;
        % Keep adding signals to flush command until X-channels are reached
        % Only add signals that are not already in (due to online/achilles library)
        while (matrixColumnCount < addFlushUpTo)
            if ((~ismember(AchFlushLibrary{ii,1},TrialSettings.AchOnlineLibrary)) && ...
                ((~TrialSettings.LiveSignalMonitor.IsEnabled) || (isempty(TrialSettings.LiveSignalMonitor.AchLibrary)) || ...
                (~ismember(AchFlushLibrary{ii,1},TrialSettings.LiveSignalMonitor.AchLibrary(:,1:4)))))
                dataloggerFlush = [dataloggerFlush ',''' AchFlushLibrary{ii,3} '''']; %#ok<AGROW>
                matrixColumnCount = matrixColumnCount + 1;
            end
            ii = ii + 1;
        end
        % Evaluate string containing dataloggerFlush command
        dataloggerFlush = [dataloggerFlush ');'];
        eval(dataloggerFlush);
    end
end