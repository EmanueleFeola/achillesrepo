classdef (Abstract) ButtonGroup < AchillesGUI.HiddenHandle
%ButtonGroup Abstract class to visualize lists in an array of buttons
% Superclass to share porperties/methods for AchillesGUI. The superclass
% provides basic functionality on: the visualization of list (vector or
% matrix format) of selectable items as buttons, processing button
% geometric properties (incl. resizing) in pixel format and changing the
% order of items within the visualized list. Moreover, the class provides
% the link between the button group and its GUI parent.
%
%ButtonGroup Properties:
%  ButGroup      - Main buttongroup to manage all components
%  Buttons       - (Selectable) Buttons within the button group
%  ChanNumbers   - Channel number corresponding to a selected signal [Abstract]
%  DisplayStruct - Information about protocol or trial used for display [Abstract]
%  GUIWindow     - AchillesGUI.GUIWindow subclass parent
%  isTrialEdit   - True if edit info-structure of selected trial [Abstract]
%  libraryName   - Name of the signal library
%  Parent        - Graphical parent
%  Protocol      - Information about protocol and its trials
%  selected      - Indices of selected button [Abstract]
%  SubStruct     - Intermediate info-structure level, between protocol and library
%  subStructName - Name of the intermediate info-structure level
%
%ButtonGroup Public Methods:
%  fcnDisplay      - Draws/Refreshes visualization of button array [Abstract]
%  fcnMoveButton   - Changes order of items in the visualized button group
%  fcnSelectButton - Processes user button press
%
%ButtonGroup Protected Methods:
%  fcnBuildProtocolStruct   - Builds Protocol info-structure
%  fcnDisplaySignalArray    - Draws/Refreshes visualization of signal array
%  fcnDrawSignalArray       - Draws the signal array and selects active button
%  fcnResizeSignalArray     - Resize the displayed signal array
%  fcnSignalArrayGeometrics - Generates signal array geometerics

    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = protected)
        % (Selectable) Buttons within the button group
        Buttons
    end
    properties (SetAccess = private)
        % Main buttongroup to manage all components
        ButGroup
        % <a href="matlab: doc('AchillesGUI.GUIWindow')">AchillesGUI.GUIWindow</a> subclass parent
        GUIWindow
        % Graphical parent
        Parent
    end
    properties (Abstract)
        % Indices of selected button
        % Concrete Subclass: Optional, used by fcnMoveButton/fcnSelectButton
        % methods, only if buttons can be selected
        selected
    end
    properties (Abstract, SetAccess = protected)
        % Channel number corresponding to a selected signal
        % Concrete Subclass: Optional, used by fcnResizeSignalArray method,
        % only if each button in list is accompanied by a number 
        % (representing signal channel)
        ChanNumbers
        % Information about protocol or trial used for display
        % Concrete Subclass: Optional, used by fcnBuildProtocolStruct/
        % fcnDisplaySignalArray/fcnResizeSignalArray/fcnSignalArrayGeometrics, 
        % only if switch between protocol and trial specific tree has to be made
        DisplayStruct
        % True if edit info-structure of selected trial
        % Concrete Subclass: Optional, used by fcnBuildProtocolStruct, only 
        % if switch between protocol and trial specific tree has to be made
        isTrialEdit
        % Name of the signal library
        % Concrete Subclass: Optional, used by fcnBuildProtocolStruct/
        % fcnDisplaySignalArray/fcnDrawSignalArray/fcnSignalArrayGeometrics,
        % only if buttons represent library of signals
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
    
    methods (Abstract)
        % Draws/Refreshes visualization of button array
        %  SYNTAX
        %  fcnDisplay(obj)
        %  obj.fcnDisplay()
        fcnDisplay(obj);
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = ButtonGroup(Parent,GUIWindow)
            % Constructor ButtonGroup class
            % Constructs the object including a button group within the
            % provided graphical parent and GUIWindow.
            %
            %  SYNTAX
            %  [obj] = ButtonGroup(Parent,GUIWindow)
            %
            %  INPUTS
            %  Parent    = Graphical parent (UIPanel Object)
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %
            %  OUTPUT
            %  obj = ButtonGroup Object
            
            % Store handle to figure and GUIWindow parent in object
            obj.Parent = Parent;
            obj.GUIWindow = GUIWindow;
            % Initialize buttongroup (filling the entire parent)
            obj.ButGroup = uibuttongroup('Parent',obj.Parent,'Units','normalized','Position',[0 0 1 1]);
            % Assign callback function when user selects button in group
            if (verLessThan('matlab','8.4'))
                set(obj.ButGroup,'SelectionChangeFcn',{@obj.fcnSelectButton});
            else
                set(obj.ButGroup,'SelectionChangedFcn',{@obj.fcnSelectButton});
            end
        end
        
        %%% GET/SET METHODS %%%
        function set.Protocol(obj,Protocol)
            obj.Protocol = Protocol;
            % Also update the information structure used for display
            obj.fcnUpdateDisplayStruct();
        end
    end
    
    %%% ORDINARY METHODS %%%
    methods        
        function fcnMoveButton(obj,MoveButton,Event) %#ok<INUSD>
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
            
            % Get direction of movement
            mode = get(MoveButton,'String');
            if (~isempty(obj.selected))
                % Get dimension of button matrix
                sizeButtons = size(obj.Buttons);
                switch mode
                    % For each mode return function if button is already in
                    % "down/left/right/up"-most position +
                    % For each mode compute sort indexing
                    case 'Down'
                        if (obj.selected(1) == sizeButtons(1)), return; end
                        sortIdx = [1:(obj.selected(1)-1) obj.selected(1)+1 obj.selected(1) (obj.selected(1)+2):sizeButtons(1)];
                    case 'Left'
                        nCond = sum(~cellfun(@isempty,obj.Protocol.TrialList),2);
                        if (obj.selected(2) == 1), return; end
                        sortIdx = [1:(obj.selected(2)-2) obj.selected(2) obj.selected(2)-1 (obj.selected(2)+1):max(nCond)];
                    case 'Right'
                        nCond = sum(~cellfun(@isempty,obj.Protocol.TrialList),2);
                        if (obj.selected(2) == nCond(obj.selected(1))), return; end
                        sortIdx = [1:(obj.selected(2)-1) obj.selected(2)+1 obj.selected(2) (obj.selected(2)+2):max(nCond)];
                    case 'Up'
                        if (obj.selected(1) == 1), return; end
                        sortIdx = [1:(obj.selected(1)-2) obj.selected(1) obj.selected(1)-1 (obj.selected(1)+1):sizeButtons(1)];
                end
                % Build protocol info-structure
                NewProtocol = obj.fcnBuildProtocolStruct(mode,sortIdx); 
                % Store protocol in object and save
                obj.GUIWindow.Protocol = NewProtocol; 
                % For each mode set new button selection
                switch mode
                    case 'Down'
                        obj.selected = [obj.selected(1)+1,obj.selected(2)];
                    case 'Left'
                        obj.selected = [obj.selected(1),obj.selected(2)-1];
                    case 'Right'
                        obj.selected = [obj.selected(1),obj.selected(2)+1];
                    case 'Up'
                        obj.selected = [obj.selected(1)-1,obj.selected(2)];
                end
                % Update visualization of button group (no other updates required)
                obj.fcnDisplay();
            end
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
            ButSelected = get(obj.ButGroup,'SelectedObject');
            % Store coordinates of selected button
            [obj.selected(1),obj.selected(2)] = find(ButSelected == obj.Buttons);
        end
    end
    
    methods (Access = protected)
        function [Protocol] = fcnBuildProtocolStruct(obj,mode,varargin)
            % Builds Protocol info-structure for signal button groups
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
            %    "Down"         = {sortIdx,columnIdx};
            %    "Number"       = {newChannelNumber,channelIndex};
            %    "SelectOnline" = {checkedRows};
            %    "Up"           = {sortIdx,columnIdx};
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            % Copy protocol info-structure into protocols info-structure
            Protocol = obj.Protocol;
            if ((strcmp(mode,'Down')) || (strcmp(mode,'Up')))
                sortIdx = varargin{1};
                columnIdx = varargin{2};
                % Sort the info-structure using generated sorting indices
                obj.DisplayStruct.(obj.libraryName)(:,columnIdx) = obj.DisplayStruct.(obj.libraryName)(sortIdx,columnIdx);
                if (obj.isTrialEdit)
                    % Store in selected trial
                    trialSelected = obj.GUIWindow.trialSelected;
                    Protocol.TrialSettings{trialSelected(1),trialSelected(2)} = obj.DisplayStruct;
                else
                    % Store in protocol and copy to all trials
                    Protocol = obj.DisplayStruct;
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.libraryName))
                                Protocol.TrialSettings{ii,jj}.(obj.libraryName) = Protocol.(obj.libraryName);
                            end
                        end
                    end
                end
            elseif (strcmp(mode,'Number'))
                % Get new channel number, its corresponding index from function input
                newChannelNumber = varargin{1}{1};
                channelIndex = varargin{1}{2};
                % Get signal name for which channel number is changed
                signalName = obj.DisplayStruct.EMGLibrary(channelIndex,1);
                if (isfield(Protocol,'EMGLibrary'))
                    % Store channel in protocol library, if it exists
                    Protocol.EMGLibrary{channelIndex,3} = newChannelNumber;
                    % Sort the local library in ascending order
                    [~,sortIdx] = sort([Protocol.EMGLibrary{:,3}]);
                    Protocol.EMGLibrary = Protocol.EMGLibrary(sortIdx,:);
                end
                % Store channel number in all trials
                for ii = 1:size(Protocol.TrialSettings,1)
                    for jj = 1:size(Protocol.TrialSettings,2)
                        if ((isfield(Protocol.TrialSettings{ii,jj},'EMGLibrary'))...
                                && (~isempty(Protocol.TrialSettings{ii,jj}.EMGLibrary)))
                            % Get index of signal and change its channel, if it exists
                            memberIdx = ismember(Protocol.TrialSettings{ii,jj}.EMGLibrary(:,1),signalName);
                            if (any(memberIdx))
                                Protocol.TrialSettings{ii,jj}.EMGLibrary{memberIdx,3} = newChannelNumber;
                                % Sort the local library in ascending order
                                [~,sortIdx] = sort([Protocol.TrialSettings{ii,jj}.EMGLibrary{:,3}]);
                                Protocol.TrialSettings{ii,jj}.EMGLibrary = Protocol.TrialSettings{ii,jj}.EMGLibrary(sortIdx,:);
                            end
                        end
                    end
                end
                % Also process the channel number change into the signal monitors
                subStructNames = {'LiveSignalMonitor','PostSignalMonitor'};
                for ii = 1:numel(subStructNames)
                    % Change signal channel in protocol library, if it exists
                    if ((isfield(Protocol,subStructNames{ii}))...
                            && (~isempty(Protocol.(subStructNames{ii}).EMGLibrary)))
                        % Get index of signal and change its channel
                        memberIdx = ismember(Protocol.(subStructNames{ii}).EMGLibrary(:,1),signalName);
                        if (any(memberIdx))
                            Protocol.(subStructNames{ii}).EMGLibrary{memberIdx,3} = newChannelNumber;
                        end
                    end
                    % Change signal channel in all trials
                    for jj = 1:size(Protocol.TrialSettings,1)
                        for kk = 1:size(Protocol.TrialSettings,2)
                            if ((isfield(Protocol.TrialSettings{jj,kk},subStructNames{ii}))...
                                    && (~isempty(Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).EMGLibrary)))
                                % Get index of signal and change its channel, if it exists
                                memberIdx = ismember(Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).EMGLibrary(:,1),signalName);
                                if (any(memberIdx))
                                    Protocol.TrialSettings{jj,kk}.(subStructNames{ii}).EMGLibrary{memberIdx,3} = newChannelNumber;
                                end
                            end
                        end
                    end
                end
            elseif (strcmp(mode,'SelectOnline'))
                checkedRows = varargin{1};
                % Sort the checked rows of the full library into the online library
                obj.DisplayStruct.AchOnlineLibrary = obj.DisplayStruct.AchLibrary(checkedRows,:);
                if (obj.isTrialEdit)
                    % Store in selected trial
                    trialSelected = obj.GUIWindow.trialSelected;
                    Protocol.TrialSettings{trialSelected(1),trialSelected(2)} = obj.DisplayStruct;
                else
                    % Store in protocol and copy to all trials
                    Protocol = obj.DisplayStruct;
                    for ii = 1:size(Protocol.TrialSettings,1)
                        for jj = 1:size(Protocol.TrialSettings,2)
                            if (isfield(Protocol.TrialSettings{ii,jj},obj.libraryName))
                                Protocol.TrialSettings{ii,jj}.AchOnlineLibrary = Protocol.AchOnlineLibrary;
                            end
                        end
                    end
                end
            end
            % Always refresh the time stamp of protocol
            Protocol.TimeStamp = datestr(now);
        end
        
        function fcnDisplaySignalArray(obj)
            % Draws/Refreshes visualization of signal array
            % Support shared functionality to display all signal array 
            % groups.
            %
            %  SYNTAX
            %  fcnDisplaySignalArray(obj)
            %  obj.fcnDisplaySignalArray()
            
            % Only display when proper structure is available 
            if (isfield(obj.DisplayStruct,obj.libraryName))
                % Only display contents when TrialSettings field is non-empty
                if (~isempty(obj.DisplayStruct.(obj.libraryName)))
                    % Generate signal array geometrics
                    isResize = 0;
                    Geo = obj.fcnSignalArrayGeometrics(isResize);
                    % Draw the signal array
                    obj.fcnDrawSignalArray(Geo);
                end
            end
        end
        
        function fcnDrawSignalArray(obj,Geo)
            % Draws the signal array and selects active button
            % Support shared functionality to draw all signal array groups.
            % Geometrics should include the buttons parents and position
            % with pixel units.
            %
            %  SYNTAX
            %  fcnDrawSignalArray(obj,Geo)
            %  obj.fcnDrawSignalArray(Geo)
            %
            %  INPUT
            %  Geo = Geometrics info to display signal array (struct)
            
            % Initialize as array of graphics placeholders (to be filled
            % with UIControl objects)
            if (verLessThan('matlab','8.1'))
                obj.Buttons = zeros(Geo.numButtons,1);
            else
                obj.Buttons = gobjects(Geo.numButtons,1);
            end
            % Initialize button numbering
            butNum = 1:Geo.numButtons;
            for ii = butNum
                % Get protocol descriptions to be used as string
                butText = obj.DisplayStruct.(obj.libraryName){ii,1};
                % Create all signal buttons and store handels
                obj.Buttons(ii) = uicontrol('Parent',Geo.ButGroup,...
                    'Style','togglebutton','String',butText,...
                    'Position',[Geo.widthChannelNumber+1 Geo.yPosComboBox(ii) Geo.widthChannelName Geo.heightComboBox]);
            end
            % Ensure that no button is selected by default
            set(obj.Buttons,'Value',0);
            % Optional: When user demands, a button can be selected after
            % button group contents has been refreshed
            if (~isempty(obj.selected))
                if (obj.selected(1) <= size(obj.Buttons,1))
                    set(obj.Buttons(obj.selected(1)),'Value',1);
                else
                    obj.selected = [];
                end
            end
        end
        
        function [Geo] = fcnResizeSignalArray(obj,Handle,Event) %#ok<INUSD>
            % Resize the displayed signal array
            % Support shared functionality to resize display all signal 
            % array button groups.
            %
            %  SYNTAX
            %  [Geo] = fcnResizeSignalArray(obj,Handle,Event)
            %  [Geo] = obj.fcnResizeSignalArray(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            %
            %  OUTPUT
            %  Geo = Geometrics info to display signal array (struct)
            
            % Only execute resize, if there is actually something to resize
            if (~isempty(obj.DisplayStruct))
                % Generate signal array geometrics
                isResize = 1;
                Geo = obj.fcnSignalArrayGeometrics(isResize);
                if (~isempty(obj.Buttons))
                    % Resize buttons of signal array
                    for ii = 1:Geo.numButtons
                        set(obj.Buttons(ii),'Position',[Geo.widthChannelNumber+1 Geo.yPosComboBox(ii) Geo.widthChannelName Geo.heightComboBox]);
                        set(obj.ChanNumbers(ii),'Position',[Geo.xBaseComboBox Geo.yPosComboBox(ii) Geo.widthChannelNumber Geo.heightChannelNumber]);
                    end
                end
            else
                % Return empty output
                Geo = struct();
            end
        end
        
        function [Geo] = fcnSignalArrayGeometrics(obj,isResize)
            % Generates signal array geometerics
            % Creates structure with minimal geometric information required
            % to draw signal array.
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
            
            % Initiate new geometrics structure
            Geo = struct;
            % Get total number of buttons
            Geo.numButtons = size(obj.DisplayStruct.(obj.libraryName),1);
            % Geometrics of protocol contents GUI
            Geo.pixelPosGroup = getpixelposition(obj.ButGroup);
            Geo.heightComboBox = 23;
            Geo.heightChannelNumber = Geo.heightComboBox - 4;
            Geo.yPosComboBox = (Geo.pixelPosGroup(4)-3) - (1:Geo.numButtons)*Geo.heightComboBox;
            Geo.xBaseComboBox = 1;
            Geo.widthChannelNumber = 24;
            Geo.widthChannelName = floor(Geo.pixelPosGroup(3))-Geo.widthChannelNumber-3;
            if (~isResize)
                % Store parent button group to be used for creating buttons
                Geo.ButGroup = obj.ButGroup;
            end
        end
    end
    
    methods (Access = private)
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
                trialSelected = obj.GUIWindow.trialSelected;
                if (~isempty(trialSelected))
                    % Only save if a trial is selected
                    obj.(targetName) = obj.Protocol.TrialSettings{trialSelected(1),trialSelected(2)};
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
end