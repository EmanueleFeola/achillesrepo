classdef SubjectView < AchillesGUI.HiddenHandle
%SubjectView Class to provide visual feedback to subject
% Class creating a window aimed at providing visual feedback for the
% subject. As such, the window is placed at a second monitor (if
% connected). Textual feedback is provided in Dutch or English based on
% language selected during class construction.
% 
%SubjectView Properties:
%  Axes    - Main axes object
%  Figure  - Parent figure
%  isDutch - True if textual feedback for subject should be in Dutch
%  Text    - Static text used to provide feedback to subject
%
%SubjectView Public Methods:
%  fcnInitAxes - (Clears and) Initializes axes object with black background
%  fcnSetText  - Sets the subject feedback to commanded text
    
    properties (SetAccess = protected)
        % Main axes object
        Axes 
        % True if textual feedback for subject should be in Dutch
        isDutch
        % Static text used to provide feedback to subject
        Text
    end
    properties (SetAccess = private)
        % Parent figure
        Figure
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = SubjectView()
            % Constructor SubjectView class
            % Creates window with black background axes and (if connected)
            % placed on second monitor. Connects destructor to window close
            % request.
            %
            %  SYNTAX
            %  [obj] = SubjectView()
            %
            %  OUTPUT
            %  obj = SubjectView Object
            
            % Create subject view window, call object destructor when closed
            obj.Figure = figure('MenuBar','none','Name','Subject View','NumberTitle','off','Position',[608,100,500,500]...
                ,'CloseRequestFcn',{@(Handle,event)obj.delete});
            % Position figure on the second monitor (if connected)
            obj.fcnSecondScreen();
            
            % (Clear and) Initialize axes object with black background
            obj.fcnInitAxes();
            % Ask for subject language to be used for feedback
            language = questdlg('In which language should subject feedback be provided?','Subject Language','English','Dutch','Dutch');
            % Store language option
            if (regexp(language,'Dutch'))
                obj.isDutch = 1;
            elseif (regexp(language,'English'))
                obj.isDutch = 0;
            end
        end
        
        %%% DESTRUCTOR %%%
        function delete(obj)
            % Destructor SubjectView class
            % Ensures that window is closed upon object destruction.
            %
            %  SYNTAX
            %  delete(obj)
            %  obj.delete()
            
            % Delete window
            delete(obj.Figure);
        end
        
        %%% ORDINARY METHODS %%%
        function fcnInitAxes(obj)
            % (Clears and) Initializes axes object with black background
            %
            %  SYNTAX
            %  fcnInitAxes(obj)
            %  obj.fcnInitAxes()
            
            % Select 'Subject View' as current figure and clear it
            figure(obj.Figure);
            clf;
            
            % Set axes options for subject view
            obj.Axes = axes('Parent',obj.Figure,...
                'XTick',[],'YTick',[],...
                'XLim',[-1,1],...
                'YLim',[-1,1],...
                'XLimMode','manual',...
                'YLimMode','manual',...
                'Units','normalized',...
                'Position',[0 0 1 1],...
                'NextPlot','add',...        %add
                'DrawMode','fast',...       %fast => Will be removed in future
                'Color',[0 0 0]);
        end
        
        function fcnSetText(obj,subjectFeedback)
            % Sets the subject feedback to commanded text
            % Initializes the subject feedback user interface text, if
            % necessary.
            %
            %  SYNTAX
            %  fcnInitText(obj,subjectFeedback)
            %  obj.fcnInitText(subjectFeedback)
            %
            %  INPUT
            %  subjectFeedback = Text to be displayed to subject (string)
            %                    1st index = Dutch; 2nd index = English
            
            % Check if subject view window still exists
            if (isvalid(obj))
                % Initialize uicontrol object, if necessary
                if ((isempty(obj.Text)) || (~ishandle(obj.Text)))
                    obj.fcnInitText();
                end
                if (obj.isDutch)
                    % Set string to commanded text
                    set(obj.Text,'String',subjectFeedback{1});
                else
                    % Set string to commanded text
                    set(obj.Text,'String',subjectFeedback{2});
                end
            else
                % Provide user feedback that requested text cannot be displayed
                warndlg({'--- WARNING ---','Subject View text cannot be set after window has been closed'});
            end
        end
    end
    
    methods (Access = private)
        function fcnInitText(obj)
            % Initializes a static text user interface
            %
            %  SYNTAX
            %  fcnInitText(obj)
            %  obj.fcnInitText()
            
            obj.Text = uicontrol('Parent',obj.Figure,'Style','text','String','',...
                        'Units','Normalized','Position',[0.25 0.2 0.5 0.5],...
                        'BackgroundColor',[0 0 0],'ForegroundColor',[1 1 1],'FontSize',24); 
        end
        
        function fcnSecondScreen(obj)
            % Positions figure on the second monitor (if connected)
            %
            %  SYNTAX
            %  fcnSecondScreen(obj)
            %  obj.fcnSecondScreen()
            
            if (verLessThan('matlab','8.4'))
                % Set units of graphics root to normalized
                set(0,'Units','normalized');
                % Get the screen resolutions of available screens
                monPos = get(0,'MonitorPositions');
            else
                % Set units of graphics root to normalized
                set(groot,'Units','normalized');
                % Get the screen resolutions of available screens
                monPos = get(groot,'MonitorPositions');
            end
            
            % Check if a second screen is connected for the subject (or more screens)
            if (size(monPos,1) >= 2)
                % Check which one of the two functions works best for current setup
                set(obj.Figure,'Units','normalized','Position',monPos(2,:));
            end
            
            if (verLessThan('matlab','8.4'))
                % Set units of graphics root to normalized
                set(0,'Units','pixels');
            else
                % Set units of graphics root to normalized
                set(groot,'Units','pixels');
            end
        end
    end
end