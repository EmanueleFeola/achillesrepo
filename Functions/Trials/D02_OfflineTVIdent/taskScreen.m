function [varargout] = taskScreen(varargin)
%taskScreen Subject biofeedback screen for position/torque tasks
%   The subject is provided with a short time history of either measured 
%   position or torque (depending on task) together with a target value. 
%   Subjects perform the task better/easier when the target value has some 
%   preview, e.g. target values over next second are already visible.
%
%	SYNTAX
%   [Screen] = taskScreen('initialize',TrialSettings)
%   [Screen] = taskScreen('update',Screen,data)
%   taskScreen('close',Screen)
%
%	INPUTS
%	TrialSettings = All settings used for current trial in AchillesGUI (struct)
%   Screen        = Handles and values of all variables of biofeedback screen (struct)
%   data          = New data matrix for biofeedback (measured, target) (Mx2 double)
%
%   OUTPUT
%   Screen = Handles and values of all variables of biofeedback screen (struct)

    % Get global variable
    global Get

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
            % Create plot buffer
            Screen.nSecData = 4;
            Screen.taskBuffer = zeros(2048*Screen.nSecData,1);
            Screen.targetBuffer = zeros(2048*(Screen.nSecData+1),1);

            % Subject Screen
            Screen.SubjectFig = figure('MenuBar','none','Name','BioFeedback','NumberTitle','off','Color',[1 1 1],'Units','normalized');
            % Place screen on second monitor
            set(0,'Units','normalized');
            monPos = get(0,'MonitorPositions');
            % Select correct method of placing screen position depending on computer used
            set(Screen.SubjectFig,'Position',monPos(2,:));

            % Create main figure panels
            Screen.SubPanPlot = uipanel('Position',[0.2 0 0.6 1],'BackgroundColor','w');
            % Create main figure plot, labels and limits
            Screen.axesSubject = subplot(1,1,1,'Parent',Screen.SubPanPlot);
            hold on;
            Screen.plotTask = plot((0:2048*Screen.nSecData-1)/2048,Screen.taskBuffer,'LineWidth',2,'Color',[0 0.4470 0.7410]);
            Screen.plotTarget = plot((0:2048*(Screen.nSecData+1)-1)/2048,Screen.targetBuffer,'LineWidth',2,'Color',[0.8500 0.3250 0.0980]);
            % Set correct y-label and -limits depending on task
            if (strcmp(TrialSettings.task,'Torque'))
                ylabel('Torque [Nm]','FontSize',25);
                ylim([-30,30]);
            elseif (strcmp(TrialSettings.task,'Position'))
                ylabel('Position [rad]','FontSize',25);
                workspaceAch = Get('workspace');
                ylim([workspaceAch(1) workspaceAch(2)]);
            end
            xlim([0 5.5]);
            set(gca,'XTick',[]);
            set(gca,'FontSize',25);
            varargout = {Screen};
        end
    elseif (nargin == 3)
        if strcmp(varargin(1),'update')
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            % Update local matrix used for plotting (remove as much data as is
            % added from the flush)
            Screen.taskBuffer = [Screen.taskBuffer((size(data,1)+1):end,:); data(:,1)];
            Screen.targetBuffer = [Screen.targetBuffer((size(data,1)+1):end,:); data(:,2)];

            % Update all signals within monitor one-by-one and set all x-axes
            set(Screen.plotTask,'YData',Screen.taskBuffer);
            set(Screen.plotTarget,'YData',Screen.targetBuffer);

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        end
    end
end