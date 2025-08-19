classdef SMSignalTree < AchillesGUI.SignalTree
%SMSignalTree Visualization of Signal Monitor library in tree
% Class to visualize all available signals within a signal monitor. The
% class visualizes based on various libraries and can also switch between 
% the different libraries. The signals are conveniently visualized in a 
% tree from which signals can be selected for further use by selecting a 
% checkbox.
%
%SMSignalTree Properties:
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
%  SubStruct       - Intermediate info-structure level, between protocol and library
%  subStructName   - Name of the intermediate info-structure level
%  Tree            - Main checkbox tree
%
%SMSignalTree Public Methods:
%  fcnDisplayEnable - Switches visualization of tree between enabled/disabled
%  fcnDrawSignals   - Draws checkbox tree with checked signals without EMG functionality
%  fcnSelectSignals - Processes user checkbox selection
%  fcnSwitchLibrary - Switches the libary displayed by the signal tree
%  fcnUpdateSignals - Updates checkbox tree with checked signals without EMG functionality

    properties (SetAccess = protected)
        % Signal library to be used
        Library
        % Name of the signal library
        libraryName
        % Intermediate info-structure level, between protocol and library
        SubStruct
        % Name of the intermediate info-structure level
        subStructName
    end
    properties (Dependent)
        % Path to the signal library
        libraryPath
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden, SetAccess = protected)
        % Range of available channels per signal category
        channelRange
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = SMSignalTree(Parent,GUIWindow,LinkedGroup,subStructName,libraryName)
            % Constructor SMSignalTree class
            % Calls constructor of its superclass and loads library
            %
            %  SYNTAX
            %  [obj] = SMSignalTree(Parent,GUIWindow,LinkedGroup,libraryName)
            %
            %  INPUTS
            %  Parent        = Graphical parent (UIPanel Object)
            %  GUIWindow     = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  LinkedGroup   = Linked Axes- or Buttongroup for further 
            %                  visualization & functionality (AchillesGUI.Axes-/ButtonGroup)
            %  subStructName = Name of the intermediate info-structure level (string)
            %  libraryName   = Name of the signal library (string)
            %
            %  OUTPUT
            %  obj = SMSignalTree Object
            
            % Call constructor of superclass 
            obj = obj@AchillesGUI.SignalTree(Parent,GUIWindow,LinkedGroup);
            % Store sub-structure name to be used
            obj.subStructName = subStructName;
            % Store name of library
            obj.libraryName = libraryName;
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
        
        function fcnSwitchLibrary(obj)
            % Switches the libary displayed by the signal tree
            % Signals on display depend on various edit methods ('Trial' or
            % 'Protocol'). Library ensures that any signal displayed during
            % a specific trial is also stored. Function ensures visual
            % update of signal tree after library generation.
            %
            %  SYNTAX
            %  fcnSwitchLibrary(obj)
            %  obj.fcnSwitchLibrary()
            
            % Clear library by default
            obj.Library = {};
            % Temporarily remove callback from trial button group, to avoid
            % callback interupting while new library tree is drawn. Store
            % the current callback, such that callback can be restored.
            if (verLessThan('matlab','8.4'))
                Callback = get(obj.GUIWindow.ButGroupTrial.ButGroup,'SelectionChangeFcn');
                set(obj.GUIWindow.ButGroupTrial.ButGroup,'SelectionChangeFcn',{});
            else
                Callback = get(obj.GUIWindow.ButGroupTrial.ButGroup,'SelectionChangedFcn');
                set(obj.GUIWindow.ButGroupTrial.ButGroup,'SelectionChangedFcn',{});
            end
            if (isfield(obj.Protocol,obj.libraryName))
                if ((~isempty(regexp(obj.libraryName,'Ach','Once'))) || (obj.Protocol.EMGEnabled))
                    % Signal library is constant over trials, take protocol
                    % library (if enabled in EMG case)
                    obj.Library = obj.Protocol.(obj.libraryName);
                end
            else
                if (obj.isTrialEdit)
                    if ((~isempty(obj.GUIWindow.trialSelected)) && ...
                            ((~isempty(regexp(obj.libraryName,'Ach','Once'))) || (obj.SubStruct.EMGEnabled)))
                        % Signal library varies over trials, thus show
                        % library for selected trial (if enabled in EMG case)
                        obj.Library = obj.SubStruct.(obj.libraryName);
                    end
                else
                    if (~isempty(obj.Protocol.TrialSettings))
                        % Signal library is constant over trials, note that
                        % signal has to be available for all trials
                        % Get cell of all trial libraries
                        trialLibraries = cellfun(@(x) x.(obj.libraryName),obj.Protocol.TrialSettings(~cellfun(@isempty,obj.Protocol.TrialSettings)),'UniformOutput',false);
                        if ((~isempty(regexp(obj.libraryName,'Ach','Once'))) || (all(cellfun(@(x) x.EMGEnabled,obj.Protocol.TrialSettings(~cellfun(@isempty,obj.Protocol.TrialSettings))))))                        
                            % EMG is enabled for all trials (also true for Achilles libraries)
                            % Get first trial library and index
                            intersectLibrary = trialLibraries{1}(:,1);
                            intersectIdx = 1:numel(intersectLibrary);
                            for i = 2:numel(trialLibraries)
                                % Recursively intersect all libraries
                                [intersectLibrary,newIdx] = intersect(intersectLibrary,trialLibraries{i}(:,1),'stable');
                                intersectIdx = intersectIdx(newIdx);
                            end
                            % Copy only signals available in all trials into library
                            obj.Library = trialLibraries{1}(intersectIdx,:);
                        end
                    end
                end
            end
            if (isempty(obj.Library))
                % Clear library tree
                delete(get(get(obj.Tree,'Root'),'Children'));
            else
                % Redraw the library tree
                obj.fcnDrawSignals();
            end
            % Restore temporarily removed callback
            if (verLessThan('matlab','8.4'))
                set(obj.GUIWindow.ButGroupTrial.ButGroup,'SelectionChangeFcn',Callback);
            else
                set(obj.GUIWindow.ButGroupTrial.ButGroup,'SelectionChangedFcn',Callback);
            end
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
            
            % Add new signals to the library
            if (isprop(obj.LinkedGroup,'currentAxis'))
                newLibrary = [newLibrary, obj.LinkedGroup.currentAxis*ones(size(newLibrary,1),1)];
            end
            localLibrary = [obj.DisplayStruct.(obj.libraryName); newLibrary];
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden, Access = protected)
        function fcnAttachUIContextMenu(obj,Node,libraryPath) %#ok<*MANU,INUSD>
        end
    end
end