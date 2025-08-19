classdef MainWindow < AchillesGUI.GUIWindow
%MainWindow Start/Main Window of the Achilles graphical user interface (GUI)
% Class to create the main window of the Achilles graphical user interface
% (GUI). The main window is aimed at performing elementary connection and
% initialization of Achilles and EMG systems and selecting a protocol and
% managing its sessions. Moreover, the main window is the starting screen 
% of the GUI and acts as the gateway to all other windows, protocol editor,
% signal monitor and protocol player.
%
%MainWindow Properties:
%  achillesAddress    - Achilles IP-address
%  ButAchInit         - Achilles initialization button
%  ButExit            - User interface exit button
%  EMGSystem          - EMG system used in combination with Achilles
%  Figure             - Parent figure
%  isAchOffline       - True if Achilles is offline
%  ListSelectProtocol - Pop-up menu with available protocols
%  ListSelectSession  - Pop-up menu with available sessions
%  monkeyBusinessMode - GUI mode in combination with Motek's MonkeyBusiness Game
%  pathEMGLibrary     - Path to EMG library
%  pathProtocol       - Path to protocol folder
%  pathProtocolFile   - Path to protocol file
%  pathProtocolList   - Path to protocol list folder
%  pathSession        - Path to session folder
%  pathSessionFile    - Path to session file
%  Protocol           - Information about protocol and its trials
%  protocolName       - Name of current protocol
%  Session            - Information about session and its trials
%  sessionName        - Name of current session
%  SubPanPrompt       - Subpanel of GUI used for button prompts
%  TextBoxFeedback    - Text box used to provide user with textual feedback
%
%MainWindow Public Methods:
%  fcnAddInfo          - Adds text messages to the 'Message Panel'
%  fcnPromptButtons    - Asks for user input via prompt buttons
%  fcnSetDefaultValues - Set default values for listboxes and buttons
    
    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = protected)
        % Achilles initialization button
        ButAchInit
        % User interface exit button
        ButExit
        % EMG system used in combination with Achilles
        EMGSystem
        % Pop-up menu with available protocols
        ListSelectProtocol
        % Pop-up menu with available sessions
        ListSelectSession
        % Achilles IP-address
        achillesAddress
        % True if Achilles is offline
        isAchOffline
        % GUI mode in combination with Motek's MonkeyBusiness Game
        monkeyBusinessMode
        % Name of current protocol
        protocolName
        % Information about session and its trials
        Session
        % Name of current session
        sessionName
        % Subpanel of GUI used for button prompts
        SubPanPrompt
        % Text box used to provide user with textual feedback
        TextBoxFeedback
    end
    properties (Dependent)
        % Path to EMG library
        pathEMGLibrary
        % Path to session folder
        pathSession
        % Path to session file
        pathSessionFile
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden, SetAccess = protected)
        % Table with trial settings and corrsponding values
        TableTrialSettings
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = MainWindow(ipAddress,mbMode,EMG)
            % Constructor MainWindow class
            % Calls constructor of its superclass and adds specific window
            % specifications. Moreover, all panels and user control objects
            % are build including callback functions. Finally, a connection
            % with the Achilles is made and default values loaded.
            %
            %  SYNTAX
            %  [obj] = MainWindow(ipAddress,mbMode,EMG)
            %
            %  INPUTS
            %  ipAddress = IP-address of the Achilles to connect to (string)
            %  mbMode    = GUI mode in combination with Motek's MonkeyBusiness Game (int)
            %    0 = No MonkeyBusiness connection available
            %    1 = MonkeyBusiness connection available
            %  EMG       = EMG system used in combination with Achilles (string)
            %    'Porti' = TMSi Porti system {default}
            %    'Refa'  = TMSi Refa system
            %
            %  OUTPUT
            %  obj = MainWindow Object
            
            % Call superclass constructor
            obj = obj@AchillesGUI.GUIWindow();
            obj.monkeyBusinessMode = mbMode;
            obj.EMGSystem = EMG;

            % Set further window specifications
            set(obj.Figure,'Name','Achilles Main','Position',[100,100,500,500],'Units','normalized');
            % Create the panels in the main window
            SubPanInit       = uipanel('Parent',obj.Figure,'Title','Initialize Devices','Position',[0 0.9 1 0.1]);
            SubPanSession    = uipanel('Parent',obj.Figure,'Title','Protocol/Session Manager','Position',[0 0.6 1 0.3]);
            obj.SubPanPrompt = uipanel('Parent',obj.Figure,'Title','Prompt Panel','Position',[0 0.4 1 0.2]);
            SubPanFeedback   = uipanel('Parent',obj.Figure,'Title','Message Panel','Position',[0 0 1 0.4]);
            
            %%% Button/Box Geometrics 
            % Geometrics for button and box placement in main window
            % 'Initialize Devices' & 'Protocol/Session Manager' buttons
            distSessionBox       = 0.02;                                        % space between comboboxes
            posSessionBox        = linspace(distSessionBox,1,3);                % x positions of comboboxes
            widthSessionBox      = posSessionBox(2) - posSessionBox(1) - distSessionBox; % box width
            heightSessionButton  = 0.1;                                         % height of buttons
            % 'Control Panel' buttons
            distControlBox       = 0.02;                                        % space between comboboxes
            posControlBox        = linspace(distControlBox,1,4);                % x positions of comboboxes
            widthControlBox      = posControlBox(2) - posControlBox(1) - distControlBox; % box width
            heightControlButton  = 0.25;                                        % height of buttons
            
            %%% Textboxes
            uicontrol('Parent',SubPanSession,'Style','text','String','Select Session','Units','normalized','Position', [posSessionBox(2) 1-3*heightSessionButton widthSessionBox 2*heightSessionButton]);
            uicontrol('Parent',SubPanSession,'Style','text','String','Select Protocol','Units','normalized','Position',[posSessionBox(1) 1-3*heightSessionButton widthSessionBox 2*heightSessionButton]);
            obj.TextBoxFeedback = uicontrol('Parent',SubPanFeedback,'Style','text','String','','Units','normalized','Position',[0 0 1 1],'HorizontalAlignment','left','BackgroundColor',[0 0 0],'ForegroundColor',[0 1 0]);
            % Add button texts to exit and to edit Signal Monitors in regular mode
            uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','text','String','Edit Signal Monitor','Units','normalized','Position',[posControlBox(1) 1-2.5*heightControlButton 2*widthControlBox+distControlBox 2*heightControlButton]);
            uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','text','String','Main Window','Units','normalized','Position',[posControlBox(3) 1-2.5*heightControlButton widthControlBox 2*heightControlButton]);
            
            %%% Listboxes
            obj.ListSelectSession  = uicontrol('Parent',SubPanSession,'Style','popupmenu','String',{'empty'},'Units','normalized','Position',[posSessionBox(2) 1-4*heightSessionButton widthSessionBox 2*heightSessionButton],'BackgroundColor','w',...
                'Callback',{@obj.fcnSelectSession});
            obj.ListSelectProtocol = uicontrol('Parent',SubPanSession,'Style','popupmenu','String',{'empty'},'Units','normalized','Position',[posSessionBox(1) 1-4*heightSessionButton widthSessionBox 2*heightSessionButton],'BackgroundColor','w',...
                'Callback',{@obj.fcnSelectProtocol});
            
            %%% Buttons
            % Add buttons to initialize Achilles/Check EMG in regular mode
            obj.ButAchInit = uicontrol('Parent',SubPanInit,'Style','pushbutton','String','Init. Achilles','Units','normalized','Position',[posSessionBox(1) 0.1 widthSessionBox 0.8],'BackgroundColor',[1 0 0],...
                'Callback',{@obj.fcnInitAchilles});
            uicontrol('Parent',SubPanInit,'Style','pushbutton','String',['Check EMG (' obj.EMGSystem  ')'],'Units','normalized','Position',[posSessionBox(2) 0.1 widthSessionBox 0.8],'BackgroundColor',[1 0 0],...
                'Callback',{@obj.fcnCheckEMG});
            % Add buttons to exit and to edit Signal Monitors in regular mode
            obj.ButExit = uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','pushbutton','String','Exit','Units','normalized','Position',[posControlBox(3) 1-3.5*heightControlButton widthControlBox 2*heightControlButton],...
                'CallBack',{@(Handle,Event)obj.delete});
            uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','pushbutton','String','Live','Units','normalized','Position',[posControlBox(1) 1-3.5*heightControlButton widthControlBox 2*heightControlButton],...
                'Callback',{@obj.fcnSignalMonitor});
            uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','pushbutton','String','Post-Trial','Units','normalized','Position',[posControlBox(2) 1-3.5*heightControlButton widthControlBox 2*heightControlButton],...
                'Callback',{@obj.fcnSignalMonitor});
            uicontrol('Parent',SubPanSession,'Style','pushbutton','String','Run Session','Units','normalized','Position',[posSessionBox(1) 0.15  2*widthSessionBox+distSessionBox 3*heightSessionButton],...
                'Callback',{@obj.fcnRunSession});
            
            %%% Connect to Achilles
            obj.achillesAddress = ipAddress;
            obj.fcnConnectAchilles();
            
            %%% Set default values for listboxes and buttons
            obj.fcnSetDefaultValues();
        end
        
        %%% DESTRUCTOR %%%
        function delete(obj) %#ok<*INUSD>
            % Destructor MainWindow class
            % Ensures that Achilles processes are terminated and all
            % windows are closed upon destruction.
            %
            %  SYNTAX
            %  delete(obj)
            %  obj.delete()
            
            % Get global variable
            global Get
            
            % Close Achilles with dummy or real (MOOG) function, depending 
            % on which AchillesInit function was called at GUI start-up
            % State 'offline' is exclusive to AchillesInitDum()
            if (strcmp(Get('state'),'offline'))
                AchillesCloseDum();
            else
                AchillesClose();
            end
            
            % Close all windows
            if (verLessThan('matlab','8.4'))
                delete(findobj(0,'Type','Figure'));
            else
                delete(findobj(groot,'Type','Figure'));
            end
        end
        
        %%% GET/SET METHODS %%%
        function pathEMGLibrary = get.pathEMGLibrary(obj)
           pathEMGLibrary = [cd '\Functions\General\EMGLibrary' (obj.EMGSystem) '.mat'];
        end
        
        function pathSession = get.pathSession(obj)
            pathSession = [obj.pathProtocolList '\' obj.protocolName '\' obj.sessionName];
        end
        
        function pathSessionFile = get.pathSessionFile(obj)
            pathSessionFile = [obj.pathProtocolList '\' obj.protocolName '\' obj.sessionName '\' obj.sessionName '.mat'];
        end
        
        function Protocol = get.Protocol(obj)
            if (isempty(obj.Protocol))
                % If current protocol struct is empty, load protocol
                % structure file from folder and save in object
                obj.fcnLoadProtocol();
            end
            Protocol = obj.Protocol;
        end
        
        %%% ORDINARY METHODS %%%        
        function fcnSetDefaultValues(obj)
            % Set default values for listboxes and buttons
            % First protocol and corresponding first session from available
            % list are selected. Morover, current state of Achilles is
            % checked. Function can be called from other GUI windows to
            % ensure an updated status of the main window.
            %
            %  SYNTAX
            %  fcnSetDefaultValues(obj)
            %  obj.fcnSetDefaultValues()
            
            % Get global variables
            global Get
            
            % Get list of available protocols and add protocol editor option
            protString = [obj.fcnDirString(obj.pathProtocolList,'dirs'); 'Open Protocol Editor...'];
            % Store list into pop-up menu
            set(obj.ListSelectProtocol,'String',protString);
            set(obj.ListSelectProtocol,'Value',1);
            
            % Select first session and protocol in list
            if (numel(protString) > 1)
                % Only select if there is protocol available (avoid
                % auto-open of protocol editor)
                obj.fcnSelectProtocol(obj.ListSelectProtocol,[]);
            else
                obj.protocolName = [];
                obj.Protocol = struct.empty;
            end
            
            % Check current state of Achilles and provide user feedback by setting
            % correct button color in GUI and via textual feedback
            if (strcmp(Get('state'),'offline'))
                obj.fcnAddInfo({'--- INFO ---','Achilles Initialized (Offline mode)'},0);
                set(obj.ButAchInit,'BackgroundColor',[0 1 0]);
            elseif (strcmp(Get('state'),'pre-init'))
                set(obj.ButAchInit,'BackgroundColor',[1 0 0]);
            else
                obj.fcnAddInfo({'--- INFO ---','Achilles Initialized'},0);
                set(obj.ButAchInit,'BackgroundColor',[0 1 0]);
            end
        end
    end
    
    methods (Access = private)
        function fcnAddSession(obj)
            % Adds new session to list of available sessions
            % Checks and provides user feedback with respect to the name
            % given to the new session.
            %
            %  SYNTAX
            %  fcnAddSession(obj)
            %  obj.fcnAddSession()
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                % Ask user for a name for the new session
                newSessName = inputdlg('Enter session name:','New session');
                % Input is empty when user hit cancel button, thus return function
                if (isempty(newSessName))
                    return;
                end
                % Convert cell input to string
                newSessName = cell2mat(newSessName);
                % Get all currently available session names
                sessString = obj.fcnDirString(obj.pathProtocol,'dirs');
                % Check to ensure non-empty string is provided
                if (~isempty(newSessName))
                    % Case-insensitive comparison with existing list of sessions,
                    % because mkdir is case-insensitive
                    if (~any(strcmpi(sessString,newSessName)))
                        % Store new session name in object
                        obj.sessionName = newSessName;
                        % Build Session info-structure by copying from protocol
                        Session = obj.fcnBuildSessionStruct(); %#ok<PROP>
                        % Save session info in new directory and into object
                        mkdir(obj.pathProtocol,obj.sessionName);
                        save(obj.pathSessionFile,'Session','-v7.3');
                        obj.Session = Session; %#ok<PROP>
                        % Refresh list box including the new session as the selected session
                        set(obj.ListSelectSession,'String',[sessString; obj.sessionName; 'Add Session...'],'Value',size(sessString,1)+1);
                    else
                        % Give user feedback on existing name
                        obj.fcnAddInfo({'--- ERROR --- (fcnAddSession)',['Cannot add session [' newSessName ']: Session name already exists']},0);
                    end
                else
                    % Give user feedback on empty name
                    obj.fcnAddInfo({'--- ERROR --- (fcnAddSession)','Cannot add sessions with empty name'},0);
                end
            end
        end
        
        function [Session] = fcnBuildSessionStruct(obj)
            % Builds Session info-structure by copying from protocol
            % Minor adjustments are made while copying data where
            % necessary.
            %
            %  SYNTAX
            %  [Session] = fcnBuildSessionStruct(obj)
            %  [Session] = obj.fcnBuildSessionStruct()
            %
            %  OUTPUT
            %  Session = Information about session and its trials (struct)
            
            % Copy protocol info-structure into session info-structure
            Session = obj.Protocol;
            % Replace session name and time stamp for specific session
            Session.Name           = obj.sessionName;
            Session.TimeStamp      = datestr(now);
            % Add protocol name used to create session
            Session.ProtocolName   = obj.Protocol.Name;
            % Fill trial completed matrix with zeros
            Session.TrialCompleted = zeros(size(Session.TrialCompleted));
            % Add additional field to be used for specific session settings storage
            Session.SessionSettings = struct;
        end
        
        function fcnCheckEMG(obj,ButCheckEMG,Event) 
            % Checks to see if EMG device and relevant channels are working
            % Prompt buttons guide the user through the process of setting
            % the channels to check.
            %
            %  SYNTAX
            %  fcnCheckEMG(obj,ButCheckEMG,Event)
            %  obj.fcnCheckEMG(ButCheckEMG,Event)
            %
            %  INPUTS
            %  ButCheckEMG = Check EMG button (UIControl Object)
            %  Event       = Info regarding event trigger (ActionData Object) [unused]
            
            % Get global variables
            global Set
            % Explicitly define channelRange
            channelRange = {};
            % Load channelRange
            load(obj.pathEMGLibrary,'channelRange');
            % Ask user which method to use for EMG channel selection
            buttonPressed = obj.fcnPromptButtons('Which method should be used to select the EMG channels to check?',{'Protocol','Manual','Cancel'});
            % Switch to correct code based on answer, 'Cancel' is default
            switch (buttonPressed(2))
                case 1 % Protocol
                    if (isempty(obj.Protocol))
                        % Do not continue if no protocol is available, user
                        % feedback is provided within GUIWindow.fcnLoadProtocol
                        return;
                    else
                        if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                            % Ask for specific trial if EMG channels were
                            % selected in 'trial' mode
                            buttonPressed = obj.fcnPromptButtons('Which trial should be used to select the EMG channels to check?',obj.Protocol.TrialList);
                            channelSubset = [obj.Protocol.TrialSettings{buttonPressed(1),buttonPressed(2)}.EMGLibrary{:,3}];
                        else
                            % Select channels directly for 'protocol' mode
                            channelSubset = [obj.Protocol.EMGLibrary{:,3}];
                        end
                    end
                case 2 % Manual
                    % Let user select EMG channels manually via input dialog
                    answerChannels = inputdlg('Provide list of channels e.g.: 9 10 34','Manual Channel Selection');
                    % Cancel button gives empty answer, thus return to main window
                    if (isempty(answerChannels))
                        return;
                    end
                    % Convert user input (string) into numerical array
                    channelSubset = str2num(answerChannels{:}); %#ok<ST2NM>
                case 3 % Cancel
                    return;
            end
            % Only run if correct array is provided with channels in range
            % as set in EMGLibrary, provide user feedback on error
            if (isempty(channelSubset))
                obj.fcnAddInfo({'--- ERROR --- (fcnMWCheckEMG)','No channels provided for EMG check'},0);
                set(ButCheckEMG,'BackgroundColor',[1 0 0]);
            elseif ((min(channelSubset) < 1) || (max(channelSubset) > max([channelRange{:,3}])))
                obj.fcnAddInfo({'--- ERROR --- (fcnMWCheckEMG)','One or more channels out of bounds'},0);
                set(ButCheckEMG,'BackgroundColor',[1 0 0]);
            else
                % Ask user which if Achilles has to be in Position mode
                buttonPressed = obj.fcnPromptButtons('Put Achilles in Position mode during EMG check?',{'Yes','No'});
                % Switch to correct code based on answer and store flag for
                % later use
                switch (buttonPressed(2))
                    case 1 % Yes
                        Set('state','position');
                        isAchInPosition = 1;
                    case 2 % No
                        isAchInPosition = 0;
                end
                obj.fcnAddInfo({'--- INFO ---','Press "a" to auto-scale TMSi.RealTimePlot','Press "q" to close TMSi.RealTimePlot'},0);
                fcnCheckTMSi(channelSubset);
                % EMG check is not automated as user has to check whether each
                % channel is connected to correct muscle etc.
                buttonPressed = obj.fcnPromptButtons('All EMG channels working correctly?',{'Yes','No'});
                % Provide user feedback by setting correct button color in GUI and
                % via textual feedback
                switch (buttonPressed(2))
                    case 1 % Yes
                        obj.fcnAddInfo({'--- INFO ---','EMG check successful'},0);
                        set(ButCheckEMG,'BackgroundColor',[0 1 0]);
                    case 2 % No
                        obj.fcnAddInfo({'--- INFO ---','EMG check not successful'},0);
                        set(ButCheckEMG,'BackgroundColor',[1 0 0]);
                end
                % Turn Achilles off again, if it has been placed in position mode
                if (isAchInPosition)
                    Set('state','off');
                end
            end
        end
        
        function fcnConnectAchilles(obj)
            % Connects to Achilles Perturbator and load global functions
            % Emulator is loaded when Achilles cannot be reached. User
            % feedback is provided on results.
            %
            %  SYNTAX
            %  fcnConnectAchilles(obj)
            %  obj.fcnConnectAchilles()
            
            % Test for connection of Achilles to determine offline mode
            obj.fcnAddInfo({'--- INFO ---','Searching Achilles...'},0);
            if (isempty(obj.achillesAddress))
                % Don't test for empty ip-address
                obj.isAchOffline = 1; 
            else
                % Ping Achilles ip-address for connection test
                [obj.isAchOffline,timeOut] = dos(['ping ' obj.achillesAddress]);
            end
            % Check whether ping is offline or, equivalent, that the ping 
            % has timed out or the intended address is unreachable
            if ((obj.isAchOffline) || (any(strfind(timeOut,'timed out'))) || ...
                    (any(strfind(timeOut,'unreachable'))))
                % In case of time out or unreachable, offline flag is false
                % (incorrectly), thus ensure offline is true in these cases
                obj.isAchOffline = 1;
                % Initialize the offline Achilles functions
                AchillesInitDum(obj.achillesAddress);
                % Provide user feedback that Achilles was not found correctly
                obj.fcnAddInfo(['NO Achilles found at ' obj.achillesAddress '--> Emulator loaded'],0);
            else
                % Initialize the online Achilles functions
                AchillesInit(obj.achillesAddress);
                % Provide user feedback that Achilles was found correctly
                obj.fcnAddInfo(['Achilles found at ' obj.achillesAddress ' --> Achilles functions loaded'],0);
            end
        end
        
        function fcnInitAchilles(obj,Handle,Event) 
            % Initializes workspace of Achilles perturbator
            % Including color and textual feedback to user based on 
            % initialization results.
            %
            %  SYNTAX
            %  fcnInitAchilles(obj,Handle,Event)
            %  obj.fcnInitAchilles(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get global variables
            global Get Set
            % State 'offline' is exclusive to AchillesInitDum()
            if (strcmp(Get('state'),'offline'))
                % Dummy functionality does not require initialization, thus 
                % provide user feedback on 'success'
                obj.fcnAddInfo({'--- INFO ---','Achilles Initialized (Offline mode)'},0);
                set(obj.ButAchInit,'backgroundcolor',[0 1 0]);
            elseif strcmp(Get('state'),'pre-init')
                % When state has not been initialized before, try to switch 
                % state of Achilles from 'pre-init' to 'init' for fixed 
                % number of attempts
                init = 'pre-init';
                attempts = 0;
                while ((strcmp(init,'pre-init')) && (attempts < 10))
                    Set('state','init');
                    pause(0.1);
                    init = Get('state');
                    attempts = attempts + 1;
                end
                % Provide user feedback on success when state has changed
                if (~strcmp(Get('state'),'pre-init'))
                    set(obj.ButAchInit,'backgroundcolor',[0 1 0]);
                    obj.fcnAddInfo({'--- INFO ---','Achilles Initialized'},0);
                else
                    obj.fcnAddInfo({'--- ERROR --- (fcnInitAchilles)','Set(''state'',''init'') failed!'},0);
                    set(obj.ButAchInit,'backgroundcolor',[1 0 0]);
                end
            else
                % When achillles has been initialized before, switch state 
                % shortly to off and then init again
                Set('state','off');
                pause(0.5);
                Set('state','init');
                % Provide user feedback on success
                set(obj.ButAchInit,'BackgroundColor',[0 1 0]);
                obj.fcnAddInfo({'--- INFO ---','Achilles Initialized'},0);
            end
        end
        
        function fcnLoadSession(obj)
            % Loads the session structure for selected session from file
            % Error messages are provided for various failure cases.
            %
            %  SYNTAX
            %  fcnLoadSession(obj)
            %  obj.fcnLoadSession()
            
            % Get list of available sessions
            sessString = get(obj.ListSelectSession,'String');
            % Only try to load session, if there is a list of sessions
            if ((~isempty(sessString)) && (~all(strcmp(sessString,'empty'))))
                % Obtain session name from pop-up menu
                obj.sessionName = sessString{get(obj.ListSelectSession,'Value')};
                % Try and load file, if it exists as a file; Errors at this
                % point are unexpected and as such provided to user
                if (exist(obj.pathSessionFile,'file') == 2)
                    try
                        loadStruct = load(obj.pathSessionFile,'Session');
                        obj.Session = loadStruct.Session;
                    catch err
                        disp(err)
                        errMessage = {'--- ERROR --- (fcnLoadSession)','Unexpected error, see command window.'};
                    end
                else
                    % Provide user feedback for non-existing session path
                    errMessage = {'--- ERROR --- (fcnLoadSession)',[obj.pathSession ' does not contain session file.']};
                end
            else
                % Provide user feedback in case no session exist yet
                errMessage = {'--- ERROR --- (fcnLoadSession)','No session present -> Add protocol first via Protocol Editor'};
            end
            if (exist('errMessage','var'))
                % Provide user with error feedback when session could not be loaded
                obj.fcnAddInfo(errMessage,0);
            end
        end
        
        function fcnSignalMonitor(obj,ButSelected,Event) 
            % Calls signal monitor screen
            %
            %  SYNTAX
            %  fcnSignalMonitor(obj,ButSelected,Event)
            %  obj.fcnSignalMonitor(ButSelected,Event)
            %
            %  INPUTS
            %  ButSelected = Signal monitor button selected (Live/Post-Trial) (UIControl Object)
            %  Event       = Info regarding event trigger (ActionData Object) [unused]
            
            % Either set up the live or post-trial signal monitor
            if strcmp((get(ButSelected,'String')),'Live')
                AchillesGUI.LiveSignalMonitor(obj);
            elseif strcmp(get(ButSelected,'String'),'Post-Trial')
                AchillesGUI.PostSignalMonitor(obj);
            end
        end
        
        function fcnRunSession(obj,Handle,Event) 
            % Runs the session via the protocol player window
            %
            %  SYNTAX
            %  fcnRunSession(obj,Handle,Event)
            %  obj.fcnRunSession(Handle,Event)
            
            if (~isempty(obj.Session))
                % Run protocol player for currently selected session
                AchillesGUI.ProtocolPlayer(obj,obj.Session);
            else
                obj.fcnAddInfo({'--- WARNING ---','Cannot start protocol player, if there is no session selected'},0)
            end
        end
        
        function fcnSelectProtocol(obj,Handle,Event) 
            % Selects existing protocol via pop-up menu
            % Besides storing selected protocol structure, also the 
            % available sessions are refreshed. Function can also initiate 
            % instance of protocol editor.
            %
            %  SYNTAX
            %  fcnSelectProtocol(obj,ListSelectProtocol,Event)
            %  obj.fcnSelectProtocol(ListSelectProtocol,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get list of available protocols
            protString = get(obj.ListSelectProtocol,'String');
            % Get name of protocol selected
            obj.protocolName = protString{get(obj.ListSelectProtocol,'Value')};
            if (strcmp(obj.protocolName,'Open Protocol Editor...'))
                % Run protocol editor functionality by initiating instance
                % of its class
                AchillesGUI.ProtocolEditor(obj);
            else
                % Load selected protocol
                isLoaded = obj.fcnLoadProtocol();
                if (isLoaded)
                    % Get list of available sessions and add 'add session' option
                    sessString = [obj.fcnDirString(obj.pathProtocol,'dirs'); 'Add Session...'];
                    % Store list into pop-up menu
                    set(obj.ListSelectSession,'String',sessString);
                    if (numel(sessString) > 1)
                        % Only select if there is a session available 
                        % (avoid auto-select of 'add session')
                        set(obj.ListSelectSession,'Value',size(sessString,1)-1);
                        obj.fcnSelectSession(obj.ListSelectSession,[])
                    else
                        set(obj.ListSelectSession,'Value',1);
                        obj.sessionName = [];
                        obj.Session = struct.empty;
                    end
                end
            end
        end
        
        function fcnSelectSession(obj,ListSelectSession,Event) 
            % Selects existing session via pop-up menu
            % Function can also add new session to list of available
            % sessions.
            %
            %  SYNTAX
            %  fcnSelectSession(obj,ListSelectSession,Event)
            %  obj.fcnSelectSession(ListSelectSession,Event)
            %
            %  INPUTS
            %  ListSelectSession = Pop-up menu available sessions (UIControl Object)
            %  Event             = Info regarding event trigger (ActionData Object) [unused]
            
            % Get index, name of selected and list of available sessions
            sesString = get(ListSelectSession,'String');
            % Execute code if user desires to add new session
            if (~strcmp(sesString{get(ListSelectSession,'Value')},'Add Session...'))
                % Load selected session
                obj.fcnLoadSession();
            else
                % Add new session to list
                obj.fcnAddSession();
            end
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden)
        function fcnResizeTableTrial(varargin)
        end
    end
    methods (Hidden, Static, Access = protected)
        function fcnDisplaySettings(varargin)
        end
    end
end