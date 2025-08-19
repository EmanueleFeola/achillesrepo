function [stretchIdxs] = getStretchIndices(syncEMG,TrialSettings)
%getStretchIndices Retrieve EMG start indices for stretch reflexes
%   Retrieve all the stretch reflex start indices, located by centering
%   around the midpoint of the perturbation.
%
%   SYNTAX
%   [stretchIdxs] = getStretchIndices(syncEMG,TrialSettings)
%
%	INPUTS
%   syncEMG       = Digital trigger of EMG using analog position of motor encoder (Nx1 double)
%   TrialSettings = All settings used for current trial in AchillesGUI (struct)
%
%   OUTPUT
%   stretchIdxs = Set of stretch/perturbation onset indices (Nx1 double)

    % Find triggers for EMG, Locate all stretches and center around the midpoint of perturbation
    if (strcmp(TrialSettings.feedbackMode,'SysID'))
        posHigh = find(syncEMG == 6) - 24;
    else   
        posHigh = find(syncEMG == 6) - 60;
    end
    stretchIdxs = posHigh([true; (diff(posHigh) > 1)]);
end