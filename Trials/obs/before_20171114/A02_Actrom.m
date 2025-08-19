 
function varargout=A02_Actrom(varargin)
    global Achilles Set Get Start Stop Create Remove

    if nargin==0
        TrialSettings.Description='A02: Record Active ROM and MVC';
        TrialSettings.Period=20;
        TrialSettings.Inertia=0.1;
        TrialSettings.Be=0.8;
        TrialSettings.EMG=1;
        TrialSettings.DoFast=0;
        TrialSettings.t_kzero=5;
        TrialSettings.kmax=2000;
        TrialSettings.expincrease=2;
        varargout={TrialSettings};
    end

    if nargin==3
        TrialSettings=cell2mat(varargin(:,1));
        SessionSettings=cell2mat(varargin(:,2));
        GUISettings=cell2mat(varargin(:,3));
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,[TrialSettings.Description ' Started'])        
        
        %% signal/experiment parameters
 
          % load default values if ROM is not present
        if ~isfield(SessionSettings,'ROM');
            ws=Get('workspace');
            curpos=Get('measpos');
            SessionSettings.InitialAngle=curpos;
            SessionSettings.ROM(1)=max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2)=min([curpos+0.1 ws(2)]);
            SessionSettings.InitialAngle=curpos;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No ROM present, default values loaded')
        end
        if ~isfield(SessionSettings,'InitialAngle');
            ws=Get('workspace');
            SessionSettings.InitialAngle=mean(ws);
            SessionSettings.ROM(1)=max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2)=min([curpos+0.1 ws(2)]);
            SessionSettings.InitialAngle=curpos;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No Initial Angle, default values loaded')
        end

        T  = TrialSettings.Period;    %time of measurement loop
        Ie = TrialSettings.Inertia;   %environment inertia
        Be = TrialSettings.Be; %environment damping coefficient
        t_kzero=TrialSettings.t_kzero;
        kmax=TrialSettings.kmax;
        if GUISettings.offline;T=2;end
        
        if GUISettings.SignalMon.isOn==1;
            set(GUISettings.ButToggleMonitor,'Value',1);
        end
       set(GUISettings.ButExit,'String','Stop')    
        
        %% Initialise Porti7 & Achilles
        fcnInitEMG
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG)

        if GUISettings.offline;T=2;end
        Startposition=SessionSettings.InitialAngle;

        Remove('all')
        Create('spring','MySpring'); 
        Create('damper','MyDamper');
                                                                                                                                                                                                
        Set('MySpring','pos',Startposition,'stiffness',0,'effectmaxtorque',100,'dampfactor',0);
        Set('MyDamper','dampcoef',Be,'coulombthreshold',10);
        Set('inertia',Ie);
        Set('maxtorque',150);
        Start('MyDamper','MySpring');
        Set('torquecompensation','disable')
        Set('state','torque');
        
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
        [subjecttext,hw,hk,hg,hb,hline]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(hw,'Visible','on')
        set(hk,'Visible','on')
        set(hg,'Visible','on')
%         set(hb,'Visible','on')
        set(hline,'Visible','on')
        set(subjecttext,'String','Beweeg de tenen zo ver mogelijk naar boven en naar beneden...')

        % Monitor
        if GUISettings.MonitorOn==1;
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
        Start('dataloggerThread');
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')
        ws=Get('workspace');
        pvisp=polyfit(ws,[-0.3 0.3],1);
        pvist=polyfit(SessionSettings.InitialTorque+[-30 15],[-0.9 0.9],1);
        pos_init=polyval(pvisp,SessionSettings.InitialAngle);
        torq_init=polyval(pvist,SessionSettings.InitialTorque);
%         set(hg,'YData',[pos_init-0.01 pos_init+0.01]);
        
        fsv=50; %sample rate for visualization (road line resolution)
        kt=zeros(1,(T+5)*fsv);
        idx=round(t_kzero*fsv):round(T*fsv);
        expvec=linspace(0,1,length(idx)).^TrialSettings.expincrease;
        kt(idx)=kmax*expvec;
        kt(round(T*fsv):end)=kmax;
%         figure(6)
%         plot(kt)
        
        tic
        minpos=0;%Get('measpos');
        maxpos=0;%Get('measpos');
        while toc<T && get(GUISettings.ButStop,'value')==0;
            
            % update waitbar in protocol player
            dum=get(GUISettings.Progressbar,'Position');
            dum(3)=toc/T;
            set(GUISettings.Progressbar,'Position',dum);
            
            % update signals if signal monitor is switched on
            if get(GUISettings.ButToggleMonitor,'Value')==1
              GUISettings.SignalMon.plotBuffer=fcnRefreshMonitor(GUISettings);
            end           
            % break if short recording is selected
%             if TrialSettings.DoFast==1 && toc>10;
%                 Stop('dataloggerThread','drivefile');
%                 T=10;
%             end            
            % update EMG signals
            if EMGEnabled
                [dumidx,dumdat] = Device.ReadBuffer();
                EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
                EMGidx=EMGidx+dumidx;
            end            
            % update visualization
            k_elaps=round(toc*fsv)+1;
%             frac=max([0 min([(k_elaps-t_kzero*fsv)/T*fsv 1])])
%             pvis=(1-frac)*pvisp+frac*pvist;
            pos_meas=Get('measpos');
            torq_meas=Get('meastorque');
            pos_vis=polyval(pvisp,pos_meas);
            torq_vis=polyval(pvist,torq_meas);
            vis_vis=sign(pos_vis-pos_init)*max(abs([pos_vis-pos_init torq_vis-torq_init]));%(1-frac)*pos_vis+frac*torq_vis;
            minpos=min([vis_vis minpos]);
            maxpos=max([vis_vis maxpos]);

            set(hline,'YData',[vis_vis-0.05 vis_vis+0.05])
            set(hg,'YData',[minpos maxpos])
            
            Set('MySpring','stiffness',kt(k_elaps));
            drawnow
        end
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Stop button pressed, recording interupted')
        end
        set(hw,'Visible','off')
        set(hk,'Visible','off')
        set(hg,'Visible','off')
        set(hb,'Visible','off')
        set(hline,'Visible','off')
     
        set(subjecttext,'String','Ontspan...')

        %% Finish and store data      
        set(GUISettings.ButToggleMonitor,'Value',0);
        if GUISettings.offline
            TrialSettings.logname='c:\temp\dumlog';
            Stop('dataloggerThread');
            load(TrialSettings.logname);
            M=randn(1,10);
        else
            Stop('dataloggerThread');
            M=load(TrialSettings.logname); 
            if EMGEnabled
                EMGtemp=EMGdat(:,1:EMGidx-1);
%                                 EMGdatout=[EMGdatout EMGtemp];

                EMGdatout=[EMGdatout Device.SamplesToMeasures(EMGdat, ChannelsIndices)];
            end
            OutputInfo.DataRecorded=1;
        end
%         SessionSettings.ROM=[min(M(:,8)) max(M(:,8))];
        SessionSettings.AROM=[min(M(:,8)) max(M(:,8))];
        SessionSettings.MVCP=min(M(:,11))-SessionSettings.InitialTorque;
        SessionSettings.MVCD=max(M(:,11))-SessionSettings.InitialTorque;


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
        OutputData.Drivefile=[];
        OutputData.TrialSettings=TrialSettings;
        varargout={OutputInfo,OutputData,SessionSettings};
    end
end
function [subjecttext,hw,hk,hg,hb,hline]=InitFigure(ParentAxesSubject,AxesSubject)
    
    if isfield(get(ParentAxesSubject),'Name')
        figure(ParentAxesSubject);
        cla       
        haxes=AxesSubject;
    else
        haxes=AxesSubject;
        cla(haxes);
    end
    % thick white bar
    hw=line('Parent',haxes,...
        'Color',[1 1 1],...
        'LineWidth',110,...
        'EraseMode','none',...
        'YData',[1 -1],...
        'XData',[0.8 0.8],...
        'Visible','off');
    % iets minder dikke zwarte eroverheen
    % Less fat black over it
    hk=line('Parent',haxes,...
        'Color',[0 0 0],...
        'LineWidth',100,...
        'EraseMode','none',...
        'YData',[1 -1],...
        'XData',[0.8 0.8],...
        'Visible','off');
    % blauwe precisie balk
    % Precision blue bar
    hg=line('Parent',haxes,...
        'Color',[0 1 0],...
        'LineWidth',100,...
        'EraseMode','none',...
        'YData',[-0.1 0.1],...
        'XData',[0.8 0.8],...
        'Visible','off');

    hb=line('Parent',haxes,...
        'Color',[0 0 1],...
        'LineWidth',110,...
        'EraseMode','none',...
        'YData',[-0.8 -0.9],...
        'XData',[0.8 0.8],...
        'Visible','off');

    % And about the red line
    hline = line('Parent',haxes,...
        'Color',[1 0 0],...
        'LineWidth',50,...
        'YData',[-0.05 0.05],...
        'XData',[0.8 0.8],...
        'Visible','off');


    subjecttext = uicontrol('Parent',ParentAxesSubject,...
        'Style','text',...
        'Units','Normalized',...
        'String','...',...
        'Position',[0.25 0.2 0.5 0.5],...
        'Visible','on',...
        'BackgroundColor',[0 0 0],...
        'ForegroundColor',[1 1 1],...
        'FontSize',24);
end