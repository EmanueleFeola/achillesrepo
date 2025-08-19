function [T,X]=fcnsteptraj(nsteps,t,tstep)
    dt=t(2)-t(1);
%     fs=1/dt;
    % fs=2048;
    % t=0:1/fs:1;
    % nsteps=10;
    % A=zeros(size(t));
    % A(1)=-20;
    % A(200)=20;
    A1=imread('gaitangleE.png');
    T1=imread('gaittorqueE.png');
    % subplot(211)
    % image(linspace(-7,105,size(A1,2)),linspace(-35,125,size(A1,1)),A1)
    % subplot(212)
    % image(linspace(-10,105,size(T1,2)),linspace(-175,200,size(T1,1)),T1)
    % 
    %% find torque and angle from images
    % cut from image
    IA1=49;IA2=721;
    A2=A1(1:100,IA1:IA2,1);
    IT1=78;IT2=746;
    T2=T1(1:200,IT1:IT2,1);

    % find lines from color values
    [E,IA]=min(A2);
    [E,IT]=min(T2);
    % smooth and scale
    IAf=scalearb(-smooth(IA,21),-10,20);
    ITf=scalearb(-smooth(IT,21),-20,100);

    % correct for begin/end not equal
    IAf=IAf-linspace(0,IAf(end)-IAf(1),length(IAf))';
    ITf=ITf-linspace(0,ITf(end)-ITf(1),length(ITf))';

    % set zero value
    IAf=IAf-IAf(155);
    ITf=ITf-ITf(1);
%     nsteps=2;

    %% resample to 2048 Hz.
%     tstep=1.1;
%     tA=linspace(0,tstep,length(IAf));
%     tT=linspace(0,tstep,length(ITf));
%     fs=50;
    t2=0:dt:tstep-dt;
    IAfdum=[IAf;IAf(end)]/180*pi;
    ITfdum=[ITf;ITf(end)];
    At=zeros(size(t2));
    Tt=At;
    for ii=1:length(t2);
        idxA=ii/length(t2)*(length(IAf)-1);
        At(ii)=IAfdum(floor(idxA+1))+(idxA+1-floor(idxA+1))*(IAfdum(floor(idxA+2))-IAfdum(floor(idxA+1)));
        idxT=ii/length(t2)*(length(ITf)-1);
        Tt(ii)=ITfdum(floor(idxT+1))+(idxT+1-floor(idxT+1))*(ITfdum(floor(idxT+2))-ITfdum(floor(idxT+1)));
    end

    %% Inertia and stiffness...
% 
%     Kt=Tt./At;
%     It=Tt./gradient(gradient(At,dt),dt);

%     figure(4)
%     subplot(411)
%     plot(tA,IAf,t,At)
%     subplot(412)
%     plot(tT,ITf,t,Tt)
%     subplot(413)
%     plot(t,Kt)
%     subplot(414)
%     plot(t,It)

    %% create number of steps
    T0=reshape(Tt'*ones(1,nsteps),1,nsteps*length(Tt))';
    X0=reshape(At'*ones(1,nsteps),1,nsteps*length(At))';
    T=[T0;ones(length(t)-length(T0),1)*T0(end)];
    X=[X0;ones(length(t)-length(X0),1)*X0(end)];
    % fill rest of time vector with zeros
    
    % ITfs=reshape(ITf*ones(1,nsteps),1,nsteps*length(ITf));
    % IAfs=reshape(IAf*ones(1,nsteps),1,nsteps*length(IAf));
    % resample to 2048 Hz and cycle time
%     ts=1;
    % Trs=interp(ITfs,2*length(IAf));
    % Ars=interp(IAfs,2*length(ITf));

    %% plot
%     figure(2)
%     subplot(411);
%     image(A2);
%     hold on
%     subplot(412);
%     plot(IAfs)
%     % xlim([0 IA2-IA1])
%     subplot(413)
%     image(T2)
%     subplot(414)
%     plot(ITfs)
%     % xlim([0 IT2-IT1])

    % figure(3)
    % subplot(411)
    % plot(Ars)
    % subplot(412)
    % plot(Trs)

