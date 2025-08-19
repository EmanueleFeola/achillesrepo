 
function varargout=A1_TorqueROM(varargin)
    global Achilles Set Get Start Stop Create Remove

    % Adjustment Mariska, melding over instellen ROM torque 06/03/2014
    Y = 'Yes';
    N = 'No / not sure';
    Answer = questdlg('Are the torque values in Trial A1 correct?', 'Torque settings A1', Y, N, N);
    if strcmp(Answer, N)
        varargout=[];
        return
    end
    % end adjustment
    
    if nargin==0
        TrialSettings.Description='A1: Torque ROM EMG inc.';
        TrialSettings.Inertia=0.1;
        TrialSettings.Be=0.01;
        TrialSettings.Ke=0;
        TrialSettings.DoFast=0;
        TrialSettings.EMG=1;
        varargout={TrialSettings};
    end

    if nargin==3
        TrialSettings=cell2mat(varargin(:,1));
        SessionSettings=cell2mat(varargin(:,2));
        GUISettings=cell2mat(varargin(:,3));
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,[TrialSettings.Description ' Started'])        
        %% signal/experiment parameters
        % Settings ROM Torque!!!!
        %               CP                   TDC
        % AGE       Plant   Dors        Plant   Dors
        %           ymax2   ymax4       ymax2   ymax4
        % 6-7       4       -6          5       -7
        % 8-9       5       -7.5        6       -8
        % 10-11     6       -7.5        7.5     -10
        % 12+       7.5     -10         10      -13
                
        pow = 1.5;
        params.Signal        ={'Constant' 'SinSpike' 'Constant' 'SinSpike' 'SinSpike' 'Constant'};
        params.Mode          ={'Force'};
        params.tend1= 2;
        params.value1= 0;
        params.ymax2 = 6; % PLANTAIRFLEXION
        % params.tspan2 = abs(params.ymax2)/0.1;
        % params.tspanreturn2 = abs(params.ymax2)/0.1;
        params.tspan2 = abs(params.ymax2)/1.5;
        params.tspanreturn2 = abs(params.ymax2)/1.5;
        params.pow2 = pow;
        params.value3 = 0;
        params.tend3 = 0;
        params.ymax4 = -6  ; % DORSIFLEXION
        % params.tspan4 = abs(params.ymax4)/0.1;
        % params.tspanreturn4 = abs(params.ymax4)/0.1;
        params.tspan4 = abs(params.ymax4)/1.5;
        params.tspanreturn4 = abs(params.ymax4)/1.5;
        params.pow4 = pow;
        params.ymax5 = 0;
        % params.tspan5 = abs(params.ymax5)/0.1;
        % params.tspanreturn5 = abs(params.ymax5)/0.1;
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
        
        %% Change SIGNAL
        
        
        save('pos','y1')
        Drivefile = 'pos.mat';
        T=(length(y1))/2048;
        
        %% Initialise Porti7 & Achilles
%         [device,EMGEnabled,message,EMGdatout]=fcnInitEMG(TrialSettings.EMG);
        fcnInitEMG
        GUISettings.fcnAddInfo(GUISettings.TextBoxFeedback,messageEMG)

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
                [dumidx,dumdat] = Device.ReadBuffer();
                EMGdat(:,EMGidx:EMGidx+dumidx-1)=dumdat;
                EMGidx=EMGidx+dumidx;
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
                EMGtemp=EMGdat(:,1:EMGidx-1);
                EMGdatout=[EMGdatout Device.SamplesToMeasures(EMGdat, ChannelsIndices)];
            end
            OutputInfo.DataRecorded=1;
        end
        SessionSettings.ROM=[min(M(:,8)) max(M(:,8))];
        Tmargin=0.05; % margins around zero torque
        idx=round(.25*length(M(:,1))):round(.75*length(M(:,1))); % discard 1st and 4th quarter of recording
        SessionSettings.NeutralAngleEst=mean(M(idx(1)+find(M(idx,10)<Tmargin & M(idx,10)>-Tmargin),8))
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
        set(subjecttext,'String','Ontspan...')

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
