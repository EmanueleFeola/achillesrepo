classdef AchSignalTree < AchillesGUI.SignalTree
%AchSignalTree Visualization of Achilles' signal library in tree
% Class to visualize all available signals that can be measured with the
% Achilles device. The signals are conveniently visualized in a tree from
% which signals can be selected for further use by selecting a checkbox.
%
%AchSignalTree Properties:
%  DisplayStruct   - Information about protocol or trial used for display
%  GUIWindow       - AchillesGUI.GUIWindow subclass parent
%  isTrialEdit     - True if only info-structure of selected trial is edited
%  Library         - Signal library to be used
%  libraryName     - Name of the signal library
%  libraryPath     - Path to the signal library
%  LinkedGroup     - Linked Axes- or Buttongroup for further visualization & functionality
%  OldCheckedNodes - Storage for checked tree nodes of tree
%  Parent          - Graphical parent
%  Protocol        - Information about protocol and its trials
%  Tree            - Main checkbox tree
%
%AchSignalTree Public Methods:
%  fcnDisplayEnable - Switches visualization of tree between enabled/disabled
%  fcnDrawSignals   - Draws checkbox tree with checked signals without EMG functionality
%  fcnSelectSignals - Processes user checkbox selection
%  fcnUpdateSignals - Updates checkbox tree with checked signals without EMG functionality

    properties (SetAccess = protected)
        % Signal library to be used
        Library
        % Name of the signal library
        libraryName = 'AchLibrary';
    end
    properties (Dependent)
        % Path to the signal library
        libraryPath
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden, SetAccess = protected)
        % Range of available channels per signal category
        channelRange
        % Intermediate info-structure level, between protocol and library
        SubStruct
        % Name of the intermediate info-structure level
        subStructName
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = AchSignalTree(Parent,GUIWindow,LinkedGroup)
            % Constructor AchSignalTree class
            % Calls constructor of its superclass and loads library
            %
            %  SYNTAX
            %  [obj] = AchButtonGroup(Parent,GUIWindow,LinkedGroup)
            %
            %  INPUTS
            %  Parent      = Graphical parent (UIPanel Object)
            %  GUIWindow   = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  LinkedGroup = Linked Axes- or Buttongroup for further 
            %                visualization & functionality (AchillesGUI.Axes-/ButtonGroup)
            %
            %  OUTPUT
            %  obj = AchSignalTree Object
            
            % Call constructor of superclass 
            obj = obj@AchillesGUI.SignalTree(Parent,GUIWindow,LinkedGroup);
            % Set library to be used by tree
            Library = load(obj.libraryPath);
            obj.Library = Library.(obj.libraryName);
        end
        
        %%% GET/SET METHODS %%%        
        function libraryPath = get.libraryPath(obj)
            libraryPath = [cd '\Functions\General\' obj.libraryName '.mat'];
        end
        
        %%% ORDINARY METHODS %%%
        function fcnDrawSignals(obj)
            % Draws checkbox tree with checked signals without EMG functionality
            %
            %  SYNTAX
            %  fcnDrawSignals(obj)
            %  obj.fcnDrawSignals()
            
            % Call superclass function to display signals in tree with 
            % correct inputs (new tree without EMG functionality)
            isDraw = 1;
            isEMGTree = 0;
            obj.fcnDisplaySignals(isDraw,isEMGTree);
        end
        
        function fcnUpdateSignals(obj)
            % Updates checkbox tree with checked signals without EMG functionality
            %
            %  SYNTAX
            %  fcnUpdateSignals(obj)
            %  obj.fcnUpdateSignals()
            
            % Call superclass function to display signals in tree with 
            % correct inputs (update tree without EMG functionality)
            isDraw = 0;
            isEMGTree = 0;
            obj.fcnDisplaySignals(isDraw,isEMGTree);
        end
    end
    
    methods (Access = protected)
        function [localLibrary] = fcnProcessNewSignals(obj,newLibrary)
            % Processes newly checked signals and add to protocol library
            % Checks if there are still channels available and unchecks any
            % excess signals.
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
            
            % Prepare signal library for storage
            localLibrary = [obj.DisplayStruct.(obj.libraryName); newLibrary];
            sizeLocalLibrary = size(localLibrary,1);
            if (sizeLocalLibrary > 16)
                % Achilles has a 16 channel limit, thus remove signals if user
                % violates this constraint
                for ii = sizeLocalLibrary:-1:17
                    % Uncheck the unavailable signal within the tree
                    obj.fcnUncheckUnavailableNode(localLibrary(ii,:));
                    % Remove from library
                    localLibrary(ii,:) = [];
                end
                % Provide user feedback on unavailable signal(s)
                if (sizeLocalLibrary == 16)
                    errordlg({'--- ERROR --- (fcnProcessNewSignals)','A maximum of 16 channels is available, cannot add more channels'});
                else
                    warndlg({'--- WARNING ---','A maximum of 16 channels is available, not all requested channels were added'});
                end
            end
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
            % Remove previously selected signal from all libraries in signal monitor
            % Build protocol info-structure
            Protocol = obj.fcnBuildProtocolStruct('SignalMonitor',localLibrary);
            % Store protocol in object and save
            obj.GUIWindow.Protocol = Protocol;
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden, Access = protected)
        function fcnAttachUIContextMenu(obj,Node,libraryPath) %#ok<*MANU,INUSD>
        end
    end
end