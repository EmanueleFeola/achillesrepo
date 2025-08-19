function startDrivefile(Handle,Event,drivefileTimer) %#ok<INUSL>
%startDrivefile Callback function to start drivefile
%   Callback function for user interface button to interactively start the
%   Achilles drivefile.
%
%	SYNTAX
%   startDrivefile(Handle,Event,drivefileTimer)
%
%	INPUTS
%	Handle         = Info regarding handle that triggered callback (UIControl Object) [unused]
%   Event          = Info regarding event trigger (ActionData Object) [unused]
%   drivefileTimer = Stopwatch timer for drivefile start (handleTimer Object)

    global Start
    % Start the drivefile
    Start('drivefile');
    % Save time of drivefile start
    drivefileTimer.tic = tic;
end