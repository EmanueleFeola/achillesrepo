function RobinGUI()
%% AchillesGUI V0.09 VersionInfo
% Todo's:
    % save data routine
    % Achilles test protocol
    % review measurements
    % repetitions
    % error/confirm messages (name already exists, are you sure blabla)
    % Pre-built protocols (save template)
    % option for drivefiles from file/generate
    % geef aan dat je bezig bent (met opslaan etc.)
    % choice of monitor channels
    close all 
    clear all
    AchillesAddress='10.30.203.124'; 
    warning('off'); % to avoid TMSi data format error
    %Add global handles for Achilles
    global Set Get Start Stop Remove Achilles
 
    % Create the main window figure
    FigMain=figure('MenuBar','none','Name','Achilles Main','NumberTitle','off','Position',[100,100,500,500],'units','normalized','Color',[0.831373 0.815686 0.784314]);
    GUISettings.FigSubjectView=figure('MenuBar','none','Name','Subject View','NumberTitle','off','Position',[608,100,500,500],'units','normalized');

    % Create the panels in the main window
    SubPanSession    = uipanel('Parent',FigMain,'Title','2. Start Session','Position',[0 0.5 1 0.4]);
    SubPanFeedback   = uipanel('Parent',FigMain,'Title','Message Panel','Position',[0 0 1 0.4]);
    SubPanControl   = uipanel('Parent',FigMain,'Title','','Position',[0 0.4 1 0.1]);
    SubPanInit  = uipanel('Parent',FigMain,'Title','1. Initialize','Position',[0 0.9 1 0.1]);

    % Determine options for subject view in second screen if connected and main window panel otherwise
    [GUISettings.ParentAxesSubject,GUISettings.AxesSubject] = InitParentAxesSubject(GUISettings.FigSubjectView);

    % Geometrics for button and box placement in main window
    d   = 0.02;             % space between comboboxes
    x   = linspace(d,1-d,3);  % x positions of comboboxes
    w   = x(2)-x(1)-d;      % box width
    hb  = 0.1;             % height of buttons
    %% Textboxes
    uicontrol('Parent',SubPanSession,'Style','text','String','Select Session','units','normalized','Position', [x(2) 1-3*hb w 2*hb]);
    uicontrol('Parent',SubPanSession,'Style','text','String','Select Protocol','units','normalized','Position',[x(1) 1-3*hb w 2*hb]);
    TextInfo=uicontrol('Parent',SubPanFeedback,'Style','text','String','','units','normalized','Position',[0 0 1 1],'HorizontalAlignment','left','BackgroundColor',[0 0 0],'ForegroundColor',[0 1 0]);
    %% Listboxes
    ListSelectSession    = uicontrol('Parent',SubPanSession,'Style','popupmenu','string',{'empty'},'units','normalized','Position',[x(2) 1-4*hb w 2*hb],'BackgroundColor','w');
    ListSelectProtocol   = uicontrol('Parent',SubPanSession,'Style','popupmenu','string',{'empty'},'units','normalized','Position',[x(1) 1-4*hb w 2*hb],'BackgroundColor','w');
    %% Buttons
    ButInit             = uicontrol('Parent',SubPanInit,'Style','pushbutton','String','Initialize','units','normalized','Position',[0.1 0.1 0.8 0.8],'backgroundcolor',[1 0 0]);
    
    GUISettings.ButToggleMonitor    = uicontrol('Parent',SubPanControl,'Style','toggle','String','Signal Monitor','units','normalized','Position',[x(1) 0.25 w 0.5]); 
    GUISettings.ButExit             = uicontrol('Parent',SubPanControl,'Style','pushbutton','String','Exit','units','normalized','Position',[x(2) 0.25 w 0.5],'Callback',{@fcnMWExit,GUISettings.ButToggleMonitor});
%     ButEMGInit          = uicontrol('Parent',SubPanControl,'Style','pushbutton','String','Init EMG','units','normalized','Position',[x(2) 0 w 0.5]);
    %% Initialize if possible
    % Add directories to search path
    path(path,[cd '\AchFuncs']);
    path(path,[cd '\Trials']);
    % Test for connection of Achilles to determine offline mode    
    fcnAddInfo(TextInfo,'Searching Achilles...');    
    [GUISettings.offline,dumthilde] = dos(['ping ' AchillesAddress]);
%     GUISettings.offline=1;
    if GUISettings.offline==1 
        run([cd '\AchFuncs\AchillesInitDum.m']) % Init the offline Achilles functions
        fcnAddInfo(TextInfo,['NO Achilles found at ' AchillesAddress '--> Emulator loaded']);    
    else
        AchillesInit(AchillesAddress);  % Init the online Achilles functions
        fcnAddInfo(TextInfo,['Achilles found at ' AchillesAddress ' --> Achilles functions loaded']);    
    end    
   %% Create GUI Settings Structure with all window information
    GUISettings.nMon=3;
    GUISettings.nsecs=4;
    GUISettings.PlotBuffer  = zeros(2048*GUISettings.nsecs,4);          % Buffer of signal history  
    GUISettings.MonLabels = {'time [sec]','position [deg]','torque [Nm]','Drivefile torque [Nm]'}; % Labels for monitored signals on y-axis and time on x-axis
    GUISettings.looppause=0.02;
    GUISettings.MonitorOn=0;
    GUISettings.fcnAddInfo=@fcnAddInfo;
    GUISettings.fcnPromptButtons=@fcnPromptButtons;
    GUISettings.fcnSetPosCos=@fcnSetPosCos;

    uicontrol('Parent',SubPanSession,'Style','pushbutton','String','Run Session','units','normalized','Position',[x(1) 0.25  2*w+d 3*hb],'Callback',{@fcnProtocolPlayer,ListSelectProtocol,ListSelectSession,GUISettings,TextInfo}); 
    %% Add Function callbacks for all figure actions (after creation of uicontrols)
    set(ListSelectProtocol,'Callback',{@fcnMWSelectProtocol,ListSelectSession})
    set(ListSelectSession,'Callback',{@fcnMWAddSession,ListSelectSession,ListSelectProtocol,TextInfo})

    if ~isempty(fcnDirString([cd '\Data\Protocols\'],'dirs'))
        set(ListSelectProtocol,'String',fcnDirString([cd '\Data\Protocols\'],'dirs'))
    end
    set(ListSelectProtocol,'String',[get(ListSelectProtocol,'String');'Open Protocol Editor...'])
%     set(ButEMGInit,'Callback',{@EMGcheckButton,GUISettings})
    set(GUISettings.ButToggleMonitor,'Callback',{@fcnMWToggleMonitor,GUISettings})
    set(ButInit,'Callback',{@fcnMWInitWorkSpace,TextInfo})
    %% Set default values
    set(ListSelectProtocol,'Value',1)
    fcnMWSelectProtocol(ListSelectProtocol,1,ListSelectSession)
    set(ListSelectSession,'Value',1)
    set(ButInit,'backgroundcolor',[0 1 0])

    if strcmp(Get('state'),'offline')
        fcnAddInfo(TextInfo,'Achilles Initialized (Offline mode)')
    elseif ~strcmp(Get('state'),'pre-init')
        set(ButInit,'backgroundcolor',[0 1 0])
        fcnAddInfo(TextInfo,'Achilles Initialized')
    elseif strcmp(Get('state'),'pre-init')
        set(ButInit,'backgroundcolor',[1 0 0])
    end   
end
%% Functions for main window callbacks
function fcnMWSelectProtocol(ListSelectProtocol,event,ListSelectSession)
    %% fcnMWSelectProtocol(ListSelectProtocol,event,ListSelectSession,ListProtTrials,ListCompTrials,ListTrialSettings,ListTrialValues)
    % Function in response to selecting protocol in main window. Function
    % refreshes the available sessions and trials with corresponding
    % settings and values.
    val=get(ListSelectProtocol,'Value');
    if ~isempty(get(ListSelectProtocol,'String'))
        protstring  = get(ListSelectProtocol,'String');
        protname    = cell2mat(protstring(val,:));
        if strcmp(protname,'Open Protocol Editor...');
            fcnProtEditor;
        else
            sessstring = fcnDirString([cd '\Data\Protocols\' protname ],'dirs');
            if ~isempty(sessstring)
                set(ListSelectSession,'String',[sessstring;'Add Session...']);
                set(ListSelectSession,'Value',-1+size(get(ListSelectSession,'String'),1));
            else 
                set(ListSelectSession,'String',{'Add Session...'});
            end
        end
    end
    
end
function fcnMWAddSession(handle,event,ListSelectSession,ListSelectProtocol,TextInfo)
    %% fcnMWAddSession(handle,event,ListSelectSession,ListSelectProtocol,ListProtTrials,ListCompTrials,ListTrialSettings,ListTrialValues)
    % Function to Add a session to the list.
    if handle==event;end;
    sesstring           = get(ListSelectSession,'String');
    sesname                 = cell2mat(sesstring(get(ListSelectSession,'value'),1));    
    if strcmp(sesname,'Add Session...');
        protstring          = get(ListSelectProtocol,'String');
        protname                = cell2mat(protstring(get(ListSelectProtocol,'value'),1));
        [Protocol,dumthilde,isloaded]   = fcnLoadProtocol(ListSelectProtocol);
        if isfield(Protocol,'TrialSettings')
            newsession              = cell2mat(inputdlg('Enter session name:','New session'));
            DirCell=fcnDirString([cd '\Data\Protocols\' protname ],'dirs');
            if ~isempty(newsession)
                if sum(ismember(DirCell,newsession))<1
                    if isloaded==1
                        Session.TrialList       = Protocol.TrialList;
                        Session.TrialSettings   = Protocol.TrialSettings;
                        Session.TrialCompleted  = zeros(size(Session.TrialList));
                        Session.TrialRepetitions= Protocol.TrialRepetitions;
                        Session.SessionSettings = [];
                        Session.ProtocolName    = Protocol.Name;
                        Session.Name            = newsession;
                        mkdir([cd '\Data\Protocols\' protname ],newsession);

                        if size(Session.Name,2)>0
                            savefile = [cd '\Data\Protocols\' protname '\' newsession '\' newsession '.mat'];  
                            save(savefile,'Session')
                        elseif size(Session.Name,2)==0
                            savefile = [cd '\Data\Protocols\' protname '\' newsession '\default.mat'];  
                            save(savefile,'Session')
                        end
                        if strcmp(get(ListSelectSession,'String'),'empty')
                            set(ListSelectSession,'String',{newsession},'Value',size(get(ListSelectSession,'String'),1));    
                        else
                            set(ListSelectSession,'String',[get(ListSelectSession,'String');newsession],'Value',size(get(ListSelectSession,'String'),1));
                        end
                        set(ListSelectSession,'value',length(get(ListSelectSession,'String')));
                    end
                else
                    fcnAddInfo(TextInfo,'Session name already exists-> try another name');    
                end
            end
        else
            fcnAddInfo(TextInfo,['Protocol [ ' protname ' ] is empty, Sessions can be added only to non-empty protocols --> use the Protocol Editor']);    
        end
    end
end
function fcnMWToggleMonitor(handle,event,GUISettings)
    %% fcnMWToggleMonitor(handle,event,GUISettings)
    % Function to start the signal monitor in main window.
    global  Set Start Stop Achilles
    figMonitor = figure('MenuBar','none','Name','Signal Monitor','NumberTitle',...
        'off','Position',[100,100,715,500],'units','normalized','color',[0.8 0.8 0.8]);
%     uicontrol('Parent',figMonitor,'Style','pushbutton','String','Close','units','normalized','Position',[0.5 0 0.1 0.2],'Callback','close(gcf)');

    %% Setup monitor channels for the monitoring of signals
    % This is the right panel in the main window to display monitored
    % signals.
%     MonLabels = {'time [sec]','position [deg]','torque [Nm]','Drivefile torque [Nm]'}; % Labels for monitored signals on y-axis and time on x-axis
    
    % Determine plot settings for signal monitor on the right in main window 
    [GUISettings.MonAxes,GUISettings.MonPlots,GUISettings.PlotBuffer] = fcnSetupMonitors(figMonitor,GUISettings);

%     if event==0&&handle==0;end;
    set(GUISettings.ButExit,'String','Stop')
    tic
    if get(GUISettings.ButToggleMonitor,'Value')==1
        Set('dataloggerFlush',512,1,'sampletime','#Achilles.Meas position','#Achilles.Meas torque','#Achilles.DriveFile.Output torque');
        Achilles.matrixColumnCount=4; %% needed to prevent growth of data matrix->contact MOOG, something with workspaces and functions
        Start('dataloggerFlush');
        while get(GUISettings.ButToggleMonitor,'Value')==1
              GUISettings.PlotBuffer=fcnRefreshMonitor(GUISettings);
        end
        close(figMonitor)
        Stop('dataloggerFlush')
    end
end
function fcnMWExit(ButExit,event,ButToggleMonitor)
    %% fcnMWExit(ButExit,event,ButToggleMonitor)
    % Function to exit the main window
    if event==0;end;
    if get(ButToggleMonitor,'Value') == 0
        close all
    else
        set(ButToggleMonitor,'Value',0)        
        set(ButExit,'String','Exit')
    end
end
function fcnMWInitWorkSpace(ButInit,event,TextInfo)
    %% fcnMWInitWorkSpace(ButInit,event)
    % Function to init the workspace of the Achilles
    
    global Get Set
    if strcmp(Get('state'),'offline')
         set(ButInit,'backgroundcolor',[0 1 0])
         fcnAddInfo(TextInfo,'Achilles Initialized (Offline mode)')
    elseif strcmp(Get('state'),'pre-init')
        init = 'pre-init';
        attempts = 0;
        while strcmp(init,'pre-init') && attempts < 10
            Set('state','init');
            pause(0.1)
            init = Get('state');
            attempts = attempts+1;
        end
        
        if ~strcmp(Get('state'),'pre-init')
            set(ButInit,'backgroundcolor',[0 1 0])
            fcnAddInfo(TextInfo,'Achilles Initialized')

        else
            fprintf(2,'---ERROR---\n fcnInitWorkSpace(): Set(''state'',''init'') failed!')
            set(ButInit,'backgroundcolor',[1 0 0])
            return
        end
    else
        Set('state','off');
        pause(0.5)       
        Set('state','init');
        
        set(ButInit,'backgroundcolor',[0 1 0])
        fcnAddInfo(TextInfo,'Achilles Initialized')

    end
end
%% Functions for Protocol & Session Editor
function fcnProtEditor(handle,event)
    global ButTrial
    % Geometrics for button and box placement in main window
    hb=0.1;             % height of buttons
    wb=0.2;             
    FigProtEditor = figure('MenuBar','none','Name','Protocol Editor','NumberTitle',...
        'off','Position',[100,100,1000,500],'units','normalized','color',[0.8 0.8 0.8]);
    SubPanProtManager = uipanel('Parent',FigProtEditor,'Title','Protocol Manager','Position',[0 0.8 0.4 0.2]);
    SubPanAvTrials = uipanel('Parent',FigProtEditor,'Title','Available Trials','Position',[0 0.4 0.2 0.4]);
    SubPanProtContents = uipanel('Parent',FigProtEditor,'Title','Protocol Contents','Position',[0.45 0 0.55 1],'backgroundcolor',[0.8 0.8 0.8]);
    SubPanTrialSettings = uipanel('Parent',FigProtEditor,'Title','Trial Settings','Position',[0 0 0.4 0.4]);
    SubPanControls = uipanel('Parent',FigProtEditor,'Title','','Position',[0.2 0.4 0.2 0.4]);
    % Listboxheaders
    uicontrol('Parent',SubPanProtManager,'Style','text','String','Select Protocol:','units','normalized','Position',[0 0 wb 1]);
    
    % Listboxes
    ListSelectProtocol   = uicontrol('Parent',SubPanProtManager,'Style','popupmenu','String',{'empty'},'units','normalized','Position',[0 0.6 0.5 0.2],'BackgroundColor','w');
    ListAvTrials         = uicontrol('Parent',SubPanAvTrials,'Style','listbox','units','normalized','Position',[0 0 1 1],'BackgroundColor','w');
    ListTrialSettings    = uicontrol('Parent',SubPanTrialSettings,'Style','listbox','units','normalized','Position',[0 0 0.35 1],'BackgroundColor','w');
    ListTrialValues      = uicontrol('Parent',SubPanTrialSettings,'Style','listbox','units','normalized','Position',[0.3 0 0.6 1],'BackgroundColor','w');
    % Buttons
    ButTrial=[];% will be filled later
    uicontrol('Parent',SubPanProtManager,'Style','pushbutton','String','Add','units','normalized','Position',[0.55 0.6 0.4 0.2],'Callback',{@fcnPEAddProtocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanProtManager,'Style','pushbutton','String','Rename','units','normalized','Position',[0.55 0.4 0.4 0.2],'Callback',{@fcnPESave,FigProtEditor});
    uicontrol('Parent',SubPanProtManager,'Style','pushbutton','String','Close','units','normalized','Position',[0.55 0.2 0.4 0.2],'Callback','close(gcf);RobinGUI');
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','Add T to P->','units','normalized','Position',[0.1 8*hb 4*wb hb],'Callback',{@fcnPEAddTrial,ListSelectProtocol,ListAvTrials,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','<-Remove T from P','units','normalized','Position',[0.1 7*hb 4*wb hb],'Callback',{@fcnPERemoveTrial,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','Up','units','normalized','Position',[0.3 1*hb 2*wb hb],'Callback',{@fcnPEUpTrial,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','Down','units','normalized','Position',[0.3 0*hb 2*wb hb],'Callback',{@fcnPEDownTrial,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','Left','units','normalized','Position',[0.1 0*hb wb 2*hb],'Callback',{@fcnPELeftTrial,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','Right','units','normalized','Position',[0.7 0*hb wb 2*hb],'Callback',{@fcnPERightTrial,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','Add Condition','units','normalized','Position',[0.1 6*hb 4*wb hb],'Callback',{@fcnAddCondition,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','text','String','Repetitions','units','normalized','Position',[0.1 5*hb 4*wb hb]);
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','+','units','normalized','Position',[0.1 4*hb 2*wb hb],'Callback',{@fcnPERepPlus,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanControls,'Style','pushbutton','String','-','units','normalized','Position',[0.1+2*wb 4*hb 2*wb hb],'Callback',{@fcnPERepMin,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    uicontrol('Parent',SubPanTrialSettings,'Style','pushbutton','String','Edit','units','normalized','Position',[0.9 0 0.1 1],'Callback',{@fcnPEEditSetting,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents});
    %% Add Function callbacks for all figure actions (after creation of uicontrols)
    set(ListSelectProtocol,'Callback',{@fcnPESelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents})   
    set(ListTrialSettings,'Callback',{@fcnPESelectSetting,ListTrialValues})   
    set(ListTrialValues,'Callback',{@fcnPESelectSetting,ListTrialSettings})

    % Fill list boxes with directory contents
    if ~isempty(fcnDirString([cd '\Data\Protocols\'],'dirs'))
        set(ListSelectProtocol,'String',fcnDirString([cd '\Data\Protocols\'],'dirs')) % List available protocols
        event = 1; % Vital check value, must be 1 to work
        set(ListSelectProtocol,'Value',1)
        fcnPESelectProtocol(ListSelectProtocol,event,ListTrialSettings,ListTrialValues,SubPanProtContents)
    end
    set(ListAvTrials,'String',fcnDirString([cd '\Trials\*.m'],'mfiles'))    % List available trials
end
function fcnPESelectProtocol(ListSelectProtocol,event,ListTrialSettings,ListTrialValues,SubPan)
    %% fcnPESelectProtocol(ListSelectProtocol,event)
    % Function for the selection of a protocol in the protocol editor.
%     if ~isempty(protname)
        global ButTrial
        [Protocol,dumthilde,dumthilde] = fcnLoadProtocol(ListSelectProtocol);
        PlayerMode=[];
        fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode);
%     end
end
function fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,Selected,PlayerMode)
    global ButTrial
    if isfield(Protocol,'TrialSettings')
        if ~isempty(Protocol.TrialSettings)
            ButTrial=zeros(size(Protocol.TrialSettings));
            yr=linspace(1,0,size(Protocol.TrialSettings,1)+1);
            hr=yr(1)-yr(2);
            x0=0;
            w=1;
            Nb=sum(~cellfun(@isempty,Protocol.TrialList),2);
            dum=reshape(~cellfun(@isempty,Protocol.TrialList)',max(Nb)*length(Nb),1);
            ButNum=reshape(cumsum(dum).*dum,max(Nb),length(Nb))';
            for ii=1:size(Protocol.TrialSettings,1)
                for jj=1:Nb(ii)
                    dum=cell2mat(Protocol.TrialSettings(ii,jj));
                    ButText=[num2str(Protocol.TrialRepetitions(ii,jj)) 'X ' dum.Description];
                    ButTrial(ii,jj)=uicontrol('Parent',SubPan,'Style','togglebutton','String',...
                                    ButText,'units','normalized','Position',...
                                    [x0+(jj-1)*w/Nb(ii) yr(ii+1) w/Nb(ii) hr],...
                                    'Callback',{@fcnSelectTrialArray,Protocol,ListTrialSettings,ListTrialValues,PlayerMode},...
                                    'Tag',num2str(ButNum(ii,jj)));
                    fr=0.2;
                    xr=linspace(x0+(jj-1)*w/Nb(ii),x0+(jj)*w/Nb(ii),Protocol.TrialRepetitions(ii,jj)+1);
                    for kk=1:Protocol.TrialRepetitions(ii,jj);
                        if kk<=Protocol.TrialCompleted(ii,jj)
                            col=[0 1 0];
                        else
                            col=[1 1 1];
                        end
                        uicontrol('Parent',SubPan,'Style','togglebutton','String','','units','normalized','Position',[xr(kk) yr(ii+1) w/Nb(ii)/Protocol.TrialRepetitions(ii,jj) fr*hr],'HorizontalAlignment','center','BackgroundColor',col,'enable','off');
                    end

                end
           end
        end
        if ~isempty(Selected) && Selected(1)<=size(ButTrial,1) && Selected(2)<=size(ButTrial,2)
            set(ButTrial(Selected(1),Selected(2)),'Value',1);
            if ~isempty(PlayerMode);
                
                set(cell2mat(PlayerMode(1)),'String','Play')
            end
        end
    else
        delete(get(SubPan,'Children'));
        ButTrial=[];
    end
end
function fcnSelectTrialArray(ButCurrent,event,Protocol,ListTrialSettings,ListTrialValues,PlayerMode)
    global ButTrial
%     [Protocol,~,isloaded] = fcnLoadProtocol(ListSelectProtocol);
    Nb=sum(~cellfun(@isempty,Protocol.TrialList),2);
%     Nbcs=[0;cumsum(Nb)];
    dum=reshape(~cellfun(@isempty,Protocol.TrialList)',max(Nb)*length(Nb),1);
    ButNum=reshape(cumsum(dum).*dum,max(Nb),length(Nb))';
    for ii=1:size(Protocol.TrialSettings,1)
        for jj=1:Nb(ii)
            if ButTrial(ii,jj)>0
                set(ButTrial(ii,jj),'Value',0);
            end
        end
    end
    set(ButTrial(str2double(get(ButCurrent,'Tag'))==ButNum),'Value',1);
%     for ii=setxor(1:length(ButTrial),str2double(get(ButCurrent,'Tag')));
%         set(ButTrial(ii),'Value',0);
%     end
    if  isfield(Protocol,'TrialSettings')
            trialsettings   = Protocol.TrialSettings{str2double(get(ButCurrent,'Tag'))==ButNum};
            settingstring   = fieldnames(trialsettings);
            valuecell       = struct2cell(trialsettings);
            set(ListTrialSettings,'String',settingstring);
            set(ListTrialValues,'String',valuecell);
    end
    if ~isempty(PlayerMode);
        set(cell2mat(PlayerMode(1)),'String','Play')
        fcnAddInfo(cell2mat(PlayerMode(8)),['Trial ' trialsettings.Description ' Selected, press play to start'])
%         {@fcnRunTrial,ListSelectSession,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,GUISettings,TextInfo}
        set(cell2mat(PlayerMode(1)),'CallBack',{@fcnRunTrial,cell2mat(PlayerMode(2)),cell2mat(PlayerMode(3)),cell2mat(PlayerMode(4)),cell2mat(PlayerMode(5)),cell2mat(PlayerMode(6)),cell2mat(PlayerMode(7)),cell2mat(PlayerMode(8))})
    end
end
function fcnPESelectSetting(ListProt1,event,ListProt2)
    %% fcnPESelectSetting(ListProt1,event,ListProt2)
    % Function for selecting trialsettings in the protocol editor.
    set(ListProt2,'Value',get(ListProt1,'Value'));
    set(ListProt2,'ListBoxTop',get(ListProt1,'ListBoxTop'));
end
function fcnPEAddProtocol(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
    %% fcnPEAddProtocol(handle,event,ListSelectProtocol)
    % Function to add a protocol in the protocol editor. This can be done
    % from template or completely new, always with new name from input
    % dialog box.
    newProtocol              = cell2mat(inputdlg('Enter protocol name:','New protocol'));
    nameok=0;

    protstring=get(ListSelectProtocol,'String');
    if sum(strcmp(protstring,newProtocol))==0 && size(newProtocol,2)>0
        if strcmp(protstring(1,:),'empty')
            set(ListSelectProtocol,'String',{newProtocol})
        else
            set(ListSelectProtocol,'String',[protstring;newProtocol])
        end
        nameok=1;
        mkdir([cd '\Data\Protocols\'],newProtocol);
        Protocol.Name = newProtocol;
        Protocol.IsStarted=0;
        savefile=[cd '\Data\Protocols\' newProtocol '\' newProtocol];  
        save(savefile,'Protocol')
        set(ListSelectProtocol,'Value',size(get(ListSelectProtocol,'String'),1))
        fcnPESelectProtocol(ListSelectProtocol,event,ListTrialSettings,ListTrialValues,SubPan)
    else
        errordlg('Name invalid or already exists, enter another name','Name invalid')
%         newProtocol              = cell2mat(inputdlg('Name already exists or invalid, enter protocol name:','New protocol'));
    end
   
end
function fcnPEAddTrial(handle,event,ListSelectProtocol,ListAvTrials,ListTrialSettings,ListTrialValues,SubPan)
    %% fcnPEAddTrial(handle,event,ListSelectProtocol,ListProtTrials,ListAvTrials)
    % Function in response to adding a trial to the trial list of a
    % protocol.
%     global ButTrial
    % Load the Protocol data
    [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
    
    % When session data is successfully loaded
    if isloaded == 1   
        % Get the name of the selected trial
        TrialString     = get(ListAvTrials,'String'); % Get the names of all available trials
        TrialFile       = cell2mat(TrialString(get(ListAvTrials,'value'),1));  % Get the name of the selected trial
        TrialFile       = TrialFile(1:end-2); % Delete .m of the trial name
        
        % Get the default trial settings
        homedir = cd; % Get current directory
        cd([homedir '\Trials\']);   % Change the current folder
        TrialSettings = feval(TrialFile);   % Get the default trial settings from the file
        cd(homedir);    % Change the directory to the home directory again
      
        % Add information to the protocol file
        if ~isfield(Protocol,'TrialList') % When no trials are yet added
            Protocol.TrialList        = {TrialFile};
            Protocol.TrialSettings    = {TrialSettings};
            Protocol.TrialCompleted   = 0;
            Protocol.TrialRepetitions = 1;
             
            
        else % When there are already trials present in the session
            CurLength=size(Protocol.TrialList,1);
            Protocol.TrialList(CurLength+1,1)       = {TrialFile};
            Protocol.TrialSettings(CurLength+1,1)   = {TrialSettings};
            Protocol.TrialCompleted(CurLength+1,1)  = 0;
            Protocol.TrialRepetitions(CurLength+1,1)  = 1;
        end
        
        % Update information to list boxes
        PlayerMode=[];
        fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode)
        % Save the Session structure file to the location of the selected protocol and session
        save(loadfile,'Protocol');
    end
end
function fcnPERemoveTrial(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
%% Function in response to deleting a trial from the trial list    
global ButTrial
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end

    if handle==event;end;
    if ~isempty(Selected);
        % Load the Session data 
        [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
        Ncond=sum(~cellfun(@isempty,Protocol.TrialList),2);
        % When session data is successfully loaded
        if isloaded==1
            if Ncond(Selected(1))==1
                Protocol.TrialList = Protocol.TrialList(setxor(1:size(Protocol.TrialList,1),Selected(1)),:);   
                Protocol.TrialSettings=Protocol.TrialSettings(setxor(1:size(Protocol.TrialSettings,1),Selected(1)),:);
                Protocol.TrialCompleted=Protocol.TrialCompleted(setxor(1:size(Protocol.TrialCompleted,1),Selected(1)),:);
                Protocol.TrialRepetitions=Protocol.TrialRepetitions(setxor(1:size(Protocol.TrialRepetitions,1),Selected(1)),:);
            end
            if Ncond(Selected(1))>1
                Protocol.TrialList(Selected(1),:) = [Protocol.TrialList(Selected(1),setxor(1:size(Protocol.TrialList,2),Selected(2))),{''}] ;   
                Protocol.TrialSettings(Selected(1),:) = [Protocol.TrialSettings(Selected(1),setxor(1:size(Protocol.TrialSettings,2),Selected(2))),{''}] ;   
                Protocol.TrialCompleted(Selected(1),:) = [Protocol.TrialCompleted(Selected(1),setxor(1:size(Protocol.TrialCompleted,2),Selected(2))),0] ;   
                Protocol.TrialRepetitions(Selected(1),:) = [Protocol.TrialRepetitions(Selected(1),setxor(1:size(Protocol.TrialRepetitions,2),Selected(2))),0] ;   

                if max(sum(~cellfun(@isempty,Protocol.TrialList),2))<size(Protocol.TrialList,2)
                    Protocol.TrialList=Protocol.TrialList(:,1:end-1);
                    Protocol.TrialSettings=Protocol.TrialSettings(:,1:end-1);
                    Protocol.TrialCompleted=Protocol.TrialCompleted(:,1:end-1);
                    Protocol.TrialRepetitions=Protocol.TrialRepetitions(:,1:end-1);

                end
            end
            % Save the Session structure file to the location of the selected
            % protocol and session
            save(loadfile,'Protocol')
            PlayerMode=[];
            fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode);
            set(ButTrial(Selected(1),Selected(2)),'Value',1)
        else % If the file is not loaded the name in prottrials is set to default
    %         set(ListProtTrials,'String','default');   
        end
    end
end 
function fcnPEUpTrial(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
%% Function in response to moving a trial up in the the trial list
    if handle == event;end; % Vital value must be 1
    global ButTrial
    Selected=[];
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    if ~isempty(Selected);
        % Load the Session data 
        [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
%         Ncond=sum(~cellfun(@isempty,Protocol.TrialList),2);
        Ntrials=size(Protocol.TrialList,1);
        % When session data is successfully loaded
        if isloaded==1
            if Selected(1)>1;
                dum=[1:(Selected(1)-2) Selected(1) Selected(1)-1 (Selected(1)+1):Ntrials];
                Protocol.TrialList = Protocol.TrialList(dum,:);   
                Protocol.TrialSettings=Protocol.TrialSettings(dum,:);
                Protocol.TrialCompleted=Protocol.TrialCompleted(dum,:);
                Protocol.TrialRepetitions=Protocol.TrialRepetitions(dum,:);
                save(loadfile,'Protocol')
                PlayerMode=[];
                fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode);
                set(ButTrial(Selected(1)-1,Selected(2)),'Value',1)
            end
        end
    end
end
function fcnPELeftTrial(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
%% Function in response to moving a trial up in the the trial list
    if handle == event;end; % Vital value must be 1
    global ButTrial
    Selected=[];
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    if ~isempty(Selected);
        % Load the Session data 
        [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
        Ncond=sum(~cellfun(@isempty,Protocol.TrialList),2);
%         Ntrials=size(Protocol.TrialList,1);
        % When session data is successfully loaded
        if isloaded==1
            if Selected(2)>1;
                dum=[1:(Selected(2)-2) Selected(2) Selected(2)-1 (Selected(2)+1):max(Ncond)];
                Protocol.TrialList(Selected(1),:) = Protocol.TrialList(Selected(1),dum);   
                Protocol.TrialSettings(Selected(1),:)=Protocol.TrialSettings(Selected(1),dum);
                Protocol.TrialCompleted(Selected(1),:)=Protocol.TrialCompleted(Selected(1),dum);
                Protocol.TrialRepetitions(Selected(1),:)=Protocol.TrialRepetitions(Selected(1),dum);

                save(loadfile,'Protocol')
                PlayerMode=[];
                fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode);
                set(ButTrial(Selected(1),Selected(2)-1),'Value',1)
            end
        end
    end
end
function fcnPERightTrial(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
%% Function in response to moving a trial up in the the trial list
    if handle == event;end; % Vital value must be 1
    global ButTrial
    Selected=[];
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    if ~isempty(Selected);
        % Load the Session data 
        [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
        Ncond=sum(~cellfun(@isempty,Protocol.TrialList),2);
%         Ntrials=size(Protocol.TrialList,1)
        % When session data is successfully loaded
        if isloaded==1
            if Selected(2)<Ncond(Selected(1));
                dum=[1:(Selected(2)-1) Selected(2)+1 Selected(2) (Selected(2)+2):max(Ncond)];
                Protocol.TrialList(Selected(1),:) = Protocol.TrialList(Selected(1),dum);   
                Protocol.TrialSettings(Selected(1),:)=Protocol.TrialSettings(Selected(1),dum);
                Protocol.TrialCompleted(Selected(1),:)=Protocol.TrialCompleted(Selected(1),dum);
                Protocol.TrialRepetitions(Selected(1),:)=Protocol.TrialRepetitions(Selected(1),dum);

                save(loadfile,'Protocol')
                PlayerMode=[];
                fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode);
                set(ButTrial(Selected(1),Selected(2)+1),'Value',1)
            end
        end
    end
end
function fcnPEDownTrial(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
%% Function in response to moving a trial down in the the trial list
        if handle == event;end; % Vital value must be 1
        global ButTrial
        Selected=[];
        for ii=1:size(ButTrial,1);
            for jj=1:size(ButTrial,2)
                if ButTrial(ii,jj)>0
                    if get(ButTrial(ii,jj),'Value')==1
                      Selected=[ii jj];
                    end
                end
            end
        end
        if ~isempty(Selected);
            % Load the Session data 
            [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
%             Ncond=sum(~cellfun(@isempty,Protocol.TrialList),2);
            Ntrials=size(Protocol.TrialList,1);
            % When session data is successfully loaded
            if isloaded==1
                if Selected(1)<Ntrials;
                    dum=[1:(Selected(1)-1) Selected(1)+1 Selected(1) (Selected(1)+2):Ntrials];
                    Protocol.TrialList = Protocol.TrialList(dum,:);   
                    Protocol.TrialSettings=Protocol.TrialSettings(dum,:);
                    Protocol.TrialCompleted=Protocol.TrialCompleted(dum,:);
                    Protocol.TrialRepetitions=Protocol.TrialRepetitions(dum,:);

                    save(loadfile,'Protocol')
                    PlayerMode=[];
                    fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode);
                    set(ButTrial(Selected(1)+1,Selected(2)),'Value',1)
                end
            end
        end
end
function fcnPEEditSetting(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
    if handle==event;end;
    global ButTrial
    PlayerMode=[];
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    [Protocol,loadfile,isloaded]=fcnLoadProtocol(ListSelectProtocol);
   
    if isloaded==1
%          if Protocol.IsStarted
%             errordlg('Protocol already started, editing not possible','No editing possible')
%         else
            trialsettings=cell2mat(Protocol.TrialSettings(Selected(1),Selected(2)));
            settingstring=fieldnames(trialsettings);
            inputcell=inputdlg('Enter new setting:','Edit Setting');
            if isnumeric(eval(['trialsettings.' cell2mat(settingstring(get(ListTrialSettings,'Value'),:))]))
                newsetting=str2double(cell2mat(inputcell));
                if isempty(newsetting)==0 && isnan(newsetting)==0
                    eval(['trialsettings.' cell2mat(settingstring(get(ListTrialSettings,'Value'),:)) '= newsetting;']);
                    eval(['Protocol.TrialSettings(' num2str(Selected(1)) ',' num2str(Selected(2))  ')={trialsettings};'])
                    save(loadfile,'Protocol');
    %                 fcnPESelectTrial(ListProtTrials,0,ListSelectProtocol,ListTrialSettings,ListTrialValues)
                    fcnSelectTrialArray(ButTrial(Selected(1),Selected(2)),event,Protocol,ListTrialSettings,ListTrialValues,PlayerMode)
                end
            end
            if isnumeric(eval(['trialsettings.' cell2mat(settingstring(get(ListTrialSettings,'Value'),:))]))==0
                newsetting=cell2mat(inputcell);
                if isempty(newsetting)==0
                    eval(['trialsettings.' cell2mat(settingstring(get(ListTrialSettings,'Value'),:)) '= newsetting;']);
                    eval(['Protocol.TrialSettings(' num2str(Selected(1)) ',' num2str(Selected(2))  ')={trialsettings};'])
                    save(loadfile,'Protocol');
    %                 fcnPESelectTrial(ListProtTrials,0,ListSelectProtocol,ListTrialSettings,ListTrialValues)
                    fcnSelectTrialArray(ButTrial(Selected(1),Selected(2)),event,Protocol,ListTrialSettings,ListTrialValues,PlayerMode)
                end
            end
            fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,Selected,PlayerMode);
%          end
    end
end
function fcnPERepPlus(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
    global ButTrial
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    [Protocol,loadfile,isloaded]=fcnLoadProtocol(ListSelectProtocol);
    Protocol.TrialRepetitions(Selected(1),Selected(2))=Protocol.TrialRepetitions(Selected(1),Selected(2))+1;
    save(loadfile,'Protocol');
    PlayerMode=[];
    fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,Selected,PlayerMode);
end
function fcnPERepMin(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
    global ButTrial
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    [Protocol,loadfile,isloaded]=fcnLoadProtocol(ListSelectProtocol);
    if Protocol.TrialRepetitions(Selected(1),Selected(2))>1
        Protocol.TrialRepetitions(Selected(1),Selected(2))=Protocol.TrialRepetitions(Selected(1),Selected(2))-1;
    end
    save(loadfile,'Protocol');
    PlayerMode=[];
    fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,Selected,PlayerMode);
end
function fcnAddCondition(handle,event,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan)
    global ButTrial
    Selected=[];
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol);
    if isloaded == 1 && ~isempty(Selected);       
        % Get the name of the selected trial
        TrialFile       = cell2mat(Protocol.TrialList(Selected(1),Selected(2)));%TrialFile(1:end-2); % Delete .m of the trial name
        
        % Get the default trial settings
        homedir = cd; % Get current directory
        cd([homedir '\Trials\']);   % Change the current folder
        TrialSettings = feval(TrialFile);   % Get the default trial settings from the file
        cd(homedir);    % Change the directory to the home directory again
        dum=sum(~cellfun(@isempty,Protocol.TrialList),2);
        CurLength=dum(Selected(1));
        Protocol.TrialList(Selected(1),CurLength+1)       = {TrialFile};
        Protocol.TrialSettings(Selected(1),CurLength+1)   = {TrialSettings};
        Protocol.TrialCompleted(Selected(1),CurLength+1)  = 0;
        Protocol.TrialRepetitions(Selected(1),CurLength+1)  = 1;

        save(loadfile,'Protocol');

        % Update information to list boxes
        PlayerMode=[];
        fcnDisplayTrialArray(Protocol,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPan,[],PlayerMode)
        set(ButTrial(Selected(1),Selected(2)),'Value',1)
    end
end
%% Functions for Protocol Player
function fcnProtocolPlayer(handle,event,ListSelectProtocol,ListSelectSession,GUISettings,TextInfo)
%     global ButTrial
    % Geometrics for button and box placement in main window
    Protocolstring  = get(ListSelectProtocol,'String');
    Sessionstring   = get(ListSelectSession,'String');
    protname    = cell2mat(Protocolstring(get(ListSelectProtocol,'value'),:));
    sessionname = cell2mat(Sessionstring(get(ListSelectSession,'value'),:));
    if ~strcmp(sessionname,'Add Session...')
        namestring=['Protocol Player, Protocol Name: ' protname ', Session Name: ' sessionname];
        FigProtPlayer = figure('MenuBar','none','Name',namestring,'NumberTitle',...
            'off','Position',[100,100,500,500],'units','normalized','color',[0.8 0.8 0.8]);
        
        SubPanFeedback = uipanel('Parent',FigProtPlayer,'Title','Experiment Feedback','Position',[0 0 1 0.4]);
        SubPanControls = uipanel('Parent',FigProtPlayer,'Title','','Position',[0.75 0.4 0.25 0.2]);
        SubPanPrompt = uipanel('Parent',FigProtPlayer,'Title','','Position',[0 0.4 0.75 0.2]);
        SubPanProtContents = uipanel('Parent',FigProtPlayer,'Title','Protocol Contents','Position',[0 0.6 1 0.4],'backgroundcolor',[0.8 0.8 0.8]);
        
        loadfile    = [cd '\Data\Protocols\' protname '\' sessionname '\' sessionname '.mat']; % Define the file location with protocol properties
        if exist(loadfile,'file') == 2              
            try load(loadfile,'Session');
%                 isloaded = 1;
            catch err
%                 isloaded = 0;
                Session=[];
%                 loadfile='';
                fprintf(2,'---ERROR---\n fcnLoadSession(): No sessionstring present.\n');
                disp(err)
            end 
        end
        TextInfo=uicontrol('Parent',SubPanFeedback,'Style','text','String','Protocol player ready, select trial and press play to start','units','normalized','Position',[0 0 1 1],'HorizontalAlignment','left','BackgroundColor',[0 0 0],'ForegroundColor',[0 1 0]);
        ListTrialSettings    = uicontrol('Parent',SubPanProtContents,'Style','listbox','units','normalized','Position',[0 0 0.35 1],'BackgroundColor','w','visible','off');
        ListTrialValues      = uicontrol('Parent',SubPanProtContents,'Style','listbox','units','normalized','Position',[0.3 0 0.6 1],'BackgroundColor','w','visible','off');
        TextWaitbarBG=uicontrol('Parent',SubPanPrompt,'Style','text','String','','units','normalized','Position',[0 0 1 0.2],'HorizontalAlignment','left','BackgroundColor',[1 1 1],'Tag','nodel');
        TextWaitbarFG=uicontrol('Parent',SubPanPrompt,'Style','text','String','','units','normalized','Position',[0 0 0.0001 0.2],'HorizontalAlignment','left','BackgroundColor',[1 0 0],'Tag','nodel');
        
        GUISettings.FeedbackText=TextInfo;
        GUISettings.ButPrompt=[];
        GUISettings.Progressbar=TextWaitbarFG;
        GUISettings.ButStop=uicontrol('Parent',SubPanControls,'Style','togglebutton','String','Stop','units','normalized','Position',[0.1 0.1 0.8 0.8]);
        GUISettings.SubPanPrompt=SubPanPrompt;

        MainButton=uicontrol('Parent',SubPanPrompt,'Style','pushbutton','String','Next','units','normalized','Position',[0 0.2 1 0.7],'Callback',{@fcnRunTrial,ListSelectSession,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,GUISettings,TextInfo},'Tag','nodel');
        PlayerMode={MainButton,ListSelectSession,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,GUISettings,TextInfo};
        fcnDisplayTrialArray(Session,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,[],PlayerMode)
    else
        fcnAddInfo(TextInfo,'No valid session selected -> add session first')
    end
end
function fcnRunTrial(handle,event,ListSelectSession,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,GUISettings,TextInfo)
    % Function to run the protocol trial file.
    global ButTrial 
    %Achilles
    
    Selected=[];
    for ii=1:size(ButTrial,1);
        for jj=1:size(ButTrial,2)
            if ButTrial(ii,jj)>0
                if get(ButTrial(ii,jj),'Value')==1
                  Selected=[ii jj];
                end
            end
        end
    end
    if get(GUISettings.ButToggleMonitor,'Value')==1;
        GUISettings.MonitorOn=1;
    else
        GUISettings.MonitorOn=0;
    end
    set(GUISettings.ButToggleMonitor,'Value',0);
    [Protocol,loadfile,dumthilde] = fcnLoadProtocol(ListSelectProtocol);
    Protocol.IsStarted=1;
    save(loadfile,'Protocol');
    [Session,dumthilde,isloaded] = fcnLoadSession(ListSelectProtocol,ListSelectSession);
    if isloaded == 1 && ~isempty(Selected)
        for ii=1:size(ButTrial,1);
            for jj=1:size(ButTrial,2)
                if ButTrial(ii,jj)>0
                      set(ButTrial(ii,jj),'enable','off');
                end
            end
        end
        set(handle,'enable','off');
        TrialFile     = cell2mat(Session.TrialList(Selected(1),Selected(2)));
        sessstring       = get(ListSelectSession,'String');
        protstring      = get(ListSelectProtocol,'String');
        compnr          = Session.TrialCompleted(Selected(1),Selected(2))+1;
        SesName         = cell2mat(sessstring(get(ListSelectSession,'Value')));
        ProtName        = cell2mat(protstring(get(ListSelectProtocol,'Value')));

        if strcmp(TrialFile(end-1:end),'.m')
            TrialFile = TrialFile(1:end-2);
        end
        
        TrialSettings           = cell2mat(Session.TrialSettings(Selected(1),Selected(2)));  %
        TrialSettings.logname   = 'logtemp';
%         TrialSettings.logname   = ['c:\temp\' ProtName '\' SesName '_T' num2str(Selected(1)) 'C' num2str(Selected(2)) 'R' num2str(compnr)]; % Directory for temporary data storage
%         SessionSettings = Session.SessionSettings;

        % Make a temporary  directory for the datalogger if needed
%         if ~exist(['c:\temp\' ProtName],'dir')
%             mkdir(['c:\temp\' ProtName]);
%         end 
        [GUISettings.ParentAxesSubject,GUISettings.AxesSubject] = InitParentAxesSubject(GUISettings.FigSubjectView);

        % Run the trial file
%         [OutputInfo,dat,Session.SessionSettings,EMGdat,xDriveFile] = feval(TrialFile,TrialSettings,Session.SessionSettings,GUISettings);
        [OutputInfo,OutputData,Session.SessionSettings] = feval(TrialFile,TrialSettings,Session.SessionSettings,GUISettings);

        % Open window for saving data to file
        hsigs=figure('Name','Results','NumberTitle','off','Position',[608,100,500,500],'units','normalized');
        subplot(311)
        plot(OutputData.AchData(:,1),OutputData.AchData(:,8))
        xlabel('Time [sec]')
        ylabel('Position [rad]')
        subplot(312)
        plot(OutputData.AchData(:,1),OutputData.AchData(:,10))
        xlabel('Time [sec]')
        ylabel('Torque [Nm]')
        subplot(313)
        plot(OutputInfo.emgpp(1,:),'r')
        hold on;
        plot(OutputInfo.emgpp(2,:),'b');plot(OutputInfo.emgpp(3,:),'g');plot(OutputInfo.emgpp(4,:),'m')
        legend('Tibialis anterior','Soleus','Gastrocnemius medialis','Gastrocnemius lateralis')
        xlabel('Samples [#]')
        ylabel('EMG [V]')

        buttonpressed=GUISettings.fcnPromptButtons(GUISettings,'Save data?',{'Yes','No'});

        if buttonpressed==1
            % Update completed trails 
            Session.TrialCompleted(Selected(1),Selected(2)) = Session.TrialCompleted(Selected(1),Selected(2))+1;
             % Make a directory for the added trial if it doesn't exist
            if ~exist([cd,'\Data\Protocols\',ProtName,'\',SesName,'\',TrialFile],'dir')
                mkdir([cd,'\Data\Protocols\',ProtName,'\',SesName],TrialFile)
            end                    
            % Save data to files
%             save([cd,'\Data\Protocols\',ProtName,'\',SesName,'\',TrialFile,'\Trial',num2str(Selected(1)),'C' num2str(Selected(2)) 'R',num2str(compnr)],'dat','EMGdat','xDriveFile','TrialSettings')
            save([cd,'\Data\Protocols\',ProtName,'\',SesName,'\',TrialFile,'\Trial',num2str(Selected(1)),'C' num2str(Selected(2)) 'R',num2str(compnr)],'OutputData')
            save([cd,'\Data\Protocols\',ProtName,'\',SesName,'\',SesName,'.mat'],'Session')
            try close(hsigs);catch;end;
        elseif buttonpressed==2
            try close(hsigs);catch;end;        
        end
        if OutputInfo.EMGEnabled==1 && buttonpressed==1;
            fcnAddInfo(TextInfo,'Data saved (EMG included)')
        elseif OutputInfo.EMGEnabled==0 && buttonpressed==1;
            fcnAddInfo(TextInfo,'Data saved (NO EMG included)')
        elseif buttonpressed==2;
            fcnAddInfo(TextInfo,'Data NOT saved')
        end
        dum=get(GUISettings.Progressbar,'Position');
        dum(3)=0.001;
        set(GUISettings.Progressbar,'Position',dum);     
        Selected=[];
        set(handle,'enable','on');
        for ii=1:size(ButTrial,1);
            for jj=1:size(ButTrial,2)
                if ButTrial(ii,jj)>0
                    set(ButTrial(ii,jj),'enable','on');
                end
            end
        end
        set(handle,'String','Next');
        PlayerMode={handle,ListSelectSession,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,GUISettings,TextInfo};
        fcnDisplayTrialArray(Session,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,Selected,PlayerMode);
    else
%         I=find(Session.TrialCompleted'<Session.TrialRepetitions')-1;
        I=find(Session.TrialCompleted'<Session.TrialRepetitions');
        

        if isempty(I);
            fcnAddInfo(TextInfo,'All Trials Completed')
            set(handle,'String','Close Player','CallBack','close(gcf)');
            PlayerMode={handle,ListSelectSession,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,GUISettings,TextInfo};
            fcnDisplayTrialArray(Session,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,Selected,PlayerMode);
        else
%             Selected=[floor(I(1)/size(Session.TrialCompleted,1))+1,rem(I(1),size(Session.TrialCompleted,1))+1];
            [r c]=ind2sub(size(Session.TrialCompleted'),I(1));
            Selected=[c r];
%             if numel(Session.TrialCompleted)==length(Session.TrialCompleted);Selected=fliplr(Selected);end
            dum=cell2mat(Session.TrialSettings(Selected(1),Selected(2)));
            set(handle,'String','Play');
            fcnAddInfo(TextInfo,['Trial ' dum.Description ' Selected, press play to start'])
            PlayerMode=[];
            fcnDisplayTrialArray(Session,ListSelectProtocol,ListTrialSettings,ListTrialValues,SubPanProtContents,Selected,PlayerMode);
        end
    end
    if GUISettings.MonitorOn == 1
        set(GUISettings.ButToggleMonitor,'Value',1);
        fcnMWToggleMonitor(GUISettings.ButToggleMonitor,event,GUISettings);
    end
end
%% Functions for Signal Monitor
function [MonAxes,MonPlots,PlotBuffer]      = fcnSetupMonitors(figMonitor,GUISettings)
    %% Function to setup axes properties for signal monitor in main window
    
    
    PlotBuffer  = zeros(2048*GUISettings.nsecs,4);          % Buffer of signal history  
    xMon        = 0.25;                         % Start position of plots in horizontal direction
    yMon        = linspace(0.15,0.75,GUISettings.nMon);     % Start position of plots in vertical direction
    wMon        = 0.7;                          % Size of plots in horizontal direction
    hMon        = 0.2;                          % Size of plots in vertical direction
    MonAxes     = zeros(1,GUISettings.nMon);                % Axes handles
    MonPlots    = zeros(1,GUISettings.nMon);                % Plot handles

    % Create properties for number of signals to be monitored
    for ii=1:GUISettings.nMon
        MonAxes(ii)     = axes('Parent',figMonitor,'Position',[xMon yMon(ii) wMon hMon]);
        MonPlots(ii)    = plot(MonAxes(ii),PlotBuffer(:,1),PlotBuffer(:,ii));
        ylabel(MonAxes(ii),GUISettings.MonLabels(:,ii+1));
    end

    % Axes labels for signal plots
    xlabel(MonAxes(1),GUISettings.MonLabels(:,1));
end
%% General functions
function [DirCell]                        = fcnDirString(directory,typedir)
    %% List the names of the files in the directory in a cell
    if strcmp(typedir,'dirs')
        d = dir(directory);
        isub = [d(:).isdir]; % returns logical vector
        DirCell = {d(isub).name}';
        DirCell(ismember(DirCell,{'.','..'})) = [];
    elseif strcmp(typedir,'mfiles')
        d = dir(directory);
        DirCell={d.name};
    end
end
function [Protocol,loadfile,isloaded]       = fcnLoadProtocol(ListSelectProtocol)
    %% [Protocol,loadfile,isloaded] = fcnLoadProtocol(ListSelectProtocol)
    % Function to load Protocol structure file from the protocol folder.
    if get(ListSelectProtocol,'Value')>0
        Protocolstring = get(ListSelectProtocol,'String');
        if ~isempty(Protocolstring)
            protname = cell2mat(Protocolstring(get(ListSelectProtocol,'value'),1));
            loadfile = [cd '\Data\Protocols\' protname '\' protname '.mat'];
            if exist(loadfile,'file') == 2
                try load(loadfile,'Protocol');
                    isloaded = 1;
                catch err
                    isloaded = 0;
                    disp(err)
                end
            else
                isloaded = 0;
                Protocol = [];
%                 fprintf(2,['---ERROR---\n fcnLoadProtocol(): ',loadfile,' does not exist.\n']);
            end
        else
            isloaded = 0;
            Protocol = [];
            loadfile = '';
%             fprintf(2,'---ERROR---\n fcnLoadProtocol(): No protocolstring present.\n');
        end
    end
end
function [Session,loadfile,isloaded]        = fcnLoadSession(ListSelectProtocol,ListSelectSession)
    %% [Session,loadfile,isloaded] = fcnLoadSession(ListSelectProtocol,ListSelectSession)
    % is a function to load the Session structure file from session folder for
    % specific protocol
        Protocolstring  = get(ListSelectProtocol,'String');
        Sessionstring   = get(ListSelectSession,'String');
        if ~isempty(Protocolstring) && ~isempty(Sessionstring)
            protname    = cell2mat(Protocolstring(get(ListSelectProtocol,'value'),1));
            sessionname = cell2mat(Sessionstring(get(ListSelectSession,'value'),1));
            loadfile    = [cd '\Data\Protocols\' protname '\' sessionname '\' sessionname '.mat']; % Define the file location with protocol properties
            if exist(loadfile,'file') == 2              
                try load(loadfile,'Session');
                    isloaded = 1;
                catch err
                    isloaded = 0;
                    Session=[];
                    loadfile='';
                    fprintf(2,'---ERROR---\n fcnLoadSession(): No sessionstring present.\n');
                    disp(err)
                end 
            else
                isloaded=0;
                Session=[];
                fprintf(2,['---ERROR---\n fcnLoadSession(): ',loadfile,' does not exist.\n']);
            end
        else
            isloaded=0;
            Session=[];
            loadfile='';
            fprintf(2,'---ERROR---\n fcnLoadSession(): No sessionstring present.\n');
        end
end
function [ParentAxesSubject,AxesSubject]    = InitParentAxesSubject(FigSubjectView)
%% InitParentAxesSubject
% Function to get the positions of all screens available. The axes of the
% subject screen is adjusted for good display of information.
    figure(FigSubjectView)
    clf
    ParentAxesSubject=FigSubjectView;
    
    % Set units to normalized
    set(0,'Units','Normalized') 
    % Get the screen resolutions of available screens
    monpos = abs(get(0,'MonitorPositions'));

    % Check if a second screen is connected for the subject (or more screens)
    if size(monpos,1) >= 2
        set(FigSubjectView,'OuterPosition',[monpos(2,1) 1-monpos(2,4) monpos(2,3)-monpos(1,3) monpos(2,4)]);
    end
        % Set axes options for subject view
        AxesSubject = axes('Parent',FigSubjectView,...
        'XTick',[],'YTick',[],...
        'XLim',[-1,1],...
        'YLim',[-1,1],...
        'XLimMode','manual',...
        'YLimMode','manual',...
        'Units','normalized',...
        'Position',[0 0 1 1],...
        'NextPlot','add',...                %add
        'DrawMode','fast',...
        'Color',[0 0 0]);
end
function fcnAddInfo(varargin)
    maxlines=10;    
    if nargin>=2
        TextInfo=cell2mat(varargin(:,1));
        newinfo=cell2mat(varargin(:,2));
    end
    if nargin==2
        if size(get(TextInfo,'string'),1)<maxlines
            set(TextInfo,'string',[get(TextInfo,'string');{newinfo}])
        else
            dum=get(TextInfo,'string');
            set(TextInfo,'string',[dum(2:maxlines,:);newinfo])
        end
    end
    if nargin==3
        dum=get(TextInfo,'string');
%         newinfo
        if size(get(TextInfo,'string'),1)<maxlines
            set(TextInfo,'string',[dum(1:size(get(TextInfo,'string'),1)-1,:);{newinfo}])
            [dum(1:size(get(TextInfo,'string'),1)-1,:);{newinfo}];
            drawnow
        else
            dum=get(TextInfo,'string');
            set(TextInfo,'string',[dum(1:maxlines-1,:);newinfo])
        end
    end
    drawnow
end
function fcnSetPosCos(xdes,T,fcnAddInfo,FeedbackText)
    global Set Get Start
%% Bring to zero position
    ws=Get('workspace');
    if xdes>=ws(1) && xdes<=ws(2)
        Set('state','off')
        Set('state','position')

        xcur=Get('measpos');
        dt=1/2048;
        t=0:dt:T;
        dum=cos(pi*t/T);

        y=scalearb(dum,xdes,xcur);
        save('posspc','y');
        Drivefile = 'posspc.mat';%['Signals\',SigNames{str2double(signr)}];
        Drivefilegain = 1;
        Drivefilefadingduration = 0;

        Set('drivefile',Drivefile,'position',...
            'drivefile gain',Drivefilegain,...
            'drivefile fadingduration',Drivefilefadingduration,...
            'state','position')%

        Start('drivefile')
        tic
        fcnAddInfo(FeedbackText,['Setting Position...' num2str(round(100*toc/T)) '%'])
        while toc<T;
            fcnAddInfo(FeedbackText,['Setting Position...' num2str(round(100*toc/T)) '%'],1)
            drawnow
        end
%         close(h);
    else
        disp('position not set, desired position out of workspace range!')
    end
end
function buttonpressed=fcnPromptButtons(GUISettings,prompt,answers)
    nb=size(answers,2);
    h=get(GUISettings.SubPanPrompt,'Children');
    for ii=1:length(h)
        if ~strcmp(get(h(ii),'Tag'),'nodel')
            delete(h(ii));
        end
    end
    for ii=1:nb
            xr=linspace(0,1,nb+1);
            hr=0.7;
            x0=0;
            w=1;
            ButPrompt(ii)=uicontrol('Parent',GUISettings.SubPanPrompt,'Style','togglebutton','String',...
                                    cell2mat(answers(1,ii)),'units','normalized','Position',...
                                    [xr(ii) 0.2 w/nb hr],...
                                    'Tag',num2str(ii));
    end
    GUISettings.fcnAddInfo(GUISettings.FeedbackText,prompt);
    buttonpressed=0;
    drawnow
    while buttonpressed==0;
        pause(0.1);
        for ii=1:length(ButPrompt)
            if get(ButPrompt(ii),'Value')==1;
                buttonpressed=ii;
            end
        end
    end
    h=get(GUISettings.SubPanPrompt,'Children');
    for ii=1:length(h)
        if ~strcmp(get(h(ii),'Tag'),'nodel')
            delete(h(ii));
        end
    end

end
function [y,polycoeff] = scalearb( u,lo,up )
    %[y,scalefac]=SCALEARB(U,LO,UP)  Scales vector / matrix columns to the range LO to UP
    %   Detailed explanation goes here
%     if size(u,2)>size(u,1)
%         u=u';
%     end
    
    scalefac=(u-ones(size(u))*diag(min(u)))*diag(1./(max(u)-min(u)));
    
    if nargin==1
        lo=0;up=1;
    end
    
    y=lo+(up-lo)*scalefac;
    
    polycoeff=polyfit(u,y,1);
    
    if nargin<1||nargin==2
        disp('not enough input arguments')
    end
end