function varargout=A4_ConditionReflex(varargin)
    global Achilles Set Get Start Stop Create Remove
    if nargin==0
        TrialSettings.Description='A4: Conditioning Stretch Reflex';
        TrialSettings.DisturbanceFile='default';
        TrialSettings.condition=1; %0 = baseline session; 1 = conditioning session
        TrialSettings.kneeAngle=120; %Knee angle [deg]
        TrialSettings.numberStretch=10; %Number of stretch [#]
        TrialSettings.maxDuration=2; %Maximum duration of trial [min]
        TrialSettings.boundBackLow=0.05; %Lower bound on background EMG level [-]
        TrialSettings.boundBackUp=0.1; %Upper bound on background EMG level [-]
        TrialSettings.boundBackConsist=0.9; %Consistency with which EMG level has to be within bounds [-]
        TrialSettings.timeBeforeRamp=0.7; %Max random time after subject reached approriate background EMG activity (0.2+value given here!) [s]
        TrialSettings.shape1='Ramp'; %Shape of ramp 'MinJerk' or 'Ramp'
        TrialSettings.velocityRamp1=200; %Average angular velocity of ramp [deg/s]
        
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
        if ~isfield(SessionSettings,'fsEMG');
            SessionSettings.fsEMG        = 2048;
            SessionSettings.fcHigh       = 10;
            SessionSettings.fcLow        = 1000;
            SessionSettings.windowSmooth = 100;
            SessionSettings.EMGChannels  = [9 10 11 32 34];
            SessionSettings.MVC          = 1e3;
        end
        TrialSettings.boundBackLow=0.03;
        TrialSettings.boundBackConsist=0.9;
               
        if ~isfield(SessionSettings,'baseReflex') && TrialSettings.condition
            ansBase = inputdlg('Average Baseline Reflex: ');
            SessionSettings.baseReflex = str2double(ansBase{:})/SessionSettings.MVC;
        end
        if ~isfield(SessionSettings,'condReflex') && TrialSettings.condition
            SessionSettings.condReflex = SessionSettings.baseReflex;
        end
        
        TrialSettings.EMG=1;
        TrialSettings.shape2='Ramp'; %or Ramp
        TrialSettings.velocityRamp2=40;
        TrialSettings.timeAfterRamp=0.3;
        
        TrialSettings.boundsBack = [TrialSettings.boundBackLow TrialSettings.boundBackUp];
        if TrialSettings.condition
            TrialSettings.boundsReflex = [0 SessionSettings.condReflex];
        end
        %% signal/experiment parameters

        rommin1=-SessionSettings.InitialAngle+2*(pi/180);  
        rommax1=-SessionSettings.InitialAngle-2*(pi/180); 
        
        params.Signal ={'Constant' TrialSettings.shape1 'Constant' TrialSettings.shape2 'Constant'};
        params.Mode ={'Position'};
        params.tend1 = 0.3;
        params.value1 = 0;
        params.ymax2 = rommax1-rommin1+1*(pi/180);
        params.ydot2 = -TrialSettings.velocityRamp1*pi/180;
        params.tend2 = params.ymax2/params.ydot2;
        params.tend3 = TrialSettings.timeAfterRamp; % time to hold ramp
        params.value3 = rommax1-rommin1+1*(pi/180);
        params.ymax4 = rommax1-rommin1+1*(pi/180);
        params.xini4 = [params.ymax4 0 0];
        params.xend4 = [0 0 0];
        params.ydot4 = TrialSettings.velocityRamp2*pi/180;
        params.tend4 = -params.ymax4/params.ydot4;
        params.tend5 = 0.3;
        params.value5 = 0;  
        params.filter.filtertype = '2ndorder'; % 2ndorder or butter
        params.filter.filterfunc = 'filter'; % filtfilt or filter
        params.filter.freq = 5;

        params.initialcond = rommin1;

        signalStretch = CreateSignal(params);
        y1=-1*signalStretch.Signal;
        save('pos','y1')

        % initial screen and initial position
        [hline,subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
        set(subjecttext,'String','Ontspan...')
        GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
       
        Drivefile = 'pos.mat';
        Drivefilegain = 1;
        Drivefilefadingduration = 0;
        Tmax=TrialSettings.maxDuration*60;
        if GUISettings.offline;Tmax=2;end        

%         setposcos((SessionSettings.ROM(1)+1*(pi/180)),3,Set,Get,Start,Remove,Stop,Create);
%         figure(5)
%         plot(Signal.Time,-Signal.Signal)
%         
        
        %% Initialise Porti7 & Achilles
        [Sampler,EMGEnabled,messageEMG,EMGDat,filtLow,filtHigh]=fcnInitEMG(TrialSettings,SessionSettings,Tmax); % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization
        Cond = ConditioningGUI('initialize',SessionSettings,TrialSettings);
                
        % Drivefile settings
        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position');
        
        % DataloggerFlush Settings
%         Achilles.matrixColumnCount=0;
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
        % Allocate TrialData structure
        CondDat.trial = 1;
        CondDat.accuracy = 0;
        CondDat.backEMG = 0;
        CondDat.reflexEMG = 0;
        CondDat.success = 0;
        CondDat.backEMGArray = zeros(size(EMGDat(2,:)));
        CondDat.reflexEMGArray = zeros(TrialSettings.numberStretch,1);
        CondDat.successArray = zeros(TrialSettings.numberStretch,1);
        stateHighSol = zeros(5,1); stateLowSol = zeros(5,1);
        startStretchOnset = 0;
        stretchStart = tic;
        startStretch = 0;
        logStretch = 0;
        logTrig = 0;
%         dataLogAch = zeros(2048*Tmax*1.05,12);
%         Achidx = 1;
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
        % Start Recording datalogger
        % while toc<T && get(GUISettings.ButStop,'value')==0;
            % log Achilles/EMG data
            % if background EMG (>2 seconds)
                % Start Drivefile (after rand*TrialSettings.timeBeforeRamp)
            % end
            % if Drivefile finished
                % Analyse Stretch
                % Update GUI
            % end
        % end
        
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')
        Start('dataloggerThread'); %dataloggerFlush
        ws=Get('workspace');
        recordStart = tic;

        while toc(recordStart)<Tmax && get(GUISettings.ButStop,'value')==0 && ...
                CondDat.trial <= TrialSettings.numberStretch;
            % update waitbar in protocol player
            dum=get(GUISettings.Progressbar,'Position');
            dum(3)=toc(recordStart)/Tmax;
            set(GUISettings.Progressbar,'Position',dum);     
             % update signals if signal monitor is switched on
            if get(GUISettings.ButToggleMonitor,'Value')==1
              GUISettings.SignalMon.plotBuffer=fcnRefreshMonitor(GUISettings);
            end
            
%             dumdat = Get('dataloggerFlush');
%             dumidx = size(dumdat,1);
%             dataLogAch(Achidx:Achidx+dumidx-1,:) = dumdat(:,1:12);
%             Achidx = Achidx+dumidx;
            
            % update EMG signals
            if EMGEnabled
                try
                    dumdat = Sampler.sample();
                    dumidx = size(dumdat,2);
                    EMGDat(:,EMGidx:EMGidx+dumidx-1)=dumdat(SessionSettings.EMGChannels,:);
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
            
            % Process EMG signals
            [emgppSol(EMGidx:EMGidx+dumidx-1),stateLowSol,stateHighSol] = fcnLiveProcEMG(EMGDat(2,EMGidx:EMGidx+dumidx-1),filtLow,filtHigh,stateLowSol,stateHighSol); %Sol
            
            % Obtain backEMG over last windowSmooth length
            for i=EMGidx:EMGidx+dumidx-1
                if i>SessionSettings.windowSmooth
                    CondDat.backEMGArray(i) = CondDat.backEMGArray(i-1)+(emgppSol(i)-emgppSol(i-SessionSettings.windowSmooth))/SessionSettings.windowSmooth;
                elseif i>1
                    CondDat.backEMGArray(i) = CondDat.backEMGArray(i-1)+(emgppSol(i)/SessionSettings.windowSmooth);
                else
                    CondDat.backEMGArray(i) = emgppSol(i)/SessionSettings.windowSmooth;
                end
            end                    
            
            CondDat.backEMG = CondDat.backEMGArray(EMGidx+dumidx-1);
            EMGidx=EMGidx+dumidx;
            
            if (toc(stretchStart) > (0.2+startStretchOnset+signalStretch.Time(end)+2)) && EMGidx > 2*2048; %% TODO
                if (sum(CondDat.backEMGArray((EMGidx-2*2048):EMGidx-1) > TrialSettings.boundBackLow*SessionSettings.MVC) > TrialSettings.boundBackConsist*2*2000) && ...
                   (sum(CondDat.backEMGArray((EMGidx-2*2048):EMGidx-1) < TrialSettings.boundBackUp*SessionSettings.MVC) > TrialSettings.boundBackConsist*2*2000)
                    startStretchOnset = rand*TrialSettings.timeBeforeRamp;
                    stretchStart = tic;
                    startStretch = 1;
                end
            end
            
            if startStretch && (toc(stretchStart) > startStretchOnset)
                Start('drivefile');
                startStretch = 0;
                logTrig = 1;
            end
            
            if logTrig && EMGDat(5,EMGidx-1) == 0
                logTrig = 0;
                dumTrig = find((EMGDat(5,EMGidx-dumidx:EMGidx-1)==0),1)+EMGidx-dumidx-1;
                logStretch = 1;
            end
            
            if logStretch && EMGidx > dumTrig + (752+102+20) %752 samples na dumTrig is stretch reflex, neem window van 102 samples (=50ms) daarom heen + 40 samples for smoothing
                logStretch = 0;
                smoothEMG = smooth(emgppSol(dumTrig+630:dumTrig+874),40); % Smoothing window 20ms
                CondDat.reflexEMG = max(smoothEMG(21:end-20)); % Maximum without edges
                CondDat.reflexEMGArray(CondDat.trial) = CondDat.reflexEMG;
                if TrialSettings.condition
                    if (CondDat.reflexEMG < TrialSettings.boundsReflex(2)*SessionSettings.MVC)
                        CondDat.success = 1;
                    else
                        CondDat.success = 0;
                    end
                end
                CondDat.successArray(CondDat.trial) = CondDat.success;
                CondDat.accuracy = sum(CondDat.successArray)/CondDat.trial*100;
                CondDat.trial = CondDat.trial+1;
            end

            ConditioningGUI('update',Cond,CondDat);            
        end
        if get(GUISettings.ButStop,'value')==1;
            set(GUISettings.ButStop,'value',0);
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Stop button pressed, recording interupted')
        end
        %% Finish and store data
        set(GUISettings.ButToggleMonitor,'Value',0);
        if GUISettings.offline
            TrialSettings.logname='c:\temp\dumlog';
            Stop('dataloggerThread','dataloggerFlush','drivefile');
            load(TrialSettings.logname);
            M=randn(1,10);
        else
            Stop('dataloggerThread','drivefile');
            M=load(TrialSettings.logname); 
            if EMGEnabled
                EMGDat=EMGDat(:,1:EMGidx-1);
            end
            OutputInfo.DataRecorded=1;
        end
        if EMGEnabled
            Sampler.stop();
            Sampler.disconnect();
        end
        ConditioningGUI('close',Cond);
        
        if TrialSettings.kneeAngle == 120 && ~TrialSettings.condition
            if ~isfield(SessionSettings,'movAvgBaseReflex')
                SessionSettings.movAvgBaseReflex = 0;
            end
            SessionSettings.movAvgBaseReflex = SessionSettings.movAvgBaseReflex + (round(mean(CondDat.reflexEMGArray))/5);
            msgbox(['Average Baseline Reflex: ' num2str(round(mean(SessionSettings.movAvgBaseReflex)))]);
        elseif TrialSettings.condition
            SessionSettings.condReflex = mean(CondDat.reflexEMGArray)/SessionSettings.MVC;
        end
        
        %% EMG postprocessing        
        if EMGEnabled
            [emgpp(1,:),~,~] = fcnLiveProcEMG(EMGDat(1,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %TA
            [emgpp(2,:),~,~] = fcnLiveProcEMG(EMGDat(2,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %Sol
            [emgpp(3,:),~,~] = fcnLiveProcEMG(EMGDat(3,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %GM
            [emgpp(4,:),~,~] = fcnLiveProcEMG(EMGDat(4,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %GL
        else
            emgpp=zeros(4,1);
        end
%% outputs:        
        OutputInfo.EMGEnabled=EMGEnabled;
        OutputInfo.offline=GUISettings.offline;
        OutputInfo.emgpp=emgpp;

        OutputData.AchData=M;
%         OutputData.AchFlush=dataLogAch;
        OutputData.emgppSol=emgppSol;
        OutputData.EMGData=EMGDat;
        OutputData.CondData=CondDat;
        OutputData.Drivefile=y1;
        OutputData.TrialSettings=TrialSettings;
        varargout={OutputInfo,OutputData,SessionSettings};
        
        GUISettings.fcnSetPosCos(SessionSettings.InitialAngle,3,GUISettings.fcnAddInfo,GUISettings.TextBoxFeedback);
        set(subjecttext,'String','Ontspan...')

%         setposcos(mean(ws),3,Set,Get,Start,Remove,Stop,Create);
%         Set('state','torque') % Added 2015/12/07 P. Hordijk
    end
end

function [hline,subjecttext]=InitFigure(ParentAxesSubject,AxesSubject)
    if isfield(get(ParentAxesSubject),'Name')
        figure(ParentAxesSubject);
        cla
        haxes=AxesSubject;
    else
        haxes=AxesSubject;
        cla(haxes);
    end

    hold on
    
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
 end   

 
 
 

