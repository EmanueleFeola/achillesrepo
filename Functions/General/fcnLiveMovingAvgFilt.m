function [filtSignal,state] = fcnLiveMovingAvgFilt(signal,state,windowLength)
%fcnLiveMovingAvgFilt Online moving average filter
%   Online implementation of moving-average filter, e.g. to process
%   measured signals to provide feedback. Function can handle multiple
%   signals concurrently and filters over dimension 1, i.e. columns. The 
%   output state of the previous function call should be used as the input 
%   state of the next function call, use empty "[]" state on first call.
%
%	SYNTAX
%   [filtSignal,state] = fcnLiveMovingAvgFilt(signal,state,windowLength)
%
%	INPUTS
%	signal       = Input signal (MxN double)
%   state        = Running state passed between consecutive function calls (LxN double)
%   windowLength = Length of moving average filter to be used (double)
%
%   OUTPUTS
%   filtSignal = Filtered input signal (MxN double)
%   state      = Running state passed between consecutive function calls (LxN double)

    % Initialize moving-average filtered signal vectors        
    bMovAvgFilt = 1/windowLength*ones(windowLength,1);
    aMovAvgFilt = 1;
    % Filter signal with FIR 1-D digital filter
    [filtSignal,state] = filter(bMovAvgFilt,aMovAvgFilt,signal,state);
end