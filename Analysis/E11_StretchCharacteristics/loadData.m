function [DataMech,DataEMG] = loadData(OutputData,Settings)
%loadData Load (bio)mechanical and EMG data
%   Load all the (bio)mechanical data and EMG data available from
%   experiments. Relevant signals are selected and stored.
%
%	SYNTAX
%   [DataMech,DataEMG] = loadData(OutputData,Settings)
%
%	INPUTS
%   OutputData = Complete set of experimental data (struct)
%   Settings   = Overview of all processing settings (struct)
%
%   OUTPUTS
%	DataMech = Selection of (bio)mechanical signals (struct)
%   DataEMG  = Selection of EMG signals (struct)

    % Time characteristics
    DataMech.dt = 1/OutputData.TrialSettings.fsAch; % [s] Achilles Perturbator
    data = OutputData.AchData;
    
    % Select (bio)mechanical signals: position/velocity/torque and reference
    DataMech.t = data(:,Settings.mechDataColumns(1));       % [s] Time vector data
    DataMech.posRef  = data(:,Settings.mechDataColumns(2)); % [rad] Position reference
    DataMech.posMeas = data(:,Settings.mechDataColumns(4)); % [rad] Position measured
    DataMech.velRef  = data(:,Settings.mechDataColumns(3)); % [rad/s] Velocity reference
    DataMech.velMeas = data(:,Settings.mechDataColumns(5)); % [rad/s] Velocity measured
    DataMech.tqMeas = data(:,Settings.mechDataColumns(6));  % [Nm] Torque measured
    DataMech.sync = data(:,Settings.mechDataColumns(7));    % [-] Synchronization signal
    
    % Start position perturbations from zero
    DataMech.posRef = DataMech.posRef - DataMech.posRef(1);
    DataMech.posMeas = DataMech.posMeas - DataMech.posMeas(1);
    % Center torque signal around zero (based on session or local torque norm)
    if (isfield(OutputData.TrialSettings,'isLocalTqNorm') && (OutputData.TrialSettings.isLocalTqNorm))
        DataMech.tqMeas = DataMech.tqMeas - OutputData.TrialSettings.initialTorque;
    else
        DataMech.tqMeas = DataMech.tqMeas - OutputData.SessionSettings.InitialTorque;
    end
    % Rescale Synchronization signal to analogue settings
    DataMech.sync = (DataMech.sync/Settings.analogueScaling*5 > 1.924)*4 + 2;
    
    % Load EMG data
    EMGData = OutputData.EMGData;
    % Time characteristics
    DataEMG.dt = 1/OutputData.TrialSettings.fsEMG; % [s] Porti EMG device
    % High-pass EMG to remove movement artifacts
    [bHpEMG,aHpEMG] = butter(Settings.nHpEMG,Settings.fcHpEMG/(1/(2*DataEMG.dt)),'high');
    % Select EMG signals & high-pass filter: Sol, TA, GM, GL, Sync (position-based), Sawtooth
    DataEMG.sol = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(Settings.EMGDataRows(1),:)','constant'))); % [\muV] Soleus
    DataEMG.ta  = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(Settings.EMGDataRows(2),:)','constant'))); % [\muV] Tib. Ant.
    DataEMG.gm  = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(Settings.EMGDataRows(3),:)','constant'))); % [\muV] Gastroc. Med.
    DataEMG.gl  = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(Settings.EMGDataRows(4),:)','constant'))); % [\muV] Gastroc. Lat.
    DataEMG.sync = EMGData(Settings.EMGDataRows(5),:)';                                               % [-]    Synchronization signal
    DataEMG.sawtooth = EMGData(Settings.EMGDataRows(6),:)';                                           % [-]    Continuous sawtooth signal (mod64)
end