function varargout=C1_PositionControl(varargin)
    global  Achilles Set Get Start Stop Create Remove

%% Common: List of Default settings
    if nargin==0
        TrialSettings.Description         = 'C0: Torque disturbances, test for torque magnitude';
        TrialSettings.SignalPeriod        = 20;
        TrialSettings.Inertia             = 0.1;
        TrialSettings.Be                  = 0.1;
        TrialSettings.Ke                  = 0;
        TrialSettings.ScoreThreshold      = 0.5;
        TrialSettings.SignalFreqLo        = 1;
        TrialSettings.SignalFreqHi        = 20;
        TrialSettings.SignalFreqSpacing   = 1/20;
        TrialSettings.SignalMultiSineGain = 2;
        TrialSettings.SignalNTriangles    = 4;
        TrialSettings.SignalTriangleGain  = 0;
        TrialSettings.SignalType          = 1;

        TrialSettings.StepTorqueScaling   = 0.1;
        TrialSettings.StepTime            = 3;
        TrialSettings.VisualSigMin        = 0;
        TrialSettings.VisualSigMax        = 0;
        TrialSettings.VisualHorizon       = 3;
        TrialSettings.VisualPast          = 1;
        TrialSettings.VisualType          = 'chirp';
        TrialSettings.VisualSineFreqLo    = 0.025;
        TrialSettings.VisualSineFreqHi    = 0.2;
        TrialSettings.VisualBufferSize    = 50;
        TrialSettings.EMG=1;
        varargout={TrialSettings};
    end

%% Common: Get protocol & monitor settings out of function input variables
     if nargin==3
        TrialSettings=cell2mat(varargin(:,1));
        SessionSettings=cell2mat(varargin(:,2));
        GUISettings=cell2mat(varargin(:,3));
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,[TrialSettings.Description ' Started'])        

        % load default values if ROM is not present
        if ~isfield(SessionSettings,'AROM');
            ws=Get('workspace');
            curpos=Get('measpos');
            SessionSettings.AROM(1)=ws(1);%max([curpos-0.1 ws(1)]);
            SessionSettings.AROM(2)=ws(2);%min([curpos+0.1 ws(2)]);
            SessionSettings.InitialAngle=mean(ws);
            SessionSettings.NeutralAngleEst=mean(ws);
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No ROM and zero position present, default values loaded')
        end
        %% signal/experiment parameters

        T      = TrialSettings.SignalPeriod;    %time of measurement loop
        signalfreqs=[TrialSettings.SignalFreqLo TrialSettings.SignalFreqHi];
        deltafreq=TrialSettings.SignalFreqSpacing;
%         freqs  = TrialSettings.SignalFreqLo:TrialSettings.SignalFreqSpacing:TrialSettings.SignalFreqHi;    %time of measurement loop
        signalgain = TrialSettings.SignalMultiSineGain;
        signaltype = TrialSettings.SignalType;

        n      = TrialSettings.SignalNTriangles;
        Tgain  = TrialSettings.SignalTriangleGain;
        
        TimeHorizon    = TrialSettings.VisualHorizon; % seconds
        TimeHist       = TrialSettings.VisualPast;  % seconds history to be seen
        
        % adjust visual trajectory for plantar/dorsal direction
        RangeP=SessionSettings.AROM(1)-SessionSettings.NeutralAngleEst;
        RangeD=SessionSettings.AROM(2)-SessionSettings.NeutralAngleEst;
        vmin=min([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        vmax=max([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        na=SessionSettings.NeutralAngleEst;
        
        if vmin>=0
            Ftrajmin = na-vmin*RangeD;
            Ftrajmax = na-vmax*RangeD;
        elseif vmax<=0
            Ftrajmin = na+vmin*RangeP;
            Ftrajmax = na+vmax*RangeP;
        elseif vmin*vmax<0;
            Ftrajmin = na+vmin*RangeP;
            Ftrajmax = na-vmax*RangeD;
        end
        
        buffersize= TrialSettings.VisualBufferSize ;
        
        if strcmp(TrialSettings.VisualType,'chirp')
            FreqTraj =  [TrialSettings.VisualSineFreqLo TrialSettings.VisualSineFreqHi] ;
        else
            FreqTraj =  [TrialSettings.VisualSineFreqLo];
        end
        Ie = TrialSettings.Inertia;   %environment inertia
        Be = TrialSettings.Be; %environment damping coefficient
        Ke = TrialSettings.Ke; %environment stiffness

        fs=2048;
        chirpfreqs=[0 0];
        chirpminmax=[0 0];
        y1=CreateSignal_C1(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,signaltype);

%         y1=nssiggenmslb(T,fs,freqs,n,Tgain,msgain);
%         y1=CreateSignal_C(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,Ie,Be,Ke)
        
        save('torque','y1');
        Drivefile = 'torque.mat';%['Signals\',SigNames{str2double(signr)}];
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        if GUISettings.offline;T=10;end        
        
        %% Initialise Porti7 & Achilles
        fcnInitEMG % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization
        Startposition=SessionSettings.InitialAngle;

        Remove('all')
        Create('spring','MySpring');
        Create('damper','MyDamper');
        Create('biastorque','MyBias');
        Set('torquecompensation','disable')

        Set('MyBias','torque',0);
        Set('MySpring','pos',Startposition,'stiffness',Ke,'effectmaxtorque',100,'dampfactor',0);
        Set('MyDamper','dampcoef',Be,'coulombthreshold',10);
        Set('inertia',Ie);
        Set('maxtorque',150);
        Start('MySpring','MyDamper','MyBias');

        % Drivefile settings
        Set('drivefile',Drivefile,'torque',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','torque');        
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

        
    %% Visualization initialization
        t_prep=3;
        t_hold=1;
        fsv=500; %sample rate for visualization (road line resolution)
        dotsize=0.08;
        ndots=20;
        pheadsize=0.25;
        peyesize=0.05;
        Cdots=[1;0]*linspace(-1,1,ndots);
        t_traj=(0:1/fsv:T+t_prep+t_hold).';
        CursorPos=-1+2*TimeHist/TimeHorizon; 
        hcf=gcf;
        pos_vis=0;
        [subjecttext,sth,hphead,hpeyes,hpmouth,hdots]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject,CursorPos,Cdots,pheadsize,peyesize,dotsize,ndots);
        set(subjecttext,'String','Volg de bolletjes...')

        Nsteps=3;Nreps=1;UpDown=1;

        T_signal=MakeTrajTV(TrialSettings.VisualType,Ftrajmin,Ftrajmax,FreqTraj,Nsteps,Nreps,UpDown,t_traj(1:T*fsv));
        T_traj=[T_signal(1)*ones(t_prep*fsv,1);T_signal;T_signal(end)*ones(t_hold*fsv,1)];
        pvis=polyfit([SessionSettings.AROM(1),SessionSettings.AROM(2)],[-0.8 0.8],1);
        drawnow;
       
        %% Start logger
        pmsound1 = wavread([cd '\Sounds\pacman_intro2.wav']);
        ap=audioplayer(pmsound1,11025);
        play(ap);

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
        
%% recording loop
        loggerstarted=0;
        pos_buffer=zeros(1,buffersize);
        v_buffer=zeros(1,buffersize);
        k_buffer=zeros(1,buffersize);
        [bfilp,afilp]=butter(2,0.01);
        [bfilv,afilv]=butter(2,0.1);
        Ttot=T+t_prep+t_hold;
        tic
        score=0;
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
            pos_meas=Get('measpos');
%             pos_meas=-pos_meas;
%             pos_meas=getinput(hcf,pos_filt(end));
            pos_prev=pos_vis;     
            pos_buffer=[pos_buffer(2:end) pos_meas];
%             pos_filt=filter(bfilp,afilp,pos_buffer);
            pos_filt=filter(bfilp,afilp,pos_buffer-pos_buffer(1))+pos_buffer(1);

            pos_now=pos_filt(end);
            
            pos_vis=polyval(pvis,pos_now);%pos_now;%2*(pos_now-ws(1))/(ws(2)-ws(1))-1;
            
            v_meas=pos_vis-pos_prev;
            v_buffer=[v_buffer(2:end) v_meas];
%             v_filt=filter(bfilv,afilv,v_buffer);
            v_filt=filter(bfilp,afilp,v_buffer-v_buffer(1))+v_buffer(1);

            v_now=v_filt(end);
           
%             figure(8)
%             subplot(211)
%             plot(1:buffersize,pos_filt,1:buffersize,pos_buffer)
%             ylim([-1 1])
%             subplot(212)
%             plot(1:buffersize,v_filt,1:buffersize,v_buffer)
%             k_elaps=round(toc*fsv)+1;
            k_elaps=min([(T+t_prep+t_hold)*fsv round(toc*fsv)+1]);
            k_buffer=[k_buffer(2:end) k_elaps];
            
            theta=atan(v_now/(range(k_buffer)/(TimeHorizon*fsv)));
            R=[cos(theta) -sin(theta);sin(theta) cos(theta)];
            if k_elaps>t_prep*fsv&&loggerstarted==0
                set(subjecttext,'Visible','off')

                loggerstarted=1;
                Start('dataloggerThread')
                Start('drivefile');%'dataloggerThread',
            end
            
            %% Refresh visualization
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
            
            Cdots(1,:)=1-2*rem(rem(k_elaps,(TimeHorizon)*fsv)/((TimeHorizon)*fsv)+linspace(0,1,ndots),1);
            dum=(Cdots(1,:)+1)/2*(length(yd)-1);
            Cdots(2,:)=(dum-floor(dum)).*yd(ceil(dum)+1)+(ceil(dum)-dum).*yd(floor(dum)+1);

            sensx=.25;
            sensy=.4;
            for ii=1:ndots
                set(hdots(ii),'Position',[Cdots(1,ii)-.5*dotsize Cdots(2,ii)-.5*dotsize dotsize dotsize])
                if Cdots(1,ii)>CursorPos-sensx*pheadsize && Cdots(1,ii)<CursorPos+sensx*pheadsize && Cdots(2,ii)<pos_vis+sensy*pheadsize && Cdots(2,ii)>pos_vis-sensy*pheadsize 
                    if strcmp(get(hdots(ii),'Visible'),'on')
                        score=str2double(get(sth,'String'));
                        if toc>t_prep && toc <(T+t_prep+t_hold)
                            set(sth,'String',num2str(score+1));
                        end
                    end
                    set(hdots(ii),'Visible','off');
%                     play(ap2);
                end
                if Cdots(1,ii)>0.95
                    set(hdots(ii),'Visible','on');
                end
            end
            
            set(hphead,'Position',[CursorPos-.5*pheadsize pos_vis-.5*pheadsize pheadsize pheadsize])
            xydum=R*[[.5*pheadsize .5*pheadsize];[.5*pheadsize -.5*pheadsize]];
            eyedum=R*[-.5*peyesize;.2*pheadsize];
            set(hpeyes,'Position',[ [CursorPos pos_vis]+eyedum' peyesize peyesize]);
            set(hpmouth,'XData',[CursorPos CursorPos+xydum(1,:)],'YData',[pos_vis pos_vis+xydum(2,:)])
            drawnow;
        end
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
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
                EMGdatout=[EMGdatout EMGtemp];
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
        score;
        TotDots=ndots*T/TimeHorizon+ndots*TimeHist/TimeHorizon;
        if score>TotDots;score=TotDots;end
        if score/TotDots<TrialSettings.ScoreThreshold;
            SessionSettings.TorqueGain=0.5;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,['Low score: ' num2str(100*score/TotDots) '% ; TorqueGain set to 0.5'])

        else
            SessionSettings.TorqueGain=1;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,['Sufficient score: ' num2str(100*score/TotDots) '% ; TorqueGain remains 1'])

        end
        
        OutputData.AchData=M;
        OutputData.EMGData=EMGdatout;
        OutputData.Drivefile=y1;
        OutputData.TrialSettings=TrialSettings;
        OutputData.Score=score;
        varargout={OutputInfo,OutputData,SessionSettings};
       

    end
end

function [subjecttext,sth,hphead,hpeyes,hpmouth,hdots]=InitFigure(ParentAxesSubject,AxesSubject,CursorPos,Cdots,pheadsize,peyesize,dotsize,ndots)

%     pheadsize=0.5;
%     peyesize=0.1;
    
    if isfield(get(ParentAxesSubject),'Name')
        figure(ParentAxesSubject);
        cla       
        haxes=AxesSubject;
    else
        haxes=AxesSubject;
        cla(haxes);
    end
    set(haxes,'Color',[0 0 0])

    hphead = rectangle('Parent',haxes,...
        'Position',[CursorPos-.5*pheadsize -.5*pheadsize pheadsize pheadsize],...
        'Curvature',[1 1],...
        'FaceColor','y');

    hpmouth=fill([CursorPos CursorPos+.5*sqrt(2)*pheadsize CursorPos+.5*sqrt(2)*pheadsize],...
        [0 .5*sqrt(2)*pheadsize -.5*sqrt(2)*pheadsize],...
        [0 0 0],...
        'Parent',haxes,...
        'linewidth',1,...
        'edgecolor',[0 0 0]);
    if isfield(get(ParentAxesSubject),'Name')
        set(ParentAxesSubject,'Name','Achilles View',...
            'MenuBar','none',...
            'NumberTitle','off')
    end    
    hdots=zeros(ndots,1);
    for ii=1:ndots;
        hdots(ii)=rectangle('Parent',haxes,...
            'Position',[Cdots(1,ii)-.5*dotsize Cdots(2,ii)-.5*dotsize dotsize dotsize],...
            'Curvature',[1 1],...
            'FaceColor','r');
    end
    
   
    
    hpeyes = rectangle('Parent',haxes,...
        'Position',[CursorPos-.5*peyesize .2*pheadsize peyesize peyesize],...
        'Curvature',[1 1],...
        'FaceColor','k');
    
    sth = uicontrol('Parent',ParentAxesSubject,...
        'Style','text',...
        'Units','Normalized',...
        'String','0',...
        'Position',[0 0.85 0.2 0.1],...
        'FontSize',20,...
        'BackGroundColor',[0 0 0],...
        'ForegroundColor',[1 1 1],...
        'Visible','on');
    subjecttext = uicontrol('Parent',ParentAxesSubject,...
        'Style','text',...
        'Units','Normalized',...
        'String','...',...
        'Position',[0.25 0.1 0.5 0.2],...
        'Visible','on',...
        'BackgroundColor',[0 0 0],...
        'ForegroundColor',[1 1 1],...
        'FontSize',24);

end

function pos_input=getinput(hcf,pos_input)
    num=double(get(hcf,'CurrentCharacter'));
    if num==31
        pos_input=pos_input-0.1;
    elseif num==30
        pos_input=pos_input+0.1;
    end
    set(hcf,'CurrentCharacter','o')     
end
