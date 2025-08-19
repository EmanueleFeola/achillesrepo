%% Clean start
% clc, clearvars, close all;
% Reboot Achilles and Turn key 0->I->II to enable
% First, run AchillesGUI('ipAddress','10.30.203.126') and initialize

% Run this code in sections

%% Check Safety Buttons
disp('Press Emergency button, motor should not start')
pause(3)
Set('state','torque')
pause(5)
Set('state','off')

%% MaxTorque
% Run section, to check whether the maximum torque setting works while
% pushing/pulling against Achilles in position mode. Initial command window
% screen should stay empty of errors/messages.
clc; disp('Check MaxTorque:');
if (Get('maxtorque') ~= 80)
    disp('Default "maxtorque" not set to 80')
end
Set('maxtorque',5)
if (Get('maxtorque') ~= 5)
    disp('Could not set "maxtorque" to 5')
end
Set('state','position'); pause(2);
for ii = 1:100
    clc;
    disp(['Meas. Position: ' num2str(Get('measpos'),3)])
    disp(['Meas. Torque  : ' num2str(Get('meastorque'),3)])
    pause(0.2)
end
Set('state','off')
Set('maxtorque',80)

%% Workspace
% Run section, to check whether the workspace setting works while in
% impedance/position modes. First, set end stops at green references.
% Inital command window screen should stay empty of errors/messages,
% afterwards follow the displayed instructions.

clc;
Set('state','init')
if (norm(Get('workspace') - [0.8365 1.6215]) > 1e-3)
    disp('Green "workspace" not set to [0.8365 1.6215]')
end
Set('workspace',[1.1 1.3])
if (norm(Get('workspace') - [1.1 1.3]) > 1e-4)
    disp('Could not set "workspace" to [1.1 1.3]')
end
disp('Check for limited [1.1 1.3] workspace in min. impedance (5 seconds)')
Set('state','torque');
pause(5)
Set('state','off');

disp('Place Achilles outside limited [1.1 1.3] workspace (5 seconds)')
pause(5)
disp('Check for disabled/slow return outside workspace in position (5 seconds)')
Set('state','position');
pause(5)
Set('state','off');
pause(1)
Set('state','init');

%% PVALimiter - NOT Limiting
% Run section, PVA Limiter should not be limiting
posSignal = pulseStepPerturbation(50,1/2048,0.035,6,49/2048,0.46,30);
save('pos','posSignal');

logname = 'logtemp';
Set('dataloggerThread',1,logname,...
    'sampletime',...
    '#Achilles.JointPvaLimiter.Pos desired',...
    '#Achilles.JointPvaLimiter.Vel desired',...
    '#Achilles.JointPvaLimiter.Acc desired',...
    '#Achilles.JointPvaLimiter.Pos limited',...
    '#Achilles.JointPvaLimiter.Vel limited',...
    '#Achilles.JointPvaLimiter.Acc limited',...
    '#Achilles.JointPvaLimiter.Acc Plus Limit',...
    '#Achilles.JointPvaLimiter.Acc Min Limit',...
    '#Achilles.JointPvaLimiter.Was PVA Limited');
Set('drivefile','pos.mat','position','drivefile gain',1,'drivefile fadingduration',0,'state','position');
Start('dataloggerThread');
Start('drivefile')
pause(5)
Stop('dataloggerThread');
Set('state','off')
data = load(logname);

%% PVALimiter - Limiting
% Run section, PVA Limiter should be limiting
posSignal = pulseStepPerturbation(50,1/2048,0.035,6,49/2048,0.46,100);
save('pos','posSignal');

% Run section, to check whether the 'JointPvaLimiter' variables work
logname = 'logtemp';
Set('dataloggerThread',1,logname,...
    'sampletime',...
    '#Achilles.JointPvaLimiter.Pos desired',...
    '#Achilles.JointPvaLimiter.Vel desired',...
    '#Achilles.JointPvaLimiter.Acc desired',...
    '#Achilles.JointPvaLimiter.Pos limited',...
    '#Achilles.JointPvaLimiter.Vel limited',...
    '#Achilles.JointPvaLimiter.Acc limited',...
    '#Achilles.JointPvaLimiter.Acc Plus Limit',...
    '#Achilles.JointPvaLimiter.Acc Min Limit',...
    '#Achilles.JointPvaLimiter.Was PVA Limited');
Set('drivefile','pos.mat','position','drivefile gain',1,'drivefile fadingduration',0,'state','position');
Start('dataloggerThread');
Start('drivefile')
pause(5)
Stop('dataloggerThread');
Set('state','off')
data = load(logname);