function varargout=A06_EMGMVC(varargin)
    % Based on A03_EMGCheck
    if nargin==0
        TrialSettings.Description='A06: EMG MVC'; %Trial Description
        TrialSettings.measRest=3; %Rest measurement time [s] required for filter initialization
        TrialSettings.measMVC=5; %MVC measurement time [s]
        TrialSettings.fsEMG=2048; %Sampling frequency EMG [Hz]
        TrialSettings.fcHigh=10; %Cut-off frequency high-pass filter [Hz]
        TrialSettings.fcLow=1000; %Cut-off frequency low-pass filter [Hz]
        TrialSettings.windowSmooth=100; %Length smoothing window [samples]
        TrialSettings.EMGChannels=[9 10 11 12 32 34]; %9=Ta; 10=Sol; 11=GL; 12=GM; 34=Saw
        
        varargout={TrialSettings};
    end
    if nargin==3
        % Obtain input arguments
        TrialSettings=cell2mat(varargin(:,1));
        TrialSettings.EMG=1;
        SessionSettings=cell2mat(varargin(:,2));
        GUISettings=cell2mat(varargin(:,3));
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,[TrialSettings.Description ' Started'])
        T = TrialSettings.measRest+TrialSettings.measMVC;
        
        % store EMG related trial settings for entire session
        SessionSettings.fsEMG        = TrialSettings.fsEMG;
        SessionSettings.fcHigh       = TrialSettings.fcHigh;
        SessionSettings.fcLow        = TrialSettings.fcLow;
        SessionSettings.windowSmooth = TrialSettings.windowSmooth;
        SessionSettings.EMGChannels  = TrialSettings.EMGChannels;
        
        runMVC = questdlg('MVC measurement available?','MVC','Yes','No','No');
        if strcmp(runMVC,'Yes')
            ansMVC = inputdlg('MVC Measurement: ');
            SessionSettings.MVC = str2double(ansMVC{:});
            
            OutputInfo.EMGEnabled=0;
            OutputInfo.offline=GUISettings.offline;
            OutputInfo.emgpp=zeros(4,1);
            
            OutputData.AchData=zeros(1,12);
            OutputData.EMGData=zeros(4,1);
            OutputData.Drivefile=zeros(1,1);
            OutputData.TrialSettings=TrialSettings;
            varargout={OutputInfo,OutputData,SessionSettings};
        else
            
            % initial screen
            [subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
            set(subjecttext,'String','Ontspan...')

            %% Initialise Porti7
            [Sampler,EMGEnabled,messageEMG,EMGDat,filtLow,filtHigh]=fcnInitEMG(TrialSettings,SessionSettings,T); % loads TMSi code and initializes 'Device'
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization

            %% Prepare data acquisition
            % Monitor
            if GUISettings.SignalMon.isOn==1;
                set(GUISettings.ButToggleMonitor,'Value',1);
            end
            set(GUISettings.ButExit,'String','Stop')
            if get(GUISettings.ButToggleMonitor,'Value')==1
                GUISettings.SignalMon.loopPause=0;
            end     
            if EMGEnabled
                try
                    EMGidx=1;
                    Sampler.sample(); % Flush sampler
                catch matlabException
                    GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,sprintf('Error while trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message))
                    Sampler.stop();
                    Sampler.disconnect();
                end
            end

            %% Recording loop
            GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')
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
                if toc > TrialSettings.measRest
                    set(subjecttext,'String','Maximimale Contractie...')
                end
                % update EMG signals
                if EMGEnabled
                    try
                        dumdat = Sampler.sample();
                        dumidx = size(dumdat,2);
                        EMGDat(:,EMGidx:EMGidx+dumidx-1)=dumdat(TrialSettings.EMGChannels,:);
                        EMGidx=EMGidx+dumidx;
                    catch matlabException
                        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,sprintf('Error while trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message));
                        Sampler.stop();
                        Sampler.disconnect();
                    end
                end
                % update visualization
                drawnow
            end
            if get(GUISettings.ButStop,'value')==1;
                set(GUISettings.ButStop,'value',0);
                GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Stop button pressed, recording interupted')
            end
            %% Finish and store data
            set(GUISettings.ButToggleMonitor,'Value',0);
            if EMGEnabled
               EMGDat=EMGDat(:,1:EMGidx-1);
               OutputInfo.DataRecorded=1;
               Sampler.stop();
               Sampler.disconnect();
            end
            %% EMG postprocessing        
            if EMGEnabled 
                [emgpp(1,:),~,~] = fcnLiveProcEMG(EMGDat(1,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %TA
                [emgpp(2,:),~,~] = fcnLiveProcEMG(EMGDat(2,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %Sol
                [emgpp(3,:),~,~] = fcnLiveProcEMG(EMGDat(3,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %GM
                [emgpp(4,:),~,~] = fcnLiveProcEMG(EMGDat(4,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %GL        

                SessionSettings.MVC = round(max(smooth(emgpp(2,(TrialSettings.measRest*2048+1):((TrialSettings.measRest+TrialSettings.measMVC)*2048)),TrialSettings.windowSmooth)));
                msgbox(['MVC measured: ' num2str(SessionSettings.MVC)]);
            else
                emgpp=zeros(4,1);
            end
    %% outputs:        
            OutputInfo.EMGEnabled=EMGEnabled;
            OutputInfo.offline=GUISettings.offline;
            OutputInfo.emgpp=emgpp;

            OutputData.AchData=zeros(1,12);
            OutputData.EMGData=EMGDat;
            OutputData.Drivefile=zeros(1,1);
            OutputData.TrialSettings=TrialSettings;
            varargout={OutputInfo,OutputData,SessionSettings};

            set(subjecttext,'String','Ontspan...')
        end
    end
end
    
 function [subjecttext]=InitFigure(ParentAxesSubject,AxesSubject)
    if isfield(get(ParentAxesSubject),'Name')
        figure(ParentAxesSubject);
        cla
    else
        haxes=AxesSubject;
        cla(haxes);
    end
    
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