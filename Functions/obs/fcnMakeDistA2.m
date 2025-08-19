%% RaH creator voor PositionRoM

% clear all; close all; clc;
function [filecell]=fcnMakeDistA2(data,patientname,zeroposition)
        MTorq=data(:,10);
        Mvel=data(:,9);
        Mpos=-data(:,8);
        MTorq_comp=data(:,11);
%         minP=max(Mpos)
%         maxP=min(Mpos)
% 
deriveddata.rom.max = max(Mpos)-1*(pi/180);
deriveddata.rom.min = min(Mpos)+1*(pi/180);
deriveddata.centralposition = -zeroposition;%mean([deriveddata.rom.max deriveddata.rom.min]);

for i=1
params.Signal        ={'Constant' 'RampHoldReturn' 'RampHoldReturn' 'Constant'};
params.Mode          ={'Position'};
params.tend1= 1;
params.value1= 0;
params.ydot2 = 0.2;
params.ydotreturn2 = -1.7453;
params.hold2 = 3+rand(1);
params.ymax2 = deriveddata.rom.max-deriveddata.centralposition-pi/180;
params.ydot3 = -1.7453;
params.ydotreturn3 = 0.2;
params.hold3 = 3;
params.ymax3 = deriveddata.rom.min-deriveddata.centralposition+pi/180;
params.tend4= 1;
params.value4= 0;
params.initialcond = deriveddata.centralposition;

params.filter.filtertype = '2ndorder'; % 2ndorder or butter
params.filter.filterfunc = 'filter'; % filtfilt or filter
params.filter.freq = 2;
params.filter.damping = 0.99;

Signal = CreateSignal(params);
Ramp_fast1=-1*Signal.Signal;
figure(3)
subplot(221)
plot(Signal.Time,Ramp_fast1)
hold on
end

for i=2
params.Signal        ={'Constant' 'RampHoldReturn' 'RampHoldReturn' 'Constant'};
params.Mode          ={'Position'};
params.tend1= 1;
params.value1= 0;
params.ydot2 = 0.2;
params.ydotreturn2 = -1.7453;
params.hold2 = 3+rand(1);
params.ymax2 = deriveddata.rom.max-deriveddata.centralposition-pi/180;
params.ydot3 = -1.7453;
params.ydotreturn3 = 0.2;
params.hold3 = 3;
params.ymax3 = deriveddata.rom.min-deriveddata.centralposition+pi/180;
params.tend4= 1;
params.value4= 0;
params.initialcond = deriveddata.centralposition;

params.filter.filtertype = '2ndorder'; % 2ndorder or butter
params.filter.filterfunc = 'filter'; % filtfilt or filter
params.filter.freq = 2;
params.filter.damping = 0.99;

Signal = CreateSignal(params);
Ramp_fast2=-1*Signal.Signal;

subplot(222)
plot(Signal.Time,Ramp_fast2)
hold on
end

for i=3
params.Signal        ={'Constant' 'RampHoldReturn' 'RampHoldReturn' 'Constant'};
params.Mode          ={'Position'};
params.tend1= 1;
params.value1= 0;
params.ydot2 = 0.2;
params.ydotreturn2 = -0.2618;
params.hold2 = 3+rand(1);
params.ymax2 = deriveddata.rom.max-deriveddata.centralposition-pi/180;
params.ydot3 = -0.2618;
params.ydotreturn3 = 0.2;
params.hold3 = 3;
params.ymax3 = deriveddata.rom.min-deriveddata.centralposition+pi/180;
params.tend4= 1;
params.value4= 0;
params.initialcond = deriveddata.centralposition;

params.filter.filtertype = '2ndorder'; % 2ndorder or butter
params.filter.filterfunc = 'filter'; % filtfilt or filter
params.filter.freq = 2;
params.filter.damping = 0.99;

Signal = CreateSignal(params);
Ramp_slow1=-1*Signal.Signal;
subplot(223)
plot(Signal.Time,Ramp_slow1)
hold on
end

for i=4
params.Signal        ={'Constant' 'RampHoldReturn' 'RampHoldReturn' 'Constant'};
params.Mode          ={'Position'};
params.tend1= 1;
params.value1= 0;
params.ydot2 = 0.2;
params.ydotreturn2 = -0.2618;
params.hold2 = 3+rand(1);
params.ymax2 = deriveddata.rom.max-deriveddata.centralposition-pi/180;
params.ydot3 = -0.2618;
params.ydotreturn3 = 0.2;
params.hold3 = 3;
params.ymax3 = deriveddata.rom.min-deriveddata.centralposition+pi/180;
params.tend4= 1;
params.value4= 0;
params.initialcond = deriveddata.centralposition;

params.filter.filtertype = '2ndorder'; % 2ndorder or butter
params.filter.filterfunc = 'filter'; % filtfilt or filter
params.filter.freq = 2;
params.filter.damping = 0.99;

Signal = CreateSignal(params);
Ramp_slow2=-1*Signal.Signal;
subplot(224)
plot(Signal.Time,Ramp_slow2)
hold off
end

    filestring=['\Ramps\' patientname '_framp1.mat'];
    filestring2=['\Ramps\' patientname '_framp2.mat'];
    save([cd '\Ramps\' patientname '_framp1.mat'], 'Ramp_fast1')
    save([cd '\Ramps\' patientname '_framp2.mat'], 'Ramp_fast2')
    filestring3=['\Ramps\' patientname '_sramp1.mat'];
    filestring4=['\Ramps\' patientname '_sramp2.mat'];
    save([cd '\Ramps\' patientname '_sramp1.mat'], 'Ramp_slow1')
    save([cd '\Ramps\' patientname '_sramp2.mat'], 'Ramp_slow2')
    filecell={filestring,filestring2,filestring3,filestring4};
%     save(['C:\Users\kldegooijer\Documents\MATLAB\ROBINProtocol\AchillesGUI\Ramps\' patientname '_framp2.mat'], 'Ramp_fast2')
    % save(['C:\Users\kldegooijer\Documents\MATLAB\ROBINProtocol\AchillesGUI\Ramps\' patientname '_sramp1.mat'], 'Ramp_slow1')
    % save(['C:\Users\kldegooijer\Documents\MATLAB\ROBINProtocol\AchillesGUI\Ramps\' patientname '_sramp2.mat'], 'Ramp_slow2')
end

