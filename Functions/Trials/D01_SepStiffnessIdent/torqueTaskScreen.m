function [varargout] = torqueTaskScreen(varargin)
%torqueTaskScreen Subject biofeedback screen for torque-only tasks
%   The subject is provided with torque on the y-axis together with a 
%   torque target at desired Nm value. 
%
%	SYNTAX
%   [Screen] = torqueTaskScreen('initialize',TrialSettings)
%   [Screen] = torqueTaskScreen('update',Screen,data)
%   taskScreen('close',Screen)
%
%	INPUTS
%	TrialSettings = All settings used for current trial in AchillesGUI (struct)
%   Screen        = Handles and values of all variables of biofeedback screen (struct)
%   data          = New data matrix for biofeedback (measured, target) (Mx2 double)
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
        elseif (strcmp(varargin(1),'initialize'))
            % Initialize the biofeedback screen and pass structure with handles
            %   and values to user to be used for all remaining function calls.
            % Get function inputs
            TrialSettings = varargin{2};
            
            % Subject Screen
            Screen.SubjectFig = figure('MenuBar','none','Name','BioFeedback','NumberTitle','off','Color',[1 1 1],'Units','normalized');
            % Place screen on second monitor
            set(0,'Units','normalized');
            monPos = get(0,'MonitorPositions');
            % Select correct method of placing screen position depending on computer used
            set(Screen.SubjectFig,'Position',monPos(2,:));

            % Create main figure panels
            Screen.SubPanPlot = uipanel('Position',[0.3 0 0.4 1],'BackgroundColor','w');
            % Create main figure plot, labels and limits
            Screen.axesSubject = subplot(1,1,1,'Parent',Screen.SubPanPlot);
            hold on;
            % Create main figure plot, labels and limits
            Screen.barBack = bar(1,-1,0.8);
            % Set correct y-label and -limits depending on task
            ylabel('Torque [Nm]','FontSize',25);
            ylim([min(TrialSettings.torqueTarget*1.5,-1) max(TrialSettings.torqueTarget*1.5,1)]);
            xlim([0.5 1.5]);
            set(gca,'XTick',[]);
            % Display upper and lower bound of torque target on screen
            Screen.targetUp = plot([-0,2],[TrialSettings.torqueTarget+0.5 TrialSettings.torqueTarget+0.5],'LineWidth',2,'Color',[0.8500 0.3250 0.0980]);
            Screen.targetLow = plot([0,2],[TrialSettings.torqueTarget-0.5 TrialSettings.torqueTarget-0.5],'LineWidth',2,'Color',[0.8500 0.3250 0.0980]);
            set(gca,'FontSize',25);
            
            varargout = {Screen};
        end
    elseif (nargin == 3)
        if strcmp(varargin(1),'update')
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            % Update torque bar
            set(Screen.barBack,'ydata',data(1));

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        end
    end
end