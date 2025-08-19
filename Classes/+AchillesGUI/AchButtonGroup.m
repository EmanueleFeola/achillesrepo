classdef AchButtonGroup < AchillesGUI.ButtonGroup
%AchButtonGroup Visualization of list of Achilles' signals in array of buttons
% Class to visualize a list (vector) of Achilles' signals to be measured
% during the protocol. The channels corresponding to the Achilles' signals
% cannot be changed, however the order of the signals can be changed.
%
%AchButtonGroup Properties:
%  ButGroup       - Main buttongroup to manage all components
%  Buttons        - (Selectable) Buttons within the button group
%  ChanNumbers    - Channel number corresponding to a selected signal
%  DisplayStruct  - Information about protocol or trial used for display
%  GUIWindow      - AchillesGUI.GUIWindow subclass parent
%  isTrialEdit    - True if edit info-structure of selected trial
%  libraryName    - Name of the signal library
%  OnlineCheckbox - Select if signal is available in online (i.e. in DataloggerFlush)
%  Parent         - Graphical parent
%  Protocol       - Information about protocol and its trials
%  selected       - Indices of selected button
%
%AchButtonGroup Public Methods:
%  fcnDisplay	   - Draws/Refreshes visualization of button array
%  fcnMoveButton   - Changes order of items in the visualized button group
%  fcnResizeArray  - Resizes the displayed signal array
%  fcnSelectButton - Processes user button press

    properties
        % Indices of selected button
        selected
    end
    properties (SetAccess = protected)
        % Channel number corresponding to a selected signal
        ChanNumbers
        % Information about protocol or trial used for display
        DisplayStruct
        % Select if signal is available in online (i.e. in DataloggerFlush)
        OnlineCheckbox
        % True if edit info-structure of selected trial
        isTrialEdit
        % Name of the signal library
        libraryName = 'AchLibrary';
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
        function [obj] = AchButtonGroup(Parent,GUIWindow)
            % Constructor AchButtonGroup class
            % Calls constructor of its superclass
            %
            %  SYNTAX
            %  [obj] = AchButtonGroup(Parent,GUIWindow)
            %
            %  INPUTS
            %  Parent    = Graphical parent (UIPanel Object)
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %
            %  OUTPUT
            %  obj = AchButtonGroup Object
            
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
            
            % Delete all old buttons within button group
            delete(get(obj.ButGroup,'Children'));
            % Call superclass function to display a signal array
            obj.fcnDisplaySignalArray();
            % Check the checkbox of all online Achilles signals and add text with online channel number
            if ((~isempty(obj.DisplayStruct)) && (~isempty(obj.DisplayStruct.AchOnlineLibrary)))
                [~,checkedRows] = ismember(obj.DisplayStruct.AchOnlineLibrary(:,1),obj.DisplayStruct.AchLibrary(:,1));
                for ii = 1:numel(checkedRows)
                    set(obj.OnlineCheckbox(checkedRows(ii)),'Value',1,'String',num2str(ii));
                end
                % Re-Processes user checkbox selection, as order of online
                % channel numbers may be changed
                obj.fcnSelectCheckbox();
            end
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
            Geo = obj.fcnResizeSignalArray(Handle,Event);
            
            % Only execute resize, if there is actually something to resize
            if (~isempty(Geo))
                if (~isempty(obj.Buttons))
                    % Resize buttons of signal array
                    for ii = 1:Geo.numButtons
                        set(obj.OnlineCheckbox(ii),'Position',[Geo.xCheckbox Geo.yPosComboBox(ii)+3 Geo.widthCheckbox Geo.heightCheckbox]);
                    end
                end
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
            %  [Protocol] = fcnBuildProtocolStruct(obj,mode,varargin)
            %  [Protocol] = obj.fcnBuildProtocolStruct(mode,varargin)
            %
            %  INPUTS
            %  mode    = Mode in which protocol structure should be build (string)
            %  "mode"-dependent varargin:
            %    "Down"         = {sortIdx};
            %    "SelectOnline" = {checkedRows};
            %    "Up"           = {sortIdx};
            %  sortIdx = Vector with indices containing sort order (1xN double)
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            % Get settings specific to Achilles button group
            columnIdx = 1:4;
            % Call superclass method to build protocol info structure with
            % correct varargin inputs
            if ((strcmp(mode,'Down')) || (strcmp(mode,'Up')))
                Protocol = fcnBuildProtocolStruct@AchillesGUI.ButtonGroup(obj,mode,varargin{1},columnIdx);
            elseif (strcmp(mode,'SelectOnline'))
                Protocol = fcnBuildProtocolStruct@AchillesGUI.ButtonGroup(obj,mode,varargin{1});
            end
        end
        
        function fcnDrawSignalArray(obj,Geo)
            % Draws the signal array and selects active button
            % Extension of superclass function including (static) channel
            % numbers.
            %
            %  SYNTAX
            %  fcnDrawSignalArray(obj,Geo)
            %  obj.fcnDrawSignalArray(Geo)
            %
            %  INPUT
            %  Geo = Geometrics info to display signal array (struct)
            
            % First call superclass method to draw signal array
            fcnDrawSignalArray@AchillesGUI.ButtonGroup(obj,Geo);
            % Initialize as array of graphics placeholders (to be filled
            % with UIControl objects)
            if (verLessThan('matlab','8.1'))
                obj.ChanNumbers = zeros(Geo.numButtons,1);
                obj.OnlineCheckbox = zeros(Geo.numButtons,1);
            else
                obj.ChanNumbers = gobjects(Geo.numButtons,1);
                obj.OnlineCheckbox = gobjects(Geo.numButtons,1);
            end
            % Initialize button numbering & checkboxes
            for ii = 1:Geo.numButtons
                % Create all Achilles channel numbers
                obj.ChanNumbers(ii) = uicontrol('Parent',Geo.ButGroup,'Style','text','String',ii,...
                    'Position',[Geo.xBaseComboBox Geo.yPosComboBox(ii) Geo.widthChannelNumber Geo.heightChannelNumber]);
                % Create all signal checkboxes for DataloggerFlush (i.e. online access)
                obj.OnlineCheckbox(ii) = uicontrol('Parent',Geo.ButGroup,'Style','checkbox',...
                    'Position',[Geo.xCheckbox Geo.yPosComboBox(ii)+3 Geo.widthCheckbox Geo.heightCheckbox],...
                    'Callback',{@obj.fcnSelectCheckbox});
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
            
            % First call superclass method to generates signal array geometerics
            Geo = fcnSignalArrayGeometrics@AchillesGUI.ButtonGroup(obj,isResize);
            % Geometrics of protocol contents GUI
            Geo.heightCheckbox = 14;
            Geo.widthCheckbox = 24;
            Geo.xCheckbox = floor(Geo.pixelPosGroup(3))-Geo.widthCheckbox-4;
            Geo.widthChannelName = Geo.xCheckbox-Geo.widthChannelNumber-2;
        end
    end
    
    methods (Access = private)
        function fcnSelectCheckbox(obj,Handle,Event) %#ok<INUSD>
            % Processes user checkbox selection
            % Callback responds to user inputs in the selected signals.
            %
            %  SYNTAX
            %  fcnSelectCheckbox(obj,Handle,Event)
            %  obj.fcnSelectCheckbox(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get checked table rows from checkbox table
            localData = get(obj.OnlineCheckbox,'Value');
            checkedRows = logical([localData{:}]);
            % Add texts with online channel numbers
            for ii = 1:numel(checkedRows)
                if (checkedRows(ii))
                    set(obj.OnlineCheckbox(ii),'String',num2str(sum(checkedRows(1:ii))));
                else
                    set(obj.OnlineCheckbox(ii),'String','');
                end
            end
            
            % Build protocol info-structure
            Protocol = obj.fcnBuildProtocolStruct('SelectOnline',checkedRows);
            % Store protocol in object and save
            obj.GUIWindow.Protocol = Protocol;
        end
    end
end