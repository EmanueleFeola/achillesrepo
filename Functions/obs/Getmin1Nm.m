function angle = Getmin1Nm()

% Get 0Nm angle
% Peter Hordijk
% 2016/04/01
% This function opens data from Torque/ROM trial, extracts torque and angle data, 
% calculates the angles with 0 Nm torque and averages these angles

% close all
[filename, pathname] = uigetfile('C:\Robin_GUI21-05\Data\Protocols\Achilles_RobUS\');
% [filename, pathname] = uigetfile('C:\Robin_GUI21-05\Data\Protocols\Achilles_RobUS\010416\A1_TorqueROM\');
Achdata = load([pathname,filename]);

Achdata = Achdata.OutputData.AchData;
time      = Achdata(:,1);
torque    = Achdata(:,10);
% f_co = 10;
% fs = length(time)/time(end)
% [B,A]  = butter(3,f_co*2/fs,'low');
% torque    = filtfilt(B,A,torque);
angle     = Achdata(:,6);

figure(78)
subplot(3,1,1)
plot(time, (torque))
xlabel('Time [s]')
ylabel('Torque [Nm]')
subplot(3,1,2)
plot(time, angle)
xlabel('Time [s]')
ylabel('angle [deg]')
subplot(3,1,3)
m = 1;
n = length(time);
plot(angle(m:n),(torque(m:n)))
hold on
xlabel('angle [rad]')
ylabel('Torque [Nm]')

% [e,~] = find(torque == min(abs(torque)));
% angle_0Nm = angle(e);
% angle = min(angle_0Nm);
[~, It1] = max(abs(torque(1:ceil(length(torque)/2))));
[~, It2] = max(abs(torque(ceil(length(torque)/2)+1:length(torque)))); It2 = It2+ceil(length(torque)/2)+1;
torqueN = torque(It1:It2); angleN = angle(It1:It2);
P = POLYFIT(angleN,torqueN,5);
anglex=angle(It1:1:It2);
torquey= polyval(P,anglex);
figure, plot(angleN,torqueN)
hold on, plot(anglex,torquey,'-r');

IDX = KNNSEARCH(torquey,1);
angle = anglex(IDX);

end