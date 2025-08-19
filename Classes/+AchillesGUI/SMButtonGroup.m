classdef SMButtonGroup < AchillesGUI.ButtonGroup
%SMButtonGroup Visualization of list of signal monitor signals in array of buttons
% Class to visualize a list (vector) of signals within the signal monitor.
% Class is used purely as visualization, channel numbers are provided as 
% info to user, order of signals cannot be changed.
%
%SMButtonGroup Properties:
%  ButGroup      - Main buttongroup to manage all components
%  Buttons       - (Selectable) Buttons within the button group
%  ChanNumbers   - Channel number corresponding to a selected signal
%  DisplayStruct - Information about protocol or trial used for display
%  GUIWindow     - AchillesGUI.GUIWindow subclass parent
%  isTrialEdit   - True if edit info-structure of selected trial
%  libraryName   - Name of the signal library
%  Parent        - Graphical parent
%  Protocol      - Information about protocol and its trials
%  SubStruct     - Intermediate info-structure level, between protocol and library
%  subStructName - Name of the intermediate info-structure level
%
%SMButtonGroup Public Methods:
%  fcnDisplay	   - Draws/Refreshes visualization of button array
%  fcnResizeArray  - Resizes the displayed signal array

    properties (SetAccess = protected)
        % Channel number corresponding to a selected signal
        ChanNumbers
        % Information about protocol or trial used for display
        DisplayStruct
        % True if edit info-structure of selected trial
        isTrialEdit
        % Name of the signal library
        libraryName
        % Intermediate info-structure level, between protocol and library
        SubStruct
        % Name of the intermediate info-structure level
        subStructName
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden)
        % Indices of selected button
        selected
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = SMButtonGroup(Parent,GUIWindow,subStructName,libraryName)
            % Constructor SMButtonGroup class
            % Calls constructor of its superclass
            %
            %  SYNTAX
            %  [obj] = SMButtonGroup(Parent,GUIWindow)
            %
            %  INPUTS
            %  Parent        = Graphical parent (UIPanel Object)
            %  GUIWindow     = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  subStructName = Name of the intermediate info-structure level (string)
            %  libraryName   = Name of the signal library (string)
            %
            %  OUTPUT
            %  obj = SMButtonGroup Object
            
            % Call constructor of superclass 
            obj = obj@AchillesGUI.ButtonGroup(Parent,GUIWindow);
            % Store sub-structure name to be used
            obj.subStructName = subStructName;
            % Store library name to be used
            obj.libraryName = libraryName;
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
            % Disable all buttons
            set(get(obj.ButGroup,'Children'),'Enable','off');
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
    end
    
    methods (Access = protected)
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
            else
                obj.ChanNumbers = gobjects(Geo.numButtons,1);
            end
            % Initialize button numbering
            for ii = 1:Geo.numButtons
                % Create all channel numbers
                obj.ChanNumbers(ii) = uicontrol('Parent',Geo.ButGroup,'Style','text','String',ii,...
                    'Position',[Geo.xBaseComboBox Geo.yPosComboBox(ii) Geo.widthChannelNumber Geo.heightChannelNumber]);
            end
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden)
        function fcnMoveButton(varargin)
        end
        function fcnSelectButton(varargin)
        end
    end
    methods (Hidden, Access = protected)
        function Protocol = fcnBuildProtocolStruct(varargin)
            Protocol = struct.empty;
        end
    end
end