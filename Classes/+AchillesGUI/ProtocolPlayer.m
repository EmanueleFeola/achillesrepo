classdef ProtocolPlayer < AchillesGUI.GUIWindow
%ProtocolPlayer Window to play protocol experimental session
% Class to create the protocol player window of the Achilles graphical user 
% interface (GUI). The protocol player is aimed at running smoothly through
% a designed protocol during an experimental session, consistently storing 
% all data of the trials. Most settings are fixed while playing the
% protocol, still the experiment leader has some freedom, e.g. redoing
% specific trials/conditions or stopping at any time during a trial.
%
%ProtocolPlayer Properties:
%  ButGroupTrial      - AchillesGUI.TrialButtonGroup component to manage trial buttons
%  ButStop            - Dynamic stop button with regard to trial/session
%  Figure             - Parent figure
%  MainButton         - Dynamic button for trial selection/playing
%  MainWindow         - AchillesGUI.MainWindow parent
%  maxNrTCPChannels   - Maximum number of TCP channels
%  pathProtocol       - Path to protocol folder
%  pathProtocolFile   - Path to protocol file
%  pathProtocolList   - Path to protocol list folder
%  pathSession        - Path to session folder
%  pathSessionFile    - Path to session file
%  ProgressBar        - Text box to show user status on %-completed during trial
%  Protocol           - Information about protocol and its trials
%  protocolName       - Name of current protocol
%  Session            - Information about session and its trials
%  SubjectView        - AchillesGUI.SubjectView child
%  SubPanPrompt       - Subpanel of GUI used for button prompts
%  TCPDataServer      - TCP-Client of D-Flow data server
%  TextBoxFeedback    - Text box used to provide user with textual feedback
%  trialSelected      - Indices of selected trial button
%
%ProtocolPlayer Public Methods:
%  fcnAddInfo       - Adds text messages to the 'Message Panel'
%  fcnConnectTCP    - Connect to TCP-IP server according to D-Flow standard
%  fcnDisplayTrial  - Updates visualization after trial selection in protocol contents
%  fcnPromptButtons - Asks for user input via prompt buttons
%  fcnSetPosCos     - Sets desired position of the Achilles within requested time

    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = protected)
        % Dynamic stop button with regard to trial/session
        ButStop
        % <a href="matlab: doc('AchillesGUI.TrialButtonGroup')">AchillesGUI.TrialButtonGroup</a> component to manage trial buttons
        ButGroupTrial
        % Dynamic button for trial selection/playing
        MainButton
        % <a href="matlab: doc('AchillesGUI.MainWindow')">AchillesGUI.MainWindow</a> parent
        MainWindow
        % Text box to show user status on %-completed during trial
        ProgressBar
        % Information about session and its trials
        Session
        % <a href="matlab: doc('AchillesGUI.SubjectView')">AchillesGUI.SubjectView</a> child
        SubjectView
        % Subpanel of GUI used for button prompts
        SubPanPrompt
        % TCP-Client of D-Flow data server
        TCPDataServer
        % Text box used to provide user with textual feedback
        TextBoxFeedback
    end
    properties (Constant)
        % Maximum number of TCP channels
        maxNrTCPChannels = 256;
    end
    properties (Dependent)
        % Path to session folder
        pathSession
        % Path to session file
        pathSessionFile
        % Indices of selected trial button
        trialSelected
    end
    properties (Hidden, SetAccess = protected)
        % Pop-up menu with available protocols
        ListSelectProtocol
        % Name of current protocol
        protocolName
        % Table with trial settings and corrsponding values
        TableTrialSettings
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = ProtocolPlayer(MainWindow,Session)
            % Constructor ProtocolPlayer class
            % Calls constructor of its superclass and adds specific window
            % specifications. Moreover, all panels and user control objects
            % are build including callback functions. Finally, session
            % contents are loaded given a time stamp.
            %
            %  SYNTAX
            %  [obj] = ProtocolPlayer(MainWindow,Session)
            %
            %  INPUTS
            %  MainWindow = Main Window handle which called Protocol Editor
            %               (AchillesGUI.MainWindow Object)
            %  Session    = Information about session and its trials
            %
            %  OUTPUT
            %  obj = ProtocolPlayer Object

            % Call superclass constructor
            obj = obj@AchillesGUI.GUIWindow();
            % Set further window specifications
            set(obj.Figure,'Name',['Protocol: ' Session.ProtocolName ', Session: ' Session.Name],'Position',[100,100,500,500],'Units','normalized',...
                'CloseRequestFcn',{@obj.fcnExit});
            % Store handle to MainWindow
            obj.MainWindow = MainWindow;
            % Create subject view window and save object
            obj.SubjectView = AchillesGUI.SubjectView();
            
            % Store session object
            obj.Session = Session;
            % Indicate that session started at specific time and save
            if (~obj.Session.IsStarted)
                obj.Session.IsStarted = 1;
                obj.Session.TimeStamp = datestr(now);
                save(obj.pathSessionFile,'Session','-v7.3');
            end
            
            % Create the panels in the protocol player
            SubPanFeedback     = uipanel('Parent',obj.Figure,'Title','Message Panel','Position',[0 0 1 0.4]);
            SubPanControls     = uipanel('Parent',obj.Figure,'Position',[0.75 0.4 0.25 0.2]);
            obj.SubPanPrompt   = uipanel('Parent',obj.Figure,'Title','Prompt Panel','Position',[0 0.4 0.75 0.2]);
            SubPanProtContents = uipanel('Parent',obj.Figure,'Title','Protocol Contents','Position',[0 0.6 1 0.4]);
            
            % Create trial button group and store session
            obj.ButGroupTrial = AchillesGUI.TrialButtonGroup(SubPanProtContents,obj);
            obj.ButGroupTrial.Protocol = obj.Session;
            obj.ButGroupTrial.fcnDisplay();
            
            % Create textboxes of protocol player
            obj.TextBoxFeedback = uicontrol('Parent',SubPanFeedback,'Style','text','String','','Units','normalized','Position',[0 0 1 1],'HorizontalAlignment','left','BackgroundColor',[0 0 0],'ForegroundColor',[0 1 0]);
            uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','text','String','','Units','normalized','Position',[0 0 1 0.2],'HorizontalAlignment','left','BackgroundColor',[1 1 1]);
            obj.ProgressBar     = uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','text','String','','Units','normalized','Position',[0 0 0.0001 0.2],'HorizontalAlignment','left','BackgroundColor',[1 0 0]);
            
            % Create buttons of protocol player
            obj.ButStop = uicontrol('Parent',SubPanControls,'Style','togglebutton','String','Exit','Units','normalized','Position',[0.1 0.1 0.8 0.8],...
                'Callback',{@obj.fcnExit});
            obj.MainButton = uicontrol('Parent',obj.SubPanPrompt,'Tag','NoDel','Style','pushbutton','String','Next','Units','normalized','Position',[0 0.2 1 0.7],...
                'Callback',{@obj.fcnRunTrial});
            
            % Provide user feedback that session is ready to start
            obj.fcnAddInfo({'--- INFO ---','Protocol player ready, select trial and press play to start'},0);
        end
        
        %%% GET/SET METHODS %%%
        function pathSession = get.pathSession(obj)
            pathSession = [obj.pathProtocolList '\' obj.Session.ProtocolName '\' obj.Session.Name];
        end
        
        function pathSessionFile = get.pathSessionFile(obj)
            pathSessionFile = [obj.pathProtocolList '\' obj.Session.ProtocolName '\' obj.Session.Name '\' obj.Session.Name '.mat'];
        end
        
        % The dependent variable 'trialSelected' shadows
        % 'obj.ButGroupTrial.selected'
        function trialSelected = get.trialSelected(obj)
            trialSelected = obj.ButGroupTrial.selected;
        end
        function set.trialSelected(obj,trialSelected)
            obj.ButGroupTrial.selected = trialSelected;
        end
        
        %%% ORDINARY METHODS %%%
        function fcnConnectTCP(obj,Handle,Event) %#ok<INUSD>
            % Connect to TCP-IP server according to D-Flow standard
            % Use the D-Flow convention to connect to D-Flow TCP-IP server.
            % First a client index is received on port 3910, afterwards
            % reconnect to data server on port 3910+clientIndex.
            %
            %  SYNTAX
            %  fcnConnectTCP(obj,Handle,Event)
            %  obj.fcnConnectTCP(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Connect to the D-Flow computer and connect on port 3910
            TCPIndexServer = tcpclient('127.0.0.1',3910);
            
            % The index that specifies what type of packet is send (not used here)
            read(TCPIndexServer, 1,'uint32'); %packetType
            % Selected number of outputs of the Network module (not used here)
            read(TCPIndexServer, 1,'uint32'); %nrOutputs
            % Selected number of inputs of the Network module (not used here)
            read(TCPIndexServer, 1,'uint32'); %nrInputs
            % The index that D-Flow assigns to this client. Use this to reconnect to the correct port
            clientIndex = read(TCPIndexServer, 1,'uint32');
            % Name of the client (not used here)
            read(TCPIndexServer, 256, 'uint8'); %name
            % Retrieval of all 256 (maximum) float values from D-Flow. Not used here, the data is a decrementing list (256 to 1)
            swapbytes(read(TCPIndexServer, obj.maxNrTCPChannels, 'single'));
            
            %  Reconnect to the D-flow computer on the port given by 3910 + clientIndex
            obj.TCPDataServer = tcpclient('127.0.0.1',3910+clientIndex);
        end
        
        function fcnDisplayTrial(obj,Handle,Event) %#ok<INUSD>
            % Updates visualization after trial selection in protocol contents
            %
            %  SYNTAX
            %  fcnDisplayTrial(obj,Handle,Event)
            %  obj.fcnDisplayTrial(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (isempty(obj.trialSelected))
                set(obj.MainButton,'String','Next')
            else
                set(obj.MainButton,'String','Play')
            end
        end
        
        function fcnSetPosCos(obj,desPos,setTime)
            % Sets desired position of the Achilles within requested time
            % Achilles is set to a specified position using a cosine shape.
            % Feedback about progress of the setting procedure is provided 
            % to the user.
            %
            %  SYNTAX
            %  fcnSetPosCos(obj,desPos,setTime)
            %  obj.fcnSetPosCos(desPos,setTime)
            %
            %  INPUTS
            %  desPos  = Desired position [rad] to be set (double)
            %  setTime = Desired duration [sec] for setting profile (double)
            
            % Get global variables
            global Set Get Start
            % Get Achilles workspace
            workspaceAch = Get('workspace');
            % Get current position
            currentPos = Get('measpos');
            if ((desPos < workspaceAch(1)) || (desPos > workspaceAch(2)))
                obj.fcnAddInfo({'--- ERROR --- (fcnSetPosCos)','Position not set, desired position out of workspace range!'},0);
            elseif ((currentPos < workspaceAch(1)) || (currentPos > workspaceAch(2)))
                obj.fcnAddInfo({'--- ERROR --- (fcnSetPosCos)','Position not set, current position out of workspace range!'},0);
            else
                % Switch to position mode on Achilles
                Set('state','off')
                Set('state','position')
                % Initialize timeframe
                dt = 1/2048;
                t = 0:dt:setTime;
                % Create cosine-shape (scaled to time)
                dumPosProfile = cos(pi*t/setTime);
                % Scale cosine-shape to current and desired position
                [y,~,errScaleArb] = fcnScaleArb(dumPosProfile,desPos,currentPos); %#ok<ASGLU>
                if (~isempty(errScaleArb))
                    obj.fcnAddInfo(errScaleArb,0);
                end
                % Save/Set parameters required by AchillesSet function
                save('posspc','y');
                Drivefile = 'posspc.mat';
                Drivefilegain = 1;
                Drivefilefadingduration = 0;
                % Set & Start created drivefile
                Set('drivefile',Drivefile,'position',...
                    'drivefile gain',Drivefilegain,...
                    'drivefile fadingduration',Drivefilefadingduration,...
                    'state','position');
                Start('drivefile');
                
                % Provide user feedback about progress of setting the position
                tic;
                obj.fcnAddInfo({'--- INFO ---',['Setting Position...' num2str(round(100*toc/(setTime+1))) '%']},0);
                while (toc < (setTime+1))
                    obj.fcnAddInfo({'--- INFO ---',['Setting Position...' num2str(round(100*toc/(setTime+1))) '%']},1);
                end
            end
            
            function [profileOut,polyCoeff,errMessage] = fcnScaleArb(profileIn,rangeLow,rangeHigh)
                % Scales input profile to range [rangeLow,rangeHigh]
                % Output also contains polynomial coefficients and error message.
                %
                %  SYNTAX
                %  [profileOut,polyCoeff,errMessage] = fcnScaleArb(profileIn,rangeLow,rangeHigh)
                %
                %  INPUTS
                %  profileIn = Input profile to be scaled with arbitrary length (1xL double)
                %  rangeLow  = Lower end of scaling range (double)
                %  rangeHigh = Upper end of scaling range (double)
                %
                %  OUTPUTS
                %  profileOut = Scaled output profile, length equal to input profile (1xL double)
                %  polyCoeff  = Linear polynomial coefficients describing best fit between
                %               input and output profile in least square sense (1x2 double)
                %  errMessage = Message indicating reason when function did not execute (string)
                
                % Return function and provide user warning when not enough input
                % arguments are provided to the function
                if (nargin <= 2)
                    profileOut = profileIn;
                    polyCoeff  = [1 0];
                    errMessage = {'--- WARNING --- (fcnScaleArb)','Not enough input arguments for scaling'};
                else
                    % Determine scaling factor, return as vector
                    scaleFactor = (profileIn - ones(size(profileIn))*diag(min(profileIn)))*diag(1./(max(profileIn) - min(profileIn)));
                    % Generate scaled output profile
                    profileOut  = rangeLow + (rangeHigh - rangeLow)*scaleFactor;
                    % Fit linear polynomial in least square sense
                    polyCoeff   = polyfit(profileIn,profileOut,1);
                    errMessage  = [];
                end
            end
        end
    end
    
    methods (Access = private)
        function fcnExit(obj,Handle,Event) %#ok<INUSD>
            % Ensures proper update of subject view and main window
            % Subject view is closed and deleted as it belongs to protocol
            % layer. Main window is updated as Session info changed.
            %
            %  SYNTAX
            %  fcnExit(obj,Handle,Event)
            %  obj.fcnExit(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Close and delete subject view screen
            if (isvalid(obj.SubjectView))
                delete(obj.SubjectView);
            end
            % Set default values for listboxes and buttons of main window
            obj.MainWindow.fcnSetDefaultValues();
            
            % Delete object
            delete(obj);
        end
        
        function fcnRunTrial(obj,Handle,Event) %#ok<INUSD>
            % Executes selected session trial file
            %
            %  SYNTAX
            %  fcnRunTrial(obj,Handle,Event)
            %  obj.fcnRunTrial(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get global variable
            global Set
            
            % Check whether a trial is currently selected
            if (~isempty(obj.trialSelected))
                % Disable all trial buttons & main protocol player & main
                % window/protocol player exit button to prevent further undesired
                % user input
                set(get(obj.ButGroupTrial.ButGroup,'Children'),'Enable','off')
                set(obj.MainButton,'Enable','off');
                set(obj.MainButton,'Value',0);
                set(obj.MainWindow.ButExit,'Enable','off');
                set(obj.ButStop,'String','Stop','Callback','');
                
                % Get trial information required
                trialFile  = obj.Session.TrialList{obj.trialSelected(1),obj.trialSelected(2)};
                % Safety check to ensure name of trial file does not end with .m
                if (strcmp(trialFile(end-1:end),'.m'))
                    trialFile = trialFile(1:end-2);
                end
                % Retrieve trial settings and add log name
                TrialSettings         = obj.Session.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)};
                TrialSettings.logname = 'logtemp';
                
                % Add any support files for specific trial/analysis to path
                if (exist([cd '\Functions\Trials\' trialFile],'dir'))
                    addpath([cd '\Functions\Trials\' trialFile]);
                end
                if (exist([cd '\Analysis\' trialFile],'dir'))
                    addpath([cd '\Analysis\' trialFile]);
                end
                % Execute actual trial code via function
                [OutputData,obj.Session.SessionSettings] = feval(trialFile,TrialSettings,obj.Session.SessionSettings,obj); %#ok<ASGLU>
                
                % Ask whether user wants to save the data just measured
                buttonPressed = obj.fcnPromptButtons('Save data?',{'Yes','No'});
                buttonPressed = buttonPressed(2);
                % If user answers 'Yes', buttonPressed = 1
                % else            'No',  buttonPressed = 2
                if (buttonPressed == 1)
                    obj.fcnAddInfo({'--- INFO ---','Saving data...'},0)
                    % Update completed trails
                    obj.Session.TrialCompleted(obj.trialSelected(1),obj.trialSelected(2)) = obj.Session.TrialCompleted(obj.trialSelected(1),obj.trialSelected(2)) + 1;
                    % Make a directory for the added trial if it doesn't exist
                    if (~exist([obj.pathSession '\' trialFile],'dir'))
                        mkdir(obj.pathSession,trialFile);
                    end
                    % Save data to files
                    save([obj.pathSession '\' trialFile '\Trial' num2str(obj.trialSelected(1)) 'C' num2str(obj.trialSelected(2)) 'R' num2str(obj.Session.TrialCompleted(obj.trialSelected(1),obj.trialSelected(2)))],'OutputData','-v7.3');
                    Session = obj.Session; %#ok<PROPLC,NASGU>
                    save(obj.pathSessionFile,'Session','-v7.3');
                    % Provide user feedback about performed action
                    if (TrialSettings.EMGEnabled)
                        obj.fcnAddInfo({'Data saved (including EMG)'},0);
                    else
                        obj.fcnAddInfo({'Data saved (excluding EMG)'},0);
                    end
                elseif (buttonPressed == 2)
                    % Provide user feedback about performed action
                    obj.fcnAddInfo({'--- INFO ---','Data NOT saved'},0);
                end
                
                % Ensure that Achilles state is put to off when finished with trial
                Set('state','off');
                % Remove any support files for specific trial to path again
                if (exist([cd '\Functions\Trials\' trialFile],'dir'))
                    rmpath([cd '\Functions\Trials\' trialFile]);
                end
                if (exist([cd '\Analysis\' trialFile],'dir'))
                    rmpath([cd '\Analysis\' trialFile]);
                end
                
                % Close all signal monitor windows
                if (verLessThan('matlab','8.4'))
                    Windows = get(0,'Children');
                    close(Windows(~cellfun(@isempty,regexp(get(Windows,'Name'),'Signal Monitor','Once'))));
                else
                    Windows = get(groot,'Children');
                    close(Windows(~cellfun(@isempty,regexp(get(Windows,'Name'),'Signal Monitor','Once'))));
                end
                
                % Reset trial progress bar back to start
                dumPos = get(obj.ProgressBar,'Position');
                dumPos(3) = 0.001;
                set(obj.ProgressBar,'Position',dumPos);
        
                % Enable all trial buttons & main protocol player & main
                % window/protocol player exit button to ensure that user can
                % provide input again. Moreover, update text of main button that
                % next trial can be selected.
                set(obj.MainWindow.ButExit,'Enable','on')
                set(obj.MainButton,'Enable','on','String','Next');
                set(get(obj.ButGroupTrial.ButGroup,'Children'),'Enable','on')
                set(obj.ButStop,'String','Exit','Callback',{@obj.fcnExit});
                
                % Update visualization of protocol player
                obj.trialSelected = [];
                obj.ButGroupTrial.Protocol = obj.Session;
                obj.ButGroupTrial.fcnDisplay();
            else
                % Find all trials still to be completed
                trialsToComplete = find(obj.Session.TrialCompleted' < obj.Session.TrialRepetitions');
                % When all trials are complete
                if (isempty(trialsToComplete))
                    % Provide user feedback that all trials are finished
                    obj.fcnAddInfo({'--- INFO ---','All Trials Completed'},0)
                    % Refresh text and functionality of main button for closing
                    % protocol player
                    set(obj.MainButton,'String','Close Player','CallBack',@obj.fcnExit);
                    % Update visualization of protocol player
                    obj.trialSelected = [];
                    obj.ButGroupTrial.fcnDisplay();
                else
                    % Determine next trial according to pre-set session settings
                    [r,c] = ind2sub(size(obj.Session.TrialCompleted'),trialsToComplete(1));
                    % Set selected trial
                    obj.trialSelected = [c r];
                    % Get trial settings of newly selected trial
                    TrialSettings = obj.Session.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)};
                    % Update text of main button that next trial can be played
                    set(obj.MainButton,'String','Play');
                    % Provide user feedback about newly selected trial
                    obj.fcnAddInfo({'--- INFO ---',['Trial ' TrialSettings.Description ' Selected, press play to start']},0);
                    % Update visualization of trials in protocol player
                    obj.ButGroupTrial.fcnDisplay();
                end
            end
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden)
        function fcnResizeTableTrial(varargin)
        end
    end
    methods (Hidden, Static, Access = protected)
        function varargout = fcnDirString(varargin)
            varargout = {};
        end
        function fcnDisplaySettings(varargin)
        end
    end
end