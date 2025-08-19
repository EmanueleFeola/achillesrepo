function [varargout] = taskScreen(varargin)
%taskScreen Subject biofeedback screen for background EMG task and H-reflex stimulus
%   The subject is provided with a bar graph of the current background
%   activity as well as a target window. Both subject/researcher are
%   provided with feedback on EMG measured directly after electrical
%   stimulation to elicit the H-reflex.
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
            emgMVC = SessionSettings.AcrossSession.MVC;
            boundsBack = TrialSettings.boundsBackSol;
            backEMG = 0.02*emgMVC; % Fake data to initialize
            Screen.stimIntensities = TrialSettings.stimIntensities;
            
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
            uicontrol('Parent',Screen.SubPanText,'Style','text','String','Stim. Intensity: ','HorizontalAlignment','left','FontSize',40,'Units','normalized','Position',[0.1 0.5 0.8 0.2],'BackgroundColor','w');
            Screen.stimIntensity = uicontrol('Parent',Screen.SubPanText,'Style','text','String',num2str(Screen.stimIntensities(1)),'FontSize',40,'Units','normalized','Position',[0.4 0.45 0.2 0.1],'BackgroundColor','w');
            % Create backround activity figure plot, labels and limits
            Screen.axesSubject = subplot(2,2,[1 3],'Parent',Screen.SubPanPlot);
            hold on;
            fill([0.502 1.5 1.5 0.502],[boundsBack(1) boundsBack(1) boundsBack(2) boundsBack(2)]*emgMVC,[0.9 0.9 0.9],'EdgeColor','none');
            Screen.barBack = bar(1,backEMG,0.8,'g');
            % Set correct x/y-label and -limits
            ylim([0 0.15*emgMVC])
            xlim([0.5 1.5])
            set(Screen.axesSubject,'YGrid','on')
            set(Screen.axesSubject,'XTick',[],'YTickLabels',{})
            xlabel('Muscle Activity','FontSize',20)
            set(gca,'FontSize',25);
            
            % Time axis plot
            Screen.t = (floor(TrialSettings.reflexWindow(1)*TrialSettings.fsEMG):ceil(TrialSettings.reflexWindow(2)*TrialSettings.fsEMG))'/TrialSettings.fsEMG;
            % Create agonist figure plot, labels and limits
            Screen.axesAgonist = subplot(2,2,2,'Parent',Screen.SubPanPlot);
            hold on;
            Screen.plotAgonist = plot(Screen.t,zeros(size(Screen.t)));
            xlim(TrialSettings.reflexWindow)
            title('Agonist')
            xlabel('Time [s]')
            ylabel('EMG [\muV]','FontSize',20)
            set(gca,'FontSize',25);
            
            % Create antagonist figure plot, labels and limits
            Screen.axesAntagonist = subplot(2,2,4,'Parent',Screen.SubPanPlot);
            hold on;
            Screen.plotAntagonist = plot(Screen.t,zeros(size(Screen.t)));
            % Set correct x/y-label and -limits
            xlim(TrialSettings.reflexWindow)
            title('Antagonist')
            xlabel('Time [s]')
            ylabel('EMG [\muV]','FontSize',20)
            set(gca,'FontSize',25);
            
            varargout = {Screen};
        elseif strcmp(varargin(1),'updateBackground')
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            set(Screen.barBack,'ydata',data(1));
            if (data(2))
                set(Screen.barBack,'FaceColor','g');
            else
                set(Screen.barBack,'FaceColor','r');
            end

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        elseif strcmp(varargin(1),'updateResponse')
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            % Update data
            set(Screen.plotAgonist,'ydata',data(:,1));
            set(Screen.plotAntagonist,'ydata',data(:,2));
            % Update trial counter and (personalized) stimulation intensity
            Screen.trialCounter = Screen.trialCounter + 1;
            set(Screen.trialCount,'String',num2str(Screen.trialCounter));
            if (Screen.trialCounter + 1 <= numel(Screen.stimIntensities))
                set(Screen.stimIntensity,'String',num2str(Screen.stimIntensities(Screen.trialCounter + 1)))
            end

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        end
    end
end