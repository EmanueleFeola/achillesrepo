%% Settings
% Overview of conditions to-be processed
Settings.isPlot = 1; % Flag to process plots (if true)
% Data column/row order settings
Settings.mechDataColumns = [1 6 7 2 3 4 8]; % [-] Columns used to load data [time, posRef, velRef, posMeas, velMeas, tqMeas, Sync]
Settings.EMGDataRows = [1 2 3 4 5 6]; % [-] Rows used to load data [SOL, TA, GM, GL, Sync, Sawtooth]

% Filter settings
Settings.fcLpPos = 200;  % [Hz] Low-pass filter for acceleration derivative
Settings.nHpEMG  = 2;    % [-]  High-pass filter order for EMG
Settings.fcHpEMG = 5;    % [Hz] High-pass filter frequency for EMG
% Length of (bio)mechanical data segments
Settings.tSegStart = 0.2; % [s] Time before zero/onset
Settings.tSegEnd   = 0.4; % [s] Time after zero/onset
% Length of EMG data segments
Settings.tSegStartEMG = 0.1; % [s] Time before zero/onset
Settings.tSegEndEMG   = 0.12;  % [s] Time after zero/onset
% Achilles Settings
Settings.analogueScaling = 175;

%% Load Data
% Load (bio)mechanical and EMG data
[DataMech,DataEMG] = loadData(OutputData,Settings);

%% Time Domain Aligning & Sorting
% Align and sort the (bio)mechanical data
MechEns = alignSortMechData(DataMech,Settings);

% Align and sort the EMG data
EMGEns = alignSortEMGData(DataEMG,Settings);

%% Figures
if (Settings.isPlot)
    % (Bio)mechanical time domain
    plotMechEnsemble(DataMech,MechEns);
    
    % EMG time domain
    plotEMGEnsemble(DataEMG,EMGEns,OutputData.TrialSettings.redCondOrder);
end

% Clear variables from workspace (keep memory clean)
clearvars Settings DataMech DataEMG MechEns EMGEns OutputData