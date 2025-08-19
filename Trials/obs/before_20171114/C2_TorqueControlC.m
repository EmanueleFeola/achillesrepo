function varargout=C2_TorqueControlC(varargin)
    global  Achilles Set Get Start Stop Create Remove

%% Common: List of Default settings
    if nargin==0
        TrialSettings.Description         = 'C2: Torque disturbance, varying inertia';
        TrialSettings.Inertia             = 0.1;
        TrialSettings.Be                  = 0.7;
        TrialSettings.Ke                  = 1;
        TrialSettings.Ks                  = 500;

        TrialSettings.SignalPeriod        = 80;
        TrialSettings.SignalFreqLo        = 1/8;
        TrialSettings.SignalFreqHi        = 15;
        TrialSettings.SignalFreqSpacing   = 1/8;
        TrialSettings.SignalMultiSineGain = 2;
        TrialSettings.SignalNTriangles    = 4;
        TrialSettings.SignalTriangleGain  = 0;
        TrialSettings.SignalType          = 0;

        TrialSettings.VisualCarWidth      = 0.125;
        TrialSettings.VisualCarLength     = 0.1;
        TrialSettings.VisualMaxTorque     = 10;
        % VisualSigMin and VisualSigMax are fractions of MVC values
        % (negative for plantar)
        TrialSettings.VisualSigMin        = -0.15;
        TrialSettings.VisualSigMax        = -0.15;

        TrialSettings.VisualHorizon       = 10;
        TrialSettings.VisualPast          = 2;
        TrialSettings.VisualType          = 'chirp';
        TrialSettings.VisualSineFreqLo    = 0.025;
        TrialSettings.VisualSineFreqHi    = 0.2;
        TrialSettings.VisualBufferSize    = 50;
        TrialSettings.EMG=1;

        varargout={TrialSettings};
    end
    if nargin==3
        TrialSettings=cell2mat(varargin(:,1));
        SessionSettings=cell2mat(varargin(:,2));
        GUISettings=cell2mat(varargin(:,3));
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,[TrialSettings.Description ' Started'])
        
        % load default values if ROM is not present
        if ~isfield(SessionSettings,'ROM');
            ws=Get('workspace');
            curpos=0.4;%Get('measpos');
            SessionSettings.ROM(1)=max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2)=min([curpos+0.1 ws(2)]);
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No ROM values present, default value loaded')
        end
        if ~isfield(SessionSettings,'InitialAngle');
            SessionSettings.InitialAngle=0.4;%Get('measpos');
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No initial angle present, default values loaded')
        end
        if ~isfield(SessionSettings,'InitialTorque');
            SessionSettings.InitialTorque=0;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No initial torque present, default values loaded')
        end
        if ~isfield(SessionSettings,'MVCP');
            SessionSettings.MVCP=-40;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No MVC plantar present, default values loaded')
        end
        if ~isfield(SessionSettings,'MVCD');
            SessionSettings.MVCD=20;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No MVC dorsal present, default values loaded')
        end
        if ~isfield(SessionSettings,'TorqueGain');
            SessionSettings.TorqueGain=1;
            disp('TorqueGain set to 1, run C0 to adjust torquegain')
        end
         %% signal/experiment parameters
       
        T            = TrialSettings.SignalPeriod;    %time of measurement loop
        signalfreqs  = [TrialSettings.SignalFreqLo TrialSettings.SignalFreqHi];    %time of measurement loop
        deltafreq    = TrialSettings.SignalFreqSpacing;
        signalgain   = TrialSettings.SignalMultiSineGain;
        signaltype   = TrialSettings.SignalType;

        chirpfreqs=[0 0];
        chirpminmax=[0 0];
        
        n      = TrialSettings.SignalNTriangles;
        Tgain  = TrialSettings.SignalTriangleGain;
                
        ForceLineWidth = TrialSettings.VisualCarLength ;
        CarWidth       = TrialSettings.VisualCarWidth;
        TimeHorizon    = TrialSettings.VisualHorizon; % seconds
        TimeHist       = TrialSettings.VisualPast;  % seconds history to be seen       
        TypeTraj = TrialSettings.VisualType;
        
        Ie = TrialSettings.Inertia;   %environment inertia
        Be = TrialSettings.Be; %environment damping coefficient
        Ke = TrialSettings.Ke; %environment stiffness
        
  

        % adjust visual trajectory for plantar/dorsal direction
        RangeP=SessionSettings.MVCP-SessionSettings.InitialTorque; 
        RangeD=SessionSettings.MVCD-SessionSettings.InitialTorque;
        vmin=min([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        vmax=max([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        na=SessionSettings.InitialTorque;
        
        TorqueAngle=10*pi/180;
        Ks =abs(na-vmax*RangeP)/TorqueAngle;%TrialSettings.Ks; %environment stiffness in stiff mode

        IeNew=20;%4*Ks
        RampTime=0.2;MinTime=10;UniRange=3;

        
        if vmin>=0
            Ftrajmin = na+vmin*RangeD;
            Ftrajmax = na+vmax*RangeD;
        elseif vmax<=0
            Ftrajmin = na-vmin*RangeP;
            Ftrajmax = na-vmax*RangeP;
        elseif vmin*vmax<0;
            Ftrajmin = na-vmin*RangeP;
            Ftrajmax = na+vmax*RangeD;
        end
        
        if strcmp(TrialSettings.VisualType,'chirp')
            FreqTraj =  [TrialSettings.VisualSineFreqLo TrialSettings.VisualSineFreqHi] ;
        else
            FreqTraj =  [TrialSettings.VisualSineFreqLo];
        end
        buffersize= TrialSettings.VisualBufferSize ;
        RoadWidth=0.4;
        
        fs=2048;
        %         Bt=MakeTrajTV('stairs',Be,Be+5,0.01,2,5,1,(1:T*fs)/fs);
        It=RandEnvTiming(Ie,IeNew,RampTime,MinTime,UniRange,(1:T*fs)/fs).';
        Kt=Ks*ones(size(It));
        Bt=2*sqrt(Kt.*It)*Be;%Be*ones(size(Kt));
        
        y1=CreateSignal_C2(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,It,Bt,Kt,signaltype);
        save('torque','y1');

%         y0=CreateSignal_AB(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,signaltype);
%         dy0=gradient(y0,1/fs);
%         ddy0=gradient(dy0,1/fs);
%         y1=ddy0*Ie+dy0*Be+y0*Ks;
%         save('torque','y1')
        
        Drivefile = 'torque.mat';%['Signals\',SigNames{str2double(signr)}];
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
%         if GUISettings.offline;T=3;TimeHorizon=2;end        

        %% Initialise Porti7 & Achilles
        fcnInitEMG % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization
        Remove('all')
        Create('spring','MySpring');
        Create('damper','MyDamper');

        Set('torquecompensation','disable')
        Set('MyDamper','dampcoef',2*sqrt(Ks*Ie)*Be,'coulombthreshold',10);
        Set('MySpring','pos',SessionSettings.InitialAngle+TorqueAngle,'stiffness',Ke,'effectmaxtorque',100,'dampfactor',0);
        Set('inertia',Ie);
        Set('maxtorque',150);
        Start('MySpring','MyDamper');


%         GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,2,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
     
         % Drivefile settings
        Set('drivefile',Drivefile,'torque',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','torque')%
        % DataloggerFlush Settings
        Set('dataloggerFlush',512,1,...
            'sampletime',...
            '#Achilles.DriveFile.Output torque',...
            '#Achilles.HapticRenderer.Output torque',...
            '#Achilles.Model acceleration',...
            '#Achilles.Model velocity',...
            '#Achilles.Model position',...
            '#Achilles.VelCmdScaling.input',...
            '#Achilles.Meas position',...
            '#Achilles.Meas velocity',...
            '#Achilles.Meas torque',...
            '#Achilles.Meas torque compensated',...
            '#Achilles.DriveFile.ReductionFactorFader.FaderValue');
        % dataloggerThread settings
        Set('dataloggerThread',2,TrialSettings.logname,...
            'sampletime',...
            '#Achilles.DriveFile.Output torque',...
            '#Achilles.HapticRenderer.Output torque',...
            '#Achilles.Model acceleration',...
            '#Achilles.Model velocity',...
            '#Achilles.Model position',...
            '#Achilles.VelCmdScaling.input',...
            '#Achilles.Meas position',...
            '#Achilles.Meas velocity',...
            '#Achilles.Meas torque',...
            '#Achilles.Meas torque compensated',...
            '#Achilles.DriveFile.ReductionFactorFader.FaderValue');

        % set initial position
        steps=500;
        x=logspace(log10(Ke),log10(Ks),steps);
        for ii=1:length(x)
            Kc=x(ii);
            Set('MySpring','pos',SessionSettings.InitialAngle+TorqueAngle,'stiffness',Kc)
            Set('MyDamper','dampcoef',2*sqrt(Kc*Ie)*Be,'coulombthreshold',10);

            pause(3/steps);
        end
        
        %% Prepare experiment screen and data acquisition
        t_prep=3;
        t_hold=3;
        fsv=100; %sample rate for visualization (road line resolution)
        Itloop=[It(1)*ones(t_prep*fs,1);It;It(end)*ones(t_hold*fs,1)];
        Ilog=zeros(size(Itloop));

        ColTarmac=.5*[1 1 1];
        t_traj=(0:1/fsv:T+t_prep+t_hold).';
        CursorPos=-1+2*TimeHist/TimeHorizon; 
        idxtraj=1:round(TimeHorizon*fsv);
        Ntraj=length(idxtraj);
        Nsteps=3;Nreps=1;UpDown=1;
        T_signal=MakeTrajTV(TypeTraj,Ftrajmin,Ftrajmax,FreqTraj,Nsteps,Nreps,UpDown,t_traj(1:T*fsv));
        T_traj=[T_signal(1)*ones(t_prep*fsv,1);T_signal;T_signal(end)*ones(t_hold*fsv,1)];
%         pvis=polyfit([min(T_traj),max(T_traj)],[-0.8 0.8],1);
        pvis=polyfit([0.5*RangeP 0],[-0.8 0.8],1);

        F_now=0;

        [hroad,htraj,hcur,sth,ratio]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject,CarWidth,Ntraj);
        set(hcur,'position',[CursorPos-CarWidth*ratio F_now-CarWidth CarWidth*ratio CarWidth]);

        drawnow;
        xd=-1+2*t_traj(idxtraj).'/t_traj(idxtraj(end));
        yd=([T_traj(1)*ones((TimeHist)*fsv,1);T_traj(idxtraj(1:round((TimeHorizon-TimeHist)*fsv)))])';

        set(htraj,'XData',xd,'YData',yd);
        set(hroad,'Xdata',[xd fliplr(xd)],'YData',[(-.5*RoadWidth+yd) fliplr(.5*RoadWidth+yd)],'FaceColor',ColTarmac);
        
        % Monitor
        if GUISettings.SignalMon.isOn==1;
            set(GUISettings.ButToggleMonitor,'Value',1);
        end
        set(GUISettings.ButExit,'String','Stop')
        if get(GUISettings.ButToggleMonitor,'Value')==1
            GUISettings.SignalMon.loopPause=0;
            Set('dataloggerFlush',512,4,'sampletime','#Achilles.Meas position','#Achilles.Meas torque','#Achilles.DriveFile.Output torque');
            Achilles.matrixColumnCount=4; %% needed to prevent growth of data matrix->contact MOOG, something with workspaces and functions
            Start('dataloggerFlush');
        end     
        if EMGEnabled
                pause(0.05);
%                 EMGdat=zeros(34,DeviceSampleRate*(round(1.1*T)));    
                EMGidx=1;
                [dumidx,dumdat] = Device.ReadBuffer();
                EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
                EMGidx=EMGidx+dumidx;
        else
            EMGdatout=[];
        end
        %% Recording loop
        loggerstarted=0;
        F_buffer=zeros(1,buffersize);
        F_filt=0;
        [bfilp,afilp]=butter(2,0.05);
        Ttot=T+t_prep+t_hold;


        tic
        while toc<Ttot && get(GUISettings.ButStop,'value')==0;
            % update waitbar in protocol player
            dum=get(GUISettings.Progressbar,'Position');
            dum(3)=toc/Ttot;
            set(GUISettings.Progressbar,'Position',dum);
            % update signals if signal monitor is switched on
            if get(GUISettings.ButToggleMonitor,'Value')==1
              GUISettings.SignalMon.plotBuffer=fcnRefreshMonitor(GUISettings);
            end           
            % update EMG signals
            if EMGEnabled
                [dumidx,dumdat] = Device.ReadBuffer();
                EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
                EMGidx=EMGidx+dumidx;
            end            
            
            % update visualization
            F_meas=Get('meastorque');
            F_buffer=[F_buffer(2:end) F_meas]; 
            F_filt=filter(bfilp,afilp,F_buffer);

            F_now=F_filt(end);
            F_vis=polyval(pvis,F_now);
%             k_elaps=round(toc*fsv)+1;
            k_elaps=min([(T+t_prep+t_hold)*fsv round(toc*fsv)+1]);
            Icur=Itloop(round(k_elaps/fsv*fs));
            Ilog(round(k_elaps/fsv*fs))=1;
            Set('MyDamper','dampcoef',2*sqrt(Ks*Icur)*Be,'coulombthreshold',10);
            Set('inertia',Icur);
%             Set('MySpring','pos',SessionSettings.InitialAngle+TorqueAngle/(Kcur/Ks),'stiffness',Kcur);

            if k_elaps>t_prep*fsv&&loggerstarted==0
                loggerstarted=1;
                Start('drivefile','dataloggerThread')
                GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')
            end

            TrajBusyStartIdx=max([1 k_elaps-TimeHist*fsv+1]);
            TrajBusyEndIdx=min([length(T_traj) k_elaps+(TimeHorizon-TimeHist)*fsv]);
            
            T_trajBusy=T_traj(TrajBusyStartIdx:TrajBusyEndIdx);
            if TrajBusyEndIdx==length(T_traj)
                T_trajEnd=T_traj(end)*ones(TimeHorizon*fsv-size(T_trajBusy,1),1);
            else
                T_trajEnd=[];
            end
            if TrajBusyStartIdx==1
                T_trajStart=T_traj(1)*ones(TimeHorizon*fsv-size(T_trajBusy,1),1);
            else
                T_trajStart=[];
            end
            ya=([T_trajStart;T_trajBusy;T_trajEnd])';
            yd=polyval(pvis,ya);
            
            set(htraj,'YData',yd);
            set(hroad,'YData',[(-.5*RoadWidth+yd) fliplr(.5*RoadWidth+yd)],'FaceColor',ColTarmac);
            set(hcur,'position',[CursorPos-CarWidth*ratio F_vis-CarWidth CarWidth*ratio CarWidth]);

            drawnow;
        end
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            Set('state','off')
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Stop button pressed, recording interupted')
        end  
         %% Finish and store data
        set(GUISettings.ButToggleMonitor,'Value',0);
        if GUISettings.offline
            TrialSettings.logname='c:\temp\dumlog';
            Stop('dataloggerThread','drivefile');
            load(TrialSettings.logname);
            M=randn(1,10);
        else
            Stop('dataloggerThread','drivefile');
            M=load(TrialSettings.logname); 
            if EMGEnabled
                EMGtemp=EMGdat(:,1:EMGidx-1);
                EMGdatout=[EMGdatout Device.SamplesToMeasures(EMGdat, ChannelsIndices)];
                size(EMGdatout);
            end
            OutputInfo.DataRecorded=1;
        end
        if EMGEnabled
            Device.Stop();
            Device.Close();
        end
        %% EMG postprocessing
        if EMGEnabled
            emgpp=fcnPostProcEMG(Channels,EMGdatout,DeviceSampleRate);         
        else
            emgpp=zeros(4,1);
        end
%% outputs:        
        OutputInfo.EMGEnabled=EMGEnabled;
        OutputInfo.offline=GUISettings.offline;
        OutputInfo.emgpp=emgpp;
        
        OutputData.AchData=M;
        OutputData.EMGData=EMGdatout;
        OutputData.Drivefile=y1;
        OutputData.TrialSettings=TrialSettings;
        OutputData.It=It;

        varargout={OutputInfo,OutputData,SessionSettings};
         
        figure(5)
        subplot(211)
        plot((1:length(Itloop))/fs,Ilog.*Itloop,'k.',(1:length(It))/fs+t_prep,It)
        xlim([0 Ttot])
        subplot(212)
        plot(M(:,1)+t_prep,M(:,12))
        xlim([0 Ttot])
    end
end
function [hroad,htraj,hcur,subjecttext,ratio]=InitFigure(ParentAxesSubject,AxesSubject,CarWidth,Ntraj)
    
    if isfield(get(ParentAxesSubject),'Name')
        figure(ParentAxesSubject);
%         delete(get(ParentAxesSubject,'Children'))
        cla       
        haxes=AxesSubject;
    else
        haxes=AxesSubject;
        cla(haxes);
    end
    dumpos=get(ParentAxesSubject,'position');
    ratio=dumpos(4)/dumpos(3);

    hold on
    hroad=fill([linspace(-1,1,Ntraj) linspace(1,-1,Ntraj)],...
        [0*ones(1,Ntraj) -0*ones(1,Ntraj)],...
        [0.5 0.5 0.5],'Parent',haxes,'linewidth',2);

    htraj=line('Parent',haxes,...
        'Color',[1 1 1],...
        'LineWidth',10,...
        'LineStyle','-',...
        'YData',ones(Ntraj,1),...
        'XData',ones(Ntraj,1));

%     hline = line('Parent',haxes,...
%         'Color',[1 0 0],...
%         'LineWidth',40,...
%         'YData',[0 0],...
%         'XData',[-.5*CarWidth .5*CarWidth]);
    hcur = rectangle('Parent',haxes,...
        'FaceColor',[1 0 0],...
        'position',[0 0 CarWidth*ratio CarWidth],...
        'curvature',[1 1]);

    subjecttext = uicontrol('Parent',ParentAxesSubject,...
        'Style','text',...
        'Units','Normalized',...
        'String','Fmin',...
        'Position',[0.1 0.2 0.1 0.05],...
        'Visible','off');
end