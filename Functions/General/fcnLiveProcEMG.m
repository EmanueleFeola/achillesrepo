function [varargout] = fcnLiveProcEMG(mode,signal,varargin)
%fcnLiveProcEMG Online EMG processing
%   Online implementation of EMG processing tools with a various options
%   for processing steps to be included: high-pass filter, rectifier,
%   low-pass filter or moving-average filter. Function can handle multiple
%   signals concurrently and filters over dimension 1, i.e. columns. The 
%   output state of the previous function call should be used as the input 
%   state of the next function call, use empty "[]" state on first call.
%
%	SYNTAX
%   [varargout] = fcnLiveProcEMG(mode,signal,varargin)
%   "mode"-dependent varargin/varargout:    
%     [hSignal,stateHigh]                          = fcnLiveProcEMG('H',signal,stateHigh,filtHigh)
%     [hSignal,rSignal,stateHigh]                  = fcnLiveProcEMG('HR',signal,stateHigh,filtHigh)
%     [hSignal,rSignal,lSignal,stateHigh,stateLow] = fcnLiveProcEMG('HRL',signal,stateHigh,filtHigh,stateLow,filtLow)
%     [hSignal,rSignal,mSignal,stateHigh,stateMov] = fcnLiveProcEMG('HRM',signal,stateHigh,filtHigh,stateMov,windowLength)
%
%	INPUTS
%   mode         = Processing steps for online EMG processing
%     "H"   = High-pass filter
%     "HR"  = High-pass filter & Rectify
%     "HRL" = High-pass filter & Rectify & Low-pass filter
%     "HRM" = High-pass filter & Rectify & Moving-average
%   signal       = (Multiple) sample(s) of the signal(s) to be processed (MxN double)
%   stateHigh    = Running high-pass filter state passed between consecutive function calls (LxN double)
%   filtHigh     = High-pass filter settings to be used (Struct with b,a — Transfer function coefficients)
%   stateLow     = Running low-pass filter state passed between consecutive function calls (KxN double)
%   filtLow      = Low-pass filter settings to be used (Struct with b,a — Transfer function coefficients)
%   stateMov     = Running moving-average filter state passed between consecutive function calls (PxN double)
%   windowLength = Length of moving average filter to be used (double)
%
%	OUTPUTS
%	filtSignal = (Multiple) sample(s) of the filtered signal (Lx1 double)
%   stateHigh  = Running high-pass filter state passed between consecutive function calls (LxN double)
%   stateLow   = Running low-pass filter state passed between consecutive function calls (KxN double)
%   stateMov   = Running moving-average filter state passed between consecutive function calls (PxN double)

    % High-Pass Filter
    if (regexp(mode,'H'))
        % Get variables from function input
        stateHigh = varargin{1};
        filtHigh = varargin{2};
        % Filter using rational transfer function and filter state
        [hSignal,stateHigh] = filter(filtHigh.b,filtHigh.a,signal,stateHigh);
    end
    
    % Rectify
    if (regexp(mode,'R'))
        rSignal = abs(hSignal);
    end
    
    % Low-Pass Filter or Moving-Average
    if (regexp(mode,'L')) % Low-pass
        % Get variables from function input
        stateLow = varargin{3};
        filtLow = varargin{4};
        % Filter using rational transfer function and filter state
        [lSignal,stateLow] = filter(filtLow.b,filtLow.a,rSignal,stateLow);
    elseif (regexp(mode,'M')) % Moving-average
        % Get variables from function input
        stateMov = varargin{3};
        windowLength = varargin{4};
        % Filter using live moving avergae filter
        [mSignal,stateMov] = fcnLiveMovingAvgFilt(rSignal,stateMov,windowLength);
    end
    
    % Store outputs
    if (strcmp(mode,'H'))
        varargout = {hSignal,stateHigh};
    elseif (strcmp(mode,'HR'))
        varargout = {hSignal,rSignal,stateHigh};
    elseif (strcmp(mode,'HRL'))
        varargout = {hSignal,rSignal,lSignal,stateHigh,stateLow};
    elseif (strcmp(mode,'HRM'))
        varargout = {hSignal,rSignal,mSignal,stateHigh,stateMov};
    end
end