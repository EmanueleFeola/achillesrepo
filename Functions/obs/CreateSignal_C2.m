function Multisine = CreateSignal_C2(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,It,Bt,Kt,signaltype)
   %% 
    N=T*fs;
    ExtraTime=2;
    t=(0:N-1)'/fs;
    dt=1/fs;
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
    f2=10; % cut-off power
    f3=signalfreqs(2); % max frequency with power
    fpower=(f1:deltafreq:f3)';

   if signaltype==1;
        z=.5*sqrt(2);
        wn=f2*2*pi;
        H=tf(wn^2,[1 2*z*wn wn^2]);
        frH=1./squeeze(freqresp(H,fpower*2*pi));      
        apower=frH.*exp(2*pi*1j*rand(size(fpower)));
    else 
        apower=exp(2*pi*1j*rand(size(fpower)));
    end 
%%
    Ie=It(1);Be=Bt(1);Ke=Kt(1);
    
    fpower=(f1:deltafreq:f3)';
    randphase=exp(2*pi*1j*rand(size(fpower)));
    apower1=randphase;
  
    sigt1 = cosbu(msinprep(fpower,apower1, N, fs),t,2);   % Make the time-domain signal from the complex amplitude vector.
    sigt1=signalgain*sigt1/max(abs(sigt1));
    load_system('C2siggen')
    set_param('C2siggen/invIe','gain',num2str(1/Ie))
    set_param('C2siggen/Be','gain',num2str(Be))
    set_param('C2siggen/Ke','gain',num2str(Ke))
    set_param('C2siggen/To Workspace','Sample Time',num2str(dt))
%     evalin('base','simin.time=t')
%     evalin('base','simin.signals.values=[It Bt Kt sigt1]')
    simin.time=t;
    simin.signals.values=[It Bt Kt sigt1];
    assignin('base','simin',simin)
    ModOutput=sim('C2siggen','Stop time',num2str(T+ExtraTime-dt));
    simout=get(ModOutput,'simout');
    Vsigt3=simout.signals.values;
    close_system('C2siggen')
%     Multisine=mean(chirpminmax)+2*cosbu(ChirpSig+signalgain*[sigtVN;sigtVN(1:ExtraTime*fs)],te,1);

%     Multisine=mean(chirpminmax)+cosbu(ChirpSig+signalgain*[sigtN;sigtN(1:ExtraTime*fs)],te,1);
%     figure(4)
%     subplot(211)
%     plot(t,sigt1,te,Vsigt3,'m--')
%     xlim([0 T+ExtraTime])
%     subplot(212)
%     plot(t,Bt), hold on
%     xlim([0 T+ExtraTime])
    Multisine=Vsigt3;
%     loglog(fv,abs(fft(Vsigt1)),'r',fv,abs(fft(Vsigt2)),'k')
%     subplot(313)
%     plot(t,Vsigt1,'r',t,Vsigt2,'k')

%     figure(4)
%     subplot(311)
%     plot(t,sigt1,t,sigt2,t,Vsigt3,'m--')
%     subplot(312)
%     loglog(fv,abs(fft(sigt1)),fv,abs(fft(sigt2))), hold on
%     loglog(fv,abs(fft(Vsigt1)),'r',fv,abs(fft(Vsigt2)),'k')
%     subplot(313)
%     plot(t,Vsigt1,'r',t,Vsigt2,'k')
%     figure(5)
%     plot(te,Multisine,te,MultisineV)
% 
end
