% Created by:    P. Hordijk (TUD)
% Created:      January 2016
% Last changed: January 25th 2016

function [Y, tv] = R_Quadratic2( signalpara, vmax, maxacc  )
% Creates a position profile adjustable maximum
% velocity as well as adjustable start and end position
% it is a smooth trajectory by means of a quadratic function
% with old profiles vmsx occured at half the ROM
% sometimes it is desired to shift this position so it doesn't occur at
% slack length.
% an extra part is added before the 'actual' profile too shift it.

%% Input
step = signalpara.step;

%%
ROM = step;
yslope = 15; % number of degrees ar constant velocity. if set zero, the theorerical vmax will not be achieved
yslope = yslope/180*pi;

T3 = 1; % Twait for return
T4 = 1; % Twait for quad part


vmax   = vmax/180*pi; % rad/s
fs = 2048;
ts = 1/fs;

%% Quadratic function
maxacc = maxacc/180*pi; % [rad/s^2]
a = maxacc/2;
b = vmax;
Tslope = yslope/b;
t1 = vmax/(2*a);
c  = a*t1^2-b*t1;
t2 = t1 + Tslope;
tv = 0:ts:t2;
y = zeros(1,length(tv));
for i = 1:length(tv)
    if tv(i) > t1;
        y(i) = b*tv(i)+ c; % constant velocity part
    else
        y(i) = a*tv(i)^2; % acceleratiing part
    end
end

y = [y -fliplr(y(1:(end-1))-2*y(end))];
y = [y ones(1,(T3/ts+1))*y(end)];
% y = [y fliplr(y(1:(end-1)))];
% tv = 0:ts:2*(2*t2+T3);
% figure(5); plot(tv,y);
max(y)*180/pi
yrest = ROM-max(y);
if yrest <0 %% if ROM too small show error and give empty trajectory
    Y = 0;
    tv = 0;
    errordlg('ROM to small to perform trial')
else
    %%  make 'slack' part of trajectory
    d = 100;      % velocity first part [deg/s]
    d = d/180*pi; % velocity first part [rad/s]
    trest = yrest/d;
    tv0 = 0:ts:trest;
    y0 = d*tv0;
    Y = -[y0 ones(1,T4/ts)*y0(end) y+y0(end)];
    %     Y =  [Y ones(1,T5/ts)*Y(end)];
    
    % tv = 0:ts:(2*(2*t2+T3)+trest+T4);
    tend = (length(Y)-1)/fs;
    tv = linspace(0,tend,length(Y)); %0:ts:tend;
    figure(6)
    plot(tv,Y)
end
end