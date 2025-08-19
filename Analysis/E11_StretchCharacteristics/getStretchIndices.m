function [stretchIdxs] = getStretchIndices(digitalSync)
%getStretchIndices Retrieve mechanical/EMG start indices for stretch reflexes
%   Retrieve all the stretch reflex start indices, based on digital trigger
%   synchronization or equivalent signals.
%
%   SYNTAX
%   [stretchIdxs] = getStretchIndices(digitalSync)
%
%	INPUT
%   digitalSync = Digital trigger of EMG or equivalent signals (Nx1 double)
%
%   OUTPUT
%   stretchIdxs = Set of stretch/perturbation onset indices (Nx1 double)

    % Find triggers base on on/off digital trigger and trace onset back 3 samples
    posHigh = find(digitalSync == 6) - 3;
    stretchIdxs = posHigh([true; (diff(posHigh) > 1)]);
end