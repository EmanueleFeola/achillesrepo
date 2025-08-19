% function Multisine = nssiggenmsrp(T,fs,freqs,n,Tgain,msgain,frp,Rgain,crested)
% Signal Parameters
% T = signal period
% fs = sampling frequency
% freqs = vector with frequencies
% n = signal triangles
% Tgain = amplitude of triangles
% msgain = amplitude of multisine
% frp = reduced power frequency
% Rgain = reduction gain for reduced power frequencies
%%
clear all
close all
clc
T = 60;
fs = 2048;
n=0; 
lo=-1;
up=1;% number of triangles
N = (10+T)*fs;
dt = 1/fs;
endfreq=20;
beginfreq = 0.4;
frp = 1.2;
t = (1:N)'*dt;
freqslin = round(10*linspace(beginfreq,frp,9))'/10;
freqslog = round(10*logspace(log(frp)/log(10),log(endfreq)/log(10),44)')/10;
freqs = [freqslin;freqslog(2:end)];                 % Multisine frequencies [Hz]
Tgain =0;
msgain = 150;
crested = 0;

Rgain = 0.8;

%% Declare scope settings

% Make triangles
y0=cumsum(round(rem(1:N,N/n)/max(rem(1:N,N/n)))-0.5);
ys=(y0-ones(size(y0))*diag(min(y0)))*diag(1./(max(y0)-min(y0)));

if n>0;
    ytri=lo+(up-lo)*ys;
    ytri=[ytri((N/(4*n))-1:end) ytri(1:(N/(4*n)-2))];
else
    ytri=zeros(size(ys));
end
[b,a]=butter(2,1/1024);
ytri=filtfilt(b,a,ytri);

% Make fader
Tfade = 1;    % Fade period
Nfade = fs*Tfade; % Fade samples
fader = [0;0;0;sigmf((0:Nfade)'/100,[Nfade/400 Nfade/200]);ones(N-Nfade-4,1)];  % Fade vector
fader = fader.*flipud(fader); % Fade at begin and end of signal

% Make multisine signal
phase = 2*pi*rand(size(freqs));         % Make a random phase vector
amplitudes = [ones(size(freqs(freqs <= frp)));sqrt(Rgain)*ones(size(freqs(freqs > frp)))];                % Make an amplitude vector, all ones.
amp_complex = amplitudes.*exp(phase*1j);       % Make a single complex amplitude vector

% Crest signal if needed
if crested == 1
    X = msinclip(freqs, amp_complex,[],'nograph');
else
    X = amp_complex;
end

x_normal = msinprep(freqs, X, N, fs);   % Make the time-domain signal from the complex amplitude vector.
x = msgain*x_normal;       % Scale signal

Multisine=(Tgain*ytri+x').*fader';

X = fft(Multisine(2*fs:fs*(T+2)-1));
Sxx = 1/N*real(conj(X).*X);

figure
subplot(211)
semilogx(1/T:1/T:fs,Sxx)
xlim([0.1 30])
subplot(212)
plot(t,Multisine)

% end
