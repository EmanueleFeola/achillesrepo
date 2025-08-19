clear all
close all
clc
t=(0:0.01:10)';

Fmax=10;
Fmin=1;
dt=t(2)-t(1);
fs=1/dt;
T=t(end);
N=length(t);
freq=[1 5];

dummys=.5*(Fmax-Fmin);
zeroidx=fs;
fader=[linspace(0,1,zeroidx) ones(1,N-2*zeroidx) linspace(1,0,zeroidx)]';
TrajSig=dummys+dummys*fader.*chirp(t,freq(1),t(end),freq(2));

figure
plot(t,TrajSig)