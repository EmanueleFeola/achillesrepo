function setHoldTimer(Handle,Event,holdTimer) %#ok<INUSL>
%setHoldTimer Callback function to store current time in holdTimer object
%
%	SYNTAX
%   setHoldTimer(Handle,Event,holdTimer)
%
%	INPUTS
%	Handle    = Info regarding handle that triggered callback (UIControl Object) [unused]
%   Event     = Info regarding event trigger (ActionData Object) [unused]
%   holdTimer = Stopwatch timer for hold period duration (handleTimer Object)

    holdTimer.tic = tic;
end