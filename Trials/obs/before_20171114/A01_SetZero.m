function varargout=A01_SetZero(varargin)
    global  Achilles Set Get Start Stop Create Remove
    
%% Common: List of Default settings
    if nargin==0
        TrialSettings.Description         = 'A01: Record Initial Angle and Torque';
        TrialSettings.EMG=0;

        varargout={TrialSettings};
    end

%% Common: Get protocol & monitor settings out of function input variables
   if nargin==3
        TrialSettings=varargin{1};
        SessionSettings=varargin{2};
        GUISettings=varargin{3};
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,[TrialSettings.Description ' Started'])        

        Set('state','off');
        %% Initialise Porti7 & Achilles
        Tmax = 0;
        [~,EMGEnabled,messageEMG,~,~,~]=fcnInitEMG(TrialSettings,SessionSettings,Tmax); % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,messageEMG) % feedback from EMG-initialization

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

        
        %% Start logger
        [subjecttext,hw,hk,hg,hb,hline]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(subjecttext,'String','Ontspan en wacht tot de enkel in de beginstand is gezet...')
        % Monitor
        Start('dataloggerThread');
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Recording...')

        if GUISettings.SignalMon.isOn==1;
            set(GUISettings.SignalMon.ButToggleRun,'Value',1);
            GUISettings.SignalMon.loopPause=0;
            GUISettings.SignalMon.fcnSMToggleRun([],[],GUISettings.SignalMon)
        end     
        if EMGEnabled
                pause(0.05);
%                 T=1;
%                 EMGdat=zeros(34,Device.gSampleRate*(round(1.1*T)));    
                EMGidx=1;
                [dumidx,dumdat] = Device.ReadBuffer();
                EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
                EMGidx=EMGidx+dumidx;
        else
            EMGdatout=[];
        end        
        % update EMG signals
        if EMGEnabled
            [dumidx,dumdat] = Device.ReadBuffer();
            EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
            EMGidx=EMGidx+dumidx;
        end
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Stop button pressed, recording interupted')
        end
        
        % initial angle measurement
        % Adjusted Lizeeth, 02-11-2015
        buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback,'Press OK when ankle is in initial position (25 deg plantar flexion)',{'OK'});
        %buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings,'Press OK when ankle is in initial position',{'OK'});
        SessionSettings.InitialAngleMeasured=Get('measpos');
        ws=Get('workspace');
        if Get('measpos')<ws(1)
           while Get('measpos')<ws(1)
                buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback,'Initial angle exceeds workspace, rotate ankle into workspace and press OK',{'OK'});
           end
           GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Initial angle set to workspace limit')
           GUISettings.fcnSetPosCos(ws(1),3,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback);
        elseif Get('measpos')>ws(2)
           while Get('measpos')>ws(2)
                buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback,'Initial angle exceeds workspace, rotate ankle into workspace and press OK',{'OK'});
           end
           GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Initial angle set to workspace limit')
           GUISettings.fcnSetPosCos(ws(2),3,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback);
        end
        SessionSettings.InitialAngle=Get('measpos');
        
        Set('state','position');
        
        % initial torque measurement
        set(subjecttext,'String','Ontspan en wacht...')
        buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback,'Press OK to start initial torque measurement',{'OK'});
        set(subjecttext,'String','Ontspan en wacht, er wordt nu een meting gedaan...')

        Nbuffer=100;
        Tbuffer=zeros(1,Nbuffer);
        for ii=1:Nbuffer;
            pause(0.01);
            Tbuffer(ii)=Get('meastorque');
        end
        SessionSettings.InitialTorque=mean(Tbuffer);
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Initial angle & torque recorded');
              
        set(hb,'YData',[0.8 0.9])
        set(subjecttext,'String','Ontspan...')
      
%% Finish and store data
        set(GUISettings.SignalMon.ButToggleRun,'Value',0);
        if GUISettings.isOffline
            TrialSettings.logname='c:\temp\dumlog';
            Stop('dataloggerThread');
            load(TrialSettings.logname);
            M=randn(1,10);
        else
            Stop('dataloggerThread');
            M=load(TrialSettings.logname); 
            if EMGEnabled
                EMGtemp=EMGdat(:,1:EMGidx-1);
%                 EMGdatout=[EMGdatout EMGtemp];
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
            emgpp=fcnPostProcEMG2(Channels,EMGdatout,DeviceSampleRate,M);         
        else
            emgpp=zeros(4,1);
        end
%% outputs:        
        OutputInfo.EMGEnabled=EMGEnabled;
        OutputInfo.offline=GUISettings.isOffline;
        OutputInfo.emgpp=emgpp;
        
        OutputData.AchData=M;
        OutputData.EMGData=EMGdatout;
        OutputData.Drivefile=[];
        OutputData.TrialSettings=TrialSettings;
        varargout={OutputInfo,OutputData,SessionSettings};
        
        set(subjecttext,'String','Ontspan...')
        Set('state','position') % Added 2015/12/07 P. Hordijk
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
