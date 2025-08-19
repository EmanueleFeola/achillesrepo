function [ v, a, v_US, a_US, ar, os, ys, ysr] = RobUS_Parameters( signalpara )
% these parameters will determine the psoition profiles 

%% velocities and accelerations
step = signalpara.step*180/pi
v(1) = 129;    % [deg/s]
v(2) = 121;    % [deg/s]
v(3) = 159;    % [deg/s]
v(4) = 107;     % [deg/s]
v(5) = 180;    % [deg/s]
v_US = 10;   % [deg/s]

a(1) = 321;    % [deg/s^2]
a(2) = 710;    % [deg/s^2]
a(3) = 1050;    % [deg/s^2]
a(4) = 700;    % [deg/s^2]
a(5) = 630;    % [deg/s^2]
ar(1) = 1780;  % [deg/s^2]
ar(2) = 1690;  % [deg/s^2]
ar(3) = 1780;  % [deg/s^2]
ar(4) = 2000;  % [deg/s^2]
ar(5) = 1080;  % [deg/s^2]
a_US = 200;  % [deg/s^2]

%% Offset
os(1) = 1.173199447;
os(2) = 7.682;
os(3) = 12.68392155;
os(4) = 12.8051;
os(5) = 0;
os = os/180*pi;

%% Profile parameters (constant velocity range)
ys(1) = 0;
ys(2) = 8.5;
ys(3) = 0;
ys(4) = 0;
ys(5) = 0;

ysr(1) = 0;
ysr(2) = 1;
ysr(3) = 0;
ysr(4) = 0;
ysr(5) = 0;
% 
% v = [v1 v2 v3 v4 v5];
% a = [a1 a2 a3 a4 a5];
% os = [os1 os2 os3 os4 os5];
% ys = [ys1 ys2 ys3 ys4 ys5];

end

%  9.2623
% 
% 19.3543-ans
% 
% ans =
% 
%    10.0920

% 102.4269-92.6102=9.8167

% 102.4464-92.6102=9.8362
