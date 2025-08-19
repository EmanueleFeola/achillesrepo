function varargout=A1_TorqueROM(varargin)
    global Achilles Set Get Start Stop Create Remove

    % Adjustment Lizeth, 02-11-2015
    % Adjustment Ronald, 22-05-2017 (Students without history of 
    % neuromuscular disease only!)
%%
   
    if nargin==0
        TrialSettings.Description='A1: Torque ROM EMG inc.';
        TrialSettings.Inertia=0.1;
        TrialSettings.Be=0.01;
        TrialSettings.Ke=0;
        TrialSettings.DoFast=0;
        TrialSettings.EMG=0;
        TrialSettings.torquePlant=10;
        TrialSettings.torqueDors=13;
        varargout={TrialSettings};
    end

    if nargin==3
        TrialSettings=cell2mat(varargin(:,1));
        SessionSettings=cell2mat(varargin(:,2));
        GUISettings=cell2mat(varargin(:,3));
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,[TrialSettings.Description ' Started']);   
        
        %% signal/experiment parameters
        pow = 1.5;
        params.Signal        ={'Constant' 'SinSpike' 'Constant' 'SinSpike' 'SinSpike' 'Constant'};
        params.Mode          ={'Force'};
        params.tend1= 2;
        params.value1= 0;
        params.ymax2 = TrialSettings.torqueDors;
        params.tspan2 = abs(params.ymax2)/1.5;
        params.tspanreturn2 = abs(params.ymax2)/1.5;
        params.pow2 = pow;
        params.value3 = 0;
        params.tend3 = 0;
        params.ymax4 = -TrialSettings.torquePlant;
        params.tspan4 = abs(params.ymax4)/1.5;
        params.tspanreturn4 = abs(params.ymax4)/1.5;
        params.pow4 = pow;
        params.ymax5 = 0;
        params.tspan5 = abs(params.ymax5)/1.5;
        params.tspanreturn5 = abs(params.ymax5)/1.5;
        params.pow5 = pow;
        params.tend6= 2;
        params.value6= 0;
  
        Ie = TrialSettings.Inertia;   %environment inertia
        Be = TrialSettings.Be; %environment damping coefficient
        Ke = TrialSettings.Ke; %environment stiffness

        Signal = CreateSignal(params);
        y1=Signal.Signal;
        save('pos','y1')
        Drivefile = 'pos.mat';
        T=(length(y1))/2048;
        if GUISettings.offline;T=2;end
        
        Startposition=0;
        Drivefilegain = 1;
        Drivefilefadingduration = 0.0;

        Remove('all')
        Create('spring','MySpring');                                                                                                                                                                                                 
        Create('damper','MyDamper');
        Set('MySpring','pos',Startposition,'stiffness',Ke,'effectmaxtorque',100,'dampfactor',0);
        Set('MyDamper','dampcoef',Be,'coulombthreshold',10);
        Set('inertia',Ie);
        Set('maxtorque',150);
        Start('MySpring','MyDamper');
        Set('torquecompensation','disable')
        
        %% Initialise Porti7 & Achilles
        [Sampler,EMGEnabled,messageEMG,EMGDat,filtLow,filtHigh]=fcnInitEMG(TrialSettings,SessionSettings,T); % loads TMSi code and initializes 'Device'
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG) % feedback from EMG-initialization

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

         
%% Prepare experiment screen and data acquisition
       [hline,subjecttext]=InitFigure(GUISettings.FigSubjectView,GUISettings.AxesSubject);
       set(subjecttext,'String','Ontspan...')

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
                Sampler.sample(); % Flush sampler
            catch matlabException
                GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,sprintf('Error while trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message))
                Sampler.stop();
                Sampler.disconnect();
            end
        end
        %% Recording loop
        Start('dataloggerThread','drivefile');
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,'Recording...')

        tic
        ws=Get('workspace');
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
            if TrialSettings.DoFast==1 && toc>10;
                Stop('dataloggerThread','drivefile');
                T=10;
            end            
            % update EMG signals
            if EMGEnabled
                try
                    dumdat = Sampler.sample();
                    dumidx = size(dumdat,2);
                    EMGDat(:,EMGidx:EMGidx+dumidx-1)=dumdat(SessionSettings.EMGChannels,:);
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
            M=randn(10,11);
        else
            Stop('dataloggerThread','drivefile');
            M=load(TrialSettings.logname); 
            if EMGEnabled
                EMGDat=EMGDat(:,1:EMGidx-1);
            end
            OutputInfo.DataRecorded=1;
        end
        SessionSettings.ROM=[min(M(:,8)) max(M(:,8))];
        Tmargin=0.05; % margins around zero torque
        idx=round(.25*length(M(:,1))):round(.75*length(M(:,1))); % discard 1st and 4th quarter of recording
        SessionSettings.NeutralAngleEst=mean(M(idx(1)+find(M(idx,10)<Tmargin & M(idx,10)>-Tmargin),8));
        if EMGEnabled
            Sampler.stop();
            sampler.disconnect();
        end
        
        %% Show ROM. Is it big enough for RobUS trials?
        ROM = abs(max(SessionSettings.ROM)-min(SessionSettings.ROM))*180/pi;
        disp(['ROM = ', num2str(ROM), ' deg']) % added by Peter Hordijk 24/02/16
        msgbox(['ROM = ', num2str(ROM), ' deg'])
        
 %% EMG postprocessing        
        if EMGEnabled
            emgpp(1,:) = zeros(size(EMGDat(1,:))); %TA
            [emgpp(2,:),~,~] = fcnLiveProcEMG(EMGDat(1,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %Sol
            [emgpp(3,:),~,~] = fcnLiveProcEMG(EMGDat(2,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %GM
            [emgpp(4,:),~,~] = fcnLiveProcEMG(EMGDat(3,:),filtLow,filtHigh,zeros(5,1),zeros(5,1)); %GL        
        else
            emgpp=zeros(4,1);
        end
%% outputs:        
        OutputInfo.EMGEnabled=EMGEnabled;
        OutputInfo.offline=GUISettings.offline;
        OutputInfo.emgpp=emgpp;
        
        OutputData.AchData=M;
        OutputData.EMGData=EMGDat;
        OutputData.Drivefile=y1;
        OutputData.TrialSettings=TrialSettings;
        
        varargout={OutputInfo,OutputData,SessionSettings};
        set(subjecttext,'String','Ontspan...')
        
        TempA = Get('workspace');
        % TempA = SessionSettings.ROM;
        % Find deviation in drive file:
        % figure, plot(diff(diff(M(:,2))))
        TempB1=find(diff(diff(M(:,2)))>0); TempB2=[TempB1(1)+2000 TempB1(end)-100];
        TempB = [min(M(TempB2(1):TempB2(2),6)) max(M(TempB2(1):TempB2(2),6))];
        % figure, plot(M(:,6))
        ErrPlant = 0; ErrDors = 0;
        NoDegreesLim = 1;
        if TempB(1) < TempA(1)+(NoDegreesLim/57.295) % PlantFlex
                %(TempB(1)/TempA(1)*100) > 96    
            ErrPlant = 1;
        end
        if  TempB(2) > TempA(2)-(NoDegreesLim/57.295)   % DorsFlex
                %(TempB(2)/TempA(2)*100) > 96    
            ErrDors = 1; 
        end
        if ErrPlant==1 && ErrDors==1
            errordlg('Max ROM (both  plant/dorsiflexion) are close to the position of the hardware stops','StopsBoth')
        elseif ErrPlant==1
            errordlg('Max dorsiflexion is close to the position of the hardware stop','StopsPlant')
        elseif ErrDors==1
            errordlg('Max plantar flexion is close to the position of the hardware stop','StopsDors')
        end
        
    end
end
function [hline,subjecttext]=InitFigure(ParentAxesSubject,AxesSubject)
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
%         'Units','Normalized',...
%         'Position',[0.45 0.2 0.1 0.05],...
%         'BackgroundColor',[0.7 0.7 0.7],...
%         'Style','text',...
%         'String','0',...
%         'FontSize',20,...
%         'Visible','off');
end
