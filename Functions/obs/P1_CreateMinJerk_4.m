function [Y, tv] = P1_CreateMinJerk_4( signalpara  )
% Creates a position profile with minimal jerk and adjustable maximum
% velocity as well as adjustable start and end position

% run Parameters % Contains adjustable parameters


% par.T0     = 0;
% % par.T1     = 0.667492058377475; % Time to maximum velocity
% par.T1     = 0.2;
% par.T2     = par.T1; % TIme from maximum velocity to end position
% par.T3     = 10.901278889433078; % Wait time
% par.xstart = 0;
% par.xend   = 1.1650;  % End position [rad]
% par.vmax   = 210/180*2*pi; % Maximum velocity
% T0     = par.T0;     % Time to start
% T1     = par.T1;     % Time to maximum velocity
% T2     = par.T2;     % TIme from maximum velocity to end position
% T3     = par.T3;     % Wait time
% xstart = par.xstart; % Starting position [deg]
% xend   = par.xend;   % End position [deg]
% vmax   = par.vmax;   % Maximum velocity
xmax = 0.226812000000000;
xmin = -0.579001000000000;
xstart = mean([xmax xmin]);
xstart = 0;
xstart = signalpara.value;
amp = ((abs(xmax)+abs(xmin))/2)*0.5;
xmax  = xstart+amp;
xmin  = xstart-amp;
T0 =  0;
T1 = 1;
T1b = 1.0;
T2 = 0.218;
T3 = T2;
T4 = T2;
T5 = 2;
T6 = 1;
vmax = 150; % deg
vmax   = vmax/180*2*pi; % rad/s

%% Parameters
x0   = xstart; %x0 [deg]
x0d  = 0;      %v0 [deg/s]
x0dd = 0;      %a0 [deg/s^2]
x1   = xmax;  %x1 [deg]
x1d  = 0;   %v1 
x1dd = 0;      %a1 [deg/s^2]
x2   = xstart;   %x2 [deg]
x2d  = -vmax;      %v2 [deg/s]
x2dd = 0;      %a2 [deg/s^2]
x3   = xmin;   %x2 [deg]
x3d  = 0;      %v2 [deg/s]
x3dd = 0;      %a2 [deg/s^2]


%% Time
fs   = 2048;
ts   = 1/fs;
tv   = T0:ts:2*(T1+T2)+T0+T3;
tva   = 0:ts:T1;
tvb   = 0:ts:T2;

%% 1 Calculate parameters
a = zeros(6,1);
a(1) = x0;
a(2) = x0d;
a(3) = x0dd/2;
x   = x1;
xd  = x1d;
xdd = x1dd;
T = T1;
a(4:6,1)= [T^3 T^4 T^5; 3*T^2 4*T^3 5*T^4; 6*T 12*T^2 20* T^3]\...
    [ x-a(1)-a(2)*T-a(3)*T^2; xd-a(2)-2*a(3)*T;
xdd - 2*a(3)];

%% 1 Create 6th order position singal + vel + acc + jerk
tv = 0:ts:T;
Y1 = a(1)*tv.^0 + a(2)*tv.^1 + a(3)*tv.^2 + a(4)*tv.^3 + a(5)*tv.^4 + a(6)*tv.^5;
% figure(8)
% plot(tv,Y1)

%% 2 Calculate parameters
a = zeros(6,1);
a(1) = x1;
a(2) = x1d;
a(3) = x1dd;
x   = x2;
xd  = x2d;
xdd = x2dd;
T = T2;
a(4:6,1)= [T^3 T^4 T^5; 3*T^2 4*T^3 5*T^4; 6*T 12*T^2 20* T^3]\...
    [ x-a(1)-a(2)*T-a(3)*T^2; xd-a(2)-2*a(3)*T;
xdd - 2*a(3)];

%% 2 Create 6th order position singal + vel + acc + jerk
tv = 0:ts:T;
Y2 = a(1)*tv.^0 + a(2)*tv.^1 + a(3)*tv.^2 + a(4)*tv.^3 + a(5)*tv.^4 + a(6)*tv.^5;
% figure(8)
% plot(tv,Y2)

%% 3 Calculate parameters
a = zeros(6,1);
a(1) = x2;
a(2) = x2d;
a(3) = x2dd;
x   = x3;
xd  = x3d;
xdd = x3dd;
T = T3;
a(4:6,1)= [T^3 T^4 T^5; 3*T^2 4*T^3 5*T^4; 6*T 12*T^2 20* T^3]\...
    [ x-a(1)-a(2)*T-a(3)*T^2; xd-a(2)-2*a(3)*T;
xdd - 2*a(3)];

%% 3 Create 6th order position singal + vel + acc + jerk
tv = 0:ts:T;
Y3 = a(1)*tv.^0 + a(2)*tv.^1 + a(3)*tv.^2 + a(4)*tv.^3 + a(5)*tv.^4 + a(6)*tv.^5;
figure(8)
plot(tv,Y3)

% Y3 = -fliplr(Y2)-(xmax-xstart);
figure(8)
plot(tv,Y3)
tv = 0:ts:(T1+T1b+T2*4+T5+T6);

Y4 = fliplr(Y3);
Y5 = fliplr(Y2);
Y  = -[Y1(2:end) Y1(end)*ones(1,T1b*fs) Y2(1:end) Y3(2:end) ...
    Y3(end)*ones(1,T5*fs) Y4(2:end) Y5(2:end) Y5(end)*ones(1,T6*fs)];
tv = linspace(0,T1+T1b+T2*4+T5+T6,length(Y))
clear x0 x1 x2 x3 x0d x1d x2d x3d x0dd x1dd x2dd x3dd T0 T1 T1b T2 T3 T4 T5 T6tva tvb Y1 Y2 Y3 Y4 Y5 
subplot(3,1,1)
plot(tv,Y)

end