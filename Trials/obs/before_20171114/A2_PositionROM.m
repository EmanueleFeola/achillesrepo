function varargout=A2_PositionROM3(varargin)
    global Achilles Set Get Start Stop Create Remove
    if nargin==0
        TrialSettings.Description='A2: Position Ramp & Hold';
        TrialSettings.DisturbanceFile='default';
        TrialSettings.Shape1='MinJerk'; %or Ramp
        TrialSettings.Shape2='MinJerk'; %or Ramp
        TrialSettings.VelocityRamp1=100;
        TrialSettings.VelocityRamp2=100;
        TrialSettings.TimebeforeRamp=2;
        TrialSettings.TimeafterRamp=2;
        TrialSettings.NumberStretch=10;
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
            curpos=mean('workspace');
            SessionSettings.ZeroPosition=curpos;
            SessionSettings.ROM(1)=max([curpos-0.1 ws(1)]);
            SessionSettings.ROM(2)=min([curpos+0.1 ws(2)]);
            SessionSettings.ZeroPosition=curpos;
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Warning: No ROM and zero position present, default values loaded')
        end
        if ~isfield(SessionSettings,'MVC');
            SessionSettings.fsEMG        = 2048;
            SessionSettings.fcHigh       = 10;
            SessionSettings.fcLow        = 1000;
            SessionSettings.windowSmooth = 40;
            SessionSettings.EMGChannels  = [9 10 11 34];
            SessionSettings.MVC          = 1e3;
        end
        if ~isfield(SessionSettings,'baseReflex');
            SessionSettings.baseReflex = 0.3;
        end
        
        TrialSettings.EMG=0;
        TrialSettings.Condition=0;
        TrialSettings.SignalRep = 3;
        TrialSettings.EMGChannels = [9 10 11 34];
        TrialSettings.boundsBack = [0.1 0.2];
        TrialSettings.boundsReflex = [0.5 0.998];
        %% signal/experiment parameters

        rommin1=-SessionSettings.ROM(1)-1*(pi/180);  
        rommax1=-SessionSettings.ROM(2); 
        
        params.Signal ={'Constant' TrialSettings.Shape1 'Constant' TrialSettings.Shape2 'Constant'};
        params.Mode ={'Position'};
        params.tend1 = TrialSettings.TimebeforeRamp+(rand*4);
        params.value1 = 0;       
        params.ymax2 = rommax1-rommin1+1*(pi/180);
        params.ydot2 = -TrialSettings.VelocityRamp1*pi/180;
        params.tend2 = params.ymax2/params.ydot2;
        params.tend3 = TrialSettings.TimeafterRamp; % time to hold ramp
        params.value3 = rommax1-rommin1+1*(pi/180);
        params.ymax4 = rommax1-rommin1+1*(pi/180);
        params.xini4 = [params.ymax4 0 0];
        params.xend4 = [0 0 0];
        params.ydot4 = TrialSettings.VelocityRamp2*pi/180;
        params.tend4 = -params.ymax4/params.ydot4;
        params.tend5 = 0.5;
        params.value5 = 0;  
        params.filter.filtertype = '2ndorder'; % 2ndorder or butter
        params.filter.filterfunc = 'filter'; % filtfilt or filter
        params.filter.freq = 2;

        params.rep = TrialSettings.SignalRep;
        params.initialcond = rommin1;

        Signal = CreateSignal(params);
        Signal.Trial = ones(size(Signal.Time));

        for i = 1:(TrialSettings.SignalRep-1)
            params.tend1 = TrialSettings.TimebeforeRamp+(rand*4);
            SignalOriginal = CreateSignal(params);
                    
            Signal.Time = [Signal.Time SignalOriginal.Time+Signal.Time(end)+Signal.Time(2)];
            Signal.Signal = [Signal.Signal SignalOriginal.Signal];
            Signal.Trial = [Signal.Trial (i+1)*ones(size(SignalOriginal.Time))];
        end
        % Add one second constant to wrap up trial
        params.Signal = {'Constant'};
        params.tend1 = 1;
        params.value1 = 0;
        SignalOriginal = CreateSignal(params);             
        Signal.Time = [Signal.Time SignalOriginal.Time+Signal.Time(end)+Signal.Time(2)];
        Signal.Signal = [Signal.Signal SignalOriginal.Signal];
        Signal.Trial = [Signal.Trial (TrialSettings.SignalRep+1)*ones(size(SignalOriginal.Time))];
        
        Signal.EMGTrial = downsample(Signal.Trial,2);
        y1=-1*Signal.Signal;
        save('pos','y1')

        % initial screen and initial position
        [hline, subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(subjecttext,'String','Ontspan...')
        GUISettings.fcnSetPosCos((SessionSettings.ROM(1)+1*(pi/180)),3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
       
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        T=(length(y1))/2048;
        if GUISettings.offline;T=2;end        

%         setposcos((SessionSettings.ROM(1)+1*(pi/180)),3,Set,Get,Start,Remove,Stop,Create);
%         figure(5)
%         plot(Signal.Time,-Signal.Signal)
%         
        
        %% Initialise Porti7 & Achilles
        [Sampler,EMGEnabled,messageEMG,EMGdat,~,~]=fcnInitEMG(TrialSettings,SessionSettings,T); % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization
        Cond = ConditioningGUI('initialize',SessionSettings,TrialSettings);
                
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
            try
                EMGidx=1;
                Sampler.sample();
            catch matlabException
                GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,sprintf('Error while trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message))
                Sampler.stop();
                Sampler.disconnect();
            end
        end
        
        %% Recording loop
        % set initial position
%         GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        
        % ask question to continue?
%         buttonpressed=GUISettings.fcnPromptButtons(GUISettings.SubPanPrompt,GUISettings,'Waiting, press continue...',{'Continue'});
        
        Data.lastTrial = 0;
        Data.accuracy = 0;
        Data.totalSuccess = 0;
        Data.emgavg = 0;
        Data.success = 0;
        Start('dataloggerThread','drivefile');
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')
        ws=Get('workspace');
        tic

        while toc<T && get(GUISettings.ButStop,'value')==0;
            % update waitbar in protocol player
            dum=get(GUISettings.Progressbar,'Position');
            dum(3)=toc/T;
            set(GUISettings.Progressbar,'Position',dum);     
             % update signals if signal monitor is switched on
            if get(GUISettings.ButToggleMonitor,'Value')==1
              GUISettings.SignalMon.plotBuffer=fcnRefreshMonitor(GUISettings);
            end   
            % update EMG signals
            if EMGEnabled
                try
                    dumdat = Sampler.sample();
                    dumidx = size(dumdat,2);
                    EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat(TrialSettings.EMGChannels,:);
                    EMGidx=EMGidx+dumidx;
                catch matlabException
                    GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,sprintf('Error while trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message));
                    Sampler.stop();
                    Sampler.disconnect();
                end
            end
            % update visualization
            Tm=Get('measpos');
            set(hline,'YData',[-1 -1+2*(Tm-ws(1))/range(ws)])
            drawnow
            % update biofeedback
            if EMGidx-1 > numel(Signal.EMGTrial)
                Data.trial = Signal.EMGTrial(end);
            else
                Data.trial = Signal.EMGTrial(EMGidx-1);
            end
            if Data.trial == Data.lastTrial+2
                Data.lastTrial = Data.lastTrial+1;
                Data.emgavg = max(EMGdat(1,(Signal.EMGTrial==Data.lastTrial)));
                if Data.emgavg > TrialSettings.boundsReflex(1)*SessionSettings.MVC
                    Data.success = 1;
                else
                    Data.success = 0;
                end
                Data.totalSuccess = Data.totalSuccess + Data.success;
                Data.accuracy = Data.totalSuccess/Data.lastTrial*100;
            end
            Data.emg = abs(EMGdat(1,EMGidx-1));
            ConditioningGUI('update',Cond,Data);
            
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
                EMGdat=EMGdat(:,1:EMGidx-1);
            end
            OutputInfo.DataRecorded=1;
        end
        if EMGEnabled
            Sampler.stop();
            Sampler.disconnect();
        end
        ConditioningGUI('close',Cond);
        
        emgpp = zeros(4,1);
%% outputs:        
        OutputInfo.EMGEnabled=EMGEnabled;
        OutputInfo.offline=GUISettings.offline;
        OutputInfo.emgpp=emgpp;

        OutputData.AchData=M;
        OutputData.EMGData=EMGdat;
        OutputData.Drivefile=y1;
        OutputData.TrialSettings=TrialSettings;
        varargout={OutputInfo,OutputData,SessionSettings};
        
        GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        set(subjecttext,'String','Ontspan...')

%         setposcos(mean(ws),3,Set,Get,Start,Remove,Stop,Create);
%         Set('state','torque') % Added 2015/12/07 P. Hordijk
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

 
 
 

