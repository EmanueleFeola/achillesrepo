function [varargout] = taskScreen(varargin)
%taskScreen Subject biofeedback screen for background & reflex EMG/torque-based task
%   The subject is provided with a bar graph of the current background
%   activity EMG/torque as well as a target window. Second, a bar graph
%   with last measured reflex activity is shown, again together with a
%   target window.
%
%	SYNTAX
%   [Screen] = taskScreen('initialize',TrialSettings,SessionSettings)
%   [Screen] = taskScreen('updateBackground',Screen,data)
%   [Screen] = taskScreen('updateResponse',Screen,data)
%   taskScreen('close',Screen)
%
%	INPUTS
%	TrialSettings   = All settings used for current trial in AchillesGUI (struct)
%   SessionSettings = All settings used for current session in AchillesGUI (struct)
%   Screen          = Handles and values of all variables of biofeedback screen (struct)
%   data            = New data matrix for biofeedback (measured, target) (Mx2 double)
%
%   OUTPUT
%   Screen = Handles and values of all variables of biofeedback screen (struct)

    if (nargin == 2)
        if (strcmp(varargin(1),'close'))
            % Close the subject screen 
            % Get function inputs
            Screen = varargin{2};
            
            % Close screen
            close(Screen.SubjectFig);
            varargout = {};
        end
    elseif (nargin == 3)
        if (strcmp(varargin(1),'initialize'))
            % Initialize the biofeedback screen and pass structure with handles
            %   and values to user to be used for all remaining function calls.
            % Get function inputs
            TrialSettings = varargin{2};
            SessionSettings = varargin{3};
        
            % Set bounds/limits
            if (strcmp(TrialSettings.feedbackMode,'SysID'))
                backMax = mean(TrialSettings.boundsBackTq)/0.075;
                boundsBack = TrialSettings.boundsBackTq/backMax;
            else
                backMax = SessionSettings.AcrossSession.MVC;
                boundsBack = TrialSettings.boundsBackSol;
            end
            
            boundsReflex = [-1 SessionSettings.reflexTarget];
            M1Baseline = SessionSettings.AcrossSession.M1Baseline;

            % Subject Screen
            Screen.SubjectFig = figure('MenuBar','none','Name','BioFeedback','NumberTitle','off','Color',[1 1 1],'Units','normalized');
            % Place screen on second monitor
            set(0,'Units','normalized');
            monPos = get(0,'MonitorPositions');
            % Select correct method of placing screen position depending on computer used
            set(Screen.SubjectFig,'Position',monPos(2,:));

            % Create main figure panels
            Screen.SubPanText = uipanel('Position',[0.8 0 0.2 1],'BackgroundColor','w','BorderType','none');
            Screen.SubPanPlot = uipanel('Position',[0 0.15 0.8 0.7],'BackgroundColor','w','BorderType','none');
            % Create static/dynamic text
            uicontrol('Parent',Screen.SubPanText,'Style','text','String','Trials Completed: ','HorizontalAlignment','left','FontSize',40,'Units','normalized','Position',[0.1 0.75 0.8 0.2],'BackgroundColor','w');
            Screen.trialCounter = 0;
            Screen.trialCount = uicontrol('Parent',Screen.SubPanText,'Style','text','String',num2str(Screen.trialCounter),'FontSize',40,'Units','normalized','Position',[0.4 0.7 0.2 0.1],'BackgroundColor','w');            
            uicontrol('Parent',Screen.SubPanText,'Style','text','String','Success Rate [%]: ','HorizontalAlignment','left','FontSize',40,'Units','normalized','Position',[0.1 0.5 0.8 0.2],'BackgroundColor','w');
            Screen.successRate = uicontrol('Parent',Screen.SubPanText,'Style','text','String','0','FontSize',40,'Units','normalized','Position',[0.4 0.45 0.3 0.1],'BackgroundColor','w');
            % Create main figure plot, labels and limits
            % Background
            Screen.axesSubject = subplot(1,2,1,'Parent',Screen.SubPanPlot);
            hold on;
            fill([0.502 1.5 1.5 0.502],[boundsBack(1) boundsBack(1) boundsBack(2) boundsBack(2)]*backMax,[0.9 0.9 0.9],'EdgeColor','none');
            Screen.barBack = bar(1,0.02*backMax,0.8,'g');
            % Set correct x/y-label and -limits
            ylim([0 0.15*backMax])
            xlim([0.5 1.5])
            set(Screen.axesSubject,'YGrid','on')
            set(Screen.axesSubject,'XTick',[],'YTickLabels',{})
            xlabel('Muscle Activity','FontSize',20)
            set(gca,'FontSize',25);
            % Reflexes
            Screen.axesSubject = subplot(1,2,2,'Parent',Screen.SubPanPlot);
            hold on;
            fill([0.502 1.5 1.5 0.502],[boundsReflex(1) boundsReflex(1) boundsReflex(2) boundsReflex(2)],[0.9 0.9 0.9],'EdgeColor','none');
            fill([0.502 1.5 1.5 0.502],[M1Baseline*0.98 M1Baseline*0.98 M1Baseline*1.02 M1Baseline*1.02],'b','EdgeColor','none');
            Screen.barReflex = bar(1,0,0.8,'g');
            % Set correct x/y-label and -limits
            ylim([0 2*M1Baseline])
            xlim([0.5 1.5])
            set(Screen.axesSubject,'YGrid','on')
            set(Screen.axesSubject,'XTick',[],'YTickLabels',{})
            xlabel('Reflex Activity','FontSize',20)
            set(gca,'FontSize',25);
            
            varargout = {Screen};
        elseif (strcmp(varargin(1),'updateBackground'))
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            % Update data and color
            set(Screen.barBack,'ydata',data(1));
            if (data(2))
                set(Screen.barBack,'FaceColor','g');
            else
                set(Screen.barBack,'FaceColor','r');
            end

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        elseif (strcmp(varargin(1),'updateResponse'))
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            % Update data and color
            set(Screen.barReflex,'ydata',data(1));
            if (data(2))
                set(Screen.barReflex,'FaceColor','g');
            else
                set(Screen.barReflex,'FaceColor','r');
            end
            % Update trial counter & success rate
            Screen.trialCounter = Screen.trialCounter + 1;
            set(Screen.trialCount,'String',num2str(Screen.trialCounter));
            set(Screen.successRate,'String',num2str(data(3),3));

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        end
    end
end