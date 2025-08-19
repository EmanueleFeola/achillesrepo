function y=sigdesms(T,fs,nswitch,msgain);
% T=100;
% fs=2048;
dt=1/fs;
nswitch=10;
fco1=1;
fco2=15;
t=0:dt:T-dt;
N=length(t);
fv2=0:2/T:fs-2/T;
makeplot=1;

[b3,a3]=butter(3,fco2*2/fs);


freqs1=[1/T:1/T:fco1];
freqs2=[fco1+1/T:1/T:fco2];
freqs=[freqs1 freqs2];
amps1=[ones(size(freqs1)) ones(size(freqs2))];
amps2=[ones(size(freqs1)) 0.15*ones(size(freqs2))];



% make multisine signal
phase = 2*pi*rand(size(freqs));         % Make a random phase vector
% amplitudes = amps1;
% amp_complex = amplitudes.*exp(phase*1j);       % Make a single complex amplitude vector
% X = amp_complex;%msinclip(freqs, amp_complex,[],'nograph');
x = msinprep(freqs, amps1.*exp(phase*1j), N, fs);   % Make the time-domain signal from the complex amplitude vector.
xr = msinprep(freqs, amps2.*exp(phase*1j), N, fs);   % Make the time-domain signal from the complex amplitude vector.

x = msgain*x/max(abs(x));       % Scale signal B
xr = msgain*xr/max(abs(xr));       % Scale signal B

idxa=[];
idxb=[];
dum=N/(2*nswitch);
for ii=1:2*nswitch
    idx=(ii-1)*dum+1:ii*dum;
    if rem(ii,2)==0;
        idxa=[idxa idx];
        y3(idxa)=x(idxa);
    else
        idxb=[idxb idx];
        y3(idxb)=xr(idxb);
    end
end

    y=filtfilt(b3,a3,y3);

if makeplot==1
%     figure
%     plot(t,x,t,xr)

    %% scale each segment


    % 
    figure
    % % subplot(411)
    % % plot(t,y0);
    % % subplot(412)
    % % plot(t,y1);
    subplot(211)
    plot(t,y3);
    subplot(212)
    loglog(fv2,abs(fft(y3(idxa))),fv2,abs(fft(y3(idxb))));
    % 

%     mean(y3(idxa).^2);
%     mean(y3(idxb).^2);
end