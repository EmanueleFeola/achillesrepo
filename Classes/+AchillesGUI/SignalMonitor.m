classdef (Abstract) SignalMonitor < AchillesGUI.GUIWindow
%SignalMonitor Abstract class to build signal monitor windows
% Superclass to share properties/methods for AchillesGUI. The superclass
% provides basic functionality on: the generation of common signal monitor
% window for both live and post-trial visualization, editing the signals in
% the various libraries of the signal monitor and switching between the
% monitor's editor and visualization mode.
%
%SignalMonitor Properties:
%  AxesGroup             - AchillesGUI.AxesGroup array used for visualization
%  ButGroupEnable        - Component to enable/disable monitor
%  ButGroupManageEdit    - Component to manage edit method of monitor
%  ButGroupProcess       - AchillesGUI.SMButtonGroup component to manage processed variables
%  ButGroupTrial         - AchillesGUI.TrialButtonGroup component to manage trial buttons
%  CheckBoxEdit          - Check box to toggle editability
%  editFieldName         - Name of the field name managing monitor edit mode [Abstract]
%  Figure                - Parent figure
%  GUIWindow             - AchillesGUI.GUIWindow subclass parent
%  isOffline             - True if window is solely aimed at editing the monitor
%  isTrialEdit           - True if only info-structure of selected trial is edited [Abstract]
%  ListSelectAxesCurrent - Pop-up menu to select current axes
%  ListSelectAxesTotal   - Pop-up menu to select amount of axes displayed
%  ListSelectProtocol    - Pop-up menu with available protocols
%  pathProtocol          - Path to protocol folder
%  pathProtocolFile      - Path to protocol file
%  pathProtocolList      - Path to protocol list folder
%  Protocol              - Information about protocol and its trials
%  protocolName          - Name of current protocol
%  SecondsEdit           - Edit box to select the number of seconds displayed
%  SubPanAch             - Panel to support Achilles signal selection
%  SubPanAxes            - Panel to support axes array visualization
%  SubPanEMG             - Panel to support EMG signal selection
%  SubPanProcess         - Panel to support selection of process variables
%  SubPanProtContents    - Panel to support protocol content (trial) visualization
%  SubPanSettings        - Panel to support signal monitor settings
%  subStructName         - Name of the intermediate info-structure level [Abstract]
%  TableTrialSettings    - Table with trial settings and corrsponding values
%  TreeAchSignals        - AchillesGUI.SMSignaltree checkbox tree for Achilles signal selection
%  TreeEMGSignals        - AchillesGUI.SMSignaltree checkbox tree for EMG signal selection
%  trialSelected         - Indices of selected trial button
%
%SignalMonitor Public Methods:
%  fcnDisplayTrial     - Updates visualization after trial selection in protocol contents
%  fcnResizeTableTrial - Resize the cell width of trial settings/values table
%  fcnStoreProtocol    - Stores protocol into all relevent children

    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = protected)
        % <a href="matlab: doc('AchillesGUI.AxesGroup')">AchillesGUI.AxesGroup</a> array used for visualization
        AxesGroup
        % Component to enable/disable monitor
        ButGroupEnable
        % Component to manage edit method of monitor
        ButGroupManageEdit
        % <a href="matlab: doc('AchillesGUI.SMButtonGroup')">AchillesGUI.SMButtonGroup</a> component to manage processed variables 
        ButGroupProcess
        % <a href="matlab: doc('AchillesGUI.TrialButtonGroup')">AchillesGUI.TrialButtonGroup</a> component to manage trial buttons
        ButGroupTrial
        % Check box to toggle editability
        CheckBoxEdit
        % <a href="matlab: doc('AchillesGUI.GUIWindow')">AchillesGUI.GUIWindow</a> subclass parent
        GUIWindow
        % True if window is solely aimed at editing the monitor
        isOffline
        % Pop-up menu to select amount of axes displayed
        ListSelectAxesTotal
        % Pop-up menu to select current axes
        ListSelectAxesCurrent
        % Pop-up menu with available protocols
        ListSelectProtocol
        % Name of current protocol
        protocolName
        % Edit box to select the number of seconds displayed
        SecondsEdit
        % Panel to support Achilles signal selection
        SubPanAch
        % Panel to support axes array visualization
        SubPanAxes
        % Panel to support EMG signal selection
        SubPanEMG
        % Panel to support selection of process variables
        SubPanProcess
        % Panel to support protocol content (trial) visualization
        SubPanProtContents
        % Panel to support signal monitor settings
        SubPanSettings
        % Table with trial settings and corrsponding values
        TableTrialSettings
        % <a href="matlab: doc('AchillesGUI.SMSignalTree')">AchillesGUI.SMSignalTree</a> Checkbox tree for Achilles signal selection
        TreeAchSignals
        % <a href="matlab: doc('AchillesGUI.SMSignalTree')">AchillesGUI.SMSignalTree</a> Checkbox tree for EMG signal selection
        TreeEMGSignals
    end
    properties (Abstract, Constant)
        % Name of the intermediate info-structure level
        % Concrete Subclass: Required, provide constant value
        subStructName
        % Name of the field name managing monitor edit mode
        % Concrete Subclass: Required, provide constant value
        editFieldName
    end
    properties (Dependent)
        % Indices of selected trial button
        trialSelected
    end
    properties (Abstract, Dependent)
        % True if only info-structure of selected trial is edited
        % Concrete Subclass: Required, provide concrete get/set methods
        isTrialEdit
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden, SetAccess = protected)
        % Subpanel of GUI used for button prompts
        SubPanPrompt
        % Text box used to provide user with textual feedback
        TextBoxFeedback
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = SignalMonitor(GUIWindow,mode)
            % Constructor SignalMonitor class
            % Calls constructor of its superclass and adds specific window
            % specifications. Moreover, all panels and user control objects
            % are build including callback functions. Finally, the content
            % of lists and trees is loaded (for the default protocol).
            %
            %  SYNTAX
            %  [obj] = SignalMonitor(GUIWindow,mode)
            %
            %  INPUT
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  mode      = Mode of signal monitor (Live/Post) (string)
            %
            %  OUTPUT
            %  obj = SignalMonitor Object
            
            % Call superclass constructor
            obj = obj@AchillesGUI.GUIWindow();
            % Set further window specifications
            set(obj.Figure,'Name',[mode ' Signal Monitor'],'Position',[100,100,1200,650],...
                'CloseRequestFcn',{@obj.fcnExit});
            % Store handle to MainWindow object
            obj.GUIWindow = GUIWindow;
            % Check whether monitor was called from MainWindow (aimed solely
            % at editing monitor) or from ProtocolPlayer (aimed at running
            % and/or editing)
            if (isa(obj.GUIWindow,'AchillesGUI.MainWindow'))
                obj.isOffline = 1;
            elseif (isa(obj.GUIWindow,'AchillesGUI.ProtocolPlayer'))
                obj.isOffline = 0;
            end
            
            % Create the signal monitor panels
            obj.SubPanAxes         = uipanel('Parent',obj.Figure,'Title','Monitor Axes','Position',[0.58 0 0.42 1]);
            obj.SubPanEMG          = uipanel('Parent',obj.Figure,'Title','EMG Channels','Position',[0.38 0.52 0.20 0.48]);
            obj.SubPanAch          = uipanel('Parent',obj.Figure,'Title','Achilles Channels','Position',[0.38 0 0.20 0.52]);
            obj.SubPanSettings     = uipanel('Parent',obj.Figure,'Title','Settings','Position',[0.21 0.78 0.17 0.22]);
            obj.SubPanProcess      = uipanel('Parent',obj.Figure,'Position',[0.21 0 0.17 0.78]);
            obj.SubPanProtContents = uipanel('Parent',obj.Figure,'Position',[0 0 0.21 1],'BorderType','none');  
            if (verLessThan('matlab','8.4'))
                set(obj.SubPanProtContents,'ResizeFcn',{@obj.fcnResizeTableTrial});
            else
                set(obj.SubPanProtContents,'SizeChangedFcn',{@obj.fcnResizeTableTrial});
            end
            
            % Create axes group for visualization
            obj.AxesGroup = AchillesGUI.AxesGroup(obj.SubPanAxes,obj,obj.subStructName);
            % Checkbox to toggle the settings/tree panels on/away
            obj.CheckBoxEdit = uicontrol('Parent',obj.SubPanAxes,'Style','checkbox','String','Edit Signal Monitor','Units','normalized','Position',[0.01 0.96 0.22 0.04],'Value',1,...
                'Callback',{@obj.fcnToggleEdit});
            uicontrol('Parent',obj.SubPanAxes,'Style','text','String','Num. of seconds:','Units','normalized','Position',[0.25 0.96 0.17 0.03]);
            obj.SecondsEdit = uicontrol('Parent',obj.SubPanAxes,'Style','edit','Units','normalized','Position',[0.42 0.964 0.06 0.03],...
                'Callback',{@obj.fcnEditNumberSeconds});
            
            % Tree 
            % (EMG Signals)
            obj.TreeEMGSignals = AchillesGUI.SMSignalTree(obj.SubPanEMG,obj,obj.AxesGroup,obj.subStructName,'EMGLibrary');                
            set(obj.TreeEMGSignals.Tree,'Position',[0 0 1 1],...
                'CheckboxClickedCallback',{@obj.fcnExtSelectSignals,obj.TreeEMGSignals});
            % (Achilles Signals)
            obj.TreeAchSignals = AchillesGUI.SMSignalTree(obj.SubPanAch,obj,obj.AxesGroup,obj.subStructName,'AchLibrary');
            set(obj.TreeAchSignals.Tree,'Position',[0 0 1 1],...
                'CheckboxClickedCallback',{@obj.fcnExtSelectSignals,obj.TreeAchSignals});
            
            % Geometrics for button and box placement in settings panel
            distSettings   = 0.02;                                             % space between axes
            yPosSettings   = linspace(distSettings-0.02,1,6);                  % y positions of axes
            xPosSettings   = linspace(distSettings,1,3);                       % x base position
            heightSettings = yPosSettings(2) - yPosSettings(1) - distSettings; % height of boxes
            widthSettings  = xPosSettings(2) - xPosSettings(1) - distSettings; % box width
            
            % Two-button enable/manage groups
            obj.ButGroupManageEdit = uibuttongroup('Parent',obj.SubPanSettings,'Title','Edit per:','Units','normalized','Position',[xPosSettings(1) yPosSettings(3) widthSettings 2*heightSettings+distSettings],'BorderType','none');
            obj.ButGroupEnable = uibuttongroup('Parent',obj.SubPanSettings,'Title','Monitor:','Units','normalized','Position',[xPosSettings(2) yPosSettings(3) widthSettings 2*heightSettings+distSettings],'BorderType','none');
            if (verLessThan('matlab','8.4'))
                set(obj.ButGroupManageEdit,'SelectionChangeFcn',{@obj.fcnToggleEditMethod});
                set(obj.ButGroupEnable,'SelectionChangeFcn',{@obj.fcnToggleEnable});
            else
                set(obj.ButGroupEnable,'SelectionChangedFcn',{@obj.fcnToggleEnable});
                set(obj.ButGroupManageEdit,'SelectionChangedFcn',{@obj.fcnToggleEditMethod});
            end
            % Grouped pop-up menus protocol/axes managers
            ButGroupProtManager = uibuttongroup('Parent',obj.SubPanSettings,'Units','normalized','Position',[xPosSettings(1) yPosSettings(5) 2*widthSettings+distSettings heightSettings],'BorderType','none');
            ButGroupAxesManager = uibuttongroup('Parent',obj.SubPanSettings,'Title','Axes Number:','Units','normalized','Position',[xPosSettings(1) yPosSettings(1) 2*widthSettings+distSettings 2*heightSettings+distSettings],'BorderType','none');
            
            % Settings Buttons
            % Select Protocol & Session
            uicontrol('Parent',ButGroupProtManager,'Style','text','String','Protocol:','Units','normalized','Position',[0 -0.1 0.25 1]);
            obj.ListSelectProtocol = uicontrol('Parent',ButGroupProtManager,'Style','popupmenu','String',{'empty'},'Units','normalized','Position',[0.25 0 0.75 1],'BackgroundColor','w',...
                'Callback',{@obj.fcnSelectProtocol});
            % Edit monitor by Protocol/Trial
            uicontrol('Parent',obj.ButGroupManageEdit,'Style','radiobutton','String','Protocol','Units','normalized','Position',[0 0.5 1 0.5]);
            uicontrol('Parent',obj.ButGroupManageEdit,'Style','radiobutton','String','Trial','Units','normalized','Position',[0 0 1 0.5]);
            % Enable/Disable Monitor
            uicontrol('Parent',obj.ButGroupEnable,'Tag','1','Style','radiobutton','String','Enabled','Units','normalized','Position',[0 0.5 1 0.5]);
            uicontrol('Parent',obj.ButGroupEnable,'Tag','0','Style','radiobutton','String','Disabled','Units','normalized','Position',[0 0 1 0.5]);
            % Select total axes and current axis
            uicontrol('Parent',ButGroupAxesManager,'Style','text','String','Total:','Units','normalized','Position',[0 0.1 0.15 0.8]);
            uicontrol('Parent',ButGroupAxesManager,'Style','text','String','Current:','Units','normalized','Position',[0.475 0.1 0.25 0.8]);            
            obj.ListSelectAxesTotal   = uicontrol('Parent',ButGroupAxesManager,'Style','popupmenu','String',{1,2,3,4},'Units','normalized','Position',[0.17 0 0.275 1],'BackgroundColor','w',...
                'Callback',{@obj.fcnSelectAxesTotal});
            obj.ListSelectAxesCurrent = uicontrol('Parent',ButGroupAxesManager,'Style','popupmenu','String',{1},'Units','normalized','Position',[0.725 0 0.275 1],'BackgroundColor','w','TooltipString','Current axis can also be selected by clicking on axis itself',...
                'Callback',{@obj.fcnExtSelectAxis,obj.AxesGroup});
            
            % Add processed (non-raw) variables to monitor
            uicontrol('Parent',obj.SubPanProcess,'Style','pushbutton','String','Add/Edit Processed Variables','Units','normalized','Position',[0 0.95 1 0.05],...
                'Callback',{@obj.fcnEditProcessLibrary});
            obj.ButGroupProcess = AchillesGUI.SMButtonGroup(obj.SubPanProcess,obj,obj.subStructName,'ProcessLibrary');
            set(obj.ButGroupProcess.ButGroup,'Position',[0 0 1 0.95]);
            
            % Add Trial button visualization (including table with settings)
            obj.ButGroupTrial = AchillesGUI.TrialButtonGroup(obj.SubPanProtContents,obj);
            set(obj.ButGroupTrial.ButGroup,'Position',[0 0.4 1 0.6]);
            obj.TableTrialSettings = uitable('Parent',obj.SubPanProtContents,'Units','normalized','Position',[0 0 1 0.4],'RowName',[],'ColumnName',[],'RowStriping','off','ColumnFormat',{'char','char'},'ColumnEditable',[false false]);
            
            if (obj.isOffline)
                % Fill list box with directory contents (protocol list)
                if (~isempty(obj.fcnDirString(obj.pathProtocolList,'dirs')))
                    set(obj.ListSelectProtocol,'String',obj.fcnDirString(obj.pathProtocolList,'dirs'),'Value',1);
                end
            else
                % Show name of protocol currently ran by player and disable
                set(obj.ListSelectProtocol,'String',obj.GUIWindow.Session.ProtocolName,'Value',1,'Enable','off');
            end
            % Update entire user interface for default selected protocol
            obj.fcnSelectProtocol();
            % If in protocol player
            if (~obj.isOffline)
                % Select the current trial ran by player, update
                % visualization and disable trial buttons
                set(obj.ButGroupTrial.Buttons(obj.GUIWindow.trialSelected(1),obj.GUIWindow.trialSelected(2)),'Value',1);
                obj.ButGroupTrial.fcnSelectButton();
                obj.ButGroupTrial.fcnDisplay();
                set(get(obj.ButGroupTrial.ButGroup,'Children'),'Enable','off');
                % Disable all options, which are unavailable online
                set(get(obj.ButGroupManageEdit,'Children'),'Enable','off');
                set(get(obj.ButGroupEnable,'Children'),'Enable','off');
                set(findobj(get(obj.SubPanProcess,'Children'),'flat','Type','UIControl'),'Enable','off');
                % Start monitor without edit panels
                set(obj.CheckBoxEdit,'Value',0);
                obj.fcnToggleEdit();
            end
        end
        
        %%% GET/SET METHODS %%%
        function Protocol = get.Protocol(obj)
            if (isempty(obj.Protocol))
                % If current protocol struct is empty, load protocol
                % structure file from folder and save in object
                obj.fcnLoadProtocol();
            end
            Protocol = obj.Protocol;
        end
        function set.Protocol(obj,Protocol)
            obj.Protocol = Protocol;
            if (obj.isOffline) %#ok<MCSUP>
                % Save the protocol structure file, when offline
                save(obj.pathProtocolFile,'Protocol','-v7.3');
            end
            % Also store protocol into all relevant button groups and trees
            obj.fcnStoreProtocol();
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
        function fcnStoreProtocol(obj)
            % Stores protocol into all relevent children
            %
            %  SYNTAX
            %  fcnStoreProtocol(obj)
            %  obj.fcnStoreProtocol()

            % Axes group
            obj.AxesGroup.Protocol = obj.Protocol;
            % EMG and Achilles signal tree
            obj.TreeEMGSignals.Protocol = obj.Protocol;
            obj.TreeAchSignals.Protocol = obj.Protocol;
            % Processed variables button group
            obj.ButGroupProcess.Protocol = obj.Protocol;
            % Trial group
            obj.ButGroupTrial.Protocol = obj.Protocol;
        end
        
        function fcnDisplayTrial(obj,Handle,Event) %#ok<INUSD>
            % Updates visualization after trial selection in protocol contents
            %
            %  SYNTAX
            %  fcnSelectProtocol(obj,Handle,Event)
            %  obj.fcnSelectProtocol(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (~isempty(obj.trialSelected))
                if (obj.isTrialEdit)
                    % Get trial settings for selected trial
                    TrialSettings = obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)};
                    % Draw the number of axes for current trial
                    obj.AxesGroup.fcnDrawAxes();
                    % Show the number of seconds to be displayed
                    set(obj.SecondsEdit,'String',num2str(TrialSettings.(obj.subStructName).nSecs));
                    % For 'trial' edit get monitor enabled/disabled
                    if (TrialSettings.(obj.subStructName).IsEnabled)
                        obj.fcnDisplaySettings(obj.ButGroupEnable,'Enabled');
                        isEnabled = 1;
                    else
                        obj.fcnDisplaySettings(obj.ButGroupEnable,'Disabled');
                        isEnabled = 0;
                    end
                    % If EMG and/or Achilles signals were edited per trial 
                    % in protocol and SM is edited per trial, then switch 
                    % to library specific for that trial (and redraw)
                    if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                        obj.TreeEMGSignals.fcnSwitchLibrary();
                    elseif (strcmp(obj.Protocol.EMGEdit,'Protocol'))
                        obj.TreeEMGSignals.fcnUpdateSignals();
                    end
                    if (strcmp(obj.Protocol.AchEdit,'Trial'))
                        obj.TreeAchSignals.fcnSwitchLibrary();
                    elseif (strcmp(obj.Protocol.AchEdit,'Protocol'))
                        obj.TreeAchSignals.fcnUpdateSignals();
                    end
                    % Update visualization of process variables
                    obj.ButGroupProcess.fcnDisplay();
                    % Update monitor visualization enabled/disabled
                    obj.fcnDisplayEnable(isEnabled);
                end
            end
        end
    end
    
    methods (Access = private)
        function [Protocol] = fcnBuildProtocolStruct(obj,mode,varargin)
            % Builds Protocol info-structure
            % Structures can be build from scratch or templates (i.e.
            % current protocol) with adjustments
            %
            %  SYNTAX
            %  [Protocol] = fcnBuildProtocolStruct(obj,mode,varargin)
            %  [Protocol] = obj.fcnBuildProtocolStruct(mode,varargin)
            %
            %  INPUTS
            %  mode = Mode in which protocol structure should be build (string)
            %  "mode"-dependent varargin:
            %    "AxesTotal"      = {nAxes}
            %    "EditMethod"     = {SelectedButton}
            %    "EditSeconds"    = {nSecs}
            %    "ProcessLibrary" = {processLibrary}
            %    "ToggleEnable"   = {isEnabled}
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            Protocol = obj.Protocol;
            if (strcmp(mode,'AxesTotal'))
                % Get number of axes from function input
                nAxes = varargin{1};
                if (obj.isTrialEdit)
                    if (~isempty(obj.trialSelected))
                        % Store in selected trial
                        Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).nAxes = nAxes;
                        % For all libraries remove any signals select on non-existing axes
                        libraryNames = {'EMGLibrary','AchLibrary','ProcessLibrary'};
                        for ii = 1:numel(libraryNames)
                            if (~isempty(Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).(libraryNames{ii})))
                                % Get all signals on available axis and remove others
                                reducedIdx = cellfun(@(x) x<=nAxes,Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).(libraryNames{ii})(:,5));
                                Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).(libraryNames{ii}) = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).(libraryNames{ii})(reducedIdx,:);
                            end
                        end
                    end
                else
                    % Store in protocol
                    Protocol.(obj.subStructName).nAxes = nAxes;
                    % For all libraries remove any signals select on non-existing axes
                    libraryNames = {'EMGLibrary','AchLibrary','ProcessLibrary'};
                    for ii = 1:numel(libraryNames)
                        if (~isempty(Protocol.(obj.subStructName).(libraryNames{ii})))
                            % Get all signals on available axis and remove others
                            reducedIdx = cellfun(@(x) x<=nAxes,Protocol.(obj.subStructName).(libraryNames{ii})(:,5));
                            Protocol.(obj.subStructName).(libraryNames{ii}) = Protocol.(obj.subStructName).(libraryNames{ii})(reducedIdx,:);
                        end
                    end
                    % Copy new number of axes, plus revised libraries into trials
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.subStructName))
                                Protocol.TrialSettings{ii,jj}.(obj.subStructName).nAxes = Protocol.(obj.subStructName).nAxes;
                                for kk = 1:numel(libraryNames)
                                    Protocol.TrialSettings{ii,jj}.(obj.subStructName).(libraryNames{kk}) = Protocol.(obj.subStructName).(libraryNames{kk});
                                end
                            end
                        end
                    end
                end  
            elseif (strcmp(mode,'EditMethod'))
                % Get selected button from function input
                SelectedButton = varargin{1};
                % Set general edit settings field to correct mode
                % protocol/trial
                Protocol.(obj.editFieldName) = get(SelectedButton,'String');
                if (strcmp(Protocol.(obj.editFieldName),'Trial'))
                    % Remove superfluous library fields from structure
                    Protocol = rmfield(Protocol,obj.subStructName);
                elseif (strcmp(Protocol.(obj.editFieldName),'Protocol'))
                    if (isempty(Protocol.TrialSettings))
                        % Build basic Signal Monitor structure
                        SignalMonitorStruct = struct;
                        SignalMonitorStruct.IsEnabled = 1;
                        SignalMonitorStruct.nAxes = 1;
                        if (strcmp(obj.editFieldName,'LiveSignalMonitor'))
                            SignalMonitorStruct.nSecs = 4;
                        elseif (strcmp(obj.editFieldName,'LiveSignalMonitor'))
                            SignalMonitorStruct.nSecs = ':';
                        end
                        SignalMonitorStruct.AchLibrary = {};
                        SignalMonitorStruct.EMGLibrary = {};
                        SignalMonitorStruct.ProcessLibrary = {};
                        % Allocate empty/default fields when protocol
                        % has no trials to copy from yet
                        Protocol.(obj.editFieldName) = SignalMonitorStruct;
                    else
                        % Store in protocol
                        if (isempty(obj.trialSelected))
                            % Store based on first trial from list
                            Protocol.(obj.subStructName) = Protocol.TrialSettings{1}.(obj.subStructName);
                        else
                            % Store based on currently selected trial
                            Protocol.(obj.subStructName) = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName);
                        end
                        if (strcmp(Protocol.EMGEdit,'Trial'))
                            if (~isempty(Protocol.(obj.subStructName).EMGLibrary))
                                % Remove EMG signals not available in all trials
                                Protocol = obj.fcnReduceLibrary(Protocol,'EMGLibrary','EMGLibrary');
                            end
                        end
                        if (strcmp(Protocol.AchEdit,'Trial'))
                            if (~isempty(Protocol.(obj.subStructName).AchLibrary))
                                % Remove Achilles signals not available in all trials
                                Protocol = obj.fcnReduceLibrary(Protocol,'AchLibrary','AchLibrary');
                            end
                        end
                    end
                    % Copy general protocol to all trials
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.subStructName))
                                Protocol.TrialSettings{ii,jj}.(obj.subStructName) = Protocol.(obj.subStructName);
                            end
                        end
                    end
                end
            elseif (strcmp(mode,'EditSeconds'))
                % Get numer of seconds from function input
                nSecs = varargin{1};
                if (obj.isTrialEdit)
                    % Store in selected trial
                    Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).nSecs = nSecs;
                else
                    % Store in protocol and copy to all trials
                    Protocol.(obj.subStructName).nSecs = nSecs;
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.subStructName))
                                Protocol.TrialSettings{ii,jj}.(obj.subStructName).nSecs = Protocol.(obj.subStructName).nSecs;
                            end
                        end
                    end
                end
            elseif (strcmp(mode,'ProcessLibrary'))
                % Get new process library from function input
                processLibrary = varargin{1};
                if (obj.isTrialEdit)
                    if (~isempty(obj.trialSelected))
                        % Store in selected trial
                        Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).ProcessLibrary = processLibrary;
                    end
                else
                    % Store in protocol and copy to all trials
                    Protocol.(obj.subStructName).ProcessLibrary = processLibrary;
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.subStructName))
                                Protocol.TrialSettings{ii,jj}.(obj.subStructName).ProcessLibrary = Protocol.(obj.subStructName).ProcessLibrary;
                            end
                        end
                    end
                end 
            elseif (strcmp(mode,'ToggleEnable'))
                % Get Monitor enabled/disabled status from function input
                isEnabled = varargin{1};
                if (obj.isTrialEdit)
                    if (~isempty(obj.trialSelected))
                        % Store in selected trial
                        Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).IsEnabled = isEnabled;
                    end
                else
                    % Store in protocol and copy to all trials
                    Protocol.(obj.subStructName).IsEnabled = isEnabled;
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.subStructName))
                                Protocol.TrialSettings{ii,jj}.(obj.subStructName).IsEnabled = Protocol.(obj.subStructName).IsEnabled;
                            end
                        end
                    end
                end             
            end
            % Always refresh the time stamp of protocol
            Protocol.TimeStamp = datestr(now);
        end
        
        function fcnDisplayEnable(obj,isEnabled)
            % Switches visualization of monitor between enabled/disabled
            %
            %  SYNTAX
            %  fcnDisplayEnable(obj,isEnabled)
            %  obj.fcnDisplayEnable(isEnabled)
            %
            %  INPUT
            %  isEnabled = True if monitor has to be enabled (int)
            
            if (isEnabled)
                % Update visibility to 'on' of relevant settings/buttons
                set(obj.ListSelectAxesTotal,'Enable','on');
                set(obj.ListSelectAxesCurrent,'Enable','on');
                set(obj.SecondsEdit,'Enable','on');
                set(findobj(get(obj.SubPanProcess,'Children'),'flat','Type','UIControl'),'Enable','on');
            else
                % Update visibility to 'off' of relevant settings/buttons
                set(obj.ListSelectAxesTotal,'Enable','off');
                set(obj.ListSelectAxesCurrent,'Enable','off');
                set(obj.SecondsEdit,'Enable','off');
                set(findobj(get(obj.SubPanProcess,'Children'),'flat','Type','UIControl'),'Enable','off');
            end
            % Update visibility on/off of axes group
            obj.AxesGroup.fcnDisplayVisibility(isEnabled);
            % Update visualization enabled/disabled of EMG and Achilles tree
            obj.TreeEMGSignals.fcnDisplayEnable(isEnabled);          
            obj.TreeAchSignals.fcnDisplayEnable(isEnabled);
        end
        
        function fcnEditNumberSeconds(obj,Handle,Event) %#ok<INUSD>
            % Edit the number of seconds to be displayed
            % Users can select either a numeric value (in seconds) or a
            % non-numeric value ':', indicating the users wants to see the
            % entire signal.
            %
            %  SYNTAX
            %  fcnEditNumberSeconds(obj,Handle,Event)
            %  obj.fcnEditNumberSeconds(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                if ((obj.isTrialEdit) && (isempty(obj.trialSelected)))
                    % Show the number of seconds to be displayed
                    set(obj.SecondsEdit,'String','');
                else
                    % Get the number of seconds requested by user via edit box
                    nSecs = str2double(get(obj.SecondsEdit,'String'));
                    if ((~isnan(nSecs)) || (~strcmp(obj.subStructName,'LiveSignalMonitor')))
                        % Non-numeric values not allowed for live signal
                        % monitor, due to visualization method used
                        if (isnan(nSecs))
                            % Store ':' as the non-numeric value
                            nSecs = ':';
                        end
                        % Build Protocol info-structure
                        NewProtocol = obj.fcnBuildProtocolStruct('EditSeconds',nSecs); 
                        % Store protocol in object and save
                        obj.Protocol = NewProtocol; 
                        
                        % Update entire user interface of signal monitor
                        obj.AxesGroup.fcnDisplay();
                    end
                    if (obj.isTrialEdit)
                        % Show the old number of seconds to be displayed
                        set(obj.SecondsEdit,'String',num2str(obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).nSecs));
                    else
                        % Show the old number of seconds to be displayed
                        set(obj.SecondsEdit,'String',num2str(obj.Protocol.(obj.subStructName).nSecs));
                    end
                end
            end
        end
        
        function fcnEditProcessLibrary(obj,Handle,Event) %#ok<INUSD>
            % Edits signals within the processed variables library
            % User input is asked via an interface table in which the
            % library of processed variables is set. After closing the 
            % window, channel ranges are saved and tree redrawn.
            %
            %  SYNTAX
            %  fcnEditProcessLibrary(obj,Handle,Event)
            %  obj.fcnEditProcessLibrary(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]

            % Setup a small user interface in table format
            TableFigure = figure('MenuBar','none','Name','Edit Processed Variables Signals','NumberTitle','off','Position',[352 354 367 225],'Units','normalized');
            % Get current processed variable library
            if (obj.isTrialEdit)
                if (~isempty(obj.trialSelected))
                    % Get library from selected trial
                    tableData = obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(obj.subStructName).ProcessLibrary;
                else
                    % Provide user feedback why processed variables caannot be added
                    warndlg({'--- WARNING ---','Cannot select processed variable signals when no trial is selected in "Trial" mode'});
                end
            else
                % From current protocol
                tableData = obj.Protocol.(obj.subStructName).ProcessLibrary;
            end
            % Rework the original library for display wihtin pop-up window
            if (isempty(tableData))
                displayTable = cell(10,5);
                displayTable(:) = {''};
            else
                addRows = cell(10-size(tableData,1),5);
                addRows(:) = {''};
                displayTable = [tableData(:,[1 2 4 6 7]); addRows];
            end
            ProcessTable = uitable('Parent',TableFigure,'Units','normalized','Position',[0 0 1 1],'RowName',[],'ColumnName',{'Name','Unit','Short|Name','Constant|Update','Signal|Origin'},'RowStriping','off','ColumnFormat',{'char','char','char',{'Update','Constant'},{'EMG','Achilles'}},'ColumnEditable',[true true true true true],'ColumnWidth',{125 40 80 60 60},'Data',displayTable);
            % Setup delete function for figure to retrive final table
            % before user closes window
            set(ProcessTable,'DeleteFcn',{@fcnGetProcessTable,obj,tableData})
            % User can edit window, code waits until figure is closed
            waitfor(TableFigure);
            
            % Redraw linked button 
            obj.ButGroupProcess.fcnDisplay();
            % Update visualization of axes group of signal monitor
            obj.AxesGroup.fcnDisplay();
            
            function fcnGetProcessTable(ProcessTable,Event,SignalMonitor,tableData) %#ok<INUSL>
                % Edit library of processed variables for signal monitor
                %
                %  SYNTAX
                %  fcnGetProcessTable(ProcessTable,Event,SignalMonitor,tableData)
                %
                %  INPUTS
                %  ProcessTable  = Table with editable channel ranges (UITable Object)
                %  Event         = Info regarding event trigger (ActionData Object) [unused]
                %  SignalMonitor = Signal Monitor parent (SignalMonitor subclass Object)
                %  tableData     = Table with library data reworked for visualization (cell)
                
                % Get new channel ranges from final table before closing
                processLibrary = get(ProcessTable,'Data');
                % Remove all empty rows without signals
                processLibrary(any(cellfun(@isempty,processLibrary),2),:) = [];
                % Add columns for signal address [unused] and display axis
                processLibrary = [processLibrary(:,1:2), cell(size(processLibrary,1),1), processLibrary(:,3), cell(size(processLibrary,1),1), processLibrary(:,4:5)];
                % Add current axis via previous library (old signals) or
                % via current axis of object (new signals)
                for ii = 1:size(processLibrary,1)
                    if ((ii <= size(tableData,1)) && (strcmp(processLibrary{ii,1},tableData{ii,1})))
                        processLibrary{ii,5} = tableData{ii,5};
                    else
                        processLibrary{ii,5} = SignalMonitor.AxesGroup.currentAxis;
                    end
                end
                % Sort the library with all update signals on top
                sortIdx = strcmp(processLibrary(:,6),'Update');
                processLibrary = [processLibrary(sortIdx,:); processLibrary(~sortIdx,:)];
                % Build protocol info-structure
                NewProtocol = SignalMonitor.fcnBuildProtocolStruct('ProcessLibrary',processLibrary); 
                % Store protocol in object and save
                SignalMonitor.Protocol = NewProtocol;  
            end
        end
        
        function fcnExit(obj,Handle,Event) %#ok<INUSD>
            % Ensures that the main window parent refreshes on exit
            %
            %  SYNTAX
            %  fcnExit(obj,Handle,Event)
            %  obj.fcnExit(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (obj.isOffline)
                % Set default values for listboxes and buttons of main window
                obj.GUIWindow.fcnSetDefaultValues();
            end
            
            % Delete object
            delete(obj);
        end
        
        function [Protocol] = fcnReduceLibrary(obj,Protocol,sourceLibraryName,targetLibraryName)
            % Reduce target library based on source library signals
            % The function provides indices of the target library 
            % containing signals available in the source library for all
            % trials.
            %
            %  SYNTAX
            %  [Protocol] = fcnReduceLibrary(obj,Protocol,sourceLibraryName,targetLibraryName)
            %  [Protocol] = obj.fcnReduceLibrary(Protocol,sourceLibraryName,targetLibraryName)
            %
            %  INPUTS
            %  Protocol          = Information about protocol and its trials (struct)
            %  sourceLibraryName = Name of the source signal library (string)
            %  targetLibraryName = Name of the target signal library (string)
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            if ((~isempty(regexp(sourceLibraryName,'Ach','Once'))) || (all(cellfun(@(x) x.EMGEnabled,Protocol.TrialSettings(~cellfun(@isempty,Protocol.TrialSettings))))))
                % Get cell of all trial libraries
                trialLibraries = cellfun(@(x) x.(sourceLibraryName),Protocol.TrialSettings(~cellfun(@isempty,Protocol.TrialSettings)),'UniformOutput',false);
                % Get current library and index
                intersectLibrary = Protocol.(obj.subStructName).(targetLibraryName)(:,1);
                intersectIdx = 1:numel(intersectLibrary);
                for i = 1:numel(trialLibraries)
                    % Recursively intersect all libraries
                    [intersectLibrary,reducedIdx] = intersect(intersectLibrary,trialLibraries{i}(:,1),'stable');
                    intersectIdx = intersectIdx(reducedIdx);
                end
            else
                reducedIdx = [];
            end
            % Reduce target library and store
            Protocol.(obj.subStructName).(targetLibraryName) = Protocol.(obj.subStructName).(targetLibraryName)(reducedIdx,:);
        end
        
        function fcnSelectAxesTotal(obj,Handle,Event) %#ok<INUSD>
            % Selects total amount of axes in signal monitor
            % Besides storing selected protocol structure, also the 
            % visualization of the signal monitor is updated on selection.
            %
            %  SYNTAX
            %  fcnSelectAxesTotal(obj,Handle,Event)
            %  obj.fcnSelectAxesTotal(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))                
                % Get the amount of axes requested by user via pop-up menu
                nAxes = get(obj.ListSelectAxesTotal,'Value');
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('AxesTotal',nAxes); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                
                % Update entire user interface of signal monitor
                obj.AxesGroup.fcnDrawAxes();
                obj.TreeEMGSignals.fcnUpdateSignals();
                obj.TreeAchSignals.fcnUpdateSignals();
                obj.ButGroupProcess.fcnDisplay();
            end
        end
        
        function fcnSelectProtocol(obj,Handle,Event) %#ok<INUSD>
            % Selects existing protocol via pop-up menu
            % Besides storing selected protocol structure, also the 
            % visualization of the signal monitor is updated on selection.
            %
            %  SYNTAX
            %  fcnSelectProtocol(obj,Handle,Event)
            %  obj.fcnSelectProtocol(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Deselect any trial
            obj.trialSelected = [];
            if (obj.isOffline)
                % Load selected protocol
                isLoaded = obj.fcnLoadProtocol();
            else
                % Load protocol player session
                obj.trialSelected = obj.GUIWindow.trialSelected;
                obj.Protocol = obj.GUIWindow.Session;
                obj.protocolName = obj.GUIWindow.Session.ProtocolName;
                isLoaded = 1;
            end
            if (isLoaded)
                %%% Update visualization of signal monitor
                % Update visualization of trial button group
                obj.ButGroupTrial.fcnDisplay();
                % Clear trial settings and values and resize column width of table
                set(obj.TableTrialSettings,'Data',{});
                obj.fcnResizeTableTrial();
                % Draw the number of axes for current protocol
                obj.AxesGroup.fcnDrawAxes();
                % Display setting button groups
                obj.fcnDisplaySettings(obj.ButGroupManageEdit,obj.Protocol.(obj.editFieldName));
                if (obj.isTrialEdit)
                    % Set monitor to enabled by default
                    obj.fcnDisplaySettings(obj.ButGroupEnable,'Enabled');
                    isEnabled = 1;
                    % Show the number of seconds to be displayed
                    set(obj.SecondsEdit,'String','');
                else
                    if (obj.Protocol.(obj.subStructName).IsEnabled)
                        % If 'protocol' mode with monitor enabled, display as such
                        obj.fcnDisplaySettings(obj.ButGroupEnable,'Enabled');
                        isEnabled = 1;
                    else
                        % If 'protocol' mode with monitor disabled, display as such
                        obj.fcnDisplaySettings(obj.ButGroupEnable,'Disabled');
                        isEnabled = 0;
                    end
                    % Show the number of seconds to be displayed
                    set(obj.SecondsEdit,'String',num2str(obj.Protocol.(obj.subStructName).nSecs));
                end
                % Switch to new library for selected protocol (and redraw)
                obj.TreeEMGSignals.fcnSwitchLibrary();
                obj.TreeAchSignals.fcnSwitchLibrary();
                % Update visualization of process variables
                obj.ButGroupProcess.fcnDisplay();
                % Update visualization of entire monitor enable/disable
                obj.fcnDisplayEnable(isEnabled);
            end
        end
        
        function fcnToggleEdit(obj,Handle,Event) %#ok<INUSD>
            % Toggles editability of the signal monitor
            % Toggles between being able to edit settings/tree panels "on"
            % and settings/tree "off" and not visualized.
            %
            %  SYNTAX
            %  fcnToggleEdit(obj,Handle,Event)
            %  obj.fcnToggleEdit(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get pixel position of figure
            pixPosFigure = get(obj.Figure,'Position');
            if (get(obj.CheckBoxEdit,'Value'))
                % If box is checked the 'edit' panels have to be added
                % Reduce (normalized) size of axes panel
                set(obj.SubPanAxes,'Position',[0.58 0 0.42 1]);
                % Increase (pixel) size of monitor figure
                set(obj.Figure,'Position',[pixPosFigure(1)-(0.58/0.42)*pixPosFigure(3),pixPosFigure(2),pixPosFigure(3)/0.42,pixPosFigure(4)]);
                % Set all remaining panels visibility to 'on'
                set(obj.SubPanEMG,'Visible','on');
                set(obj.SubPanAch,'Visible','on');
                set(obj.SubPanProcess,'Visible','on');
                set(obj.SubPanSettings,'Visible','on');
                set(obj.SubPanProtContents,'Visible','on');
            else
                % Set all panels (except axes panel) visibility to 'off'
                set(obj.SubPanEMG,'Visible','off');
                set(obj.SubPanAch,'Visible','off');
                set(obj.SubPanProcess,'Visible','off');
                set(obj.SubPanSettings,'Visible','off');
                set(obj.SubPanProtContents,'Visible','off');
                % Reduce (pixel) size of monitor figure
                set(obj.Figure,'Position',[pixPosFigure(1)+0.58*pixPosFigure(3),pixPosFigure(2),0.42*pixPosFigure(3),pixPosFigure(4)]);                
                % Let axes panel fill the entire monitor
                set(obj.SubPanAxes,'Position',[0 0 1 1]);
            end
        end
        
        function fcnToggleEditMethod(obj,Handle,Event) %#ok<INUSD>
            % Toggles the edit setting between protocol/trial
            % Stores the setting into protocol structure and updates
            % visualization of signal monitor.
            %
            %  SYNTAX
            %  fcnToggleEditMethod(obj,Handle,Event)
            %  obj.fcnToggleEditMethod(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))                
                % Get current button selected 'protocol' or 'trial'
                SelectedButton = get(obj.ButGroupManageEdit,'SelectedObject');
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('EditMethod',SelectedButton); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                
                % Libraries can change through edit method, if EMG and/or 
                % Achilles signals were edited per trial in protocol
                if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                    obj.TreeEMGSignals.fcnSwitchLibrary();
                    % Update visualization of axes group of signal monitor
                    obj.AxesGroup.fcnDisplay();
                end
                if (strcmp(obj.Protocol.AchEdit,'Trial'))
                    obj.TreeAchSignals.fcnSwitchLibrary();
                    % Update visualization of axes group of signal monitor
                    obj.AxesGroup.fcnDisplay();
                end
                if (isempty(obj.trialSelected))
                    % Update visualization of process variables
                    obj.ButGroupProcess.fcnDisplay();
                end
            end
        end
        
        function fcnToggleEnable(obj,Handle,Event) %#ok<INUSD>
            % Toggles editability of the signal monitor
            % Toggles between being able to edit settings/tree panels "on"
            % and settings/tree "off" and not visualized.
            %
            %  SYNTAX
            %  fcnToggleEdit(obj,Handle,Event)
            %  obj.fcnToggleEdit(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                % Get button selected by the user ('Enabled' or 'Disabled')
                SelectedButton = get(obj.ButGroupEnable,'SelectedObject');
                if (strcmp(get(SelectedButton,'String'),'Enabled'))
                    isEnabled = 1;
                elseif (strcmp(get(SelectedButton,'String'),'Disabled'))
                    isEnabled = 0;
                end
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('ToggleEnable',isEnabled); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization of monitor
                obj.fcnDisplayEnable(isEnabled);
            end
        end
    end
    
    methods (Static, Access = private)
        % Interfaces for button callbacks with the actual function in
        % another class
        function fcnExtSelectAxis(Handle,Event,AxesGroup)
            AxesGroup.fcnSelectAxis(Handle,Event);
        end
        function fcnExtSelectSignals(Handle,Event,SignalTree)
            SignalTree.fcnSelectSignals(Handle,Event);            
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden)
        function fcnAddInfo(varargin)
        end
        function fcnPromptButtons(varargin)
        end
    end
end