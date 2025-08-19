function Multisine = CreateSignal_A3(T,fs,freqs,n,trilo,triup,msgain)
    %% 
    N=T*fs;
    t=(0:N-1)'/fs;
    dummys=.5*(triup-trilo);
    ChirpSig=dummys*chirp(t,freqs(1),t(end),freqs(2));
    
    % reduced power amplitudes
    fco1=1;
    fco2=2;
    fco2=15;
    freqs1=fco1:1/T:fco2;
    freqs2=fco2+1/T:1/T:fco2;
    freqsv=[freqs1 freqs2];
    amps2=[ones(size(freqs1)) 0.15*ones(size(freqs2))];

   % fader
    Tfade = 2;
    dt=1/fs;
    tdum=[0 0 0:dt:Tfade Tfade Tfade];
    dum=cos(pi*tdum/Tfade);
    Nfade = length(dum);
    dum2=scalearb(dum,1,0);
    fader=[dum2 ones(1,N-2*Nfade) fliplr(dum2)]';

    % make multisine signal
    phase = 2*pi*rand(size(freqsv));         % Make a random phase vector
    % amplitudes = ones(size(freqsv));%0.5./freqs;                % Make an amplitude vector, all ones.
    % amp_complex = amplitudes.*exp(phase*1j);       % Make a single complex amplitude vector
    % X =amps2.*exp(phase*1j);%amp_complex;%
    X=amps2.*exp(phase*1j);%msinclip(freqsv, amps2.*exp(phase*1j),[],'nograph');
    x_normal = msinprep(freqsv, X, N, fs);   % Make the time-domain signal from the complex amplitude vector.
    x = x_normal/max(abs(x_normal));       % Scale signal B to max 1
    % x = x.*fader;

    Multisine=mean([triup trilo])+(ChirpSig+msgain*x).*fader;
%     figure(5)
%     plot(t,Multisine)
% 
end
