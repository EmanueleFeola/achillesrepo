function y=makeramp(fs,T,ta,vmax,pmax)
%%
% fs=2048;
% T=0.5;
% ta=0.01;
% vmax=2;
% pmax=0.15;

dt=1/fs;
na=round(ta*fs);
amax=vmax/(na/fs);

tr=(pmax-amax*ta^2+2*ta*vmax)/vmax;
nr=round(tr*fs);
if tr<2*ta;
    disp('boundaries not valid, ramp time smaller than 2*acceleration time')
end
if tr>T
   disp('boundaries not valid, ramp time larger than time vector')
end
t=0:1/fs:T;

ddy=zeros(size(t));
nm=round(length(t)/2);

ddy(nm-round(nr/2)+1:nm-round(nr/2)+na)=amax;
ddy(nm+round(nr/2)-na+1:nm+round(nr/2))=-amax;
dy=dt*cumsum(ddy);
y=dt*cumsum(dy);

% figure
% subplot(311)
% plot(t,ddy)
% subplot(312)
% plot(t,dy)
% subplot(313)
% plot(t,y)

