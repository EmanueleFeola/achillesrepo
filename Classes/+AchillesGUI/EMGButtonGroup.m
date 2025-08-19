classdef EMGButtonGroup < AchillesGUI.ButtonGroup
%EMGButtonGroup Visualization of list of EMG signals in array of buttons
% Class to visualize a list (vector) of EMG signals to be measured during
% the protocol. The channels corresponding to the EMG signals can be
% changed bounded by the device available channel range. Moreover, the
% order of signals (within a category) can be easily changed. Additionally,
% the class has an option to enable/disable the buttons within the group.
% Furthermore, dynamic availability of a scrollbar is used to visualize a
% long list of signals.
%
%EMGButtonGroup Properties:
%  ButGroup              - Main buttongroup to manage all components
%  Buttons               - (Selectable) Buttons within the button group
%  ChanNumbers           - Channel number corresponding to a selected signal
%  DisplayStruct         - Information about protocol or trial used for display
%  GUIWindow             - AchillesGUI.GUIWindow subclass parent
%  isEnabled             - True if buttongroup has to be enabled
%  isScrollBar           - True if button group uses scrollbar for visualization
%  isTrialEdit           - True if edit info-structure of selected trial
%  libraryName           - Name of the signal library
%  Parent                - Graphical parent
%  Protocol              - Information about protocol and its trials
%  ScrollBar             - Slider used as scrollbar for visualization of long button list
%  selected              - Indices of selected button
%  selectedChannelRanges - Range of available channels for each selected signal
%  SubButGroup           - Sub-button group managing all buttons when scrollbar is used
%
%EMGButtonGroup Public Methods:
%  fcnDisplay       - Draws/Refreshes visualization of button array
%  fcnDisplayEnable - Switches visualization of button group between enabled/disabled
%  fcnMoveButton    - Changes order of items in the visualized button group
%  fcnResizeArray   - Resizes the displayed signal array
%  fcnSelectButton  - Processes user button press

    properties
        % Indices of selected button
        selected
        % Range of available channels for each selected signal
        selectedChannelRanges
    end
    properties (SetAccess = protected)
        % Channel number corresponding to a selected signal
        ChanNumbers
        % Information about protocol or trial used for display
        DisplayStruct
        % True if buttongroup has to be enabled
        isEnabled = 1;
        % True if button group uses scrollbar for visualization
        isScrollBar = 0;
        % True if edit info-structure of selected trial
        isTrialEdit
        % Name of the signal library
        libraryName = 'EMGLibrary';
        % Slider used as scrollbar for visualization of long button list
        ScrollBar
        % Sub-button group managing all buttons when scrollbar is used
        SubButGroup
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
        function [obj] = EMGButtonGroup(Parent,GUIWindow)
            % Constructor EMGButtonGroup class
            % Calls constructor of its superclass
            %
            %  SYNTAX
            %  [obj] = EMGButtonGroup(Parent,GUIWindow)
            %
            %  INPUTS
            %  Parent    = Graphical parent (UIPanel Object)
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %
            %  OUTPUT
            %  obj = EMGButtonGroup Object
            
            % Call constructor of superclass 
            obj = obj@AchillesGUI.ButtonGroup(Parent,GUIWindow);
        end
        
        %%% ORDINARY METHODS %%%
        function fcnDisplay(obj)
            % Draws/Refreshes visualization of button array
            %
            %  SYNTAX
            %  fcnDisplay(obj)
            %  obj.fcnDisplay()
            
            % Call superclass function to display a signal array
            obj.fcnDisplaySignalArray();
        end
        
        function fcnDisplayEnable(obj,isEnabled)
            % Switches visualization of button group between enabled/disabled
            %
            %  SYNTAX
            %  fcnDisplayEnable(obj,isEnabled)
            %  obj.fcnDisplayEnable(isEnabled)
            %
            %  INPUT
            %  isEnabled = True if buttongroup is enabled (int)

            % Obtain the correct parent of buttons within group
            if (obj.isScrollBar)
                ButGroup = obj.SubButGroup;
            else
                ButGroup = obj.ButGroup;
            end
            
            if (isEnabled)
                % Enable all buttons in group and store flag in object
                set(get(ButGroup,'Children'),'Enable','on');
                obj.isEnabled = 1;
            else
                % Deselect any active buttons
                set(ButGroup,'SelectedObject',[]);
                obj.selected = [];
                % Disable all buttons in group and store flag in object
                set(get(ButGroup,'Children'),'Enable','off');
                obj.isEnabled = 0;
            end
        end
        
        function fcnMoveButton(obj,MoveButton,Event)
            % Changes order of items in the visualized button group
            % Buttons can be moved up, down, left or right and depend on a
            % callback from object with direction in the 'String' property.
            % Stores the setting into protocol structure and updates
            % visualization button group.
            %
            %  SYNTAX
            %  fcnMoveButton(obj,MoveButton,Event)
            %  obj.fcnMoveButton(MoveButton,Event)
            %
            %  INPUTS
            %  MoveButton = Direction button selected by user (UIControl Object)
            %  Event      = Info regarding event trigger (ActionData Object) [unused]
            
            % Call superclass function to move button
            fcnMoveButton@AchillesGUI.ButtonGroup(obj,MoveButton,Event);
            % Change channel numbers across GUI for two buttons involved
            % the active (selected) button and its implicit counterpart
            % Get info on active button
            activeChannelIndex = obj.selected(1);
            activeChannelNumber = obj.DisplayStruct.EMGLibrary{activeChannelIndex,3};
            % Build protocol info-structure
            Protocol = obj.fcnBuildProtocolStruct('Number',activeChannelNumber,activeChannelIndex);
            % Store protocol in object and save
            obj.GUIWindow.Protocol = Protocol;
            % Derive implicit button info based on move-button clicked
            if (strcmp(get(MoveButton,'String'),'Down'))
                implicitChannelIndex = activeChannelIndex - 1;
            elseif (strcmp(get(MoveButton,'String'),'Up'))
                implicitChannelIndex = activeChannelIndex + 1;
            end
            implicitChannelNumber = obj.DisplayStruct.EMGLibrary{implicitChannelIndex,3};
            % Build protocol info-structure
            Protocol = obj.fcnBuildProtocolStruct('Number',implicitChannelNumber,implicitChannelIndex);
            % Store protocol in object and save
            obj.GUIWindow.Protocol = Protocol;
        end
        
        function fcnResizeArray(obj,Handle,Event)
            % Resizes the displayed array
            % Manual resize function as buttons are based on pixel instead
            % of normalized position.
            %
            %  SYNTAX
            %  fcnResizeArray(obj,Handle,Event)
            %  obj.fcnResizeArray(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Call superclass function to resize signal array
            obj.fcnResizeSignalArray(Handle,Event);
        end
        
        function fcnSelectButton(obj,Handle,Event) %#ok<INUSD>
            % Processes user button press
            % Callback responds to both user inputs and programmatic
            % changes in the selected signals.
            %
            %  SYNTAX
            %  fcnSelectButton(obj,Handle,Event)
            %  obj.fcnSelectButton(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIButtongroup Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Retrieve selected button from group (either user click or programmatic)
            if (obj.isScrollBar)
                ButSelected = get(obj.SubButGroup,'SelectedObject');
            else
                ButSelected = get(obj.ButGroup,'SelectedObject');
            end
            % Store coordinates of selected button
            [obj.selected(1),obj.selected(2)] = find(ButSelected == obj.Buttons);
        end
    end
    
    methods (Access = protected)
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
            %  mode       = Mode in which protocol structure should be build (string)
            %  "mode"-dependent varargin:
            %    "Down"   = {sortIdx};
            %    "Number" = {newChannelNumber,channelIndex};
            %    "Up"     = {sortIdx};
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
             
            % Get settings specific to EMG button group
            columnIdx = [1 2 4];
            % Call superclass method to build protocol info structure with
            % correct varargin inputs
            if ((strcmp(mode,'Down')) || (strcmp(mode,'Up')))
                Protocol = fcnBuildProtocolStruct@AchillesGUI.ButtonGroup(obj,mode,varargin{1},columnIdx);
                obj.selectedChannelRanges = obj.selectedChannelRanges(varargin{1});
            elseif (strcmp(mode,'Number'))
                Protocol = fcnBuildProtocolStruct@AchillesGUI.ButtonGroup(obj,mode,varargin);
            end
        end
        
        function fcnDisplaySignalArray(obj)
            % Draws/Refreshes visualization of signal array
            % Extension of superclass function ensuring array to stay
            % disabled.
            %
            %  SYNTAX
            %  fcnDisplaySignalArray(obj)
            %  obj.fcnDisplaySignalArray()
            
            if (obj.isScrollBar)
                % Delete all old buttons within button group
                delete(get(obj.SubButGroup,'Children'));
            else
                % Delete all old buttons within button group
                delete(get(obj.ButGroup,'Children'));
            end
            % First call superclass method to display signal array
            fcnDisplaySignalArray@AchillesGUI.ButtonGroup(obj);
            % Superclass method automatically enables button group, ensure
            % that group is disabled if desired
            if (~obj.isEnabled)
                if (obj.isScrollBar)
                    set(get(obj.SubButGroup,'Children'),'Enable','off');
                else
                    set(get(obj.ButGroup,'Children'),'Enable','off');
                end
            end
        end
        
        function fcnDrawSignalArray(obj,Geo)
            % Draws the signal array and selects active button
            % Extension of superclass function including pop-up menu for
            % manual channel number selection.
            %
            %  SYNTAX
            %  fcnDrawSignalArray(obj,Geo)
            %  obj.fcnDrawSignalArray(Geo)
            %
            %  INPUT
            %  Geo = Geometrics info to display signal array (struct)
            
            % First call superclass method to draw signal array
            fcnDrawSignalArray@AchillesGUI.ButtonGroup(obj,Geo);
            % Initialize warning message flag (avoid multiple warnings)
            warnMessage = 1;
            % Initialize button numbering
            butNum = 1:Geo.numButtons;
            % Initialize as array of graphics placeholders (to be filled
            % with UIControl objects)
            if (verLessThan('matlab','8.1'))
                obj.ChanNumbers = zeros(Geo.numButtons,1);
            else
                obj.ChanNumbers = gobjects(Geo.numButtons,1);
            end
            % Set protocol library to be used for buttons
            protLibrary = obj.DisplayStruct.(obj.libraryName);
            % Get all currently known channel numbers in entire protocol
            knownChannelNumber = [];
            for jj = 1:size(obj.Protocol.TrialSettings,1)
                for kk = 1:size(obj.Protocol.TrialSettings,2)
                    if ((isfield(obj.Protocol.TrialSettings{jj,kk},'EMGLibrary'))...
                            && (~isempty(obj.Protocol.TrialSettings{jj,kk}.EMGLibrary)))
                        % Add all new/unique channel numbers recursively
                        knownChannelNumber = union([obj.Protocol.TrialSettings{jj,kk}.EMGLibrary{:,3}],knownChannelNumber);
                    end
                end
            end
            for ii = butNum
                if (ismember(protLibrary{ii,3},[obj.selectedChannelRanges{ii,:}]))
                    % Get all channels still available (removing all already selected channels)
                    availableChannels = union(setdiff([obj.selectedChannelRanges{ii,:}],knownChannelNumber),protLibrary{ii,3});
                    % Store channel list and get correct display index
                    channelString = {availableChannels};
                    channelIdx = find(protLibrary{ii,3} == availableChannels);
                else
                    % Singular channel list, since the selected signal is
                    % out-of-bound wrt specified range
                    channelString = protLibrary(ii,3);
                    channelIdx = 1;
                    if (warnMessage)
                        % Provide explanatory warning message (only once)
                        warndlg({'--- WARNING ---','At least one signal cannot be measured at selected channel'})
                        warnMessage = 0;
                    end
                end
                % Create all channel number pop-up menus
                obj.ChanNumbers(ii) = uicontrol('Parent',Geo.ButGroup,'Style','popupmenu',...
                    'String',channelString,...
                    'Position',[Geo.xBaseComboBox Geo.yPosComboBox(ii) Geo.widthChannelNumber Geo.heightChannelNumber],...
                    'Value',channelIdx,'Tag',num2str(ii),...
                    'Callback',{@obj.fcnSelectChannelNumber});
            end
        end
        
        function [Geo] = fcnSignalArrayGeometrics(obj,isResize)
            % Generates signal array geometerics
            % Extension of superclass function. All functionality and
            % objects related to the scrollbar are drawn and managed.
            %
            %  SYNTAX
            %  [Geo] = fcnSignalArrayGeometrics(obj,isResize)
            %  [Geo] = obj.fcnSignalArrayGeometrics(isResize)
            %
            %  INPUT
            %  isResize = True if array has to be resized, not drawn (int)
            %
            %  OUTPUT
            %  Geo = Geometrics info to display signal array (struct)
            
            % First call superclass generation of signal array geometrics
            Geo = fcnSignalArrayGeometrics@AchillesGUI.ButtonGroup(obj,isResize);
            
            % Check if there is enough vertical space to place all buttons
            if (Geo.numButtons > floor((Geo.pixelPosGroup(4)-3)/Geo.heightComboBox))
                % Get current placement of slider within scrollbar, used to
                % stabilize visualization, if any.
                if (obj.isScrollBar)
                    valScrollBar = get(obj.ScrollBar,'Value');
                else
                    valScrollBar = 1;
                end
                % Subpanel supporting all buttons should have additional height
                addHeight = Geo.numButtons*Geo.heightComboBox+3-Geo.pixelPosGroup(4);
                if (isResize && obj.isScrollBar)
                    % In case of a resize and existing scrollbar, perform
                    % resizing of panel and slider
                    set(obj.SubButGroup,'Position',[1 1-addHeight Geo.pixelPosGroup(3)-17 Geo.pixelPosGroup(4)+addHeight]);
                    set(obj.ScrollBar,'Position',[Geo.pixelPosGroup(3)-20 1 17 Geo.pixelPosGroup(4)-3]);
                else
                    % Create subpanel and slider for scrollbar functionality
                    obj.SubButGroup = uibuttongroup('Parent',obj.ButGroup,'Units','pixels','Position',[1 1-addHeight Geo.pixelPosGroup(3)-17 Geo.pixelPosGroup(4)+addHeight],'BorderType','none');
                    obj.ScrollBar = uicontrol('Parent',obj.ButGroup,'Style','Slider','Units','pixels','Position',[Geo.pixelPosGroup(3)-20 1 17 Geo.pixelPosGroup(4)-3],'Value',valScrollBar,'Callback',{@obj.fcnScrollBar});
                    % Set selection callback also to the subpanel
                    if verLessThan('matlab','8.4')
                        set(obj.SubButGroup,'SelectionChangeFcn',{@obj.fcnSelectButton});
                    else
                        set(obj.SubButGroup,'SelectionChangedFcn',{@obj.fcnSelectButton});
                    end
                    % Set scrollbar flag to true
                    obj.isScrollBar = 1;
                    if (isResize)
                        % In case of resize place all buttons and channel
                        % numbers in subpanel
                        set(obj.Buttons,'Parent',obj.SubButGroup);
                        set(obj.ChanNumbers,'Parent',obj.SubButGroup);
                    else
                        % Store parent button group to be used for creating buttons
                        Geo.ButGroup = obj.SubButGroup;
                        % Update scrollbar to set placement of slider
                        obj.fcnScrollBar();
                    end
                end
                % Update geometrics of protocol contents GUI
                Geo.pixelPosGroup = getpixelposition(obj.SubButGroup);
                Geo.yPosComboBox = (Geo.pixelPosGroup(4)-3) - (1:Geo.numButtons)*Geo.heightComboBox;
            else
                if (isResize)
                    % In case of resize place all buttons and channel
                    % numbers in main panel, delete subpanel and scrollbar
                    set(obj.Buttons,'Parent',obj.ButGroup);
                    set(obj.ChanNumbers,'Parent',obj.ButGroup);
                    delete([obj.SubButGroup obj.ScrollBar]);
                end
                % Set scrollbar flag to false
                obj.isScrollBar = 0;
            end
            
            % Update geometrics of protocol contents GUI
            Geo.heightChannelNumber = Geo.heightComboBox-0.9;
            Geo.widthChannelNumber = 40;
            Geo.widthChannelName = floor(Geo.pixelPosGroup(3))-Geo.widthChannelNumber-3;
        end
    end
    
    methods (Access = private)
        function fcnScrollBar(obj,Handle,Event) %#ok<INUSD>
            % Scrolls through panel based on slider position
            %
            %  SYNTAX
            %  fcnScrollBar(obj,Handle,Event)
            %  obj.fcnScrollBar(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            posGroup = get(obj.SubButGroup,'Position');
            posScrollBar = get(obj.ScrollBar,'Position');
            yPos = 1 - get(obj.ScrollBar,'Value')*(posGroup(4)-posScrollBar(4)-3);
            set(obj.SubButGroup,'Position',[posGroup(1) yPos posGroup(3) posGroup(4)])
        end
        
        function fcnSelectChannelNumber(obj,ListChannelNumber,Event) %#ok<INUSD>
            % Selects channel number from range of available channels
            % Stores new protocol and/or trial settings to file and updates
            % visualization of signal array.
            %
            %  SYNTAX
            %  fcnSelectChannelNumber(obj,ListChannelNumber,Event)
            %  obj.fcnSelectChannelNumber(ListChannelNumber,Event)
            %
            %  INPUTS
            %  ListChannelNumber = Pop-up menu available channels for specific signal (UIControl Object)
            %  Event             = Info regarding event trigger (ActionData Object) [unused]
            
            % Get new channel number selected by user
            availableChannels = get(ListChannelNumber,'String');
            selectedChannelIndex = get(ListChannelNumber,'Value');
            newChannelNumber = str2double(availableChannels{selectedChannelIndex});
            % Get index of channel within protocol/trial library
            channelIndex = str2double(get(ListChannelNumber,'Tag'));
            % Turn of selected signal
            obj.selected = [];
            % Build Protocol info-structure
            Protocol = obj.fcnBuildProtocolStruct('Number',newChannelNumber,channelIndex);
            % Store protocol in object and save
            obj.GUIWindow.Protocol = Protocol;
            % Update visualization button group
            obj.fcnDisplaySignalArray();
        end
    end
end