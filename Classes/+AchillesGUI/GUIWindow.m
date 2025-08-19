classdef (Abstract) GUIWindow < AchillesGUI.HiddenHandle
%GUIWindow Abstract class to build user interface windows
% Superclass to share properties/methods for AchillesGUI. The superclass
% provides basic functionality on: object construction and destruction,
% protocol loading from file via pop-up menu, adding text messages to a
% message panel and asking for user input via prompt buttons.
%
%GUIWindow Properties:
%  Figure             - Parent figure
%  ListSelectProtocol - Pop-up menu with available protocols [Abstract]
%  pathProtocol       - Path to protocol folder
%  pathProtocolFile   - Path to protocol file
%  pathProtocolList   - Path to protocol list folder
%  Protocol           - Information about protocol and its trials [Abstract]
%  protocolName       - Name of current protocol [Abstract]
%  SubPanPrompt       - Subpanel of GUI used for button prompts [Abstract]
%  TableTrialSettings - Table with trial settings and corrsponding values [Abstract]
%  TextBoxFeedback    - Text box used to provide user with textual feedback [Abstract]
%
%GUIWindow Public Methods:
%  fcnAddInfo          - Adds text messages to the 'Message Panel'
%  fcnPromptButtons    - Asks for user input via prompt buttons
%  fcnResizeTableTrial - Resize the cell width of trial settings/values table
%
%GUIWindow Protected Methods:
%  fcnDirString       - Lists the names of the files in the directory in a cell
%  fcnDisplaySettings - Displays changes within two-button group settings
%  fcnLoadProtocol    - Load the protocol structure for selected protocol from file
    
    properties (SetAccess = private)
        % Parent figure
        Figure
    end
    properties (Abstract)
        % Information about protocol and its trials
        % Concrete Subclass: Required, optional concrete get/set methods
        Protocol
    end
    properties (Abstract, SetAccess = protected)
        % Pop-up menu with available protocols
        % Concrete Subclass: Optional, used by fcnLoadProtocol method, only 
        % if user protocol selection is desired
        ListSelectProtocol
        % Name of current protocol
        % Concrete Subclass: Optional, used by fcnLoadProtocol method and
        % pathProtocol/pathProtocolFile properties, only if user protocol 
        % selection is desired
        protocolName
        % Subpanel of GUI used for button prompts
        % Concrete Subclass: Optional, used by fcnPromptButtons method,
        % only if asking questions/prompts to user
        SubPanPrompt
        % Table with trial settings and corrsponding values
        % Concrete Subclass: Optional, fcnResizeTableTrial method build for
        % this property, only if table with trial settings is displayed
        TableTrialSettings
        % Text box used to provide user with textual feedback
        % Concrete Subclass: Optional, used by fcnAddInfo and
        % fcnPromptButtons methods, only if textual feedback to user is
        % desired
        TextBoxFeedback
    end
    properties (Constant)
        % Path to protocol list folder
        pathProtocolList = [cd '\Data\Protocols'];
    end
    properties (Dependent)
        % Path to protocol folder
        pathProtocol
        % Path to protocol file
        pathProtocolFile
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = GUIWindow()
            % Constructor GUIWindow class
            % Sets general window properties and connects destructor to
            % window close request.
            %
            %  SYNTAX
            %  [obj] = GUIWindow()
            %
            %  OUTPUT
            %  obj = GUIWindow Object
            
            % Create general window, call object destructor when closed
            obj.Figure = figure('MenuBar','none','NumberTitle','off','CloseRequestFcn',{@(Handle,event)obj.delete});
        end
        
        %%% DESTRUCTOR %%%
        function delete(obj)
            % Destructor GUIWindow class
            % Ensures that window is closed upon object destruction.
            %
            %  SYNTAX
            %  delete(obj)
            %  obj.delete()
            
            if (ishandle(obj.Figure))
                % Delete window
                delete(obj.Figure);
            end
        end
        
        %%% GET/SET METHODS %%%
        function pathProtocol = get.pathProtocol(obj)
            pathProtocol = [obj.pathProtocolList '\' obj.protocolName];
        end
        
        function pathProtocolFile = get.pathProtocolFile(obj)
            pathProtocolFile = [obj.pathProtocolList '\' obj.protocolName '\' obj.protocolName '.mat'];
        end
    end
    
    methods
        %%% ORDINARY METHODS %%%
        function fcnAddInfo(obj,newInfo,isRefresh)
            % Adds text messages to the 'Message Panel'
            % The user has a choice to either refresh the last lines or to
            % add new lines and remove old lines from the top.
            %
            %  SYNTAX
            %  fcnAddInfo(obj,newInfo,isRefresh)
            %  obj.fcnAddInfo(newInfo,isRefresh)
            %  
            %  INPUTS
            %  newInfo   = Info to be added (1xN Cell of strings)
            %  isRefresh = Option to refresh last line(s) of previous text 
            %              instead of adding new line(s) (int)
            
            % Text messages can only be added if 'Message Panel' exists
            if (~isempty(obj.TextBoxFeedback))
                % Maximum number of lines for textual feedback
                maxLinesFeedback = 8;
                % Ensure that data is in column cell format
                if (iscell(newInfo))
                    if (size(newInfo,2) > size(newInfo,1))
                        newInfo = newInfo';
                    end
                else
                    newInfo = {newInfo};
                end
                % Get current text displayed in text box
                oldInfo = get(obj.TextBoxFeedback,'String');
                % Get sizes of old displayed info and new info to be displayed
                sizeOldInfo = size(oldInfo,1);
                sizeNewInfo = size(newInfo,1);

                % Add new info to text box, remove (multiple) line(s) from top
                % of old info cell if necessary
                if (isRefresh)
                    % Add new info to replace last line of old info
                    if sizeOldInfo < maxLinesFeedback
                        set(obj.TextBoxFeedback,'String',[oldInfo(1:sizeOldInfo-sizeNewInfo,:); newInfo]);
                    else
                        set(obj.TextBoxFeedback,'String',[oldInfo(1:end-sizeNewInfo,:); newInfo]);
                    end
                else
                    % Add new info after old info
                    if sizeOldInfo < maxLinesFeedback
                        set(obj.TextBoxFeedback,'String',[oldInfo; newInfo]);
                    else
                        set(obj.TextBoxFeedback,'String',[oldInfo(1+sizeNewInfo:end,:); newInfo]);
                    end
                end
                
                % Update visualization
                drawnow;
            else
                % Provide user feedback why info cannot be added
                warndlg({'--- WARNING --- (fcnAddInfo)','Cannot add info to non-existent "Message Panel"'});
            end
        end
        
        function [buttonPressed] = fcnPromptButtons(obj,prompt,answers)
            % Asks for user input via prompt buttons
            % Prompt buttons are integrated into the GUI prompt panel. The
            % function returns the answer option selected by user.
            %
            %  SYNTAX
            %  [buttonPressed] = fcnPromptButtons(obj,prompt,answers)
            %  [buttonPressed] = obj.fcnPromptButtons(prompt,answers)
            %
            %  INPUTS
            %  prompt  = Question to be asked to the user (string)
            %  answers = Answer options for the user (MxN Cell of strings)
            %
            %  OUTPUT
            %  buttonPressed = Index of the button selected by user (1x2 double)
            
            %%% Process user input and clear prompt panel
            % Retrieve size of answer cell
            sizeAnswers = size(answers);
            uistack(obj.SubPanPrompt,'top');
            % Initialize transposed flag
            isAnswerTranspose = 0;
            if (sizeAnswers(1) > 1)
                if (sizeAnswers(2) == 1)
                    % Transpose column vectors to visualize as row of answers
                    answers = answers';
                    sizeAnswers = size(answers);
                    % Flag that answer was transposed
                    isAnswerTranspose = 1;
                else
                    % Save current prompt panel position
                    positionSubPan = get(obj.SubPanPrompt,'Position');
                    % Temporarily expand prompt panel (over message panel) 
                    % to accomodate for matrix of answer buttons
                    set(obj.SubPanPrompt,'Position',[0 0 positionSubPan(3) positionSubPan(2)+positionSubPan(4)]);
                    set(obj.TextBoxFeedback,'visible','off');
                end
            end
            % Clear panel for temporary prompt buttons
            obj.fcnManagePanelButtons('off');
            
            %%% Create prompt buttons and question
            % Geometrics of prompt buttons
            yPosComboBox = linspace(0.9,0.1,sizeAnswers(1)+1);
            xPosComboBox = linspace(0,1,sizeAnswers(2)+1);
            heightComboBox = 0.8;
            widthBaseComboBox = 1;
            % Create buttons for all answers
            if (verLessThan('matlab','8.1'))
                ButPrompt = zeros(sizeAnswers);
            else
                ButPrompt = gobjects(sizeAnswers);
            end
            for ii = 1:sizeAnswers(1)
                for jj = 1:sizeAnswers(2)
                    % Only create answer buttons for non-empty cells
                    if (~isempty(answers{ii,jj}))
                        ButPrompt(ii,jj) = uicontrol('Parent',obj.SubPanPrompt,'Style','togglebutton',...
                            'String',answers{ii,jj},'Units','normalized',...
                            'Position',[xPosComboBox(jj) yPosComboBox(ii+1) widthBaseComboBox/sizeAnswers(2) heightComboBox/sizeAnswers(1)]);
                    end
                end
            end
            if ((sizeAnswers(1) > 1) || (isempty(obj.TextBoxFeedback)))
                % Ask question directly via (extended) prompt panel
                uicontrol('Parent',obj.SubPanPrompt,'Style','text','Units','normalized',...
                    'Position',[xPosComboBox(1) yPosComboBox(1) widthBaseComboBox 1-yPosComboBox(1)],...
                    'String',{'--- QUESTION ---',prompt});
            else
                % Ask question to user via message panel
                obj.fcnAddInfo({'--- QUESTION ---',prompt},0);
            end
            
            %%% Wait for user answer
            % Initialize button pressed to be used as flag
            buttonPressed = 0;
            % Keep waiting until user answers question by pressing one of 
            % the buttons, store which button was pressed
            while (buttonPressed == 0)
                pause(0.1);
                for ii = 1:sizeAnswers(1)
                    for jj = 1:sizeAnswers(2)
                        if ((~isempty(answers{ii,jj})) && (get(ButPrompt(ii,jj),'Value')))
                            buttonPressed = [ii jj];
                        end
                    end
                end
            end
            
            %%% Reset prompt panel to original layout
            % Clear panel and visiualize permanent buttons again
            obj.fcnManagePanelButtons('on');
            if (sizeAnswers(1) > 1)
                % Restore original position of prompt panel
                set(obj.SubPanPrompt,'Position',positionSubPan);
                set(obj.TextBoxFeedback,'visible','on');
            end
            if (isAnswerTranspose)
                % Flip as answers were transposed from column to row
                buttonPressed = fliplr(buttonPressed);
            end
        end
        
        function fcnResizeTableTrial(obj,Handle,Event) %#ok<INUSD>
            % Resize the cell width of trial settings/values table
            % After resize, the table should fill entire width of the table
            % within GUI window.
            %
            %  SYNTAX
            %  fcnResizeTableTrial(obj,Handle,Event)
            %  obj.fcnResizeTableTrial(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Get position of table in pixels
            pixPosTable = getpixelposition(obj.TableTrialSettings);
            tableWidth = pixPosTable(3) - 2;
            if (pixPosTable(4)/size(get(obj.TableTrialSettings,'Data'),1) < 18.55)
                tableWidth = tableWidth - 17;
            end
            % Set column width of both columns to half the table width in pixels
            set(obj.TableTrialSettings,'ColumnWidth',{tableWidth/2-30 tableWidth/2+30});
        end
    end
    
    methods (Access = protected)
        function [isLoaded] = fcnLoadProtocol(obj)
            % Loads the protocol structure for selected protocol from file
            % Error messages are provided for various failure cases.
            %
            %  SYNTAX
            %  [isLoaded] = fcnLoadProtocol(obj)
            %  [isLoaded] = obj.fcnLoadProtocol()
            %
            %  OUTPUT
            %  isLoaded = Flag indicating succesfully loading (int)
            
            % Allocated output
            isLoaded = 0;
            % Get list of available protocols
            protString = get(obj.ListSelectProtocol,'String');
            % Only try to load protocol, if there is a list of protocols
            if ((~isempty(protString)) && (~all(strcmp(protString,'empty'))))
                % Obtain protocol name from pop-up menu
                obj.protocolName = protString{get(obj.ListSelectProtocol,'Value')};
                % Try and load file, if it exists as a file; Errors at this
                % point are unexpected and as such provided to user
                if (exist(obj.pathProtocolFile,'file') == 2)
                    try
                        loadStruct = load(obj.pathProtocolFile,'Protocol');
                        obj.Protocol = loadStruct.Protocol;
                        isLoaded = 1;
                    catch err
                        disp(err)
                        errMessage = {'--- ERROR --- (fcnLoadProtocol)','Unexpected error, see command window.'};
                    end
                else
                    % Provide user feedback for non-existing protocol path
                    errMessage = {'--- ERROR --- (fcnLoadProtocol)',[obj.pathProtocol ' does not contain protocol file.']};
                end
            else
                % Provide user feedback when no protocols exist yet
                errMessage = {'--- ERROR --- (fcnLoadProtocol)','No protocols present -> Use Protocol Editor first.'};
            end
            if (~isLoaded)
                % Provide user with error feedback when protocol could not be loaded
                if (isempty(obj.TextBoxFeedback))
                    % Via error dialog box if no text box is available
                    errordlg(errMessage);
                else
                    % Otherwise provide error message via object text box
                    obj.fcnAddInfo(errMessage,0);
                end
            end
        end
    end
    
    methods (Static, Access = protected)
        function [dirCell] = fcnDirString(directory,typedir)
            % Lists the names of the files in the directory in a cell
            % User can provide option to list folders or files with
            % .m-extension.
            %
            %  SYNTAX
            %  [dirCell] = obj.fcnDirString(directory,typedir)
            %  
            %  INPUTS
            %  directory = Directory path (string)
            %  typedir   = Type of files to be listed options: (string)
            %   dirs   - List all folders
            %   mfiles - List all files with .m-extension;
            %              Note provide directory input ending with '*.m'
            %
            %  OUTPUT
            %  dirCell = List of file names (Cell of strings)
            
            % List files/folders in given directory
            dirContent = dir(directory);
            if (strcmp(typedir,'dirs')) 
                % List all folders, returns logical vector
                isDir = [dirContent(:).isdir];
                dirCell = {dirContent(isDir).name}';
                % Remove current and parent directories
                dirCell(ismember(dirCell,{'.','..'})) = [];
            elseif (strcmp(typedir,'mfiles'))
                % List all .m-files
                dirCell = {dirContent.name};
            end
        end
        
        function fcnDisplaySettings(ButGroup,string)
            % Displays changes within two-button group settings
            % Button corresponding to the input string within the given
            % button group is selected.
            %
            %  SYNTAX
            %  obj.fcnDisplaySettings(ButGroup,string)
            %
            %  INPUTS
            %  ButGroup = Channel setting button group to be changed (UIButtonGroup Object)
            %  string   = String of button to be selected (string)
            
            % Get all children of the button group
            ButGroupChildren = get(ButGroup,'Children');
            for ii = 1:numel(ButGroupChildren)
                if (strcmp(get(ButGroupChildren(ii),'String'),string))
                    set(ButGroupChildren(ii),'Value',1);
                end
            end
        end
    end
    
    methods (Access = private)
        function fcnManagePanelButtons(obj,visible)
            % Manages visibility of buttons within prompt panel
            % Permanent buttons of the prompt panel, for which visibility
            % is toggled, should have a tag containing 'NoDel'.
            %
            %  SYNTAX
            %  fcnManagePanelButtons(obj,visible)
            %  obj.fcnManagePanelButtons(visible)
            %  
            %  INPUT
            %  visible = Set visibility of permanent buttons within prompt 
            %            panel to 'on' or 'off' (string)
            
            % Get all children of the prompt panel 
            PanPromptChildren = get(obj.SubPanPrompt,'Children');
            for ii = 1:numel(PanPromptChildren)
                if (isempty(regexp(get(PanPromptChildren(ii),'Tag'),'NoDel','once')))
                    % Delete all temporary children (i.e. without 'NoDel' tag)
                    delete(PanPromptChildren(ii));
                else
                    % Set visibility of permanent buttons
                    set(PanPromptChildren(ii),'Visible',visible);
                end
            end
        end
    end
end