% Created by:    P. Hordijk (TUD)
% Created:      February 2016
% Last changed: February 5th 2016

function [Y, tv] = R_Quadratic_Asym( signalpara, vmax, acc1, acc2, os, yslope, ysloper)
% Creates a position profile adjustable maximum
% velocity as well as adjustable start and end position
% it is a smooth trajectory by means of a quadratic function
% with old profiles vmsx occured at half the ROM
% sometimes it is desired to shift this position so it doesn't occur at
% slack length.
% an extra part is added before the 'actual' profile too shift it.
%
% Also, now it is possible to make the profile asymmetrical. This means
% that the decelleration can be higher than the desired acceleration. 
% This allows for a smaller minimum ROM.
% acc1 represents the acceleration, acc2 the decelleration.

%% Input
step = signalpara.step;
% step = 190/180*pi;
% vmax = 160;
% acc1 = 1000;
% acc2 = 1000;
% yslope = 10;
% os = 0;

%%
ROM = step;
yslope1 = yslope; % number of degrees ar constant velocity. if set zero, the theorerical vmax will not be achieved
yslope1 = yslope1/180*pi;
yslope2  = ysloper;
yslope2  = yslope2/180*pi;

T3 = 1; % T at the end
% T4 = 1; % Twait for quad part %%%%%%%%%%%%%%%%%%%
T4 = 1; %0.5; % Twait for quad part


vmax   = vmax/180*pi; % rad/s
fs = 2048;
ts = 1/fs;

%% Quadratic function
acc1 = acc1/180*pi; % [rad/s^2]
a = acc1/2;
b = vmax;
Tslope1 = yslope1/b;
t1 = vmax/(2*a);
c  = a*t1^2-b*t1;
t2 = t1 + Tslope1;
tv = 0:ts:t2;
y1 = zeros(1,length(tv));
for i = 1:length(tv)
    if tv(i) > t1;
        y1(i) = b*tv(i)+ c; % constant velocity part
    else
        y1(i) = a*tv(i)^2; % acceleratiing part
    end
end
clear tv
%% Return
acc2 = acc2/180*pi; % [rad/s^2]
a = acc2/2;
b = vmax;
Tslope2 = yslope2/b;
t3 = vmax/(2*a);
c  = a*t3^2-b*t3;
t4 = t3 + Tslope2;
tv = 0:ts:t4;
y2 = zeros(1,length(tv));
for i = 1:length(tv)
    if tv(i) > t3;
        y2(i) = b*tv(i)+ c; % constant velocity part
    else
        y2(i) = a*tv(i)^2; % acceleratiing part
    end
end
clear tv
%%
% figure(122); plot(diff(y1)); hold on; plot(diff(y2+1))
Y = [y1 -fliplr(y2(1:(end-1))-y1(end)-y2(end))];
% figure(123); plot(diff(diff(Y)))
% y4 = [y ones(1,(T3/ts+1))*y(end)];
% y = [y fliplr(y(1:(end-1)))];
% tv = 0:ts:2*(2*t2+T3);
% figure(5); plot(diff(y))
% max(y)*180/pi
% yrest = ROM-max(Y)-os;
yrest = signalpara.initialangle;
% yrest = 0; %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
max(Y)
%% Check
if yrest <0 %% if ROM too small show error and give empty trajectory
    Y = 0;
    tv = 0;
    errordlg('ROM too small to perform trial')

else
    %%  make 'slack' part of trajectory
    d = 10;      % velocity first part [deg/s]
    d = d/180*pi; % velocity first part [rad/s]
    trest = yrest/d;
    tstart = signalpara.initialcond/d;
    tv0 = tstart:ts:trest;
    y0 = d*tv0;
    Y = -[y0 ones(1,T4/ts)*y0(end) Y+y0(end)];
    Y =  [Y ones(1,T3/ts)*Y(end)];
%     figure(11); plot(Y)
    
    % tv = 0:ts:(2*(2*t2+T3)+trest+T4);
    tend = (length(Y)-1)/fs;
    tv = linspace(0,tend,length(Y)); %0:ts:tend;
%      figure(6)
%     plot(tv,Y)
end

end