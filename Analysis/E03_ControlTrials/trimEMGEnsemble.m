function [EMGEns] = trimEMGEnsemble(EMGEns,mechData,EMGData,TrialSettings,trialIdxs)
%trimEMGEnsemble Remove outliers & transients from EMG ensembled data 
%   Trim the ensembled EMG dataset by removing the initial transient part
%   of each block as well as any outliers in terms of background
%   activations using the 'quartiles' method.
%
%	SYNTAX
%   [EMGEns] = trimEMGEnsemble(EMGEns,mechData,EMGData,TrialSettings,trialIdxs)
%
%	INPUTS
%   EMGEns        = Aligned and sorted EMG signals (struct)
%   mechData      = Mechanical measurement dataset (MxN double)
%   EMGData       = EMG measurement dataset (MxN double)
%   TrialSettings = All settings used for current trial in AchillesGUI (struct)
%   trialIdxs     = Indices of all perturbation/feedback moments (Mx1 double)
%
%   OUTPUT
%   EMGEns = Aligned and sorted EMG signals (struct)

    % Synchronize EMG and (bio)mechanical data based on position sync.
    tMech = mechData(:,1);
    posMeas = mechData(:,2) - mechData(1,2) - TrialSettings.pertAmplitude/2;
    [tEMG,~] = synchronizePosEMG(posMeas,EMGData(5,:)',tMech,1/TrialSettings.fsAch,1/TrialSettings.fsEMG);
    % Cross-link the Achilles-based indices to EMG-based indices
    [~,trialIdxsEMG] = min(bsxfun(@(x,y) abs(x-y), tEMG, tMech(trialIdxs([1 end]))'));
        
    % Remove transients from ensemble data
    startStopIdxs = (EMGEns.stretchIdxs >= (trialIdxsEMG(1) - 2*TrialSettings.fsEMG) & EMGEns.stretchIdxs < (trialIdxsEMG(end) + 1*TrialSettings.fsEMG));
    % Trim the entire ensemble with all (sub-)structures eliminating
    % indices within the transient periods
    EMGEns.stretchIdxs = EMGEns.stretchIdxs(startStopIdxs);
    EMGEns.stimInterval = EMGEns.stimInterval(startStopIdxs);
    EMGEns.rise = structfun(@(x) x(:,startStopIdxs),EMGEns.rise,'UniformOutput',false);
    
    % Remove all Sol Background outliers (based on 1.5*(q3-q1)) from EMG ensemble
    EMGEns.rise = structfun(@(x) x(:,~isoutlier(mean(EMGEns.rise.solBack),'quartiles')),EMGEns.rise,'UniformOutput',false);
end