%% Settings
% Overview of conditions to-be processed
Settings.isEMG = 1; % Flag to process EMG (if true)
Settings.isPlot = 1; % Flag to process plots (if true)
% Data column/row order settings
Settings.mechDataColumns = [1 6 7 2 3 4 2]; % [-] Columns used to load data [time, posRef, velRef, posMeas, velMeas, tqMeas, Sync]
Settings.EMGDataRows = [1 2 3 4 5 6]; % [-] Rows used to load data [SOL, TA, GM, GL, Sync, Sawtooth]

% Perturbation
Settings.pertAmpl = 0.035; % [rad] Amplitude (peak-to-peak)
% Filter settings
Settings.fcLpPos = 200;  % [Hz] Low-pass filter position for visualization
Settings.nHpEMG  = 2;    % [-]  High-pass filter order for EMG
Settings.fcHpEMG = 5;    % [Hz] High-pass filter frequency for EMG
% Length of (bio)mechanical data segments
Settings.tSegStart = 0.3; % [s] Time before zero/onset
Settings.tSegEnd   = 0.4; % [s] Time after zero/onset
% Length of EMG data segments
Settings.tSegStartEMG = 0.04; % [s] Time before zero/onset
Settings.tSegEndEMG   = 0.2;  % [s] Time after zero/onset
% Create cell array of all perturbation characteristics to be sorted for
Settings.sortFields = {'rise','fall','pulse','step','stepFall','postPulse','postStep'};

%% Load data
% Load (bio)mechanical and [optionally] EMG data
[DataMech,DataEMG,DataSysID] = loadData(OutputData,Settings);

%% Synchronize EMG
if (Settings.isEMG)
    % Synchronize EMG and motor data based on position sync.
    [DataEMG.t,DataEMG.syncEMGScaled] = synchronizePosEMG(DataMech.sync,DataEMG.sync,DataMech.t,DataMech.dt,DataEMG.dt);
end

%% Time domain aligning & sorting
% Align and sort the (bio)mechanical data
MechEns = alignSortMechData(DataMech,Settings);

if (Settings.isEMG)
    % Align and sort the EMG data
    EMGEns = alignSortEMGData(DataMech,DataEMG,MechEns.StretchIdxs,Settings);
end

%% Figures
if (Settings.isPlot)
    % (Bio)mechanical time domain
    plotMechEnsemble(DataMech,MechEns);
    
    % EMG time domain
    if (Settings.isEMG)
        plotEMGEnsemble(DataMech,DataEMG,EMGEns);
    end
    
    % System identification results
    plotStiffnessIdent(DataSysID);
end

% Clear variables from workspace (keep memory clean)
clearvars Settings DataMech DataEMG DataSysID MechEns EMGEns OutputData