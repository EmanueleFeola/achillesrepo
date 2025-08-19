function varargout=B1_TorqueControl(varargin)
    global  Achilles Set Get Start Stop Create Remove

%% Common: List of Default settings
    if nargin==0
        TrialSettings.Description         = 'B1: Position disturbance, varying torque';
        TrialSettings.SignalPeriod        = 40;
        TrialSettings.SignalFreqLo        = 1;
        TrialSettings.SignalFreqHi        = 15;
        TrialSettings.SignalFreqSpacing   = 1/10;
        TrialSettings.SignalMultiSineGain = 0.015;
        TrialSettings.SignalNTriangles    = 4;
        TrialSettings.SignalTriangleGain  = 0;
        TrialSettings.SignalType          = 1;

        TrialSettings.VisualCarWidth      = 0.125;
        TrialSettings.VisualCarLength     = 0.1;
        TrialSettings.VisualMaxTorque     = 10;
        % VisualSigMin and VisualSigMax are fractions of MVC values
        % (negative for plantar)
        TrialSettings.VisualSigMin        = -0.25;
        TrialSettings.VisualSigMax        = 0.25;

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
            curpos=Get('measpos');
            SessionSettings.ROM(1)=max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2)=min([curpos+0.1 ws(2)]);
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No ROM values present, default value loaded')
        end
        if ~isfield(SessionSettings,'InitialAngle');
            SessionSettings.InitialAngle=Get('measpos');
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No initial angle present, default values loaded')
        end
        if ~isfield(SessionSettings,'InitialTorque');
            SessionSettings.InitialTorque=0;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No initial torque present, default values loaded')
        end
        if ~isfield(SessionSettings,'MVCP');
            SessionSettings.MVCP=-5;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No MVC plantar present, default values loaded')
        end
        if ~isfield(SessionSettings,'MVCD');
            SessionSettings.MVCD=-5;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No MVC dorsal present, default values loaded')
        end
         %% signal/experiment parameters
       
        T      = TrialSettings.SignalPeriod;    %time of measurement loop
        signalfreqs  = [TrialSettings.SignalFreqLo TrialSettings.SignalFreqHi];    %time of measurement loop
        deltafreq=TrialSettings.SignalFreqSpacing;
        signalgain = TrialSettings.SignalMultiSineGain;
        signaltype = TrialSettings.SignalType;

        chirpfreqs=[0 0];
        chirpminmax=[0 0];
        
        n      = TrialSettings.SignalNTriangles;
        Tgain  = TrialSettings.SignalTriangleGain;
                
        ForceLineWidth = TrialSettings.VisualCarLength ;
        CarWidth       = TrialSettings.VisualCarWidth;
        TimeHorizon    = TrialSettings.VisualHorizon; % seconds
        TimeHist       = TrialSettings.VisualPast;  % seconds history to be seen
        
        TypeTraj = TrialSettings.VisualType;
        
        % adjust visual trajectory for plantar/dorsal direction
        RangeP=SessionSettings.MVCP-SessionSettings.InitialTorque;
        RangeD=SessionSettings.MVCD-SessionSettings.InitialTorque;
        vmin=min([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        vmax=max([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        na=SessionSettings.InitialTorque;
        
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
        y1=CreateSignal_AB(T,fs,signalfreqs,deltafreq,chirpfreqs,signalgain,chirpminmax,signaltype);
        save('pos','y1')
        
        Drivefile = 'pos.mat';%['Signals\',SigNames{str2double(signr)}];
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
%         if GUISettings.offline;T=3;TimeHorizon=2;end        

        %% Initialise Porti7 & Achilles
        fcnInitEMG % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization

        % set initial position
        if SessionSettings.InitialAngle-SessionSettings.ROM(1)<signalgain
           StartAngle=SessionSettings.ROM(1)+2*signalgain;
           GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,['InitialAngle too close to endstop, Start angle changed'])
           
        elseif SessionSettings.ROM(2)- SessionSettings.InitialAngle<0.015
           StartAngle=SessionSettings.ROM(2)-2*signalgain;
           GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,['InitialAngle too close to endstop, Start angle changed'])
        else
            StartAngle=SessionSettings.InitialAngle;
        end
        ws=Get('workspace');
        if Get('measpos')<ws(1)
           while Get('measpos')<ws(1)
                buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings,'Initial angle exceeds workspace, rotate ankle into workspace and press OK',{'OK'});
           end
           GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Initial angle set to workspace limit')
           GUISettings.fcnSetPosCos(ws(1),3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        elseif Get('measpos')>ws(2)
           while Get('measpos')>ws(2)
                buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings,'Initial angle exceeds workspace, rotate ankle into workspace and press OK',{'OK'});
           end
           GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Initial angle set to workspace limit')
           GUISettings.fcnSetPosCos(ws(2),3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        end
        GUISettings.fcnSetPosCos(StartAngle,2,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        OutputData.B1StartAngle=StartAngle;
        
         % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position')%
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

        %% Prepare experiment screen and data acquisition
        t_prep=2;
        t_hold=5;
        fsv=50; %sample rate for visualization (road line resolution)
        ColTarmac=.5*[1 1 1];
        t_traj=(0:1/fsv:T+t_prep+t_hold).';
        CursorPos=-1+2*TimeHist/TimeHorizon; 
        idxtraj=1:round(TimeHorizon*fsv);
        Ntraj=length(idxtraj);
        Nsteps=3;Nreps=1;UpDown=1;
        T_signal=MakeTrajTV(TypeTraj,Ftrajmin,Ftrajmax,FreqTraj,Nsteps,Nreps,UpDown,t_traj(1:T*fsv));
        T_traj=[T_signal(1)*ones(t_prep*fsv,1);T_signal;T_signal(end)*ones(t_hold*fsv,1)];
        pvis=polyfit([min(T_traj),max(T_traj)],[-0.8 0.8],1);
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
%             F_meas=-F_meas;
            F_buffer=[F_buffer(2:end) F_meas]; 
            F_filt=filter(bfilp,afilp,F_buffer);

            F_now=F_filt(end);
            F_vis=polyval(pvis,F_now);
            k_elaps=round(toc*fsv)+1;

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
        varargout={OutputInfo,OutputData,SessionSettings};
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