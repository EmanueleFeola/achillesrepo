function varargout=D1_SepStiffnessIdent(varargin)
% Based on A2_PositionROM3
    global Achilles Set Get Start Stop Create Remove
    M=[];
    if nargin==0
        TrialSettings.Description = 'D1: Seperate Stiffness Identification';
        TrialSettings.EMG = 0;
        TrialSettings.pertAmplitude = 0.035;
        TrialSettings.pertCutoffFreq = 50;
        TrialSettings.numPert = 100;

        varargout={TrialSettings};
    end
    if nargin==3
        TrialSettings=varargin{1};
        SessionSettings=varargin{2};
        GUISettings=varargin{3};
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,[TrialSettings.Description ' Started'])        

        % load default values if ROM is not present
        if ~isfield(SessionSettings,'ROM');
            ws = Get('workspace');
            curpos = Get('measpos');
            SessionSettings.ZeroPosition = curpos;
            SessionSettings.ROM(1) = ws(1); %max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2) = ws(2); %min([curpos+0.1 ws(2)]);
            SessionSettings.InitialAngle = mean(ws);
            GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Warning: No ROM and zero position present, default values loaded')
        end
        %% signal/experiment parameters
        pertAmpl = TrialSettings.pertAmplitude;
        minAngle = SessionSettings.InitialAngle - pertAmpl/2;
        dt = 1/2048;        
        tEnd = 0.024;
        
        Kn4 = [tEnd^2 tEnd^3; 2*tEnd 3*tEnd^2]; xn4 = [pertAmpl; 0];
        Kn6 = [tEnd^3 tEnd^4 tEnd^5; 3*tEnd^2 4*tEnd^3 5*tEnd^4; 6*tEnd 12*tEnd^2 20*tEnd^3]; xn6 = [pertAmpl; 0; 0];
        coeffn4 = Kn4\xn4; coeffn6 = Kn6\xn6;
        coeffn4 = flipud([0; 0; coeffn4]); coeffn6 = flipud([0; 0; 0; coeffn6]);
        riseEdge = polyval(coeffn6,0:dt:tEnd)';
        fallEdge = pertAmpl + polyval(-coeffn6,0:dt:tEnd)';
        
        pulse = zeros(round(0.5/dt),1);
        step = zeros(round(0.5/dt),1);
        N = numel([riseEdge;fallEdge]);
        pulse(1:N) = [riseEdge;fallEdge];
        step(1:ceil(0.46/dt)) = [riseEdge; pertAmpl*ones(ceil(0.46/dt)-N,1); fallEdge];
        
        signal = [];
        for i = 1:1000; %TrialSettings.numPert
            signal = [signal; zeros(round(100*rand),1)];
            if rand <= 0.5
                signal = [signal; pulse];
            else
                signal = [signal; step];
            end
        end
        
        y1 = signal + minAngle;
        
        % Old code based on besself filter
%         pulse = zeros(round(0.5/dt),1);
%         step = zeros(round(0.5/dt),1);
%         pulse(1:ceil(0.04/dt)) = pertAmpl;
%         step(1:ceil(0.46/dt)) = pertAmpl;
%         
%         signal = [];
%         for i = 1:TrialSettings.numPert;
%             signal = [signal; zeros(round(100*rand),1)];
%             if rand <= 0.5
%                 signal = [signal; pulse];
%             else
%                 signal = [signal; step];
%             end
%         end
%         
%         [A,B,C,D] = besself(8,TrialSettings.pertCutoffFreq*2*pi);
%         sysBessel = ss(A,B,C,D);
%         y1 = lsim(sysBessel,signal,(0:numel(signal)-1)*dt);
%         y1 = y1 + minAngle;
        
        save('pos','y1')
        
        % initial screen and initial position
        [~, subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(subjecttext,'String','Ontspan...')
        GUISettings.fcnSetPosCos(minAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxPlayFeedback);
       
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        T=(length(y1))/2048;
        if GUISettings.isOffline;T=2;end         
        
        %% Initialise Porti7 & Achilles
        Screen = LudvigScreen('initialize');
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');        
        % DataloggerFlush Settings
        Set('dataloggerFlush',512,1,...
            'sampletime',...
            '#Achilles.Meas position',...
            '#Achilles.Meas velocity',...
            '#Achilles.Meas torque');
        % dataloggerThread settings
        Set('dataloggerThread',1,TrialSettings.logname,...
            'sampletime',...
            '#Achilles.DriveFile.Output torque',...
            '#Achilles.Model acceleration',...
            '#Achilles.Model velocity',...
            '#Achilles.Model position',...            
            '#Achilles.Meas velocity',...
            '#Achilles.Meas position',...
            '#Achilles.Meas torque',...
            '#Achilles.DriveFile.ReductionFactorFader.FaderValue',...
            '#Achilles.JointPvaLimiter.Pos desired',...
            '#Achilles.JointPvaLimiter.Vel desired',...
            '#Achilles.JointPvaLimiter.Acc desired',...
            '#Achilles.JointPvaLimiter.Pos limited',...
            '#Achilles.JointPvaLimiter.Vel limited',...
            '#Achilles.JointPvaLimiter.Acc limited');
        
        Achilles.matrixColumnCount = 4;
        
        %% Prepare data acquisition
        % Monitor
        if GUISettings.SignalMon.isOn == 1;
            set(GUISettings.SignalMon.ButToggleRun,'Value',1);
            GUISettings.SignalMon.loopPause = 0;
            GUISettings.SignalMon.fcnSMToggleRun([],[],GUISettings.SignalMon)
            Start('dataloggerFlush');
        end
        
        %% Recording loop 
        % Initialize
        Achidx = 1;
        stateTq = zeros(2,1);
        nTqFilt = 2; % [-] Ludvig2006 (Sec. IIB)
        fcTqFilt = 0.1; % [Hz] Ludvig2007a
        [TqFilt.A,TqFilt.B,TqFilt.C,TqFilt.D] = butter(nTqFilt,(fcTqFilt*2*dt),'low');
        TqFilt = ss_filterMatrix(TqFilt,350);
        kbiStore = zeros(2048*(round(1.1*T)),3);
        gStore = zeros(2048*(round(1.1*T)),1);
        [~,~,States,Settings] = LudvigStiffness(SessionSettings.InitialAngle);
        set(subjecttext,'String','Modulate!')
        GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Recording...')
        Start('dataloggerThread','drivefile','dataloggerFlush');
        
        tic
        while toc<T && get(GUISettings.ButStop,'value')==0;
            startLoop = tic;
            % update waitbar in protocol player
            dum=get(GUISettings.ProgressBar,'Position');
            dum(3)=toc/T;
            set(GUISettings.ProgressBar,'Position',dum);     
             % update signals if signal monitor is switched on
            if (GUISettings.SignalMon.isOn == 1)
                fcnRefreshMonitor(GUISettings.SignalMon);
            end
            
            dumdat = Get('dataloggerFlush');
            dumidx = size(dumdat,1);
            data = zeros(dumidx,4);
            data(:,1:2) = dumdat(:,[1 4]);
            [data(:,2),stateTq] = ss_filter(data(:,2),stateTq,TqFilt);
            
            [kbi,g,States,~] = LudvigStiffness(dumdat(:,2),dumdat(:,3),dumdat(:,4),States,Settings);
            data(:,3) = kbi(1,:)';
            data(:,4) = g;
            kbiStore(Achidx:Achidx+dumidx-1,:) = kbi';
            gStore(Achidx:Achidx+dumidx-1) = g;
            Achidx = Achidx+dumidx;
            Screen = LudvigScreen('update',Screen,data);
            disp(['Update Frequency: ' num2str(1/toc(startLoop)) ' Hz']);
        end
        LudvigScreen('close',Screen);
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            GUISettings.fcnAddInfo(GUISettings.TextBoxPlayFeedback,'Stop button pressed, recording interupted')
        end
        %% Finish and store data
        set(GUISettings.SignalMon.ButToggleRun,'Value',0);
        if GUISettings.isOffline
            TrialSettings.logname='c:\temp\dumlog';
            Stop('dataloggerThread','drivefile','dataloggerFlush');
            load(TrialSettings.logname);
            M=randn(1,10);
        else
            Stop('dataloggerThread','drivefile','dataloggerFlush');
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
        SysID.Intrinsic = kbiStore;
        SysID.Reflexive = gStore;
        SysID.Settings = Settings;
        OutputData.SysID = SysID;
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

 
 
 

