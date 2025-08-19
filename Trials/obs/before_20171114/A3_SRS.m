function varargout=A3_SRS(varargin)
    global  Achilles Set Get Start Stop Create Remove

%% Common: List of Default settings
    if nargin==0
        TrialSettings.Description         = 'A3: Position disturbance, varying torque';
        TrialSettings.SignalPeriod        = 40;
        TrialSettings.SignalFreqLo        = 2;
        TrialSettings.SignalFreqHi        = 15;
        TrialSettings.ChirpFreqLo         = 0.025;
        TrialSettings.ChirpFreqHi         = 0.2;
        TrialSettings.SignalFreqSpacing   = 1/10;
        TrialSettings.SignalMultiSineGain = 0.015;
        TrialSettings.SignalNTriangles    = 2;
        TrialSettings.SignalTriangleGain  = 1;
        TrialSettings.SignalType          = 1;
        TrialSettings.VisualCarWidth      = 0.25;
        TrialSettings.VisualCarLength     = 0.1;
        TrialSettings.VisualMaxTorque     = 10;
        TrialSettings.VisualHorizon       = 10;
        TrialSettings.VisualPast          = 2;
        TrialSettings.VisualSigMin        = -0.75;
        TrialSettings.VisualSigMax        = 0.75;

        TrialSettings.VisualSineAmp       = 3;
%         TrialSettings.VisualBufferSize    = 50;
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
            SessionSettings.InitialAngle=curpos;
            SessionSettings.ROM(1)=max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2)=min([curpos+0.1 ws(2)]);
            SessionSettings.InitialAngle=curpos;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No ROM and zero position present, default values loaded')
        end
        if ~isfield(SessionSettings,'NeutralAngleEst');
            SessionSettings.NeutralAngleEst=SessionSettings.InitialAngle;           GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No neutral angle estimate present, run A1 if needed')
        end
        %% signal/experiment parameters
  
        T      = TrialSettings.SignalPeriod;    %time of measurement loop
        signalgain = TrialSettings.SignalMultiSineGain;
        signalfreqs= [TrialSettings.SignalFreqLo  TrialSettings.SignalFreqHi];
        signaltype = TrialSettings.SignalType;
        n      = TrialSettings.SignalNTriangles;
        chirpfreqs =  [TrialSettings.ChirpFreqLo TrialSettings.ChirpFreqHi];
        
        fs=2048;
        
         % adjust visual trajectory for plantar/dorsal direction
        RangeP=SessionSettings.ROM(1)-SessionSettings.NeutralAngleEst;
        RangeD=SessionSettings.ROM(2)-SessionSettings.NeutralAngleEst;
        vmin=min([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        vmax=max([TrialSettings.VisualSigMin TrialSettings.VisualSigMax]);
        na=SessionSettings.NeutralAngleEst;                                                             
        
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
        
%         y1=CreateSignal_AB(T,fs,signalfreqs,deltafreq,chirpfreqs,Ftrajmin+msgain,Ftrajmax-msgain,msgain);
        chirpminmax=[Ftrajmin+0.05 Ftrajmax-0.05]; % 0.05=safety for endstops
        y1=CreateSignal_AB(T,fs,signalfreqs,TrialSettings.SignalFreqSpacing,chirpfreqs,signalgain,chirpminmax,signaltype);

        save('pos','y1')
        
        Drivefile = 'pos.mat';%['Signals\',SigNames{str2double(signr)}];
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        if GUISettings.offline;T=2;end
        
        [subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(subjecttext,'String','Ontspan...')

        %% Initialise Porti7 & Achilles
        fcnInitEMG % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization

        % set initial position
        GUISettings.fcnSetPosCos(mean([Ftrajmin Ftrajmax]),3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        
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

        set(GUISettings.ButExit,'String','Stop')
        if get(GUISettings.ButToggleMonitor,'Value')==1
            GUISettings.SignalMon.loopPause=0;
            Set('dataloggerFlush',512,4,'sampletime','#Achilles.Meas position','#Achilles.Meas torque','#Achilles.DriveFile.Output torque');
            Achilles.matrixColumnCount=4; %% needed to prevent growth of data matrix->contact MOOG, something with workspaces and functions
            Start('dataloggerFlush');
        end     
        if EMGEnabled
                EMGidx=1;
                [dumidx,dumdat] = Device.ReadBuffer();
                EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
                EMGidx=EMGidx+dumidx;
        else
            EMGdatout=[];
        end
        %% Recording loop
        
        t_hold=5;
        tic
        loggerstarted=0;

        Ttot=T+t_hold;

        while toc<Ttot && get(GUISettings.ButStop,'value')==0;
            % update waitbar in protocol player
            dum=get(GUISettings.Progressbar,'Position');
            dum(3)=toc/Ttot;
            set(GUISettings.Progressbar,'Position',dum);     
            drawnow
            
            pause(GUISettings.SignalMon.loopPause);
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

            if loggerstarted==0
                loggerstarted=1;
                Start('dataloggerThread','drivefile');
                GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')
            end
        end
        
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            Set('state','off');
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
        % set initial position
        
        GUISettings.fcnSetPosCos(mean([Ftrajmin Ftrajmax]),3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        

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
        
        set(subjecttext,'String','Ontspan...')

    end
end
function  [subjecttext]=InitFigure(ParentAxesSubject,AxesSubject)
%     pos_zero=polyval(pvis,SessionSettings.InitialAngle);
%     pos_rom1=polyval(pvis,SessionSettings.ROM(1));
%     pos_rom2=polyval(pvis,SessionSettings.ROM(2));
%     F_ref = -1;
%     xticks = F_ref : 0.2 : -F_ref;
%     mtol = 0.1;
    
    if isfield(get(ParentAxesSubject),'Name')
        figure(ParentAxesSubject);
        cla       
        haxes=AxesSubject;
    else
        haxes=AxesSubject;
        cla(haxes);
    end
    
    hold on
   
% dikke witte balk

% thick white bar
% hw=line('Parent',haxes,...
%     'Color',[1 1 1],...
%     'LineWidth',110,...
%     'EraseMode','none',...
%     'YData',10*[1 -1],...
%     'XData',[0 0],...
%     'visible','off');
% iets minder dikke zwarte eroverheen
% Less fat black over it
% hk=line('Parent',haxes,...
%     'Color',[0 0 0],...
%     'LineWidth',100,...
%     'EraseMode','none',...
%     'YData',10*[1 -1],...
%     'XData',[0 0],...
%     'visible','off');
% blauwe precisie balk
% Precision blue bar
% Precision blue bar
% hg=line('Parent',haxes,...
%     'Color',[0 1 0],...
%     'LineWidth',100,...
%     'EraseMode','none',...
%     'YData',[pos_rom1 pos_rom2]+mtol*[-1 1],...
%     'XData',[0 0],...
%     'visible','off');
% 

% hb=line('Parent',haxes,...
%     'Color',[0 0 1],...
%     'LineWidth',110,...
%     'EraseMode','none',...
%     'YData',pos_zero+mtol*[1 -1],...
%     'XData',[0 0],...
%     'visible','off');

% And about the red line
% hline = line('Parent',haxes,...
%     'Color',[1 0 0],...
%     'LineWidth',100,...
%     'YData',[-1 -1],...
%     'XData',[0 0],...
%     'visible','off');
 subjecttext = uicontrol('Parent',ParentAxesSubject,...
        'Style','text',...
        'Units','Normalized',...
        'String','...',...
        'Position',[0.25 0.2 0.5 0.5],...
        'Visible','on',...
        'BackgroundColor',[0 0 0],...
        'ForegroundColor',[1 1 1],...
        'FontSize',24);
% htext_amp = uicontrol('Parent',ParentAxesSubject,...
%     'Units','Normalized',...
%     'Position',[0.45 0.2 0.1 0.05],...
%     'BackgroundColor',[0.7 0.7 0.7],...
%     'Style','text',...
%     'String','0',...
%     'FontSize',20,...
%     'Visible','off');
end