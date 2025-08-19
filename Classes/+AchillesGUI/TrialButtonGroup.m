classdef TrialButtonGroup < AchillesGUI.ButtonGroup
%TrialButtonGroup Visualization of list of trial in protocol in array of buttons
% Class to visualize a list (matrix) of trials to-be-executed during the
% protocol. The list is also used to select specific trials to be used by
% other functions/objects in the GUI. The order of the trials within the
% protocol can be changed (both up/down and left/right).
%
%TrialButtonGroup Properties:
%  ButGroup      - Main buttongroup to manage all components
%  Buttons       - (Selectable) Buttons within the button group
%  GUIWindow     - AchillesGUI.GUIWindow subclass parent
%  Parent        - Graphical parent
%  Protocol      - Information about protocol and its trials
%  selected      - Indices of selected button
%
%TrialButtonGroup Public Methods:
%  fcnDisplay	   - Draws/Refreshes visualization of button array
%  fcnMoveButton   - Changes order of items in the visualized button group
%  fcnSelectButton - Processes user button press

    properties
        % Indices of selected button
        selected
    end
    % Hide superfluous superclass properties in the doc <class> command
    properties (Hidden, SetAccess = protected)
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
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = TrialButtonGroup(Parent,GUIWindow)
            % Constructor TrialButtonGroup class
            % Calls constructor of its superclass
            %
            %  SYNTAX
            %  [obj] = TrialButtonGroup(Parent,GUIWindow)
            %
            %  INPUTS
            %  Parent    = Graphical parent (UIPanel Object)
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %
            %  OUTPUT
            %  obj = TrialButtonGroup Object
            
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
            
            % Delete all old trial buttons within protocol content window
            delete(get(obj.ButGroup,'Children'));
            % Only display contents when TrialSettings field is non-empty
            % Note trial button group doesn't require DisplayStruct
            if (~isempty(obj.Protocol.TrialSettings))
                % Initialize as array of graphics placeholders (to be filled
                % with UIControl objects)
                if (verLessThan('matlab','8.1'))
                    obj.Buttons = zeros(size(obj.Protocol.TrialSettings));
                else
                    obj.Buttons = gobjects(size(obj.Protocol.TrialSettings));
                end
                % Geometrics of protocol contents GUI
                yPosComboBox = linspace(1,0,size(obj.Protocol.TrialSettings,1)+1);
                heightComboBox = yPosComboBox(1) - yPosComboBox(2);
                xBaseComboBox = 0;
                widthBaseComboBox = 1;
                % Get number of conditions per trial
                nTrialCond = sum(~cellfun(@isempty,obj.Protocol.TrialList),2);
                for ii = 1:size(obj.Protocol.TrialSettings,1)
                    for jj = 1:nTrialCond(ii)
                        % Get protocol descriptions to be used as string
                        dum = obj.Protocol.TrialSettings{ii,jj};
                        butText = [num2str(obj.Protocol.TrialRepetitions(ii,jj)) 'X ' dum.Description];
                        % Create all buttons and store handles
                        obj.Buttons(ii,jj) = uicontrol('Parent',obj.ButGroup,'Style','togglebutton',...
                            'String',butText,'Units','normalized',...
                            'Position',[xBaseComboBox+(jj-1)*widthBaseComboBox/nTrialCond(ii) yPosComboBox(ii+1) widthBaseComboBox/nTrialCond(ii) heightComboBox]);
                        % Geometrics of disabled togglebuttons to visualize repetitions
                        relativeHeightRepBox = 0.2;
                        trialRepetitions = max(obj.Protocol.TrialRepetitions(ii,jj),obj.Protocol.TrialCompleted(ii,jj));
                        spacingRepBox = linspace(xBaseComboBox+(jj-1)*widthBaseComboBox/nTrialCond(ii),xBaseComboBox+(jj)*widthBaseComboBox/nTrialCond(ii),trialRepetitions+1);
                        for kk = 1:trialRepetitions
                            % Set color repetition box depending wheter repetition has been completed
                            if (kk <= obj.Protocol.TrialCompleted(ii,jj))
                                colorRepBox = [0 1 0];
                            else
                                colorRepBox = [1 1 1];
                            end
                            uicontrol('Parent',obj.ButGroup,'Style','togglebutton','String','','Units','normalized','Position',[spacingRepBox(kk) yPosComboBox(ii+1) widthBaseComboBox/nTrialCond(ii)/obj.Protocol.TrialRepetitions(ii,jj) relativeHeightRepBox*heightComboBox],'HorizontalAlignment','center','BackgroundColor',colorRepBox,'Enable','off');
                        end
                    end
                end
                % Ensure that no button is selected by default
                set(get(obj.ButGroup,'Children'),'Value',0);
                % Select current button, if object has non-empty indices
                if (~isempty(obj.selected))
                    set(obj.Buttons(obj.selected(1),obj.selected(2)),'Value',1);
                end
            end
            % Ensure proper drawing of all commands
            drawnow;
        end
        
        function fcnSelectButton(obj,Handle,Event) %#ok<INUSD>
            % Processes user button press
            % The selected trial settings are stored in object and parent 
            % GUI window. Explicit update of linked table trial settings,
            % also calls visualization update of GUI parent on selection.
            % User can provide command to select 'empty' button and update 
            % accordingly.
            %
            %  SYNTAX
            %  fcnSelectButton(obj,Handle,Event)
            %  obj.fcnSelectButton(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIButtongroup Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            ButSelected = get(obj.ButGroup,'SelectedObject');
            if (isa(obj.GUIWindow,'AchillesGUI.ProtocolPlayer'))
                if (~isempty(ButSelected))
                    % Call superclass method to store selected button, no
                    % additional functionality required in protocol player
                    fcnSelectButton@AchillesGUI.ButtonGroup(obj);
                end
            else
                % Check wheter a button is actually selected
                if (isempty(ButSelected))
                    % Clear trial settings and values
                    set(obj.GUIWindow.TableTrialSettings,'Data',{});
                else
                    % Call superclass method to store selected button
                    fcnSelectButton@AchillesGUI.ButtonGroup(obj,ButSelected);
                    % Store protocol again to update all display structures
                    obj.GUIWindow.fcnStoreProtocol();

                    % Get trial settings of selected button
                    TrialSettings = obj.Protocol.TrialSettings{obj.selected(1),obj.selected(2)};
                    % Split structure into fields and data
                    settingString = fieldnames(TrialSettings);
                    valueCell     = struct2cell(TrialSettings);
                    % Store fields/data into data of protocol editor (do not
                    % include last X rows from EMGEnabled onwards)
                    cutOffRow = find(strcmp('EMGEnabled',settingString))-1;
                    set(obj.GUIWindow.TableTrialSettings,'Data',[settingString(1:cutOffRow),cellfun(@(x) num2str(x),valueCell(1:cutOffRow),'UniformOutput',false)]);
                    % Resize column width of table to fully fit panel
                    obj.GUIWindow.fcnResizeTableTrial();
                end
            end
            % Update visualization of selected signals in trees and button groups
            obj.GUIWindow.fcnDisplayTrial();
        end
    end
    
    methods (Access = protected)
        function [Protocol] = fcnBuildProtocolStruct(obj,mode,sortIdx)
            % Builds Protocol info-structure
            % Structures can be build from scratch or templates (i.e.
            % current protocol) with adjustments
            %
            %  SYNTAX
            %  [Protocol] = fcnBuildProtocolStruct(obj,mode,sortIdx)
            %  [Protocol] = obj.fcnBuildProtocolStruct(mode,sortIdx)
            %
            %  INPUTS
            %  mode    = Mode in which protocol structure should be build (string)
            %  sortIdx = Vector with indices containing sort order (1xN double)
            %
            %  OUTPUT
            %  Protocol = Information about protocol and its trials (struct)
            
            % Copy protocol info-structure into protocols info-structure
            Protocol = obj.Protocol;
            if ((strcmp(mode,'Down')) || (strcmp(mode,'Up')))
                % Move trial information around along dimension 1
                Protocol.TrialList = Protocol.TrialList(sortIdx,:); 
                Protocol.TrialSettings = Protocol.TrialSettings(sortIdx,:);
                Protocol.TrialCompleted = Protocol.TrialCompleted(sortIdx,:);
                Protocol.TrialRepetitions = Protocol.TrialRepetitions(sortIdx,:);
            elseif ((strcmp(mode,'Left')) || (strcmp(mode,'Right')))
                % Move trial information around along dimension 2
                Protocol.TrialList(obj.selected(1),:) = Protocol.TrialList(obj.selected(1),sortIdx);
                Protocol.TrialSettings(obj.selected(1),:) = Protocol.TrialSettings(obj.selected(1),sortIdx);
                Protocol.TrialCompleted(obj.selected(1),:) = Protocol.TrialCompleted(obj.selected(1),sortIdx);
                Protocol.TrialRepetitions(obj.selected(1),:) = Protocol.TrialRepetitions(obj.selected(1),sortIdx);
            end
            % Always refresh the time stamp of protocol
            Protocol.TimeStamp = datestr(now);
        end
    end
    
    % Hide superfluous superclass methods in the doc <class> command
    methods (Hidden, Access = protected)
        function fcnDisplaySignalArray(varargin)
        end
        function fcnDrawSignalArray(varargin)
        end
        function [varargout] = fcnResizeSignalArray(varargin)
            varargout = {};
        end
        function [varargout] = fcnSignalArrayGeometrics(varargin)
            varargout = {};
        end
    end
end