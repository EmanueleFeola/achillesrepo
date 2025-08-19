classdef ProtocolEditor < AchillesGUI.GUIWindow
%ProtocolEditor Window to create/edit new/existing protocols
% Class to create the protocol editor window of the Achilles graphical user
% interface (GUI). The protocol editor is aimed at creating new 
% (add/duplicate) or editing existing protocols. For each protocol the 
% content can be set including the order of the trials, multiple conditions 
% and repetitions. Moreover, the user can select both the EMG and Achilles 
% signals that should be measured during the protocol execution.
%
%ProtocolEditor Properties:
%  ButGroupAch         - AchillesGUI.AchButtonGroup component to manage Achilles channels
%  ButGroupEMG         - AchillesGUI.EMGButtonGroup component to manage EMG channels
%  ButGroupEnableEMG   - Component to enable/disable EMG measurement
%  ButGroupManageAch   - Component to manage edit method of Achilles signals
%  ButGroupManageEMG   - Component to manage edit method of EMG signals
%  ButGroupTrial       - AchillesGUI.TrialButtonGroup component to manage trial buttons
%  Figure              - Parent figure
%  ListAvailableTrials - Listbox containing all available trials
%  ListFreqAch         - Pop-up menu with available sampling frequencies Achilles
%  ListFreqEMG         - Pop-up menu with available sampling frequencies EMG
%  ListSelectProtocol  - Pop-up menu with available protocols
%  MainWindow          - AchillesGUI.MainWindow parent
%  pathProtocol        - Path to protocol folder
%  pathProtocolFile    - Path to protocol file
%  pathProtocolList    - Path to protocol list folder
%  pathTrialList       - Path to trial folder
%  Protocol            - Information about protocol and its trials
%  protocolName        - Name of current protocol
%  TableTrialSettings  - Table with trial settings and corrsponding values
%  TreeAchSignals      - AchillesGUI.AchSignaltree checkbox tree for Achilles signal selection
%  TreeEMGSignals      - AchillesGUI.EMGSignaltree checkbox tree for EMG signal selection
%  trialSelected       - Indices of selected trial button
%
%ProtocolEditor Public Methods:
%  fcnDisplayTrial     - Updates visualization after trial selection in protocol contents
%  fcnResizeTableTrial - Resize the cell width of trial settings/values table
%  fcnStoreProtocol    - Stores protocol into all relevent children

    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = protected)
        % <a href="matlab: doc('AchillesGUI.AchButtonGroup')">AchillesGUI.AchButtonGroup</a> component to manage Achilles channels 
        ButGroupAch
        % <a href="matlab: doc('AchillesGUI.EMGButtonGroup')">AchillesGUI.EMGButtonGroup</a> component to manage EMG channels
        ButGroupEMG
        % Component to enable/disable EMG measurement
        ButGroupEnableEMG
        % Component to manage edit method of Achilles signals
        ButGroupManageAch
        % Component to manage edit method of EMG signals
        ButGroupManageEMG
        % <a href="matlab: doc('AchillesGUI.TrialButtonGroup')">AchillesGUI.TrialButtonGroup</a> component to manage trial buttons
        ButGroupTrial
        % Listbox containing all available trials
        ListAvailableTrials
        % Pop-up menu with available sampling frequencies Achilles
        ListFreqAch
        % Pop-up menu with available sampling frequencies EMG
        ListFreqEMG
        % Pop-up menu with available protocols
        ListSelectProtocol
        % <a href="matlab: doc('AchillesGUI.MainWindow')">AchillesGUI.MainWindow</a> parent
        MainWindow
        % Name of current protocol
        protocolName
        % Table with trial settings and corrsponding values
        TableTrialSettings
        % <a href="matlab: doc('AchillesGUI.AchSignalTree')">AchillesGUI.AchSignalTree</a> Checkbox tree for Achilles signal selection
        TreeAchSignals
        % <a href="matlab: doc('AchillesGUI.EMGSignalTree')">AchillesGUI.EMGSignalTree</a> Checkbox tree for EMG signal selection
        TreeEMGSignals
    end
    properties (Dependent)
        % Indices of selected trial button
        trialSelected
    end
    properties (Constant)
        % Path to trial folder
        pathTrialList = [cd '\Trials\*.m'];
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
        function [obj] = ProtocolEditor(MainWindow)
            % Constructor ProtocolEditor class
            % Calls constructor of its superclass and adds specific window
            % specifications. Moreover, all panels and user control objects
            % are build including callback functions. Finally, the content 
            % of lists and trees is loaded.
            %
            %  SYNTAX
            %  [obj] = ProtocolEditor(MainWindow)
            %
            %  INPUT
            %  MainWindow = Main Window handle which called Protocol Editor
            %               (AchillesGUI.MainWindow Object)
            %
            %  OUTPUT
            %  obj = ProtocolEditor Object
            
            % Call superclass constructor
            obj = obj@AchillesGUI.GUIWindow();
            % Set further window specifications
            set(obj.Figure,'Name','Protocol Editor','Position',[100,100,1300,640],'Units','normalized','Color',[0.8 0.8 0.8],...
                'CloseRequestFcn',{@obj.fcnExit});
            % Store handle to MainWindow object
            obj.MainWindow = MainWindow;
            
            % Create the protocol editor panels
            SubPanProtManager   = uipanel('Parent',obj.Figure,'Title','Protocol Manager','Position',[0 0.85 0.25 0.15]);
            SubPanTrialManager  = uipanel('Parent',obj.Figure,'Title','Available Trials','Position',[0 0.45 0.25 0.4]);
            SubPanProtContents  = uipanel('Parent',obj.Figure,'Title','Protocol Contents','Position',[0.25 0 0.225 1]);
            SubPanTrialSettings = uipanel('Parent',obj.Figure,'Title','Trial Settings','Position',[0 0 0.25 0.45]);
            if (verLessThan('matlab','8.4'))
                set(SubPanTrialSettings,'ResizeFcn',{@obj.fcnResizeTableTrial});
            else
                set(SubPanTrialSettings,'SizeChangedFcn',{@obj.fcnResizeTableTrial});
            end
            SubPanEMG           = uipanel('Parent',obj.Figure,'Title','EMG Signals','Position',[0.475 0.63 0.525 0.37]);
            SubPanAch           = uipanel('Parent',obj.Figure,'Title','Achilles Signals','Position',[0.475 0 0.525 0.63]);
            uicontrol('Parent',obj.Figure,'Style','text','String','Online?','Units','normalized','Position',[0.92 0.61 0.03 0.02]);
            
            % Geometrics for button and box placement in protocol editor
            heightButtons   = 0.1; % height of buttons
            widthButtons    = 0.2; % width of buttons
            xBaseButtonsChn = 0.9; % left x-position of buttons
            heightButtonChn = 0.25; % height of buttons
            distButtonChn   = 0.05; % distance between buttons
            widthButtonChn  = 0.1; % width of buttons
            
            % Listbox header
            uicontrol('Parent',SubPanProtManager,'Style','text','String','Select Protocol','Units','normalized','Position',[0.02 0 0.48 0.8]);
            % Listboxes
            obj.ListSelectProtocol = uicontrol('Parent',SubPanProtManager,'Style','popupmenu','String',{'empty'},'Units','normalized','Position',[0.02 0.4 0.48 0.2],'BackgroundColor','w',...
                'Callback',{@obj.fcnSelectProtocol});
            obj.ListAvailableTrials = uicontrol('Parent',SubPanTrialManager,'Style','listbox','Units','normalized','Position',[0 0 0.5 1],'BackgroundColor','w');
            % Table
            obj.TableTrialSettings = uitable('Parent',SubPanTrialSettings,'Units','normalized','Position',[0 0 1 1],'RowName',[],'ColumnName',[],'RowStriping','off','ColumnFormat',{'char','char'},'ColumnEditable',[false true],'TooltipString','<HTML>Edit value with same <b>type</b> (<i>character, numeric</i>) of input as current value. <br> Separate all indices of a vector with a single space.</HTML>',...
                'CellEditCallback',{@obj.fcnEditTableTrial});
            % Resize column width of table to fully fit panel
            obj.fcnResizeTableTrial();
            
            % Button Groups 
            % (Trials Buttons)
            obj.ButGroupTrial = AchillesGUI.TrialButtonGroup(SubPanProtContents,obj);
            % (EMG Channels)
            obj.ButGroupEMG   = AchillesGUI.EMGButtonGroup(SubPanEMG,obj);
            set(obj.ButGroupEMG.ButGroup,'Position',[0.4 0 0.5 1]);
            % (Achilles Channels)
            obj.ButGroupAch   = AchillesGUI.AchButtonGroup(SubPanAch,obj);
            set(obj.ButGroupAch.ButGroup,'Position',[0.4 0 0.5 1]);
            % Two-button enable/manage groups
            obj.ButGroupEnableEMG = uibuttongroup('Parent',SubPanEMG,'Title','EMG:','Units','normalized','Position',[xBaseButtonsChn 1-heightButtonChn widthButtonChn heightButtonChn],'BorderType','none');
            obj.ButGroupManageEMG = uibuttongroup('Parent',SubPanEMG,'Title','Edit per:','Tag','ButGroupManageEMG','Units','normalized','Position',[xBaseButtonsChn 1-(2*heightButtonChn+distButtonChn) widthButtonChn heightButtonChn],'BorderType','none');
            obj.ButGroupManageAch = uibuttongroup('Parent',SubPanAch,'Title','Edit per:','Tag','ButGroupManageAch','Units','normalized','Position',[xBaseButtonsChn 1-heightButtonChn/1.6 widthButtonChn heightButtonChn/1.6],'BorderType','none');
            if (verLessThan('matlab','8.4'))
                set(obj.ButGroupEnableEMG,'SelectionChangeFcn',{@obj.fcnToggleEnableEMG});
                set(obj.ButGroupManageEMG,'SelectionChangeFcn',{@obj.fcnToggleEditMethod});
                set(obj.ButGroupManageAch,'SelectionChangeFcn',{@obj.fcnToggleEditMethod});
            else
                set(obj.ButGroupEnableEMG,'SelectionChangedFcn',{@obj.fcnToggleEnableEMG});
                set(obj.ButGroupManageEMG,'SelectionChangedFcn',{@obj.fcnToggleEditMethod});
                set(obj.ButGroupManageAch,'SelectionChangedFcn',{@obj.fcnToggleEditMethod});
            end
            % Callbacks depending on buttongroups
            if (verLessThan('matlab','8.4'))
                set(SubPanEMG,'ResizeFcn',{@obj.fcnExtResizeArray,obj.ButGroupEMG});
                set(SubPanAch,'ResizeFcn',{@obj.fcnExtResizeArray,obj.ButGroupAch});
            else
                set(SubPanEMG,'SizeChangedFcn',{@obj.fcnExtResizeArray,obj.ButGroupEMG});
                set(SubPanAch,'SizeChangedFcn',{@obj.fcnExtResizeArray,obj.ButGroupAch});
            end
            
            % Tree 
            % (EMG Signals)
            obj.TreeEMGSignals = AchillesGUI.EMGSignalTree(SubPanEMG,obj,obj.ButGroupEMG);
            set(obj.TreeEMGSignals.Tree,'Position',[0 0 0.4 1],...
                'CheckboxClickedCallback',{@obj.fcnExtSelectSignals,obj.TreeEMGSignals});
            % (Achilles Signals)
            obj.TreeAchSignals = AchillesGUI.AchSignalTree(SubPanAch,obj,obj.ButGroupAch);
            set(obj.TreeAchSignals.Tree,'Position',[0 0 0.4 1],...
                'CheckboxClickedCallback',{@obj.fcnExtSelectSignals,obj.TreeAchSignals});
            
            % Add buttons including button callbacks
            % Protocol Manager Buttons
            uicontrol('Parent',SubPanProtManager,'Style','pushbutton','String','Add','Units','normalized','Position',[0.55 7*heightButtons 2*widthButtons 3*heightButtons],...
                'Callback',{@obj.fcnNewProtocol});
            uicontrol('Parent',SubPanProtManager,'Style','pushbutton','String','Duplicate','Units','normalized','Position',[0.55 4*heightButtons 2*widthButtons 3*heightButtons],...
                'Callback',{@obj.fcnNewProtocol});
            uicontrol('Parent',SubPanProtManager,'Style','pushbutton','String','Close','Units','normalized','Position',[0.55 1*heightButtons 2*widthButtons 3*heightButtons],...
                'Callback',{@obj.fcnExit});
            
            % Protocol Content; Trial Buttons
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','Add Trial >>','Units','normalized','Position',[0.55 8*heightButtons 2*widthButtons heightButtons],...
                'Callback',{@obj.fcnAddTrial});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','<< Remove Trial/Cond.','Units','normalized','Position',[0.55 7*heightButtons 2*widthButtons heightButtons],...
                'Callback',{@obj.fcnRemoveTrial});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','Up','Units','normalized','Position',[0.65 2*heightButtons widthButtons heightButtons],...
                'Callback',{@obj.fcnExtMoveButton,obj.ButGroupTrial});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','Down','Units','normalized','Position',[0.65 1*heightButtons widthButtons heightButtons],...
                'Callback',{@obj.fcnExtMoveButton,obj.ButGroupTrial});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','Left','Units','normalized','Position',[0.55 1*heightButtons 0.5*widthButtons 2*heightButtons],...
                'Callback',{@obj.fcnExtMoveButton,obj.ButGroupTrial});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','Right','Units','normalized','Position',[0.85 1*heightButtons 0.5*widthButtons 2*heightButtons],...
                'Callback',{@obj.fcnExtMoveButton,obj.ButGroupTrial});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','Add Condition','Units','normalized','Position',[0.55 6*heightButtons 2*widthButtons heightButtons],...
                'Callback',{@obj.fcnAddCondition});
            uicontrol('Parent',SubPanTrialManager,'Style','text','String','Repetitions','Units','normalized','Position',[0.55 4.5*heightButtons 2*widthButtons heightButtons]);
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','+','Units','normalized','Position',[0.55 3.75*heightButtons widthButtons heightButtons],...
                'Callback',{@obj.fcnSetRepetitions});
            uicontrol('Parent',SubPanTrialManager,'Style','pushbutton','String','-','Units','normalized','Position',[0.55+widthButtons 3.75*heightButtons widthButtons heightButtons],...
                'Callback',{@obj.fcnSetRepetitions});
            
            % EMG Channel Selection Buttons
            uicontrol('Parent',obj.ButGroupEnableEMG,'Tag','1','Style','radiobutton','String','Enabled','Units','normalized','Position',[0 0.5 1 0.5]);
            uicontrol('Parent',obj.ButGroupEnableEMG,'Tag','0','Style','radiobutton','String','Disabled','Units','normalized','Position',[0 0 1 0.5]);
            uicontrol('Parent',obj.ButGroupManageEMG,'Style','radiobutton','String','Protocol','Units','normalized','Position',[0 0.5 1 0.5]);
            uicontrol('Parent',obj.ButGroupManageEMG,'Style','radiobutton','String','Trial','Units','normalized','Position',[0 0 1 0.5]);
            uicontrol('Parent',SubPanEMG,'Style','pushbutton','String','Up','Units','normalized','Position',[xBaseButtonsChn 0.5*heightButtonChn widthButtonChn 0.5*heightButtonChn],'Callback',{@obj.fcnExtMoveButton,obj.ButGroupEMG})
            uicontrol('Parent',SubPanEMG,'Style','pushbutton','String','Down','Units','normalized','Position',[xBaseButtonsChn 0 widthButtonChn 0.5*heightButtonChn],'Callback',{@obj.fcnExtMoveButton,obj.ButGroupEMG});
            obj.ListFreqEMG = uicontrol('Parent',SubPanEMG,'Tag','SamplingFreqEMG','Style','popupmenu','String',{2048,1024,512,256},'Units','normalized','Position',[xBaseButtonsChn heightButtonChn+distButtonChn 0.075 0.1],...
                'Callback',{@obj.fcnSelectSamplingFreq});
            uicontrol('Parent',SubPanEMG,'Style','text','String','Hz','Units','normalized','Position',[xBaseButtonsChn+0.075 heightButtonChn+distButtonChn 0.025 0.085]);
            
            % Achilles Channel Selection Buttons
            uicontrol('Parent',obj.ButGroupManageAch,'Style','radiobutton','String','Protocol','Units','normalized','Position',[0 0.5 1 0.5]);
            uicontrol('Parent',obj.ButGroupManageAch,'Style','radiobutton','String','Trial','Units','normalized','Position',[0 0 1 0.5]);
            uicontrol('Parent',SubPanAch,'Style','pushbutton','String','Up','Units','normalized','Position',[xBaseButtonsChn 1-(1.5*heightButtonChn+0.1+2*distButtonChn)/1.6 widthButtonChn 0.5*heightButtonChn/1.6],...
                'Callback',{@obj.fcnExtMoveButton,obj.ButGroupAch});
            uicontrol('Parent',SubPanAch,'Style','pushbutton','String','Down','Units','normalized','Position',[xBaseButtonsChn 1-(2*heightButtonChn+0.1+2*distButtonChn)/1.6 widthButtonChn 0.5*heightButtonChn/1.6],...
                'Callback',{@obj.fcnExtMoveButton,obj.ButGroupAch});
            obj.ListFreqAch = uicontrol('Parent',SubPanAch,'Tag','SamplingFreqAch','Style','popupmenu','String',{2048,1024,512,256},'Units','normalized','Position',[xBaseButtonsChn 1-(heightButtonChn+0.1+distButtonChn)/1.6 0.075 0.1/1.6],...
                'Callback',{@obj.fcnSelectSamplingFreq});
            uicontrol('Parent',SubPanAch,'Style','text','String','Hz','Units','normalized','Position',[xBaseButtonsChn+0.075 1-(heightButtonChn+0.1+distButtonChn)/1.6 0.025 0.085/1.6]);
            
            % Display Channel Trees
            obj.TreeEMGSignals.fcnDrawSignals();
            obj.TreeAchSignals.fcnDrawSignals();
            % Fill list boxes with directory contents
            if (~isempty(obj.fcnDirString(obj.pathProtocolList,'dirs')))
                set(obj.ListSelectProtocol,'String',obj.fcnDirString(obj.pathProtocolList,'dirs')) % List available protocols
                set(obj.ListSelectProtocol,'Value',1)
                % Update entire user interface for default selected protocol
                obj.fcnSelectProtocol();
            end
            % List all available trials
            set(obj.ListAvailableTrials,'String',obj.fcnDirString(obj.pathTrialList,'mfiles'))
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
            % Save the protocol structure file
            save(obj.pathProtocolFile,'Protocol','-v7.3');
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

            % Update protocol name
            obj.protocolName = obj.Protocol.Name;
            % Trial button group
            obj.ButGroupTrial.Protocol = obj.Protocol;
            % EMG variable tree and button group
            obj.ButGroupEMG.Protocol = obj.Protocol;
            obj.TreeEMGSignals.Protocol = obj.Protocol;
            % Achilles button group
            obj.ButGroupAch.Protocol = obj.Protocol;
            obj.TreeAchSignals.Protocol = obj.Protocol;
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
            
            if (~isempty(obj.trialSelected))
                % Get trial settings for selected trial
                TrialSettings = obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)};
                % Update visualization of selected signals in trees and button groups
                if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                    % Display setting button groups
                    if (TrialSettings.EMGEnabled)
                        obj.fcnDisplaySettings(obj.ButGroupEnableEMG,'Enabled');
                        isEnabled = 1;
                    else
                        obj.fcnDisplaySettings(obj.ButGroupEnableEMG,'Disabled');
                        isEnabled = 0;
                    end
                    % Update visualization on/off of EMG button group and tree
                    obj.ButGroupEMG.fcnDisplayEnable(isEnabled);
                    obj.TreeEMGSignals.fcnDisplayEnable(isEnabled);
                    % Update visualization of EMG sampling frequency
                    obj.fcnDisplayFrequencySettings(obj.ListFreqEMG,TrialSettings.fsEMG);
                end
                if (strcmp(obj.Protocol.AchEdit,'Trial'))
                    % Update visualization of Achilles sampling frequency
                    obj.fcnDisplayFrequencySettings(obj.ListFreqAch,TrialSettings.fsAch);
                    % Update visualization of Achilles button group
                    obj.ButGroupAch.fcnDisplay();
                end
            end
            if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                % Update EMG signal visualization
                obj.TreeEMGSignals.fcnUpdateSignals();
            end
            if (strcmp(obj.Protocol.AchEdit,'Trial'))
                % Update Achilles signal visualization
                obj.TreeAchSignals.fcnUpdateSignals();
            end
        end
    end

    methods (Access = private)
        function fcnAddCondition(obj,Handle,Event) %#ok<INUSD>
            % Adds a condition to a trial in the protocol content
            % Updates all required information for protocol, saves
            % structure file and calls function to refresh the entire
            % protocol editor.
            %
            %  SYNTAX
            %  fcnAddCondition(obj,Handle,Event)
            %  obj.fcnAddCondition(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Only add condition when there is a trial selected
            if (~isempty(obj.trialSelected))
                % Get the name of the selected trial
                trialFile = obj.Protocol.TrialList{obj.trialSelected(1),obj.trialSelected(2)};
                % Obtain the trial settings for given filename
                TrialSettings = obj.fcnGetTrialSettings(trialFile);
                
                % Get number of already existing conditions 
                curWidth = sum(~cellfun(@isempty,obj.Protocol.TrialList(obj.trialSelected(1),:)));
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('AddCondition',TrialSettings,trialFile); 
                
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization of trials in protocol editor
                % Trial button group
                obj.trialSelected(2) = curWidth+1;
                obj.ButGroupTrial.fcnDisplay();
                % Remainder of editor updates as if new trial was selected;
                obj.ButGroupTrial.fcnSelectButton();
            end
        end
        
        function fcnAddTrial(obj,Handle,Event) %#ok<INUSD>
            % Adds a trial to the protocol contents
            % Updates all required information for protocol, saves
            % structure file and calls function to refresh the entire
            % protocol editor.
            %
            %  SYNTAX
            %  fcnAddTrial(obj,Handle,Event)
            %  obj.fcnAddTrial(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                % Get the names of all available trials
                trialString = get(obj.ListAvailableTrials,'String');
                % Get the name of the selected trial
                trialFile   = trialString{get(obj.ListAvailableTrials,'Value'),1};
                % Delete .m at end of trial name
                trialFile   = trialFile(1:end-2);
                
                % Obtain the trial settings for given filename
                TrialSettings = obj.fcnGetTrialSettings(trialFile);
                
                % Get current length of protocol (amount of trials)
                curLength = size(obj.Protocol.TrialSettings,1);
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('AddTrial',TrialSettings,trialFile); 
                
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization of trials in protocol editor
                % Trial button group
                obj.trialSelected = [curLength+1,1];
                obj.ButGroupTrial.fcnDisplay();
                % Remainder of editor updates as if new trial was selected;
                obj.ButGroupTrial.fcnSelectButton();
            end
        end
        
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
            %    "Add"          = {protName}
            %    "AddCondition" = {TrialSettings,trialFile}
            %    "AddTrial"     = {TrialSettings,trialFile}
            %    "Duplicate"    = {protName}
            %    "EditMethod"   = {SelectedButton,libraryFields,editField}
            %    "EditTable"    = {TrialSettings,Event,newSetting}
            %    "RemoveTrial"  = {}
            %    "Repetitions"  = {subMode}
            %    "SelectFreq"   = {freqValue,libraryField,editField}
            %    "ToggleEMG"    = {isEnabled}
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            if (strcmp(mode,'Add'))
                % Get protocol name from function input
                protName = varargin{1};
                % Build new protocols from scratch
                Protocol                  = struct;
                Protocol.Name             = protName;
                Protocol.TimeStamp        = datestr(now);
                Protocol.IsStarted        = 0;
                Protocol.TrialList        = {};
                Protocol.TrialSettings    = {};
                Protocol.TrialRepetitions = [];
                Protocol.TrialCompleted   = zeros(size(Protocol.TrialSettings));
                Protocol.EMGEdit          = 'Protocol';
                Protocol.AchEdit          = 'Protocol';
                Protocol.LiveSMEdit       = 'Protocol';
                Protocol.PostSMEdit       = 'Protocol';
                Protocol.EMGEnabled       = 1;
                Protocol.EMGLibrary       = {};
                Protocol.fsEMG            = 2048;
                Protocol.AchLibrary       = {};
                Protocol.AchOnlineLibrary = {};
                Protocol.fsAch            = 2048;
                    % Build basic Signal Monitor structure
                    SignalMonitorStruct = struct;
                    SignalMonitorStruct.IsEnabled = 1;
                    SignalMonitorStruct.nAxes = 1;
                    SignalMonitorStruct.nSecs = 4;
                    SignalMonitorStruct.AchLibrary = {};
                    SignalMonitorStruct.EMGLibrary = {};
                    SignalMonitorStruct.ProcessLibrary = {};
                Protocol.LiveSignalMonitor = SignalMonitorStruct;
                    SignalMonitorStruct.nSecs = ':';
                Protocol.PostSignalMonitor = SignalMonitorStruct;
            else
                % Copy protocol info-structure into protocols info-structure
                Protocol = obj.Protocol;
                if (strcmp(mode,'AddCondition'))
                    % Get trial settings and file from function input
                    TrialSettings = varargin{1};
                    trialFile = varargin{2};
                    % Get number of already existing conditions 
                    curWidth = sum(~cellfun(@isempty,obj.Protocol.TrialList(obj.trialSelected(1),:)));
                    % Expand trial settings from file with additional settings
                    TrialSettings.EMGEnabled        = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.EMGEnabled;
                    TrialSettings.EMGLibrary        = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.EMGLibrary;
                    TrialSettings.fsEMG             = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.fsEMG;
                    TrialSettings.AchLibrary        = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.AchLibrary;
                    TrialSettings.AchOnlineLibrary  = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.AchOnlineLibrary;
                    TrialSettings.fsAch             = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.fsAch;
                    TrialSettings.LiveSignalMonitor = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.LiveSignalMonitor;
                    TrialSettings.PostSignalMonitor = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.PostSignalMonitor;
                    % Add information to the protocol file
                    Protocol.TrialList(obj.trialSelected(1),curWidth+1)        = {trialFile};
                    Protocol.TrialSettings(obj.trialSelected(1),curWidth+1)    = {TrialSettings};
                    Protocol.TrialRepetitions(obj.trialSelected(1),curWidth+1) = 1;
                elseif (strcmp(mode,'AddTrial'))
                    % Get trial settings and file from function input
                    TrialSettings = varargin{1};
                    trialFile = varargin{2};
                    % Get current length of protocol (amount of trials)
                    curLength = size(Protocol.TrialSettings,1);
                    % Set index for 'trial'-based copying
                    if (ismember(trialFile,obj.Protocol.TrialList(cellfun(@ischar,obj.Protocol.TrialList))))
                        % If trial is already in protocol, re-use those settings (first condition found)
                        [~,trialCopyIdx] = (ismember(trialFile,obj.Protocol.TrialList(cellfun(@ischar,obj.Protocol.TrialList))));
                    else
                        % Else re-use first trial in protocol
                        trialCopyIdx = 1;
                    end
                    % Store EMG Library into structure
                    if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                        if (curLength)
                            TrialSettings.EMGEnabled = obj.Protocol.TrialSettings{trialCopyIdx,1}.EMGEnabled;
                            TrialSettings.EMGLibrary = obj.Protocol.TrialSettings{trialCopyIdx,1}.EMGLibrary;
                            TrialSettings.fsEMG = obj.Protocol.TrialSettings{trialCopyIdx,1}.fsEMG;
                        else
                            TrialSettings.EMGEnabled = str2double(get(get(obj.ButGroupEnableEMG,'SelectedObject'),'Tag'));
                            TrialSettings.EMGLibrary = {};
                            TrialSettings.fsEMG = 2048;
                        end
                    else
                        TrialSettings.EMGEnabled = obj.Protocol.EMGEnabled;
                        TrialSettings.EMGLibrary = obj.Protocol.EMGLibrary;
                        TrialSettings.fsEMG = obj.Protocol.fsEMG;
                    end
                    % Store Ach Library into structure
                    if (strcmp(obj.Protocol.AchEdit,'Trial'))
                        if (curLength)
                            TrialSettings.AchLibrary = obj.Protocol.TrialSettings{trialCopyIdx,1}.AchLibrary;
                            TrialSettings.AchOnlineLibrary = obj.Protocol.TrialSettings{trialCopyIdx,1}.AchOnlineLibrary;
                            TrialSettings.fsAch = obj.Protocol.TrialSettings{trialCopyIdx,1}.fsAch;
                        else
                            TrialSettings.AchLibrary = {};
                            TrialSettings.AchOnlineLibrary = {};
                            TrialSettings.fsAch = 2048;
                        end
                    else
                        TrialSettings.AchLibrary = obj.Protocol.AchLibrary;
                        TrialSettings.AchOnlineLibrary = obj.Protocol.AchOnlineLibrary;
                        TrialSettings.fsAch = obj.Protocol.fsAch;
                    end
                    % Store signal monitors into structure
                    % (Live monitor)
                    if (strcmp(obj.Protocol.LiveSMEdit,'Trial'))
                        if (curLength)
                            TrialSettings.LiveSignalMonitor = obj.Protocol.TrialSettings{trialCopyIdx,1}.LiveSignalMonitor;
                        else
                            TrialSettings.LiveSignalMonitor = {};
                        end
                    else
                        TrialSettings.LiveSignalMonitor = obj.Protocol.LiveSignalMonitor;
                    end
                    % (Post-Trial monitor)
                    if (strcmp(obj.Protocol.PostSMEdit,'Trial'))
                        if (curLength)
                            TrialSettings.PostSignalMonitor = obj.Protocol.TrialSettings{trialCopyIdx,1}.PostSignalMonitor;
                        else
                            TrialSettings.PostSignalMonitor = {};
                        end
                    else
                        TrialSettings.PostSignalMonitor = obj.Protocol.PostSignalMonitor;
                    end
                    % Add information to the protocol file
                    Protocol.TrialList(curLength+1,1)        = {trialFile};
                    Protocol.TrialSettings(curLength+1,1)    = {TrialSettings};
                    Protocol.TrialRepetitions(curLength+1,1) = 1;
                elseif (strcmp(mode,'Duplicate'))
                    % Get protocol name from function input
                    protName = varargin{1};
                    % Replace protocol name and time stamp for specific protocol
                    Protocol.Name = protName;
                elseif (strcmp(mode,'EditMethod'))
                    % Get protocol edit settings from function input
                    SelectedButton = varargin{1};
                    libraryFields = varargin{2};
                    editField = varargin{3};
                    % Set general edit settings field to correct mode
                    % protocol/trial
                    Protocol.(editField) = get(SelectedButton,'String');
                    if (strcmp(Protocol.(editField),'Trial'))
                        % Remove superfluous library fields from structure
                        Protocol = rmfield(Protocol,libraryFields);
                    elseif (strcmp(Protocol.(editField),'Protocol'))
                        if (isempty(Protocol.TrialSettings))
                            % Allocate empty/default fields when protocol
                            % has no trials to copy from yet
                            if (regexp(editField,'EMG'))
                                Protocol.EMGEnabled = 1;
                                Protocol.EMGLibrary = {};
                                Protocol.fsEMG = 2048;
                            elseif (regexp(editField,'Ach'))
                                Protocol.AchLibrary = {};
                                Protocol.AchOnlineLibrary = {};
                                Protocol.fsAch = 2048;
                            end
                        else
                            % Store in protocol
                            if (isempty(obj.trialSelected))
                                % Store based on first trial from list
                                for ii = 1:numel(libraryFields)
                                    Protocol.(libraryFields{ii}) = Protocol.TrialSettings{1}.(libraryFields{ii});
                                end
                            else
                                % Store based on currently selected trial
                                for ii = 1:numel(libraryFields)
                                    Protocol.(libraryFields{ii}) = Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(libraryFields{ii});
                                end
                            end
                        end
                        % Copy general protocol to all trials
                        for ii = 1:size(Protocol.TrialSettings,1)
                            for jj = 1:size(Protocol.TrialSettings,2)
                                if (isfield(Protocol.TrialSettings{ii,jj},libraryFields))
                                    for kk = 1:numel(libraryFields)
                                        Protocol.TrialSettings{ii,jj}.(libraryFields{kk}) = Protocol.(libraryFields{kk});
                                    end
                                end
                            end
                        end
                        % For signal monitors edited in trial mode, recheck
                        % all signals if still available
                        % Select all structures and subsequently all libraries to
                        % be processed
                        subStructNames = {'LiveSignalMonitor','PostSignalMonitor'};
                        if (regexp(editField,'EMG'))
                            libraryName = 'EMGLibrary';
                        elseif (regexp(editField,'Ach'))
                            libraryName = 'AchLibrary';
                        end
                        for ii = 1:numel(subStructNames)
                            if (~isfield(Protocol,subStructNames{ii}))
                                % Remove signals from all trial libraries
                                for jj = 1:size(Protocol.TrialSettings,1)
                                    for kk = 1:size(Protocol.TrialSettings,2)
                                        if (isfield(Protocol.TrialSettings{jj,kk},subStructNames{ii}))
                                            if ((isempty(Protocol.(libraryName))) || (isempty(Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(libraryName))))
                                                % Empty library for empty signal library or when library was already empty
                                                Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(libraryName) = {};
                                            else
                                                if ((regexp(editField,'EMG')) & (~Protocol.EMGEnabled))
                                                    % Also store empty library for EMG when disabled
                                                    Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(libraryName) = {};
                                                else
                                                    % Get index of all signals to be removed and reduce trial library
                                                    reducedIdx = ismember(Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(libraryName)(:,1),Protocol.(libraryName)(:,1));
                                                    Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(libraryName) = Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(libraryName)(reducedIdx,:);
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                elseif (strcmp(mode,'EditTable'))
                    % Get trial settings and file from function input
                    TrialSettings = varargin{1};
                    Event = varargin{2};
                    newSetting = varargin{3};
                    % Add information to the protocol file
                    settingString = fieldnames(TrialSettings);
                    TrialSettings.(settingString{Event.Indices(1)})                   = newSetting;
                    Protocol.TrialSettings(obj.trialSelected(1),obj.trialSelected(2)) = {TrialSettings};
                elseif (strcmp(mode,'RemoveTrial'))
                    % Get number of conditions per trial in list
                    nCond = sum(~cellfun(@isempty,Protocol.TrialList),2);
                    % Get selected trial button (to-be-removed) from function input
                    selected = obj.trialSelected;
                    % If selected button has only one condition, entire row is to be remove
                    if (nCond(selected(1)) == 1)
                        Protocol.TrialList = Protocol.TrialList(setxor(1:size(Protocol.TrialList,1),selected(1)),:);
                        Protocol.TrialSettings = Protocol.TrialSettings(setxor(1:size(Protocol.TrialSettings,1),selected(1)),:);
                        Protocol.TrialCompleted = Protocol.TrialCompleted(setxor(1:size(Protocol.TrialCompleted,1),selected(1)),:);
                        Protocol.TrialRepetitions = Protocol.TrialRepetitions(setxor(1:size(Protocol.TrialRepetitions,1),selected(1)),:);
                    end
                    % If selected button has multiple conditions, only remove specific condition
                    if (nCond(selected(1)) > 1)
                        Protocol.TrialList(selected(1),:) = [Protocol.TrialList(selected(1),setxor(1:size(Protocol.TrialList,2),selected(2))),{''}] ;
                        Protocol.TrialSettings(selected(1),:) = [Protocol.TrialSettings(selected(1),setxor(1:size(Protocol.TrialSettings,2),selected(2))),{''}] ;
                        Protocol.TrialCompleted(selected(1),:) = [Protocol.TrialCompleted(selected(1),setxor(1:size(Protocol.TrialCompleted,2),selected(2))),0] ;
                        Protocol.TrialRepetitions(selected(1),:) = [Protocol.TrialRepetitions(selected(1),setxor(1:size(Protocol.TrialRepetitions,2),selected(2))),0] ;
                        % Remove obselete column of protocol info if possible
                        if (max(sum(~cellfun(@isempty,Protocol.TrialList),2)) < size(Protocol.TrialList,2))
                            Protocol.TrialList = Protocol.TrialList(:,1:end-1);
                            Protocol.TrialSettings = Protocol.TrialSettings(:,1:end-1);
                            Protocol.TrialCompleted = Protocol.TrialCompleted(:,1:end-1);
                            Protocol.TrialRepetitions = Protocol.TrialRepetitions(:,1:end-1);
                        end
                    end
                elseif (strcmp(mode,'Repetitions'))
                    % Get 'plus' or 'minus' submode from function input
                    subMode = varargin{1};
                    % Get trial currently selected
                    selected = obj.trialSelected;
                    % Get mode to obtain new protocol via selected button
                    if (strcmp(subMode,'+'))
                        % Add information to the protocol file
                        Protocol.TrialRepetitions(selected(1),selected(2)) = Protocol.TrialRepetitions(selected(1),selected(2))+1;
                    elseif (strcmp(subMode,'-'))
                        if (Protocol.TrialRepetitions(selected(1),selected(2)) > 1)
                            % Add information to the protocol file
                            Protocol.TrialRepetitions(selected(1),selected(2)) = Protocol.TrialRepetitions(selected(1),selected(2))-1;
                        end
                    end
                elseif (strcmp(mode,'SelectFreq'))
                    % Get protocol edit settings from function input
                    freqValue = varargin{1};
                    libraryField = varargin{2};
                    editField = varargin{3};
                    if ((strcmp(Protocol.(editField),'Trial')) && (~isempty(obj.trialSelected)))
                        % Store in selected trial
                        Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(libraryField) = freqValue;
                    elseif (strcmp(Protocol.(editField),'Protocol'))
                        % Store in protocol and copy to all trials
                        Protocol.(libraryField) = freqValue;
                        for ii = 1:size(Protocol.TrialSettings,1)
                            for jj = 1:size(Protocol.TrialSettings,2)
                                if (isfield(Protocol.TrialSettings{ii,jj},libraryField))
                                    Protocol.TrialSettings{ii,jj}.(libraryField) = Protocol.(libraryField); 
                                end
                            end
                        end
                    end  
                elseif (strcmp(mode,'ToggleEMG'))
                    % Get EMG enabled/disabled status from function input
                    isEnabled = varargin{1};
                    if ((strcmp(Protocol.EMGEdit,'Trial')) && (~isempty(obj.trialSelected)))
                        % Store in selected trial
                        Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.EMGEnabled = isEnabled;
                    elseif (strcmp(Protocol.EMGEdit,'Protocol'))
                        % Store in protocol and copy to all trials
                        Protocol.EMGEnabled = isEnabled;
                        for ii = 1:size(Protocol.TrialSettings,1)
                            for jj = 1:size(Protocol.TrialSettings,2)
                                if (isfield(Protocol.TrialSettings{ii,jj},'EMGEnabled'))
                                    Protocol.TrialSettings{ii,jj}.EMGEnabled = Protocol.EMGEnabled; 
                                end
                            end
                        end
                    end
                    % Clear all EMG libraries in signal monitors due to
                    % disabling EMG measurements
                    if (~isEnabled)
                        % Select all structures to be processed
                        subStructNames = {'LiveSignalMonitor','PostSignalMonitor'};
                        for ii = 1:numel(subStructNames)
                            if (isfield(Protocol,subStructNames{ii}))
                                % Clear protocol library, if it exists
                                Protocol.(subStructNames{ii}).EMGLibrary = {};
                            end
                            if ((isfield(Protocol,'EMGLibrary')) || (isfield(Protocol,subStructNames{ii})))
                                % Clear all trial libraries
                                for jj = 1:size(Protocol.TrialSettings,1)
                                    for kk = 1:size(Protocol.TrialSettings,2)
                                        if (isfield(Protocol.TrialSettings{jj,kk},subStructNames{ii}))
                                            Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).EMGLibrary = {};
                                        end
                                    end
                                end
                            else
                                % Clear specific selected trial
                                Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.(subStructNames{ii}).EMGLibrary = {};
                            end
                        end
                    end
                end
                % Always refresh the time stamp of protocol
                Protocol.TimeStamp      = datestr(now);
                % Newly build protocol has not started
                Protocol.IsStarted      = 0;
                % Fill trial completed matrix with zeros
                Protocol.TrialCompleted = zeros(size(Protocol.TrialSettings));
            end
        end
        
        function fcnEditTableTrial(obj,Handle,Event) %#ok<INUSL>
            % Processes trial settings edit and store in protocol
            % Error messages are provided for various failure cases and old
            % settings can be restored. Visualization of array of trial
            % buttons is refreshed.
            %
            %  SYNTAX
            %  fcnEditTableTrial(obj,Handle,Event)
            %  obj.fcnEditTableTrial(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object)
            
            if (~isempty(Event.NewData))
                % Get trial settings of current protocol
                TrialSettings = obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)};
                settingString = fieldnames(TrialSettings);
                % Check wheter current setting is numeric or not
                if (isnumeric(TrialSettings.(settingString{Event.Indices(1)})))
                    % Convert input to double when numeric
                    newSetting = str2num(Event.NewData); %#ok<ST2NM>
                    % Check if conversion was succesful and user input correct
                    if ((isempty(newSetting)) || (any(isnan(newSetting))))
                        % Reset data within table to previous value
                        fcnResetTableData(obj,Event);
                        % Provide user feedback if something went wrong with
                        % conversion of user input
                        errordlg({'--- ERROR --- (fcnPEEditSettings)','Could not convert user input to numerical value(s)','Settings value is restored, edit is NOT saved'});
                        return;
                    end
                else
                    % No conversion required for non-numeric settings
                    newSetting = Event.NewData;
                end
                
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('EditTable',TrialSettings,Event,newSetting);
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization of trial button group (nice when
                % trial description was changed in table)
                obj.ButGroupTrial.fcnDisplay();
            else
                % Reset data within table to previous value
                fcnResetTableData(obj,Event);
                % Provide user feedback on empty input
                errordlg({'--- ERROR --- (fcnPEEditSettings)','Settings cannot be changed to empty values','Settings value is restored, edit is NOT saved'});
            end
            
            function fcnResetTableData(obj,Event)
               % Reset data within table to previous value
               oldTableData = get(obj.TableTrialSettings,'Data');
               oldTableData{Event.Indices(1),Event.Indices(2)} = Event.PreviousData;
               set(obj.TableTrialSettings,'Data',oldTableData);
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
            
            % Set default values for listboxes and buttons of main window
            obj.MainWindow.fcnSetDefaultValues();
            
            % Delete object
            delete(obj);
        end
        
        function fcnNewProtocol(obj,ButSelected,Event) %#ok<INUSD>
            % Adds new protocol to list of available protocols
            % Checks and provides user feedback with respect to the name
            % give to the new protocol. New protocol can be either added
            % from scratch or copied based on existing protocol.
            %
            %  SYNTAX
            %  fcnNewProtocol(obj,ButSelected,Event)
            %  obj.fcnNewProtocol(ButSelected,Event)
            %
            %  INPUTS
            %  ButSelected = Protocol manager button selected (Add/Duplicate) (UIControl Object)
            %  Event       = Info regarding event trigger (ActionData Object) [unused]
            
            % Get mode to obtain new protocol via selected button
            mode = get(ButSelected,'String');
            % Ask user for a name for the new protocol
            newProtName = inputdlg('Enter protocol name:','New protocol');
            % Input is empty when user hit cancel button, thus return function
            if (isempty(newProtName))
                return;
            end
            % Convert cell input to string
            newProtName = cell2mat(newProtName);
            % Get all currently available protocol names
            protString = obj.fcnDirString(obj.pathProtocolList,'dirs');
            % Check to ensure non-empty string is provided
            if (~isempty(newProtName))
                % Case-insensitive comparison with existing list of procols, 
                % because mkdir is case-insensitive. 
                if (sum(strcmpi(protString,newProtName)) == 0)
                    if (strcmp(mode,'Add'))
                        obj.trialSelected = [];
                    elseif ((strcmp(mode,'Duplicate')) && ((strcmp(protString(1,:),'empty')) || isempty(obj.Protocol)))
                        % Provide user feedback that the default 'empty protocol cannot be copied
                        errordlg({'--- ERROR --- (fcnNewProtocol)','Cannot duplicate from empty protocol'});
                        % Do not continue saving new protocol etc.
                        return;
                    end
                    % Store new protocol name in object
                    obj.protocolName = newProtName;
                    % Build Protocol info-structure
                    NewProtocol = obj.fcnBuildProtocolStruct(mode,obj.protocolName); 
                    % Save protocol info to new directory and into object
                    mkdir(obj.pathProtocolList,obj.protocolName);
                    obj.Protocol = NewProtocol; 
                    % Refresh list box including the new protocol as the selected protocol
                    set(obj.ListSelectProtocol,'String',[protString; obj.protocolName],'Value',size(protString,1)+1);
                    % Refresh values and listing of entire editor based on new protocol selected
                    obj.fcnSelectProtocol();
                else
                    % Provide user feedback why addition of new protocol was unsuccesful
                    errordlg({'--- ERROR --- (fcn' mode 'Protocol)',['Cannot add protocol [' obj.protocolName ']: Protocol name already exists']});
                end
            else
                % Give user feedback on empty name
                errordlg({'--- ERROR --- (fcn' mode 'Protocol)','Cannot add protocols with empty name'});
            end
        end
        
        function fcnRemoveTrial(obj,Handle,Event) %#ok<INUSD>
            % Removes a trial from the protocol contents
            % Updates all required information for protocol, saves
            % structure file and calls function to refresh the entire
            % protocol editor.
            %
            %  SYNTAX
            %  fcnRemoveTrial(obj,Handle,Event)
            %  obj.fcnRemoveTrial(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Trial can only be removed when it is actually selected
            if (~isempty(obj.trialSelected))
                % Get numbetr of conditions per trial in list
                nCond = sum(~cellfun(@isempty,obj.Protocol.TrialList),2);
                
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('RemoveTrial'); 
                % Update visualization in protocol editor
                if (nCond(obj.trialSelected(1)) > 1)
                    % Update button selected when at least 1 condition 
                    % remains after deletion
                    if (obj.trialSelected(2) == 1)
                        obj.trialSelected = [obj.trialSelected(1),1];
                    else
                        obj.trialSelected = [obj.trialSelected(1),obj.trialSelected(2)-1];
                    end
                else
                    % No new button selected when last condition was removed
                    obj.trialSelected = [];
                end
                
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization of trials in protocol editor
                % Trial button group
                obj.ButGroupTrial.fcnDisplay();
                % Remainder of editor updates as if new trial was selected;
                obj.ButGroupTrial.fcnSelectButton();
            end
        end
        
        function fcnSelectProtocol(obj,Handle,Event) %#ok<INUSD>
            % Selects existing protocol via pop-up menu
            % Besides storing selected protocol structure, also the 
            % visualization of the protocol editor is updated on selection.
            %
            %  SYNTAX
            %  fcnSelectProtocol(obj,Handle,Event)
            %  obj.fcnSelectProtocol(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Deselect the current trial
            obj.trialSelected = [];
            % Load selected protocol
            isLoaded = obj.fcnLoadProtocol();
            if (isLoaded)
                %%% Update visualization of protocol editor
                % Update visualization of trial button group
                obj.ButGroupTrial.fcnDisplay();
                % Clear trial settings and values and resize column width of table
                set(obj.TableTrialSettings,'Data',{});
                obj.fcnResizeTableTrial();
                % Display setting button groups
                obj.fcnDisplaySettings(obj.ButGroupManageEMG,obj.Protocol.EMGEdit);
                if (strcmp(obj.Protocol.EMGEdit,'Trial'))
                    % If 'trial' mode display EMG as enabled
                    obj.fcnDisplaySettings(obj.ButGroupEnableEMG,'Enabled');
                    isEnabled = 1;
                elseif (strcmp(obj.Protocol.EMGEdit,'Protocol'))
                    % Refresh sampling frequency settings
                    obj.fcnDisplayFrequencySettings(obj.ListFreqEMG,obj.Protocol.fsEMG);
                    if (obj.Protocol.EMGEnabled)
                        % If 'protocol' mode with EMG enabled, display as such
                        obj.fcnDisplaySettings(obj.ButGroupEnableEMG,'Enabled');
                        isEnabled = 1;
                    else
                        % If 'protocol' mode with EMG disabled, display as such
                        obj.fcnDisplaySettings(obj.ButGroupEnableEMG,'Disabled');
                        isEnabled = 0;
                    end
                end
                if (strcmp(obj.Protocol.AchEdit,'Protocol'))
                    obj.fcnDisplayFrequencySettings(obj.ListFreqAch,obj.Protocol.fsAch);
                end
                obj.fcnDisplaySettings(obj.ButGroupManageAch,obj.Protocol.AchEdit);
                % Update visualization on/off of EMG button group and tree
                obj.ButGroupEMG.fcnDisplayEnable(isEnabled);
                obj.TreeEMGSignals.fcnDisplayEnable(isEnabled);
                % Update visualization EMG signals
                obj.ButGroupEMG.selected = [];
                obj.TreeEMGSignals.fcnUpdateSignals();
                obj.ButGroupEMG.fcnDisplay();
                % Update visualization Achilles signals
                obj.ButGroupAch.selected = [];
                obj.TreeAchSignals.fcnUpdateSignals();
                obj.ButGroupAch.fcnDisplay();
            end
        end
        
        function fcnSelectSamplingFreq(obj,ListFrequency,Event) %#ok<INUSD>
            % Selects sampling frequency of measured signals
            % Stores the selected frequency into the protocol structure.
            %
            %  SYNTAX
            %  fcnSelectSamplingFreq(obj,ListFrequency,Event)
            %  obj.fcnSelectSamplingFreq(ListFrequency,Event)
            %
            %  INPUTS
            %  ListFrequency = Pop-up menu with available sampling frequencies (UIControl Object)
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                % Set dynamic fieldnames for EMG or Achilles
                if (regexp(get(ListFrequency,'Tag'),'EMG'))
                    libraryField = 'fsEMG';
                    editField = 'EMGEdit';
                elseif (regexp(get(ListFrequency,'Tag'),'Ach'))
                    libraryField = 'fsAch';
                    editField = 'AchEdit';
                end
                % Get list of availabe frequency values
                freqString = get(ListFrequency,'String');
                % Get selected frequency value
                freqValue  = str2double(freqString{get(ListFrequency,'Value')});
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('SelectFreq',freqValue,libraryField,editField); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
            end
        end
        
        function fcnSetRepetitions(obj,SetRepButton,Event) %#ok<INUSD>
            % Changes amount of repetitions for trial in protocol contents
            % Updates all required information for protocol and saves
            % structure file. Visualization of array of trial buttons is
            % refreshed.
            %
            %  SYNTAX
            %  fcnSetRepetitions(obj,SetRepButton,Event)
            %  obj.fcnSetRepetitions(SetRepButton,Event)
            %
            %  INPUTS
            %  SetRepButton = Add/Remove repetition button selected by user (UIControl Object)
            %  Event        = Info regarding event trigger (ActionData Object) [unused]
            
            % Only set repetitions when a trial is selected
            if (~isempty(obj.trialSelected))
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('Repetitions',get(SetRepButton,'String')); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization of trials in protocol editor
                obj.ButGroupTrial.fcnDisplay();
            end
        end
        
        function fcnToggleEditMethod(obj,ButGroupManage,Event) %#ok<INUSD>
            % Toggles the edit method between protocol/trial
            % Stores the setting into protocol structure and updates
            % visualization of protocol editor.
            %
            %  SYNTAX
            %  fcnToggleEditMethod(obj,ButGroupManage,Event)
            %  obj.fcnToggleEditMethod(ButGroupManage,Event)
            %
            %  INPUTS
            %  ButGroupManage = Component to manage edit method of certain type of signals (UIControl Object)
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                % Set settings specific to call of either EMG or
                % Achilles management button group
                if (regexp(get(ButGroupManage,'Tag'),'EMG'))
                    libraryFields = {'EMGEnabled','EMGLibrary','fsEMG'};
                    editField = 'EMGEdit';
                elseif (regexp(get(ButGroupManage,'Tag'),'Ach'))
                    libraryFields = {'AchLibrary','AchOnlineLibrary','fsAch'};
                    editField = 'AchEdit';
                end
                % Get current button selected 'protocol' or 'trial'
                SelectedButton = get(ButGroupManage,'SelectedObject');
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('EditMethod',SelectedButton,libraryFields,editField); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 

                if (isempty(obj.trialSelected))
                    % Update checked signals in corresponding signal tree
                    if (regexp(get(ButGroupManage,'Tag'),'EMG'))
                        obj.TreeEMGSignals.fcnUpdateSignals();
                    elseif (regexp(get(ButGroupManage,'Tag'),'Ach'))
                        obj.TreeAchSignals.fcnUpdateSignals();
                    end
                    % Update sampling frequency settings EMG
                    if ((strcmp(obj.Protocol.EMGEdit,'Trial')) && (~isempty(obj.trialSelected)))
                        obj.fcnDisplayFrequencySettings(obj.ListFreqEMG,obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.fsEMG);
                    elseif (strcmp(obj.Protocol.EMGEdit,'Protocol'))
                        obj.fcnDisplayFrequencySettings(obj.ListFreqEMG,obj.Protocol.fsEMG);
                    end
                    % Update sampling frequency settings Achilles
                    if ((strcmp(obj.Protocol.AchEdit,'Trial')) && (~isempty(obj.trialSelected)))
                        obj.fcnDisplayFrequencySettings(obj.ListFreqAch,obj.Protocol.TrialSettings{obj.trialSelected(1),obj.trialSelected(2)}.fsAch);
                    elseif (strcmp(obj.Protocol.AchEdit,'Protocol'))
                        obj.fcnDisplayFrequencySettings(obj.ListFreqAch,obj.Protocol.fsAch);
                    end
                end
            end
        end
        
        function fcnToggleEnableEMG(obj,Handle,Event) %#ok<INUSD>
            % Toggles the EMG between enabled/disabled
            % Stores the setting into protocol structure and updates
            % visualization of protocol editor.
            %
            %  SYNTAX
            %  fcnToggleEnableEMG(obj,Handle,Event)
            %  obj.fcnToggleEnableEMG(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Check to ensure that protocol is not empty
            if (~isempty(obj.Protocol))
                % Get button selected by the user ('Enabled' or 'Disabled')
                SelectedButton = get(obj.ButGroupEnableEMG,'SelectedObject');
                if (strcmp(get(SelectedButton,'String'),'Enabled'))
                    isEnabled = 1;
                elseif (strcmp(get(SelectedButton,'String'),'Disabled'))
                    isEnabled = 0;
                end
                % Build Protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct('ToggleEMG',isEnabled); 
                % Store protocol in object and save
                obj.Protocol = NewProtocol; 
                % Update visualization enabled/disabled of EMG button group and tree
                obj.ButGroupEMG.fcnDisplayEnable(isEnabled);
                obj.TreeEMGSignals.fcnDisplayEnable(isEnabled);
            end
        end
    end
    
    methods (Static, Access = private)
        function fcnDisplayFrequencySettings(ListFrequency,freqValue)
            % Displays changes within sampling frequency settings
            %
            %  SYNTAX
            %  obj.fcnDisplayFrequencySettings(ListFrequency,freqValue)
            %
            %  INPUTS
            %  ListFrequency = Pop-up menu with available sampling frequencies (UIControl Object)
            %  freqValue     = Sampling frequency to be selected (double)
            
            % Get list of availabe frequency values
            freqString = get(ListFrequency,'String');
            % Set pop-up menu to correct value
            [~,listIdx] = ismember(num2str(freqValue),freqString);
            set(ListFrequency,'Value',listIdx);
        end
        
        function [TrialSettings] = fcnGetTrialSettings(trialFile)
            % Obtains the trial settings for given filename
            % The trial settings and their default corresponding values are
            % obtained by running the trial files without input.
            %
            %  SYNTAX
            %  [TrialSettings] = obj.fcnGetTrialSettings(trialFile)
            %
            %  INPUTS
            %  trialFile = Name of the trial to be evaluated (string)
            %
            %  OUTPUTS
            %  TrialSettings = Trial settings and default values (struct)
            
            % Get current directory
            homeDir = cd;
            % Change the current folder to trial folder
            cd([homeDir '\Trials\']);
            % Get the default trial settings from the file
            TrialSettings = feval(trialFile);
            % Change the directory to original home directory again
            cd(homeDir);
        end
        
        % Interfaces for button callbacks with the actual function in
        % another class
        function fcnExtResizeArray(Handle,Event,ButGroup)
            ButGroup.fcnResizeArray(Handle,Event);
        end
        function fcnExtMoveButton(Handle,Event,ButGroup)
            ButGroup.fcnMoveButton(Handle,Event);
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