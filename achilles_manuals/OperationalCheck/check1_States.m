%% Clean start
% clc, clearvars, close all;
% Reboot Achilles and Turn key 0->I->II to enable
% First, run AchillesGUI('ipAddress','10.30.203.126')

% Follow instructions on screen, no warnings should be displayed.

%% Pre-init (Get only)
if (~strcmp(Get('state'),'pre-init'))
    warning('State not set to "pre-init"')
end

%% Init/off
disp('Visually check for initialization (Full ROM)')
Set('state','init')
if (~strcmp(Get('state'),'off'))
    warning('State not set to "off" after init state')
end

%% Fixed/off
disp('Manually check for fixed position (5 seconds)')
Set('state','fixed')
if (~strcmp(Get('state'),'fixed'))
    warning('State not set to "fixed"')
end
pause(5)
Set('state','off')
if (~strcmp(Get('state'),'off'))
    warning('State not set to "off" after fixed state')
end

%% Torque/off
disp('Manually check for minimal impedance (5 seconds)')
Set('state','torque')
if (~strcmp(Get('state'),'torque'))
    warning('State not set to "position"')
end
pause(5)
Set('state','off')
if (~strcmp(Get('state'),'off'))
    warning('State not set to "off" after torque state')
end

%% Position/off
disp('Manually check for constant position (5 seconds)')
Set('state','position')
if (~strcmp(Get('state'),'position'))
    warning('State not set to "position"')
end
pause(5)
Set('state','off')
if (~strcmp(Get('state'),'off'))
    warning('State not set to "off" after position state')
end