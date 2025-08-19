function TrajSig=MakeTrajTV(TypeTraj,Fmin,Fmax,freq,Nsteps,Nreps,UpDown,t)
%MakeTrajTV  Generates signals over time t between Fmin and Fmax for trajectories in time-variant robin
%trials
%
%      Y = MakeTrajTV(TypeTraj,Fmin,Fmax,freq,Nsteps,Nreps,UpDown,t)
%      TypeTraj= 'sine'
%      TypeTraj= 'random'
%      TypeTraj= 'stairs'
%      TypeTraj= 'triangle'
%      TypeTraj= 'chirp '
%      freq defines frequency in case of 'sine', cutoff in case of 'random'
%      noise (butterworth). For chirp signals supply two values:[low, high]
%      Nsteps defines number of stairs/triangles in 'stairs'/'triangles'
%      freq in case of stairs=cosine length in seconds
%      If UpDown=1 signal will go both up and down in case of 'stairs'
%      Nreps is number of repetitions

%       Author(s): S. van Eesbeek, 30-11-2010
%      
%% asjdfkl
% TypeTraj='stairs';
% Fmin=0;Fmax=1.4;freq=0.4;Nsteps=3;Nreps=1;UpDown=1;t=[0:0.004:40];
% 
dt=t(2)-t(1);
fs=1/dt;
T=t(end);
N=length(t);

switch lower(TypeTraj)
    case {'sine'}
        dummys=.5*(Fmax-Fmin);
        zeroidx=fs;
        Fend=Fmin+dummys+dummys*sin(2*pi*freq*t(end-2*zeroidx));
        TrajSig=[ones(zeroidx,1)*(Fmin+dummys);Fmin+dummys+dummys*sin(2*pi*freq*t(1:end-2*zeroidx));ones(zeroidx,1)*Fend];
    case {'chirp'}
         % fader
        Tfade = 2;
        dt=1/fs;
        tdum=[0 0 0:dt:Tfade Tfade Tfade];
        dum=cos(pi*tdum/Tfade);
        Nfade = length(dum);
        dum2=scalearb(dum,1,0);
        fader=[dum2 ones(1,N-2*Nfade) fliplr(dum2)]';
        
        dummys=.5*(Fmax-Fmin);
%         zeroidx=fs;
%         fader=[linspace(0,1,zeroidx) ones(1,N-2*zeroidx) linspace(1,0,zeroidx)]';
        TrajSig=mean([Fmax Fmin])+dummys*fader.*chirp(t,freq(1),t(end),freq(2),[],90);
    case {'random'}
        [bfil,afil]=butter(3,freq/(.5*fs));
        dummyn=randn(size(t));
        dummyn(1:round(fs))=0;dummyn(end-round(fs):end)=0;
        dummynf=filtfilt(bfil,afil,dummyn);
        TrajSig=Fmin+(Fmax-Fmin)*(dummynf-min(dummynf))/(max(dummynf)-min(dummynf));
    case {'stairs'}
        dummyval=linspace(Fmin,Fmax,Nsteps);
        Ffill=Fmax;
        if UpDown==1;
            Ffill=Fmin;
            dummyval=[dummyval fliplr(dummyval(1:end-1))];
            dum=diag(dummyval(1:end-1))*ones(length(dummyval)-1,Nreps);
            dummyval=[reshape(dum,numel(dum),1);dummyval(1)];
%             for ii=1:Nreps-1
%                 dummyval=[dummyval fliplr(dummyval(1:end-1))];
%             end
        end
        Nplat=length(dummyval);
        omn=2*pi*freq;
        dzeta=1;
        bfil=omn.^2;
        afil=[1 2*dzeta*omn omn.^2];
        H=tf(bfil,afil);
        Nratio=floor(N/Nplat);
        u=[reshape(ones(floor(Nratio),Nplat)*diag(dummyval),Nplat*floor(Nratio),1); Ffill*ones(rem(N,floor(N/Nratio)),1)];
%         [bfil,afil]=butter(3,freq/(.5*fs));
%         TrajSig=filtfilt(bfil,afil,[reshape(ones(round(N/Nsteps),Nsteps)*diag(dummyval),Nsteps*round(N/Nsteps),1); Fmax*ones(rem(N,round(N/Nsteps)),1)]);
        % cosine transitions
        for ii=1:length(dummyval)-1
            MeanDummy=(dummyval(ii+1)+dummyval(ii))/2;
            AmpDummy=dummyval(ii)-MeanDummy;
            dummyidx=(ii*Nratio-floor(.5*freq/dt)):(ii*Nratio+floor(.5*freq/dt))+1;
            u(dummyidx)=MeanDummy+AmpDummy-2*AmpDummy*(.5+.5*cos((0:-(freq/(length(dummyidx)-1)):-freq)*pi/freq+pi));
        end
        TrajSig=u;%lsim(H,u,t);
%         TrajSig(1:.5*floor(Nratio))=Fmin;
    case {'triangle'}
        % pad with zeros for 1(s)
        dummytidx=round(linspace(1,N-round(2*fs),Nsteps+1));
        udummy=zeros(N-round(2*fs),1);
        for ii=1:Nsteps
            udummy(dummytidx(ii):dummytidx(ii+1))=1-abs(-1+2*(0:(dummytidx(ii+1)-dummytidx(ii)))/(dummytidx(ii+1)-dummytidx(ii)));
        end
        u=[zeros(round(fs),1);udummy;zeros(round(fs),1)];
        omn=2*pi*freq;
        dzeta=1;
        bfil=omn.^2;
        afil=[1 2*dzeta*omn omn.^2];
        H=tf(bfil,afil);
        TrajSig=u;%lsim(H,u,t);
        TrajSig=Fmin+(Fmax-Fmin)*(TrajSig-min(TrajSig))/(max(TrajSig)-min(TrajSig));

end
    
% 
% figure
% plot(t,TrajSig)
% % % 


