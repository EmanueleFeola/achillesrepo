function varargout=A05_CaliAchilles(varargin)
% Based on A2_PositionROM3
    global Achilles Set Get Start Stop Create Remove
    M=[];
    if nargin==0
        TrialSettings.Description='A05: Calibration trial Achilles';
        TrialSettings.DisturbanceFile='default';
        TrialSettings.VelocityRamp=10; 
        TrialSettings.TimebeforeRamp=0;
        varargout={TrialSettings};
    end
    if nargin==3
        TrialSettings=varargin{1};
        SessionSettings=varargin{2};
        GUISettings=varargin{3};
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,[TrialSettings.Description ' Started'])        

        % load default values if ROM is not present
        %if ~isfield(SessionSettings,'ROM');
        ws = Get('workspace');
        curpos = Get('measpos');
        SessionSettings.ZeroPosition = curpos;
        SessionSettings.ROM(1) = ws(1); %max([curpos-0.1 ws(1)]);
        SessionSettings.ROM(2) = ws(2); %min([curpos+0.1 ws(2)]);
        SessionSettings.InitialAngle = mean(ws);
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Warning: No ROM and zero position present, default values loaded')
        %end
        %% signal/experiment parameters

        rommin1= -SessionSettings.ROM(1)-1*(pi/180);  
        rommax1= -SessionSettings.ROM(2); 
        
        params.ydotreturn2=TrialSettings.VelocityRamp;
        params.Signal        ={'Constant' 'RampHoldReturn' 'RampHoldReturn' 'Constant'};
%         params.Signal        ={'Constant' 'RampHoldReturn' 'constant'};
        params.Mode          ={'Position'};
        params.tend1= 0.1; %1 % time end of constant 
        params.value1= 0; % start of constant
        params.ydot2 = 0.2; 
        params.ydotreturn2 = -TrialSettings.VelocityRamp*pi/180;
        params.hold2 = TrialSettings.TimebeforeRamp; %+rand(1);        % time before ramp
        params.ymax2 = 0;
        params.ydot3 = -TrialSettings.VelocityRamp*pi/180;
        params.ydotreturn3 = TrialSettings.VelocityRamp*pi/180;
        params.hold3 = TrialSettings.TimebeforeRamp; %+rand(1);
        params.ymax3 = rommax1-rommin1+1*(pi/180);
        params.tend4= 0.1; %4;
        params.value4= 0;
        
        params.initialcond = rommin1;
        params.filter.filtertype = '2ndorder'; % 2ndorder or butter
        params.filter.filterfunc = 'filter'; % filtfilt or filter
        params.filter.freq = 2;
        params.filter.damping = 0.99;
        
        Signal = CreateSignal(params);
        y1=-1*Signal.Signal;
        y1=y1(1:ceil(length(y1)/2));
        save('pos','y1')
        
        % initial screen and initial position
        [hline, subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(subjecttext,'String','NO FOOT IN FOOT FIXATION. PLEASE SIT STILL...')
        GUISettings.fcnSetPosCos((SessionSettings.ROM(1)+1*(pi/180)),3,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback);
       
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        T=(length(y1))/2048;
        if GUISettings.isOffline;T=2;end        

%         setposcos((SessionSettings.ROM(1)+1*(pi/180)),3,Set,Get,Start,Remove,Stop,Create);
%         figure(5)
%         plot(Signal.Time,-Signal.Signal)
%         
        
        %% Initialise Porti7 & Achilles
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');        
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
        
        %% Prepare data acquisition
        % Monitor
        if GUISettings.SignalMon.isOn == 1;
            set(GUISettings.SignalMon.ButToggleRun,'Value',1);
            GUISettings.SignalMon.loopPause = 0;
            GUISettings.SignalMon.fcnSMToggleRun([],[],GUISettings.SignalMon)
            Start('dataloggerFlush');
        end
        
        %% Recording loop
        % set initial position
%         GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback);
        
        % ask question to continue?
%         buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings,'Waiting, press continue...',{'Continue'});
        
        Start('dataloggerThread','drivefile');
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Recording...')
        ws=Get('workspace');
        tic

        while toc<T && get(GUISettings.ButStop,'value')==0;
            % update waitbar in protocol player
            dum=get(GUISettings.ProgressBar,'Position');
            dum(3)=toc/T;
            set(GUISettings.ProgressBar,'Position',dum);     
             % update signals if signal monitor is switched on
            if (GUISettings.SignalMon.isOn == 1)
                fcnRefreshMonitor(GUISettings.SignalMon);
            end
            % update visualization
            Tm=Get('measpos');
            set(hline,'YData',[-1 -1+2*(Tm-ws(1))/range(ws)])
            drawnow
        end
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Stop button pressed, recording interupted')
        end
        %% Finish and store data
        set(GUISettings.SignalMon.ButToggleRun,'Value',0);
        if GUISettings.isOffline
            TrialSettings.logname='c:\temp\dumlog';
            Stop('dataloggerThread','drivefile');
            load(TrialSettings.logname);
            M=randn(1,10);
        else
            Stop('dataloggerThread','drivefile');
            M=load(TrialSettings.logname); 
            OutputInfo.DataRecorded=1;
        end
%% outputs:        
        OutputInfo.EMGEnabled=0;
        OutputInfo.offline=GUISettings.isOffline;
        OutputInfo.emgpp=zeros(4,1);

        OutputData.AchData=M;
        OutputData.EMGData=[];
        OutputData.Drivefile=y1;
        OutputData.TrialSettings=TrialSettings;
        varargout={OutputInfo,OutputData,SessionSettings};
        
        GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback);
        set(subjecttext,'String','Ontspan...')
    end
end

    
 function [hline, subjecttext]=InitFigure(ParentAxesSubject,AxesSubject)
    F_ref = -1;
    xticks = F_ref : 0.2 : -F_ref;
    mtol = 0.1;
    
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
    hw=line('Parent',haxes,...
    'Color',[1 1 1],...
    'LineWidth',110,...
    'EraseMode','none',...
    'YData',10*[1 -1],...
    'XData',[0 0],...
    'visible','off');
% iets minder dikke zwarte eroverheen
% Less fat black over it
    hk=line('Parent',haxes,...
    'Color',[0 0 0],...
    'LineWidth',100,...
    'EraseMode','none',...
    'YData',10*[1 -1],...
    'XData',[0 0],...
    'visible','off');
% blauwe precisie balk
% Precision blue bar
    hb=line('Parent',haxes,...
    'Color',[0 0 1],...
    'LineWidth',110,...
    'EraseMode','none',...
    'YData',mtol*[1 -1],...
    'XData',[0 0],...
    'visible','off');

% And about the red line
    hline = line('Parent',haxes,...
    'Color',[1 0 0],...
    'LineWidth',100,...
    'YData',[-1 -1],...
    'XData',[0 0],...
    'visible','off');

    subjecttext = uicontrol('Parent',ParentAxesSubject,...
        'Style','text',...
        'Units','Normalized',...
        'String','...',...
        'Position',[0.25 0.2 0.5 0.5],...
        'Visible','on',...
        'BackgroundColor',[0 0 0],...
        'ForegroundColor',[1 1 1],...
        'FontSize',24);
%     htext_amp = uicontrol('Parent',ParentAxesSubject,...
%     'Units','Normalized',...
%     'Position',[0.45 0.2 0.1 0.05],...
%     'BackgroundColor',[0.7 0.7 0.7],...
%     'Style','text',...
%     'String','0',...
%     'FontSize',20,...
%     'Visible','off');
 end   

 
 
 

