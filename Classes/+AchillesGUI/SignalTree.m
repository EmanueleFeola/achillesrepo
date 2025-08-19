classdef (Abstract) SignalTree < AchillesGUI.HiddenHandle
%SignalTree Abstract class to visualize signals in tree form
% Superclass to share porperties/methods for AchillesGUI. The superclass
% provides basic functionality on: the visualization of all available
% signals for measurements conveniently ordered in a tree, signal selection
% via a checkbox system. Moreover, the class provides the link between the
% button group and its GUI parent.
%
%SignalTree Properties:
%  channelRange    - Range of available channels per signal type [Abstract]
%  DisplayStruct   - Information about protocol or trial used for display
%  GUIWindow       - AchillesGUI.GUIWindow subclass parent
%  isTrialEdit     - True if only info-structure of selected trial is edited
%  Library         - Signal library to be used [Abstract]
%  libraryName     - Name of the signal library [Abstract]
%  libraryPath     - Path to the signal library
%  LinkedGroup     - Linked Axes- or Buttongroup for further visualization & functionality
%  OldCheckedNodes - Storage for checked tree nodes of tree
%  Parent          - Graphical parent
%  Protocol        - Information about protocol and its trials
%  SubStruct       - Intermediate info-structure level, between protocol and library [Abstract]
%  subStructName   - Name of the intermediate info-structure level [Abstract]
%  Tree            - Main checkbox tree
%
%SignalTree Public Methods:
%  fcnDrawSignals   - Draws checkbox tree with checked signals [Abstract]
%  fcnDisplayEnable - Switches visualization of tree between enabled/disabled
%  fcnSelectSignals - Processes user checkbox selection
%  fcnUpdateSignals - Updates checkbox tree with checked signals [Abstract]
%
%SignalTree Protected Methods:
%  fcnAttachUIContextMenu    - Attaches UI context menu to tree [Abstract]
%  fcnBuildProtocolStruct    - Builds Protocol info-structure
%  fcnDisplaySignals         - Draws/Refreshes checkbox tree including checked signals
%  fcnProcessNewSignals      - Processes newly checked signals and add to protocol library [Abstract]
%  fcnProcessOldSignals      - Processes previously checked signals and adds to protocol library
%  fcnUncheckUnavailableNode - Unchecks the unavailable signal within the tree

    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = private)
        % Information about protocol or trial used for display
        DisplayStruct
        % <a href="matlab: doc('AchillesGUI.GUIWindow')">AchillesGUI.GUIWindow</a> (or subclass) parent
        GUIWindow
        % True if only info-structure of selected trial is edited
        isTrialEdit
        % Linked Axes- or Buttongroup for further visualization & functionality
        LinkedGroup
        % Storage for checked tree nodes of tree
        OldCheckedNodes
        % Graphical parent
        Parent
        % Main checkbox tree
        Tree
    end
    properties (Abstract, SetAccess = protected)
        % Range of available channels per signal type
        % Concrete Subclass: Optional, only for signal libraries which
        % contain available range of channels
        channelRange
        % Signal library to be used by tree
        % Concrete Subclass: Required, different specific data-sources used
        Library
        % Name of the signal library
        % Concrete Subclass: Required, different specific libraries used
        libraryName
        % Intermediate info-structure level, between protocol and library
        % Concrete Subclass: Optional, only if intermediate level is used
        % between protocol and library
        SubStruct
        % Name of the intermediate info-structure level
        % Concrete Subclass: Optional, only if intermediate level is used
        % between protocol and library
        subStructName
    end
    properties (Abstract, Dependent)
        % Path to the signal library
        % Concrete Subclass: Required, different get method used per tree
        libraryPath
    end
    
    methods (Abstract)
        % Draws checkbox tree with checked signals
        %
        %  SYNTAX
        %  fcnDrawSignals(obj)
        %  obj.fcnDrawSignals()
        fcnDrawSignals(obj);
        
        % Updates checkbox tree with checked signals
        %
        %  SYNTAX
        %  fcnUpdateSignals(obj)
        %  obj.fcnUpdateSignals()
        fcnUpdateSignals(obj);
    end
    
    methods (Abstract, Access = protected)
        % Attaches UI context menu to tree
        %
        %  SYNTAX
        %  fcnAttachUIContextMenu(obj,Node,libraryPath)
        %  obj.fcnAttachUIContextMenu(Node,libraryPath)
        %
        %  INPUTS
        %  Node        = Tree node to which context menu has to be attached (CheckboxTreeNode Object)
        %  libraryPath = Path to library connected to specified tree node (string)
        fcnAttachUIContextMenu(obj,Node,libraryPath);
            
        % Processes newly checked signals and adds to protocol library
        % Also stores range of available signals and checks if there
        % are still channels available.
        %
        %  SYNTAX
        %  fcnProcessNewSignals(obj,newLibrary)
        %  obj.fcnProcessNewSignals(newLibrary)
        %
        %  INPUT
        %  newLibrary = Library containing info on all newly checked nodes (cell of strings)
        %
        %  OUTPUT
        %  localLibrary = Library with newly checked nodes integrated
        %                 into previous library (cell)
        localLibrary = fcnProcessNewSignals(obj,newLibrary);
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = SignalTree(Parent,GUIWindow,LinkedGroup)
            % Constructor SignalTree class
            % Creates general object including a checkbox tree within the
            % provided graphical parent and GUIWindow.
            %
            %  SYNTAX
            %  [obj] = SignalTree(Parent,Window)
            %
            %  INPUTS
            %  Parent      = Graphical parent (UIPanel Object)
            %  GUIWindow   = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  LinkedGroup = Linked Axes- or Buttongroup for further 
            %                visualization & functionality (AchillesGUi.Axes-/ButtonGroup)
            %
            %  OUTPUT
            %  obj = SignalTree Object
            
            % Import java functionality for uitree
            eval('import uiextras.jTree.*');
            
            % Store handle to figure and parent in object
            obj.Parent = Parent;
            obj.GUIWindow = GUIWindow;
            obj.LinkedGroup = LinkedGroup;
            % Initialize checkbox tree (filling the entire parent)
            obj.Tree = CheckboxTree('Parent',obj.Parent,'Units','normalized','FontSize',8);
            % Make root invisible
            set(obj.Tree,'RootVisible',false);
        end
        
        %%% GET/SET METHODS %%%
        function set.Protocol(obj,Protocol)
            obj.Protocol = Protocol;
            % Also update the information structure used for display
            fcnUpdateDisplayStruct(obj);
        end
        
        %%% ORDINARY METHODS %%%
        function fcnDisplayEnable(obj,isEnabled)
            % Switches visualization of tree between enabled/disabled
            %
            %  SYNTAX
            %  fcnDisplayEnable(obj,isEnabled)
            %  obj.fcnDisplayEnable(isEnabled)
            %
            %  INPUT
            %  isEnabled = True if tree has to be enabled (int)
            
            % Enable/Disable tree based on function input
            if (isEnabled)
                set(obj.Tree,'Enable','on');
            else
                set(obj.Tree,'Enable','off');
            end
        end
        
        function fcnSelectSignals(obj,Handle,Event) %#ok<INUSD>
            % Processes user checkbox selection
            % Callback responds to both user inputs and programmatic
            % changes in the selected signals.
            %
            %  SYNTAX
            %  fcnSelectSignals(obj,Handle,Event)
            %  obj.fcnSelectSignals(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get checked tree nodes from checkbox tree
            CheckedNodes = get(obj.Tree,'CheckedNodes');
            % Check if selection of tree nodes actually changed, to prevent
            % unnecessary execution
            if ((any(size(obj.OldCheckedNodes) ~= size(CheckedNodes))) || (~all(obj.OldCheckedNodes == CheckedNodes)))
                if (isempty(obj.DisplayStruct))
                    if (isempty(CheckedNodes))
                        % Store current checked nodes
                        obj.OldCheckedNodes = CheckedNodes;
                    else
                        % Nodes cannot be checked for emtpy protocol or trial
                        set(CheckedNodes,'Checked',0);
                        % Provide user feedback on GUI behavior
                        warndlg({'--- WARNING ---','Cannot select channel for empty protocol or when no trial is selected in "Trial" mode'});
                    end
                else
                    % Store current checked nodes
                    obj.OldCheckedNodes = CheckedNodes;
                    % Get display signal library
                    displayLibrary = obj.DisplayStruct.(obj.libraryName);
                    % Specifically store list of current signal names
                    if (isempty(displayLibrary))
                        displaySelected = {};
                    else
                        displaySelected = displayLibrary(:,1);
                    end
                    % Get checked nodes split into library of new and previous signals
                    [newLibrary,oldLibrary] = obj.fcnGetAllLevelCheckedNodes(CheckedNodes,displaySelected,{},{},obj.channelRange);
                    
                    % Prepare signal library for storage based on previous library
                    if (isempty(newLibrary))
                        localLibrary = obj.fcnProcessOldSignals(oldLibrary);
                    else
                        % Store previous display library, adding newly selected nodes
                        localLibrary = obj.fcnProcessNewSignals(newLibrary);
                    end
                    % Build protocol info-structure
                    NewProtocol = obj.fcnBuildProtocolStruct('SelectSignal',localLibrary); 
                    % Store protocol in object and save
                    obj.GUIWindow.Protocol = NewProtocol; 
                end
                % Update visualization of channels in protocol editor
                obj.LinkedGroup.fcnDisplay();
            end
        end
    end
    
    methods (Access = protected)
        function [Protocol] = fcnBuildProtocolStruct(obj,mode,varargin)
            % Builds Protocol info-structure
            % Structures can be build from scratch or templates (i.e.
            % current protocol) with adjustments
            %
            %  SYNTAX
            %  [Protocol] = fcnBuildProtocolStruct(obj,localLibrary)
            %  [Protocol] = obj.fcnBuildProtocolStruct(localLibrary)
            %
            %  INPUTS
            %  mode = Mode in which protocol structure should be build (string)
            %  "mode"-dependent varargin:
            %    "SelectSignal"  = {localLibrary}
            %    "SignalMonitor" = {localLibrary}
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            % Copy protocol info-structure into protocols info-structure
            Protocol = obj.Protocol;
            if (strcmp(mode,'SelectSignal'))
                % Get library to be added from function input
                localLibrary = varargin{1};
                % Get dynamic field and target names depending on if sub-structure exists
                if (isempty(obj.subStructName))                
                    fieldName = 'libraryName';
                    targetName = 'DisplayStruct';
                else                
                    fieldName = 'subStructName';
                    targetName = 'SubStruct';
                end
                obj.DisplayStruct.(obj.libraryName) = localLibrary;
                if (strcmp(targetName,'SubStruct'))
                    % For sub-structures, the lower level of info is copied
                    % into the SubStruct
                    obj.SubStruct.(obj.subStructName) = obj.DisplayStruct;
                end
                if (obj.isTrialEdit)
                    % Store in selected trial
                    Protocol.TrialSettings{obj.GUIWindow.trialSelected(1),obj.GUIWindow.trialSelected(2)} = obj.(targetName);
                else
                    % Store in protocol and copy to all trials
                    Protocol = obj.(targetName);
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.(fieldName)))
                                Protocol.TrialSettings{ii,jj}.(obj.(fieldName)) = Protocol.(obj.(fieldName));
                            end
                        end
                    end
                end
            elseif (strcmp(mode,'SignalMonitor'))
                % Get old library signals to be removed from function input
                localLibrary = varargin{1};
                % Select all structures and subsequently all libraries to
                % be processed
                subStructNames = {'LiveSignalMonitor','PostSignalMonitor'};
                for ii = 1:numel(subStructNames)
                    if (isfield(Protocol,subStructNames{ii}))
                        % Remove signals from protocol library, if it exists
                        if ((isempty(localLibrary)) || (isempty(Protocol.(subStructNames{ii}).(obj.libraryName))))
                            Protocol.(subStructNames{ii}).(obj.libraryName) = {};
                        else
                            % Get index of all signals to be removed and reduce protocol library
                            reducedIdx = ismember(Protocol.(subStructNames{ii}).(obj.libraryName)(:,1),localLibrary(:,1));
                            Protocol.(subStructNames{ii}).(obj.libraryName) = Protocol.(subStructNames{ii}).(obj.libraryName)(reducedIdx,:);
                        end
                    end
                    if ((isfield(Protocol,obj.libraryName)) || (isfield(Protocol,subStructNames{ii})))
                        % Remove signals from all trial libraries
                        for jj = 1:size(Protocol.TrialSettings,1)
                            for kk = 1:size(Protocol.TrialSettings,2)
                                if (isfield(Protocol.TrialSettings{jj,kk},subStructNames{ii}))
                                    if ((isempty(localLibrary)) || (isempty(Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(obj.libraryName))))
                                        Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(obj.libraryName) = {};
                                    else
                                        % Get index of all signals to be removed and reduce trial library
                                        reducedIdx = ismember(Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(obj.libraryName)(:,1),localLibrary(:,1));
                                        Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(obj.libraryName) = Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).(obj.libraryName)(reducedIdx,:);
                                    end
                                end
                            end
                        end
                    else
                        % Store in selected trial
                        trialSelected = obj.GUIWindow.trialSelected;
                        if ((isempty(localLibrary)) || (isempty(Protocol.TrialSettings{trialSelected(1),trialSelected(2)}.(subStructNames{ii}).(obj.libraryName))))
                            Protocol.TrialSettings{trialSelected(1),trialSelected(2)}.(subStructNames{ii}).(obj.libraryName) = {};
                        else
                            % Get index of all signals to be removed and reduce trial library
                            reducedIdx = ismember(Protocol.TrialSettings{trialSelected(1),trialSelected(2)}.(subStructNames{ii}).(obj.libraryName)(:,1),localLibrary(:,1));
                            Protocol.TrialSettings{trialSelected(1),trialSelected(2)}.(subStructNames{ii}).(obj.libraryName) = Protocol.TrialSettings{trialSelected(1),trialSelected(2)}.(subStructNames{ii}).(obj.libraryName)(reducedIdx,:);
                        end
                    end
                end
            end
            % Always refresh the time stamp of protocol
            Protocol.TimeStamp = datestr(now);
        end
        
        function fcnDisplaySignals(obj,isDraw,isEMGTree)
            % Draws/Refreshes checkbox tree including checked signals
            % Function can also be used to just update selection boxes
            % checked within the tree.
            %
            %  SYNTAX
            %  fcnDisplaySignals(obj,isDraw,isEMGTree)
            %  obj.fcnDisplaySignals(obj,isDraw,isEMGTree)
            %
            %  INPUTS
            %  isDraw    = True if tree needs to be drawn from scratch
            %  isEMGTree = True if tree has additional functionalities
            %              attached to AchillesGUI.EMGSignalTree
            
            % Get root node of the checkbox tree
            RootNode = get(obj.Tree,'Root');
            if (isDraw)
                % Start with clean slate (just root node)
                delete(get(RootNode,'Children'));
                if (isEMGTree)
                    % Remove all context menus connect to EMG tree
                    delete(findobj(get(obj.GUIWindow.Figure,'Children'),'Type','UIContextMenu'));
                end
                % Temporarily remove checkbox callback, to avoid callback
                % being called before drawing the tree is finished
                Callback = get(obj.Tree,'CheckboxClickedCallback');
                set(obj.Tree,'CheckboxClickedCallback',{});
            end
            % Recursive function which loops through all levels of tree
            obj.fcnDrawAllLevelNodes(obj.Library,RootNode,isDraw,isEMGTree,obj.channelRange);
            if (isDraw)
                % Set checkbox callback again
                set(obj.Tree,'CheckboxClickedCallback',Callback);
            end
            % Run select signal method to process all changes made
            obj.fcnSelectSignals();
        end
        
        function [localLibrary] = fcnProcessOldSignals(obj,oldLibrary)
            % Processes previously checked signals and adds to protocol library
            %
            %  SYNTAX
            %  [localLibrary] = fcnProcessOldSignals(obj,oldLibrary)
            %  [localLibrary] = obj.fcnProcessOldSignals(oldLibrary)
            %
            %  INPUT
            %  oldLibrary = Library containing info on all previously checked nodes (cell of strings)
            %
            %  OUTPUT
            %  localLibrary = Library with newly checked nodes integrated 
            %                 into previous library
            
            % Get display signal library
            displayLibrary = obj.DisplayStruct.(obj.libraryName);
            % Specifically store list of current signal names
            if (isempty(displayLibrary))
                displaySelected = {};
            else
                displaySelected = displayLibrary(:,1);
            end
            if (isempty(oldLibrary))
                % Store entirely empty library
                localLibrary = {};
            else
                % Store previous display library, removing any deselected nodes
                [~,idxDiff] = setdiff(displaySelected,oldLibrary(:,1));
                localLibrary = displayLibrary;
                localLibrary(idxDiff,:) = [];
            end
        end
        
        function fcnUncheckUnavailableNode(obj,uncheckSignal)
            % Unchecks the unavailable signal within the tree
            %
            %  SYNTAX
            %  fcnUncheckUnavailableNode(obj,uncheckSignal)
            %  obj.fcnUncheckUnavailableNode(uncheckSignal)
            %
            %  INPUT
            %  uncheckSignal = Info about signal to be unchecked from tree (cell)
            
            % Get all checked tree nodes from checkbox tree
            CheckedNodes = get(obj.Tree,'CheckedNodes');
            % Initialize loop flag, note that the level of the signal to be
            % unchecked is unknown, hence the while-loop
            whileFlag = 1;
            while (whileFlag)
                if (any(strcmp(uncheckSignal{4},get(CheckedNodes,'Name'))))
                    % Store all checked nodes with a short (display) name
                    % corresponding to the signal
                    UnavailableNode = CheckedNodes(strcmp(uncheckSignal{4},get(CheckedNodes,'Name')));
                    for kk = 1:numel(UnavailableNode)
                        % Test whether also the long (true) name match
                        testUserData = get(UnavailableNode(kk),'UserData');
                        if ((~isempty(testUserData)) && (strcmp(uncheckSignal{1},testUserData{1})))
                            % Exit while loop
                            whileFlag = 0;
                        end
                    end
                end
                % Check next level (children) when no match is found
                CheckedNodes = get(CheckedNodes,'Children');
                CheckedNodes = [CheckedNodes{~cellfun(@isempty,CheckedNodes)}];
            end
            % Uncheck the unavailable signal found
            set(UnavailableNode(kk),'Checked',0);
            % Store current checked nodes
            obj.OldCheckedNodes = get(obj.Tree,'CheckedNodes');
        end
    end
        
    methods (Access = private)
        function fcnDrawAllLevelNodes(obj,Library,ParentNode,isDraw,isEMGTree,channelRange)
            % Recursive function drawing all levels of tree
            % Function can also be used to just update selection boxes
            % checked within the tree.
            %
            %  SYNTAX
            %  fcnDrawAllLevelNodes(obj,Library,ParentNode,isDraw,isEMGTree,channelRange)
            %  obj.fcnDrawAllLevelNodes(Library,ParentNode,isDraw,isEMGTree,channelRange)
            %
            %  INPUTS
            %  Library      = Signal library to be used for current level
            %                 of tree (struct or cell)
            %  ParentNode   = Parent node of current level of tree (CheckboxTreeNode Object)
            %  isDraw       = True if tree needs to be drawn from scratch (int)
            %  isEMGTree    = True if tree has additional functionalities
            %                 attached to AchillesGUI.EMGSignalTree (int)
            %  channelRange = Range of available channels per signal type (cell)
            
            % Import java functionality for uitree
            eval('import uiextras.jTree.*');
            
            % Check wheter library of categories (struct) or signal (cell)
            if (isstruct(Library))
                % Get all fields of library, if it is a struct
                libraryFields = fieldnames(Library);
                % Loop through all library fields, each representing additional level
                for ii = 1:numel(libraryFields)
                    % Allocate empty channel range required as input recursively
                    childChannelRange = [];
                    if (isDraw)
                        % Actually draw (unchecked) node within tree
                        ChildNode = CheckboxTreeNode('Parent',ParentNode,'Name',libraryFields{ii},'Checked',0);
                        if (isEMGTree)
                            % While drawing EMG tree fill channel range
                            % cell and add context menu to category
                            childChannelRange = channelRange(strcmp(channelRange(:,1),libraryFields{ii}),:);
                            obj.fcnAttachUIContextMenu(ChildNode,libraryFields{ii});
                            set(ChildNode,'TooltipString','Use right-mouse button to add new signal or edit channel range');
                        end
                    else
                        % Get child node corresponding to current library
                        NodeChildren = get(ParentNode,'Children');
                        ChildNode = NodeChildren(ii);
                    end
                    % Recursive call to function for category
                    obj.fcnDrawAllLevelNodes(Library.(libraryFields{ii}),ChildNode,isDraw,isEMGTree,childChannelRange)
                end
            else
                % Specifically store list of current signal names
                if ((~isfield(obj.DisplayStruct,obj.libraryName)) || (isempty(obj.DisplayStruct.(obj.libraryName))))
                    displaySelected = {};
                else
                    displaySelected = obj.DisplayStruct.(obj.libraryName)(:,1);
                end
                % End of recursive loop draw lowest level of nodes
                obj.fcnDrawLowLevelNodes(Library,ParentNode,displaySelected,isDraw,isEMGTree,channelRange);
            end
        end
        
        function fcnDrawLowLevelNodes(obj,Library,ParentNode,displaySelected,isDraw,isEMGTree,channelRange)
            % Draws lowest level of signal tree
            % Function can also be used to just update selection boxes
            % checked within the tree.
            %
            %  SYNTAX
            %  fcnDrawLowLevelNodes(obj,Library,ParentNode,displaySelected,isDraw,isEMGTree,channelRange)
            %  obj.fcnDrawLowLevelNodes(Library,ParentNode,displaySelected,isDraw,isEMGTree,channelRange)
            %
            %  INPUTS
            %  Library         = Signal library to be used for current level
            %                    of tree (struct or cell)
            %  ParentNode      = Parent node of current level of tree (CheckboxTreeNode Object)
            %  displaySelected = List of nodes currently selected for display (cell of strings)
            %  isDraw          = True if tree needs to be drawn from scratch (int)
            %  isEMGTree       = True if tree has additional functionalities
            %                    attached to AchillesGUI.EMGSignalTree (int)
            %  channelRange    = Range of available channels per signal type (cell)
            
            % Import java functionality for uitree
            eval('import uiextras.jTree.*');
                        
            % Lowest level of the tree is reached (library with signals)
            if (isempty(Library))
                if (isDraw)
                    % Disable category node for empty libraries
                    set(ParentNode,'CheckboxEnabled',0)
                end
            else
                if ((isDraw) && (isEMGTree))
                    channelRange = channelRange{2}:channelRange{3};
                    if ((isempty(channelRange)) || any(isnan(channelRange)))
                        % Disable category node when signal range is
                        % empty or consists of NaNs
                        set(ParentNode,'CheckboxEnabled',0)
                    end
                end
                
                for ii = 1:size(Library,1)
                    % For all signals in the category-library
                    if (isDraw)
                        % Actually draw (unchecked) node within tree
                        if (isa(obj,'AchillesGUI.SMSignalTree'))
                            nodeName = Library{ii,1};
                        else
                            nodeName = Library{ii,4};
                        end
                        ChildNode = CheckboxTreeNode('Parent',ParentNode,'Name',nodeName,'UserData',Library(ii,:),'Checked',0);
                        if ((isEMGTree) && ((isempty(channelRange)) || any(isnan(channelRange))))
                            % Disable signal node when signal range is
                            % empty or consists of NaNs
                            set(ChildNode,'CheckboxEnabled',0)
                        end
                    else
                        % Get child node corresponding to current signal
                        NodeChildren = get(ParentNode,'Children');
                        ChildNode = NodeChildren(ii);
                    end
                    if ((get(ChildNode,'CheckboxEnabled')) && (any(cellfun(@(x) strcmp(x,Library{ii,1}),displaySelected))))
                        % Select node when signal enabled and
                        % previously selected within display
                        if (~get(ChildNode,'Checked'))
                            set(ChildNode,'Checked',1);
                        end
                    else
                        % Uncheck nodes any nodes not in the list to be displayed
                        if ((~isDraw) && (get(ChildNode,'Checked')))
                            set(ChildNode,'Checked',0);
                        end
                    end
                end
            end
        end
        
        function fcnUpdateDisplayStruct(obj)
            % Update information stucture used for display
            % The function can handle two situation: 1) the target library
            % is within a sub-structure; 2) the target library is directly
            % available within the protocol.
            %
            %  SYNTAX
            %  fcnUpdateDisplayStruct(obj)
            %  obj.fcnUpdateDisplayStruct()
            
            % Initialize sub-structure and display struct info-structures
            obj.DisplayStruct = struct.empty;
            obj.SubStruct = struct.empty;
            % Get dynamic field and target names
            if (isempty(obj.subStructName))
                % If the sub-structure name does not exist, then search for 
                % library directly
                fieldName = 'libraryName';
                targetName = 'DisplayStruct';
            else
                % If sub-structure name does exist, then use the 
                % intermediate level in organizing the info
                fieldName = 'subStructName';
                targetName = 'SubStruct';
            end            
            if (isfield(obj.Protocol,obj.(fieldName)))
                % Protocol-mode, thus top-level used for display
                obj.(targetName) = obj.Protocol;
                obj.isTrialEdit = 0;
            else
                % Trial-mode, thus selected trial used for display
                if (~isempty(obj.GUIWindow.trialSelected))
                    % Only save if a trial is selected
                    obj.(targetName) = obj.Protocol.TrialSettings{obj.GUIWindow.trialSelected(1),obj.GUIWindow.trialSelected(2)};
                end
                obj.isTrialEdit = 1;
            end
            if ((strcmp(targetName,'SubStruct')) && (~isempty(obj.SubStruct)))
                % For sub-structures, a lower level of info is copied
                % into the displayStruct used for visualization
                obj.DisplayStruct = obj.SubStruct.(obj.subStructName);
            end
        end
    end
    
    methods (Static, Access = private)
        function [newLibrary,oldLibrary] = fcnGetAllLevelCheckedNodes(CheckedNodes,displaySelected,newLibrary,oldLibrary,channelRange)
            % Recursive function getting checked nodes at all levels
            % CheckedNodes gives the highest level that's fully checked. 
            % This function gets all low level checked nodes (the actual
            % signals). Returning whether a checked signal was previously
            % present or was newly added.
            %
            %  SYNTAX
            %  [newLibrary,oldLibrary] = obj.fcnGetAllLevelCheckedNodes(CheckedNodes,displaySelected,newLibrary,oldLibrary,channelRange)
            %
            %  INPUTS
            %  CheckedNodes    = (Parent) node of checked signal(s) (CheckboxTreeNode Object)
            %  displaySelected = List of nodes currently selected for display (cell of strings)
            %  newLibrary      = Library containing info on all newly checked nodes (cell of strings)
            %  oldLibrary      = Library containing info on all previously checked nodes (cell of strings)
            %  channelRange    = Range of available channels per signal type (cell)
            %
            %  OUTPUTS
            %  newLibrary = Library containing info on all newly checked nodes (cell of strings)
            %  oldLibrary = Library containing info on all previously checked nodes (cell of strings)
            
            for ii = 1:numel(CheckedNodes)
                % Check wheter checked node has any children (category) or
                % has none (signal)
                if (isempty(get(CheckedNodes(ii),'Children')))
                    % Get full name of the signal corresponding to selected node
                    nodeUserData = get(CheckedNodes(ii),'UserData');
                    nodeName = nodeUserData{1};
                    % Check wheter full name already exists in display library
                    if (~any(cellfun(@(x) strcmp(x,nodeName),displaySelected)))
                        % Store selected node in library of new signals
                        newLibrary = [newLibrary; get(CheckedNodes(ii),'UserData')];  %#ok<AGROW>
                        if (~isempty(channelRange))
                            % Store entire available range of channels for new signal
                            parentNodeName = get(get(CheckedNodes(ii),'Parent'),'Name');
                            newLibrary{end,3} = (channelRange{strcmp(channelRange(:,1),parentNodeName),2}:channelRange{strcmp(channelRange(:,1),parentNodeName),3})';
                        end
                    else
                        % Store selected node in library of previous signals
                        oldLibrary = [oldLibrary; get(CheckedNodes(ii),'UserData')]; %#ok<AGROW>
                        if (~isempty(channelRange))
                            % Get entire available range of channels for new signal
                            parentNodeName = get(get(CheckedNodes(ii),'Parent'),'Name');
                            oldLibrary{end,3} = (channelRange{strcmp(channelRange(:,1),parentNodeName),2}:channelRange{strcmp(channelRange(:,1),parentNodeName),3})';
                        end
                    end
                else
                    % Get all children of checked category and recursively
                    % call function again
                    CheckedNodeChildren = get(CheckedNodes(ii),'Children');
                    [newLibrary,oldLibrary] = AchillesGUI.SignalTree.fcnGetAllLevelCheckedNodes(CheckedNodeChildren,displaySelected,newLibrary,oldLibrary,channelRange);
                end
            end
        end
    end
end