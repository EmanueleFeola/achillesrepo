function Multisine = nssiggenmsrp(T,fs,beginfreq,frp,endfreq,nfp,nrp,n,Tgain,msgain,Rgain,crested)
%% Multisine = nssiggenmsrp(T,fs,nfp,nrp,n,Tgain,msgain,frp,Rgain,crested)
% T = signal period
% fs = sampling frequency
% beginfreq = lowest frequency
% frp = reduced power frequency
% endfreq = highest frequency
% nfp = number of full power frequencies*
% nrp = number of redeuced power frequencies**
% n = signal triangles
% Tgain = amplitude of triangles
% msgain = amplitude of multisine
% Rgain = reduction gain for reduced power frequencies
% 
% * = linear scaled with maximum resolution of 0.1
% ** = logaritmic scaled with maximum resolution of 0.1

%% Function debugg settings
% clear all
% close all
% clc
% T = 60;
% fs = 2048;
% n=0;% number of triangles 
% dt = 1/fs;
% endfreq=20;
% beginfreq = 0.4;
% frp = 1.2;
% t = (1:N)'*dt;
% Tgain =0;
% msgain = 150;
% crested = 0;
% Rgain = 0.8;
%% Function
lo=-1;  % Triangle low
up=1;   % Triangle high
N = T*fs;   % Number of samples

% Make frequency vector
freqslin = round(10*linspace(beginfreq,frp,nfp))'/10;
if size(unique(freqslin))~= size(freqslin)
    fprintf('-----ERROR-----\nmssiggenmsrp: Double values in the linear frequency vector, decrease nfp!')
end
freqslog = round(10*logspace(log(frp)/log(10),log(endfreq)/log(10),nrp)')/10;
if size(unique(freqslog))~=size(freqslog)
    fprintf('-----ERROR-----\nmssiggenmsrp: Double values in the logaritmic frequency vector, decrease nrp!')
end
freqs = [freqslin;freqslog(2:end)];                 % Multisine frequencies [Hz]

% Make triangles
y0=cumsum(round(rem(1:N,N/n)/max(rem(1:N,N/n)))-0.5);
ys=(y0-ones(size(y0))*diag(min(y0)))*diag(1./(max(y0)-min(y0)));
if n>0;
    ytri=lo+(up-lo)*ys;
    ytri=[ytri((N/(4*n))-1:end) ytri(1:(N/(4*n)-2))];
else
    ytri=zeros(size(ys));
end
[b,a]=butter(2,1/(fs/2));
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

Multisine=(Tgain*ytri+x').*fader';  % Include fader and triangles in signal

%% Function debugg plot settings
% X = fft(Multisine(2*fs:fs*(T+2)-1));
% Sxx = 1/N*real(conj(X).*X);
% 
% figure
% subplot(211)
% semilogx(1/T:1/T:fs,Sxx)
% xlim([0.1 30])
% subplot(212)
% plot(t,Multisine)

end
