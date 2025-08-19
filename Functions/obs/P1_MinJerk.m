% Created by:    P. Hordijk (TUD)
% Created:      November 2015
% Last changed: November 18th 2015

function [Y, tv] = P1_MinJerk( signalpara  )
% Creates a position profile with minimal jerk and adjustable maximum
% velocity as well as adjustable start and end position

%% Input
% vmax  = 210; % deg/s
% xmax = -1.799921000000000;
% xmin = 1.432455707480057;
% vmax = abs(signalpara.ydotreturn); % [rad/s]
vmax = vmax*180/pi; % [deg/s]

%%
% 
% step = 0.5*step;
% step = 3.2;
% xmin = -0.0669;
% xmax =  -1.1420;
% step = abs(xmax-xmin)
% step = signalpara.step;

vmax  = vmax/180*pi; % [rad/s]

%% Time
fs   = 2048;
ts   = 1/fs;
Twait = 2; %+rand(1)*3.5;
Tend = 2;
Topt  = 15/8*step/vmax; % calculates the function time leading to a max slope of vmax

%% Parameters
x1   = 0;  %x1 [deg]
x1d  = 0;   %v1 
x1dd = 0;      %a1 [deg/s^2]
x2   = step;
x2d  = 0;
x2dd = 0;

%% Calculate parameters
a = zeros(6,1);
a(1) = x1;
a(2) = x1d;
a(3) = x1dd;
x   = x2;
xd  = x2d;
xdd = x2dd;
T = Topt; 
a(4:6,1)= [T^3 T^4 T^5; 3*T^2 4*T^3 5*T^4; 6*T 12*T^2 20* T^3]\...
    [ x-a(1)-a(2)*T-a(3)*T^2; xd-a(2)-2*a(3)*T;
xdd - 2*a(3)];

%% Create 6th order position singal + vel + acc + jerk
tv = 0:ts:T;
Y2 = a(1)*tv.^0 + a(2)*tv.^1 + a(3)*tv.^2 + a(4)*tv.^3 + a(5)*tv.^4 + a(6)*tv.^5;
Y2d = a(2)*tv.^0 + 2*a(3)*tv.^1 + 3*a(4)*tv.^2 + 4*a(5)*tv.^3 + 5*a(6)*tv.^4;
Y2dd = 2*a(3)*tv.^0 + 6*a(4)*tv.^1 + 12*a(5)*tv.^2 + 20*a(6)*tv.^3;

%% Output
vmax  = max(abs(Y2d))*180/pi;
accmax = max(abs(Y2dd))*180/pi

%% Smooth ramp hold & return
% tv = 0:ts:(Topt+Twait+Topt+Tend);

% Y2 = Y2(2:end);                  % uncomment below for return and remove '];'
Y = -[Y2 ones(1,Twait/ts)*Y2(end)];% fliplr(Y2) ones(1,Tend/ts)*0];
tv = ts:ts:length(Y)/fs;
% figure(5); 
% subplot(3,1,1)
% plot(tv,Y2*180/pi)
% hold on;
% ylabel('Position [deg]')
% subplot(3,1,2)
% plot(tv,Y2d*180/pi)
% hold on;
% ylabel('Velocity [deg/s]')
% subplot(3,1,3)
% plot(tv,Y2dd*180/pi)
% hold on;
% ylabel('Acceleration [deg/s^2]')
% xlabel('Time [s]')

end