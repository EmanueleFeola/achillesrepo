function Multisine = CreateSignal_AB(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,signaltype)
   %% 
    N=T*fs;
    ExtraTime=4;
    t=(0:N-1)'/fs;
    Ne=(T+ExtraTime)*fs;
    te=(0:Ne-1)'/fs;
    if 1/T>deltafreq
        deltafreq=1/T;
        disp('resolution adjusted to minimum:1/period')
    end
    dummys=.5*range(chirpminmax);
    ChirpSig=dummys*chirp(te,chirpfreqs(1),te(end),chirpfreqs(2),[],90);
    
    % reduced power amplitudes
    f1=signalfreqs(1); % minimum frequency with power
    f3=signalfreqs(2); % max frequency with power
    fpower=(f1:deltafreq:f3)';
    
    if signaltype==1;
        f2=10; % cut-off power
        z=.5*sqrt(2);
        wn=f2*2*pi;
        H=tf(wn^2,[1 2*z*wn wn^2]);
        frH=squeeze(freqresp(H,(f1:deltafreq:f3)*2*pi));      
        apower=frH.*exp(2*pi*1j*rand(size(fpower)));
    elseif signaltype==2
        f2=5; % cut-off power
        z=.5*sqrt(2);
        wn=f2*2*pi;
        H=tf(wn^2,[1 2*z*wn wn^2]);
        frH=squeeze(freqresp(H,(f1:deltafreq:f3)*2*pi));      
        apower=frH.*exp(2*pi*1j*rand(size(fpower)));
    else 
        apower=exp(2*pi*1j*rand(size(fpower)));
    end
    sigt = msinprep(fpower,apower, N, fs);   % Make the time-domain signal from the complex amplitude vector.
    sigtN = sigt/max(abs(sigt));       % Scale signal B to max 1
    fader=cosbu(ones(size(ChirpSig)),te,2);
    fader(1:3)=0;fader(end-2:end)=0;
    Multisine=mean(chirpminmax)+fader.*(ChirpSig+signalgain*[sigtN;sigtN(1:ExtraTime*fs)]);
%     Multisine(1:3)=mean(chirpminmax);Multisine(end-2:end)=mean(chirpminmax);
%     figure(5)
%     plot(te,Multisine)
% 
end
