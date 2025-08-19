%% Clean start
% clc, clearvars, close all;
% Reboot Achilles and Turn key 0->I->II to enable
% First, run AchillesGUI('ipAddress','10.30.203.126') and initialize

% Run this code in sections

%% Spring Effect
% Run section, to check whether the spring effect works, added to haptic 
% environment. Follow instructions on screen, no warnings should be
% displayed.
Remove('all')
Create('spring','MySpring')
mySpring = struct('pos',0.1,'vel',0.1,'stiffness',10,'dampfactor',0.8,'deadband',0.1,'effectmaxtorque',20);
mySpringFields = fields(mySpring);
Set('MySpring','pos',mySpring.pos)
Set('MySpring','vel',mySpring.vel)
Set('MySpring','stiffness',mySpring.stiffness)
Set('MySpring','dampfactor',mySpring.dampfactor)
Set('MySpring','deadband',mySpring.deadband)
Set('MySpring','effectmaxtorque',mySpring.effectmaxtorque)
achMySpring = Get('MySpring');
for ii = 1:numel(mySpringFields)
    if (mySpring.(mySpringFields{ii}) ~= achMySpring.(mySpringFields{ii}))
        warning(['The "' mySpringFields{ii} '" field does not match'])
    end
end

disp('Feel Minimal Impedance')
Set('state','torque')
pause(5)
disp('Feel Spring Environment')
Start('MySpring')
pause(5)
disp('Feel Minimal Impedance')
Stop('MySpring')
pause(5)
Set('state','off')

%% Damper Effect
% Run section, to check whether the damper effect works, added to haptic 
% environment. Follow instructions on screen, no warnings should be
% displayed.
Remove('all')
Create('damper','MyDamper')
myDamper = struct('pos',0.1,'vel',0.1,'dampcoef',100,'coulombthreshold',1.5);
myDamperFields = fields(myDamper);
Set('MyDamper','pos',myDamper.pos)
Set('MyDamper','vel',myDamper.vel)
Set('MyDamper','dampcoef',myDamper.dampcoef)
Set('MyDamper','coulombthreshold',myDamper.coulombthreshold)
achMyDamper = Get('MyDamper');
for ii = 1:numel(myDamperFields)
    if (myDamper.(myDamperFields{ii}) ~= achMyDamper.(myDamperFields{ii}))
        warning(['The "' myDamperFields{ii} '" field does not match'])
    end
end

disp('Feel Minimal Impedance')
Set('state','torque')
pause(5)
disp('Feel Damper Environment')
Start('MyDamper')
pause(5)
disp('Feel Minimal Impedance')
Stop('MyDamper')
pause(5)
Set('state','off')

%% Bias Effect
% Run section, to check whether the bias effect works, added to haptic 
% environment. Follow instructions on screen, no warnings should be
% displayed.
Remove('all')
Create('biastorque','MyBias')
myBias = struct('pos',0.1,'vel',0.1,'torque',2);
myBiasFields = fields(myBias);
Set('MyBias','pos',myBias.pos)
Set('MyBias','vel',myBias.vel)
Set('MyBias','torque',myBias.torque)
achMyBias = Get('MyBias');
for ii = 1:numel(myBiasFields)
    if (myBias.(myBiasFields{ii}) ~= achMyBias.(myBiasFields{ii}))
        warning(['The "' myBiasFields{ii} '" field does not match'])
    end
end

disp('Feel Minimal Impedance')
Set('state','torque')
pause(10)
disp('Feel Biased Environment')
Start('MyBias')
pause(10)
disp('Feel Minimal Impedance')
Stop('MyBias')
pause(10)
Set('state','off')

%% Shaker Effect
% Run section, to check whether the shaker effect works, added to haptic 
% environment. Follow instructions on screen, no warnings should be
% displayed.
Remove('all')
Create('shaker','MyShaker')
myShaker = struct('pos',0.1,'vel',0.1,'frequency1',1,'frequency2',5,'posmax',0.08,'velmax',1.2,'accmax',30,'isSweep','true','sweepRepeatNum',2,'stiffness',10,'dampfactor',0.8,'deadband',0.1,'effectmaxtorque',20);
myShakerFields = fields(myShaker);
Set('MyShaker','pos',myShaker.pos)
Set('MyShaker','vel',myShaker.vel)
Set('MyShaker','frequency1',myShaker.frequency1)
Set('MyShaker','frequency2',myShaker.frequency2)
Set('MyShaker','posmax',myShaker.posmax)
Set('MyShaker','velmax',myShaker.velmax)
Set('MyShaker','accmax',myShaker.accmax)
Set('MyShaker','isSweep',myShaker.isSweep)
Set('MyShaker','sweepRepeatNum',myShaker.sweepRepeatNum)
Set('MyShaker','stiffness',myShaker.stiffness)
Set('MyShaker','dampfactor',myShaker.dampfactor)
Set('MyShaker','deadband',myShaker.deadband)
Set('MyShaker','effectmaxtorque',myShaker.effectmaxtorque)
achMyShaker = Get('MyShaker');
for ii = 1:numel(myShakerFields)
    if (myShaker.(myShakerFields{ii}) ~= achMyShaker.(myShakerFields{ii}))
        warning(['The "' myShakerFields{ii} '" field does not match'])
    end
end

disp('Feel Minimal Impedance')
Set('state','torque')
pause(5)
disp('Feel Shaker Environment')
Start('MyShaker')
pause(5)
disp('Feel Minimal Impedance')
Stop('MyShaker')
pause(5)
Set('state','off')