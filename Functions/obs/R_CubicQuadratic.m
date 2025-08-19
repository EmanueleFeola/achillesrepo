% Created by:    P. Hordijk (TUD)
% Created:      November 2015
% Last changed: November 20th 2015

function [Y, tv] = R_CubicQuadratic( signalpara, vmax, maxacc  )
% Creates a position profile adjustable maximum
% velocity as well as adjustable start and end position
% it is a smooth trajectory by means of a quadratic function


%% Input
% signalpara.ydotreturn = 280/180*pi;
% vmax = abs(signalpara.ydotreturn)*180/pi;  % deg/s
% [v,a]=RobUS_Parameters();
% vmax = v(1);   % [deg/s]
% maxacc = a(1); % [deg/s^2]

%%
V   = 170;
A   = 700;
% ROM = 40;
Q = 0.1;
S = 1;
% P = ROM/2;
% ROM = 40/180*pi;
% step = signalpara.step;
% vmax   = vmax/180*pi; % rad/s
fs = 2000;
ts = 1/fs;

V   = V/180*pi;
A   = A/180*pi;
Q = Q/180*pi;
S = S/180*pi;

%% Quadratic function
% maxacc = maxacc/180*pi; % [rad/s^2]
% a = maxacc/2;
% c = vmax;

%% Quadratic part


t1 = sqrt(6*Q/A);
a  = A/(6*t1);
b  = A/2;
c  = 3*a*t1^2-2*b*t1;
d  = Q-b*t1^2-c*t1;
t2 = (V-c)/(2*b);
e  = V;
f  = b*t2^2+c*t2+d-e*t2;
t3 = (b*t2^2+c*t2+d+S-f)/e;

tv  = 0:ts:t3;
y   = zeros(1,length(tv));
dy  = y;
ddy = y;

for i = 1:length(tv)
    if tv(i) > t2
        y(i)   = e*tv(i)+f;
        dy(i)  = e;
        ddy(i) = 0;
    elseif tv(i) > t1
        y(i)   = b*tv(i)^2+c*tv(i)+d;
        dy(i)  = 2*b*tv(i)+c;
        ddy(i) = 2*b;
    else
        y(i)   = a*tv(i)^3;
        dy(i)  = 3*a*tv(i)^2;
        ddy(i) = 6*a*tv(i);
    end
end

figure(99)
subplot(3,1,1)
plot(tv,y)
ylabel('angle [deg]','Fontsize',14)
subplot(3,1,2)
plot(tv,dy)
ylabel('velocity [deg/s]','Fontsize',14)
subplot(3,1,3)
plot(tv,ddy)
ylabel('acceleration [deg/s^2]','Fontsize',14)

t4 = 1;
y = [y (-fliplr(y(2:end))+2*y(end)) ones(1,t4/ts)*2*y(end)];
y = [y fliplr(y(2:end)) zeros(1,t4/ts)];
t = 0:ts: (2*t3 + t4)*2;
% figure(8)
% plot(t,y)
Y = -y;
% tv = t;
% max(y)*180/pi
end