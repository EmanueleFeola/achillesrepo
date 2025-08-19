classdef EMGSignalTree < AchillesGUI.SignalTree
%EMGSignalTree Visualization of EMG signal library in tree
% Class to visualize all available signals that can be measured with the
% connected EMG device. The signals are conveniently visualized in a tree
% from which signals can be selected for further use by selecting a 
% checkbox. Furthermore, class supports the selection of a specific channel
% bounded within the provided library's range.
%
%EMGSignalTree Properties:
%  channelRange          - Range of available channels per signal category
%  DisplayStruct         - Information about protocol or trial used for display
%  GUIWindow             - AchillesGUI.GUIWindow subclass parent
%  isTrialEdit           - True if only info-structure of selected trial is edited
%  Library               - Signal library to be used
%  libraryName           - Name of the signal library
%  libraryPath           - Path to the signal library
%  LinkedGroup           - Linked Axes- or Buttongroup for further visualization & functionality
%  OldCheckedNodes       - Storage for checked tree nodes of tree
%  Parent                - Graphical parent
%  Protocol              - Information about protocol and its trials
%  selectedChannelRanges - Range of available channels for each selected signal
%  Tree                  - Main checkbox tree
%
%EMGSignalTree Public Methods:
%  fcnDisplayEnable    - Switches visualization of tree between enabled/disabled
%  fcnDrawSignals      - Draws checkbox tree with checked signals with EMG functionality
%  fcnEditChannelRange - Edits range of available channels for all categories
%  fcnSelectSignals    - Processes user checkbox selection
%  fcnUpdateSignals    - Updates checkbox tree with checked signals with EMG functionality

    properties (SetAccess = protected)
        % Range of available channels per signal category
        channelRange
        % Signal library to be used
        Library
        % Range of available channels for each selected signal
        selectedChannelRanges
        % Name of the signal library
        libraryName = 'EMGLibrary';
    end
    properties (Dependent)
        % Path to the signal library
        libraryPath
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden, SetAccess = protected)
        % Intermediate info-structure level, between protocol and library
        SubStruct
        % Name of the intermediate info-structure level
        subStructName
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = EMGSignalTree(Parent,GUIWindow,LinkedGroup)
            % Constructor EMGSignalTree class
            % Calls constructor of its superclass and loads library
            %
            %  SYNTAX
            %  [obj] = EMGSignalTree(Parent,GUIWindow,LinkedGroup)
            %
            %  INPUTS
            %  Parent      = Graphical parent (UIPanel Object)
            %  GUIWindow   = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  LinkedGroup = Linked Axes- or Buttongroup for further 
            %                visualization & functionality (AchillesGUI.Axes-/ButtonGroup)
            %
            %  OUTPUT
            %  obj = EMGSignalTree Object
            
            % Call constructor of superclass 
            obj = obj@AchillesGUI.SignalTree(Parent,GUIWindow,LinkedGroup);
            % Set library and channel range to be used by tree
            Library = load(obj.libraryPath);
            obj.Library = Library.(obj.libraryName);
            obj.channelRange = Library.channelRange;
        end
        
        %%% GET/SET METHODS %%%
        function set.selectedChannelRanges(obj,selectedChannelRanges)
            obj.selectedChannelRanges = selectedChannelRanges;
            % Also store into relevant button group
            obj.fcnStoreSelectedChannelRanges();
        end
        
        %%% GET/SET METHODS %%%        
        function libraryPath = get.libraryPath(obj)
            libraryPath = [cd '\Functions\General\' obj.libraryName obj.GUIWindow.MainWindow.EMGSystem '.mat'];
        end
        
        %%% ORDINARY METHODS %%%
        function fcnDrawSignals(obj)
            % Draws checkbox tree with checked signals with EMG functionality
            %
            %  SYNTAX
            %  fcnDrawSignals(obj)
            %  obj.fcnDrawSignals()
            
            % Call superclass function to display signals in tree with 
            % correct inputs (new tree with EMG functionality)
            isDraw = 1;
            isEMGTree = 1;
            obj.fcnDisplaySignals(isDraw,isEMGTree);
        end
        
        function fcnEditChannelRange(obj,Handle,Event) %#ok<INUSD>
            % Edits range of available channels for all categories
            % User input is asked via an interface table in which the
            % available ranges can be changed. After closing the window,
            % channel ranges are saved and tree redrawn.
            %
            %  SYNTAX
            %  fcnEditChannelRange(obj,Handle,Event)
            %  obj.fcnEditChannelRange(obj,Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (Menu Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]

            % Setup a small user interface with editable channel range
            % within table format
            TableFigure = figure('MenuBar','none','Name','Edit Available Channels per Category','NumberTitle','off','Position',[836.2,500.2,201,200],'Units','normalized');
            ChannelTable = uitable('Parent',TableFigure,'Units','normalized','Position',[0 0 1 1],'RowName',[],'ColumnName',{'Category','First|Channel','Last|Channel'},'RowStriping','off','ColumnFormat',{'char','numeric','numeric'},'ColumnEditable',[false true true],'ColumnWidth',{100 50 50},'Data',obj.channelRange);
            % Setup delete function for figure to retrive final table
            % before user closes window
            set(ChannelTable,'DeleteFcn',{@fcnGetChannelTable,obj,ChannelTable})
            % User can edit window, code waits until figure is closed
            waitfor(TableFigure);
            
            % Redraw signal tree
            obj.fcnDrawSignals();
            % Provide user on warning about channel range functionality
            warndlg({'--- WARNING ---','The category channel range within the EMGLibrary has been changed. However, all protocol/session/trial-.mat files within the "\Data" folder have not been changed yet (including the protocol currently visualized by the GUI). Please, de- and reselect all to-be-measured (in all trials!) EMG signals to incorporate changes within the protocol.'},'Changed Category Channel Range');
            
            function fcnGetChannelTable(Handle,Event,SignalTree,ChannelTable) %#ok<INUSL>
                % Edit range of available channels for all categories
                % Saves channel range to know library path and redraws tree
                %
                %  SYNTAX
                %  fcnEditChannelRange(obj,Handle,Event)
                %  obj.fcnEditChannelRange(obj,Handle,Event)
                %
                %  INPUTS
                %  Handle       = Info regarding handle that triggered callback (Menu Object) [unused]
                %  Event        = Info regarding event trigger (ActionData Object) [unused]
                %  SignalTree   = SignalTree from which edit is called (AchillesGUI.SignalTree subclass Object)
                %  ChannelTable = Table with editable channel ranges (UITable Object)
                
                % Get new channel ranges from final table before closing
                channelRange = get(ChannelTable,'Data');  %#ok<PROPLC>
                % Store ranges on known library path, requires appending
                % to not delete EMGLibrary
                save(SignalTree.libraryPath,'channelRange','-append');
                SignalTree.channelRange = channelRange; %#ok<PROPLC>
            end
        end

        function fcnUpdateSignals(obj)
            % Updates checkbox tree with checked signals and EMG functionality
            %
            %  SYNTAX
            %  fcnUpdateSignals(obj)
            %  obj.fcnUpdateSignals()
            
            % Call superclass function to display signals in tree with 
            % correct inputs (update tree with EMG functionality)
            isDraw = 0;
            isEMGTree = 1;
            obj.fcnDisplaySignals(isDraw,isEMGTree);
        end
    end
    
    methods (Access = protected)
        function fcnAttachUIContextMenu(obj,Node,libraryPath)
            % Attaches UI context menu to tree
            %
            %  SYNTAX
            %  fcnAttachUIContextMenu(obj,Node,libraryPath)
            %  obj.fcnAttachUIContextMenu(Node,libraryPath)
            %
            %  INPUTS
            %  Node        = Tree node to which context menu has to be attached (CheckboxTreeNode Object)
            %  libraryPath = Path to library connected to specified tree node (string)
            
            % Create context menu with correct figure as parent
            u1 = uicontextmenu('Parent',obj.GUIWindow.Figure);
            % Create menu option to add signal to category
            uimenu('Parent',u1','Label','Add Signal','UserData',libraryPath,'Callback',{@obj.fcnAddSignal});
            % Create menu option to edit channel range for category
            uimenu('Parent',u1,'Label','Edit Channel Range','Callback',{@obj.fcnEditChannelRange});
            % Connect context menu to node provided
            set(Node,'UIContextMenu',u1)
        end
        
        function [localLibrary] = fcnProcessNewSignals(obj,newLibrary)
            % Processes newly checked signals and add to protocol library
            % Also stores range of available signals and checks if there
            % are still channels available.
            %
            %  SYNTAX
            %  [localLibrary] = fcnProcessNewSignals(obj,newLibrary)
            %  [localLibrary] = obj.fcnProcessNewSignals(newLibrary)
            %
            %  INPUT
            %  newLibrary = Library containing info on all newly checked nodes (cell of strings)
            %
            %  OUTPUT
            %  localLibrary = Library with newly checked nodes integrated 
            %                 into previous library (cell)
            
            % Prepare signal library for storage based on previous library
            localLibrary = obj.DisplayStruct.(obj.libraryName);
            % Initialize error message flag (avoid multiple warnings)
            errorMessage = 1;
            for ii = 1:size(newLibrary,1)
                % Check wheter the channel within the new library already
                % has a channel number assigned within the protocol/trial
                knownChannelNumber = [];
                if (obj.isTrialEdit)
                    % Initialize flag to break for loop
                    breakFlag = 0;
                    for jj = 1:size(obj.Protocol.TrialSettings,1)
                        for kk = 1:size(obj.Protocol.TrialSettings,2)
                            if ((isfield(obj.Protocol.TrialSettings{jj,kk},'EMGLibrary'))...
                                    && (~isempty(obj.Protocol.TrialSettings{jj,kk}.EMGLibrary)))
                                % Find if selected signal already exists, and thus has a channel assigned
                                memberIdx = ismember(obj.Protocol.TrialSettings{jj,kk}.EMGLibrary(:,1),newLibrary{ii,1});
                                if (any(memberIdx))
                                    % Assign known channel to signal in the new library
                                    knownChannelNumber = obj.Protocol.TrialSettings{jj,kk}.EMGLibrary{memberIdx,3};
                                    % Break nested for-loop (kk)
                                    breakFlag = 1;
                                    break;
                                end
                            end
                        end
                        if (breakFlag)
                            % Break for-loop (jj)
                            break;
                        end
                    end
                end
                if (isempty(localLibrary))
                    % Store entire range of available channels
                    obj.selectedChannelRanges = newLibrary(ii,3);
                    if (isempty(knownChannelNumber))
                        % Select first available channel
                        newLibrary{ii,3} = newLibrary{ii,3}(1);
                    else
                        % Select known channel nummber
                        newLibrary{ii,3} = knownChannelNumber;
                    end
                    % Store into local library
                    localLibrary = newLibrary(ii,:);
                else
                    if (isempty(knownChannelNumber))                        
                        % Retain only unused available channels
                        potentialChannels = setdiff([newLibrary{ii,3}],[localLibrary{:,3}]);
                        if (isempty(potentialChannels))
                            if (errorMessage)
                                % Provide user feedback on unavailable signals, if not done yet
                                errordlg({'--- ERROR --- (fcnProcessNewSignals)','No more channels available of requested type'});
                                errorMessage = 0;
                            end
                            % Uncheck the unavailable signal within the tree
                            obj.fcnUncheckUnavailableNode(newLibrary(ii,:));
                            % Pass control for-loop to next newly selected signal
                            continue;
                        else
                            % Store entire range of available channels
                            obj.selectedChannelRanges = [obj.selectedChannelRanges; newLibrary(ii,3)];
                            % Select first unused available channel and store
                            newLibrary{ii,3} = potentialChannels(1);
                        end
                    else
                        % Store entire range of available channels
                        obj.selectedChannelRanges = [obj.selectedChannelRanges; newLibrary(ii,3)];
                        % Select known channel number (should be unique and thus available)
                        newLibrary{ii,3} = knownChannelNumber;
                    end
                    % Store signal into local library
                    localLibrary = [localLibrary; newLibrary(ii,:)]; %#ok<AGROW>
                end
            end
            % Sort the local library in ascending order
            [~,sortIdx] = sort([localLibrary{:,3}]);
            localLibrary = localLibrary(sortIdx,:);
            obj.selectedChannelRanges = obj.selectedChannelRanges(sortIdx,:);
        end
        
        function [localLibrary] = fcnProcessOldSignals(obj,oldLibrary)
            % Processes previously checked signals and add to protocol library
            % Also stores range of available signals for selected signals,
            % if these are unkown.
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
            %                 into previous library (cell)
            
            % First call superclass method to process previously checked signals
            localLibrary = fcnProcessOldSignals@AchillesGUI.SignalTree(obj,oldLibrary);
            if ((~isempty(localLibrary)) && (~isempty(oldLibrary)))
                % Store range of available signals, if not empty
                [~,idxSort] = ismember(localLibrary(:,1),oldLibrary(:,1));
                obj.selectedChannelRanges = oldLibrary(idxSort,3);
            end
            % Remove previously selected signal from all libraries in signal monitor
            % Build protocol info-structure
            Protocol = obj.fcnBuildProtocolStruct('SignalMonitor',localLibrary);
            % Store protocol in object and save
            obj.GUIWindow.Protocol = Protocol;
        end
    end
    
    methods (Access = private)
        function fcnAddSignal(obj,TreeMenu,Event) %#ok<INUSD>
            % Adds signal to signal library
            % Save library to know library path and redraws tree
            %
            %  SYNTAX
            %  fcnAddSignal(obj,TreeMenu,Event)
            %  obj.fcnAddSignal(TreeMenu,Event)
            %
            %  INPUTS
            %  TreeMenu = Context menu linked to category in signal tree (Menu Object)
            %  Event    = Info regarding event trigger (ActionData Object) [unused]
            
            % Get category library for node connected to context menu used
            categoryPath = get(TreeMenu,'UserData');
            categoryLibrary = obj.Library.(categoryPath);
            % Ask for user input on name and unit of new channel
            newChannel = inputdlg({'Full Name (e.g. m. Soleus)','Unit (e.g. \muV)','Short (Display) Name (e.g. Soleus)'},'Add Channel EMGLibrary');
            % Cancel button gives empty output from dialog
            if (~isempty(newChannel))
                % Store user input into channel channel definition
                newChannel = [newChannel(1) newChannel(2) {[]} newChannel(3)];
                obj.Library.(categoryPath) = [categoryLibrary; newChannel];
                % Sort category library alphabetically
                [~,sortIdx] = sort(obj.Library.(categoryPath)(:,1));
                obj.Library.(categoryPath) = obj.Library.(categoryPath)(sortIdx,:);
                % Store library on known library path, requires appending
                % to not delete channelRange
                EMGLibrary = obj.Library; %#ok<NASGU>
                save(obj.libraryPath,'EMGLibrary','-append');
                % Redraw signal tree
                obj.fcnDrawSignals();
            end
        end
        
        function fcnStoreSelectedChannelRanges(obj)
            % Stores selected channel ranges into relevent button group
            %
            %  SYNTAX
            %  fcnStoreSelectedChannelRanges(obj)
            %  obj.fcnStoreSelectedChannelRanges()

            obj.LinkedGroup.selectedChannelRanges = obj.selectedChannelRanges;
        end
    end
end