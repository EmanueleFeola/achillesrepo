% Created by:    Peter Hordijk (TU Delft)
% Created:       November 2015
% Last changed:  March 8th 2016

function [Y, tv] = R_Quadratic( signalpara, vmax, maxacc  )
% Creates a position profile adjustable maximum
% velocity as well as adjustable start and end position
% it is a smooth trajectory by means of a quadratic function


%% Input
step = signalpara.step;
T2 = 2;
T3 = 2;
Tend = 2;
vmax   = vmax/180*pi; % rad/s
fs = 2048;
ts = 1/fs;

%% Quadratic function
maxacc = maxacc/180*pi; % [rad/s^2]
a = maxacc/2;
c = vmax;

%% Quadratic part
tva = 0:ts:vmax/(2*a);
Ya = a.*tva.^2;

%% Linear part
if (step-2*Ya(end))< 0
    tv = 0;
    Y = 0;
    errordlg('ROM too small to perform trial')
else
    tv2 = 0:ts:(step-2*Ya(end))/c;
    Yb = c.*tv2+Ya(end);
    tv2 = tv2+tva(end);
    
    %% Quadratic part
    tv3 = tva+tv2(end);
    Yc = -fliplr(Ya)+Yb(end)+Ya(end);
    
    %% Complete ramp
    tvb = [tva  tv2 tv3];
    Y2 = [Ya Yb Yc];
    
    %% Smooth ramp hold & return
    T4 = tvb(end)+ts;
    Y2 = Y2(2:end);
    Y = -[Y2 ones(1,T3/ts-ts)*Y2(end)];
    tv = ts:ts:length(Y)/fs;
end
end