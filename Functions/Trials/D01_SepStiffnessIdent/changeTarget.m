function changeTarget(Handle,Event,TrialSettings,Screen) %#ok<INUSL>
%changeTarget Callback function to change torque target between 0 and -5Nm
%   Callback function for user interface button to interactively change the
%   displayed torque target between 0 and -5Nm.
%
%	SYNTAX
%   changeTarget(Handle,Event,TrialSettings,Screen)
%
%	INPUTS
%	Handle        = Info regarding handle that triggered callback (UIControl Object) [unused]
%   Event         = Info regarding event trigger (ActionData Object) [unused]
%   TrialSettings = All settings used for current trial in AchillesGUI (struct)
%   Screen        = Handles and values of all variables of biofeedback screen (struct)

    % Use persistent variable to quickly switch between both targets
    persistent torqueTarget
    if (isempty(torqueTarget))
        % Initialize at 0Nm for first function call, torqueTarget is still empty
        torqueTarget = 0;
    else
        % Switch persistent variable to other value
        if (torqueTarget == 0)
            torqueTarget = -5;
        elseif (torqueTarget == -5)
            torqueTarget = 0;
        end
    end
    % Display new edited torque target on the feedback screen
    if (TrialSettings.Session == 0)
        torqueTaskScreen('editTarget',Screen,torqueTarget);        
    else
        taskScreen('editTarget',Screen,torqueTarget);
    end
end