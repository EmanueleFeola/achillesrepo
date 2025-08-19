function Multisine = nssiggenmslb(T,fs,freqs,n,Tgain,msgain)
%% insert signal Parameters
% T = 10;
% fs = 2048;
% endfreq = 20;
% amp = 1;
% n=5; 
lo=-1;
up=1;% number of triangles
% calculate other parameters
% dt = 1/fs; % sample frequency
N = T*fs;
% endfreq=freqs(2);
% beginfreq=freqs(1);
% t = (1:N)'*dt;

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
Tfade = 0.5;
Nfade = 2048*Tfade;
fader = [0;0;0;sigmf((0:Nfade)'/100,[Nfade/400 Nfade/200]);ones(N-Nfade-4,1)];
fader=fader.*flipud(fader);

% freqs = (beginfreq:1/T:endfreq)';                 % Multisine frequencies [Hz]

% make multisine signal
phase = 2*pi*rand(size(freqs));         % Make a random phase vector
amplitudes = ones(size(freqs));%0.5./freqs;                % Make an amplitude vector, all ones.
amp_complex = amplitudes.*exp(phase*1j);       % Make a single complex amplitude vector
X = amp_complex;%msinclip(freqs, amp_complex,[],'nograph');
x_normal = msinprep(freqs, X, N, fs);   % Make the time-domain signal from the complex amplitude vector.
x = x_normal/max(abs(x_normal));       % Scale signal B
% x = x.*fader;

Multisine=(Tgain*ytri+msgain*x').*fader';
% figure(1)
% plot(t,Multisine)
% 
end
