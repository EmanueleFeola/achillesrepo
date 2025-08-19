%% Clean start
% clc, clearvars, close all;
% Reboot Achilles and Turn key 0->I->II to enable
% First, run AchillesGUI('ipAddress','10.30.203.126') and initialize

% Run this code in sections

%% Inertia (Set/Get)
% Run section, no warnings should be displayed
clc
if (Get('inertia') ~= 0.07)
    warning('Default "inertia" not set to 0.07')
end
Set('inertia',0.1)
if (Get('inertia') ~= 0.1)
    warning('Could not set "inertia" to 0.1')
end
Set('inertia',0.07)

%% Meas/Model Pos/Vel/Acc/Tq
% Run section, check meas./model values while playing around in minimal
% impedance mode.
clc; disp('Check Meas/Model Pos/Vel/Acc/Tq:'); pause(2);
Set('state','torque')
for ii = 1:100
    clc;
    disp(['Meas. Position: ' num2str(Get('measpos'),3)])
    disp(['Meas. Velocity: ' num2str(Get('measvel'),3)])
    disp(['Meas. Torque  : ' num2str(Get('meastorque'),3)])
    disp(['Model Position: ' num2str(Get('modelpos'),3)])
    disp(['Model Velocity: ' num2str(Get('modelvel'),3)])
    disp(['Model Accel.  : ' num2str(Get('modelacc'),3)])
    pause(0.2)
end
Set('state','off')