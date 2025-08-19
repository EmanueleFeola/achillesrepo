function [EMGEns] = processBlocktoEnsemble(EMGData,TrialSettings)
%processBlocktoEnsemble Process control/conditioning block to EMG ensembled data
%   Filter EMG measurement dataset and align/sort data based on stretch
%   reflex start indices measured with synchronization signal.
%
%	SYNTAX
%   [EMGEns] = processBlocktoEnsemble(EMGData,TrialSettings)
%
%	INPUTS
%   EMGData       = EMG measurement dataset (MxN double)
%   TrialSettings = All settings used for current trial in AchillesGUI (struct)
%
%   OUTPUT
%   EMGEns = Aligned and sorted EMG signals (struct)

    % Initialize processing settings
    if (strcmp(TrialSettings.feedbackMode,'SysID'))
        Settings.tSegStartEMG = 0.04;
        Settings.tSegEndEMG = 0.08;
    else
        Settings.tSegStartEMG = 0.1;
        Settings.tSegEndEMG = 0.12;
    end
    % Store relevant data
    DataEMG.dt = 1/TrialSettings.fsEMG;
    % High-pass EMG to remove movement artifacts
    [bHpEMG,aHpEMG] = butter(TrialSettings.filtOrder,TrialSettings.filtHP/(1/(2*DataEMG.dt)),'high');
    % High-pass filter all EMG data
    DataEMG.sol = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(1,:)','constant')));
    DataEMG.ta  = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(2,:)','constant')));
    DataEMG.gm  = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(3,:)','constant')));
    DataEMG.gl  = abs(filter(bHpEMG,aHpEMG,detrend(EMGData(4,:)','constant')));
    DataEMG.sync = EMGData(5,:)';
    % Transform synchronize EMG signal to position equivalent
    DataEMG.syncEMGScaled = (EMGData(5,:)'-2)/4*TrialSettings.pertAmplitude;
    % Align and sort the EMG data
    EMGEns = alignSortEMGData(DataEMG,TrialSettings,Settings);
    % Store inter-stimulus intervals
    EMGEns.stimInterval = diff(EMGEns.stretchIdxs)/TrialSettings.fsEMG;
end