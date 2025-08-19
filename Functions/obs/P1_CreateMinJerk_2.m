function [Y, tv] = P1_CreateMinJerk_2(  )
% Creates a position profile with minimal jerk and adjustable maximum
% velocity as well as adjustable start and end position

% run Parameters % Contains adjustable parameters
% clear all; close all; clc
% 0.226812000000000
% -0.579001000000000
par.T0     = 0;
% par.T1     = 0.667492058377475; % Time to maximum velocity
par.T1     = 0.2;
par.T2     = par.T1; % TIme from maximum velocity to end position
par.T3     = 10.901278889433078; % Wait time
par.xstart = 0;
par.xend   = 0.3;%1.1650;  % End position [rad]
par.vmax   = 210/180*2*pi; % Maximum velocity
T0     = par.T0;     % Time to start
T1     = par.T1;     % Time to maximum velocity
T2     = par.T2;     % TIme from maximum velocity to end position
T3     = par.T3;     % Wait time
xstart = par.xstart; % Starting position [deg]
xend   = par.xend;   % End position [deg]
vmax   = par.vmax;   % Maximum velocity


%% Parameters
x0   = xstart; %x0 [deg]
x0d  = 0;      %v0 [deg/s]
x0dd = 0;      %a0 [deg/s^2]
x1   = xstart+T1/(T1+T2)*(xend-xstart);  %x1 [deg]
x1d  = vmax;   %v1 [deg/s]
x1dd = 0;      %a1 [deg/s^2]
x2   = xend;   %x2 [deg]
x2d  = 0;      %v2 [deg/s]
x2dd = 0;      %a2 [deg/s^2]

%% Time
fs   = 2048;
ts   = 1/fs;
tv   = T0:ts:2*(T1+T2)+T0+T3;
tva   = 0:ts:T1;
tvb   = 0:ts:T2;

%% Calculate parameters
a = zeros(6,1);
a(1) = x0;
a(2) = x0d;
a(3) = x0dd/2;
a(4:6,1)= [T1^3 T1^4 T1^5; 3*T1^2 4*T1^3 5*T1^4; 6*T1 12*T1^2 20* T1^3]\...
    [ x1-a(1)-a(2)*T1-a(3)*T1^2; x1d-a(2)-2*a(3)*T1;
x1dd - 2*a(3)];

%% Create 6th order position singal + vel + acc + jerk
Y1a = a(1)*tva.^0 + a(2)*tva.^1 + a(3)*tva.^2 + a(4)*tva.^3 + a(5)*tva.^4 + a(6)*tva.^5;

%% Calculate parameters
a = zeros(6,1);
a(1) = x1;
a(2) = x1d;
a(3) = x1dd/2;
a(4:6,1)= [T2^3 T2^4 T2^5; 3*T2^2 4*T2^3 5*T2^4; 6*T2 12*T2^2 20* T2^3]\...
    [ x2-a(1)-a(2)*T2-a(3)*T2^2; x2d-a(2)-2*a(3)*T2;
x2dd - 2*a(3)];

%% Create 5th order position singal + vel + acc + jerk
Y1b = a(1)*tvb.^0 + a(2)*tvb.^1 + a(3)*tvb.^2 + a(4)*tvb.^3 + a(5)*tvb.^4 + a(6)*tvb.^5;


%% Combine first and second half
Y1 = [Y1a Y1b(1:end)];
% Y1 = [Y1a];
% Y = [Y1, Y1(end)*ones(1,T3*fs-1), fliplr(Y1)];
Y = Y1;
tv = ts:ts:T1+T2+T0;
tv = 0:ts:1*(T1+T2);
% tv = 0:ts:T1;
% figure(7)
% plot(tv, Y)
Y = Y;
end

