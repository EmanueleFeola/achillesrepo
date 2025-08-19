function [varargout] = taskScreen(varargin)
%taskScreen Subject biofeedback screen for online estimation of stiffness
%   The subject can be provided with direct online feedback over the
%   intrinsic stiffness or reflexive activity paramters. This feedback is
%   provided on a 2D screen with torque on the y-axis and one of the system
%   identification parameters on the x-axis. Moreover, the feedback screen
%   includes a torque target at either 0 or -5Nm and the option to switch
%   between these targets. 
%
%   The experiment leader is provided with a 2D screen similar to the
%   subject screen or another 2D screen with reflexive torque on the x-axis
%   and intrinsic stiffness on the y-axis. After a 60s hold period the
%   average identified parameters are displayed on both subject and leader
%   screens. The specific configurations of both screens are selected by
%   the user via the TrialSettings input.
%
%	SYNTAX
%   [Screen] = taskScreen('initialize',TrialSettings)
%   [Screen] = taskScreen('editTarget',Screen,newTarget)
%   [Screen] = taskScreen('addState',TrialSettings,Screen,newState)
%   [Screen] = taskScreen('update',TrialSettings,Screen,data,newTime)
%   taskScreen('close',Screen)
%
%	INPUTS
%	TrialSettings = All settings used for current trial in AchillesGUI (struct)
%   Screen        = Handles and values of all variables of biofeedback screen (struct)
%   newTarget     = Torque target (0 or -5Nm) (int)
%   newState      = New state with averages of last hold period (torque, 
%                   intrinsic stiffness, reflexive activity) (3x1 double)
%   data          = New data matrix for biofeedback (filtered torque,
%                   intrinsic stiffness, reflexive activity) (Mx3 double)
%   newTime       = Time of hold period (double)
%
%   OUTPUT
%   Screen = Handles and values of all variables of biofeedback screen (struct)

    if (nargin == 2)
        if (strcmp(varargin(1),'close'))
            % Close the subject screen and experiment leader screens
            % Get function inputs
            Screen = varargin{2};
            
            % Close screens
            close(Screen.SubjectFig);
            if (isfield(Screen,'LeaderFig'))
                close(Screen.LeaderFig);
            end
            varargout = {};
        elseif (strcmp(varargin(1),'initialize'))
            % Initialize the biofeedback screen and pass structure with handles
            %   and values to user to be used for all remaining function calls.
            % Get function inputs
            TrialSettings = varargin{2};
            % Create plot buffer
            Screen.nSecData = 6;
            Screen.plotBuffer = zeros(2048*Screen.nSecData,3); % torque, intrisic & reflexive stiffness

            % Subject Screen
            Screen.SubjectFig = figure('MenuBar','none','Name','BioFeedback','NumberTitle','off','Color',[1 1 1],'Units','normalized');
            % Place screen on second monitor
            set(0,'Units','normalized');
            monPos = get(0,'MonitorPositions');
            % Select correct method of placing screen position depending on computer used
            set(Screen.SubjectFig,'Position',monPos(2,:));
            % Create main figure panels
            Screen.SubPanText = uipanel('Position',[0 0 0.2 1],'BackgroundColor','w');
            Screen.SubPanPlot = uipanel('Position',[0.2 0 0.6 1],'BackgroundColor','w');
            % Create static/dynamic text
            uicontrol('Parent',Screen.SubPanText,'Style','text','String','Hold Time: ','FontSize',40,'Units','normalized','Position',[0 0.9 0.8 0.1],'BackgroundColor','w');
            Screen.holdTime = uicontrol('Parent',Screen.SubPanText,'Style','text','String','60','FontSize',40,'Units','normalized','Position',[0.8 0.9 0.2 0.1],'BackgroundColor','w');
            % Create main figure plot, labels and limits
            Screen.axesSubject = subplot(1,1,1,'Parent',Screen.SubPanPlot);
            hold on; grid on;
            % Create line plot with extra marker for final (latest) data point, all zeros
            Screen.plotDynamic = plot(Screen.plotBuffer(:,1),Screen.plotBuffer(:,1),'LineWidth',2,'Color',[0 0.4470 0.7410]);
            Screen.plotHead = plot(Screen.plotBuffer(end,1),Screen.plotBuffer(end,1),'.','MarkerSize',24,'Color',[0 0.4470 0.7410]);
            % Generate remainder of the screen depending on trial settings
            % 2D screen including torque on y-axis and either intrinsic or reflexive feedback on the x-axis
            if (regexp(TrialSettings.subjectScreen,'Reflexive'))
                xlabel('Reflexive Gain [Nm/rad/s]','FontSize',25);
                % Larger reflexive range in session 1 (with co-contraction) than later sessions
                if (TrialSettings.Session == 1)
                    xlim([0 25]);
                else
                    xlim([0 15]);
                end
            elseif (regexp(TrialSettings.subjectScreen,'Intrinsic'))
                xlabel('Intrinsic Stiffness [Nm/rad]','FontSize',25);
                xlim([0 250]);
            end
            ylabel('Torque [Nm]','FontSize',25);
            % Set larger torque target amplitude for session 1 as co-contraction is allowed
            if (TrialSettings.Session == 1)
                ylim([-8 3]);
            else
                ylim([-3 3]);
            end
            % Display upper and lower bound of torque target on screen
            Screen.targetUp = plot([-100,1000],[1 1],'LineWidth',2,'Color',[0.8500 0.3250 0.0980]);
            Screen.targetLow = plot([-100,1000],[-1 -1],'LineWidth',2,'Color',[0.8500 0.3250 0.0980]);
            set(gca,'FontSize',25);

            % Experiment Leader Screen
            if ((any(regexp(TrialSettings.leaderScreen,'Reflexive','Once')))...
                    && (any(regexp(TrialSettings.leaderScreen,'Intrinsic','Once'))))
                % 2D screen including both reflexive and intrinsic feedback
                % Build screen on first (leader) monitor
                Screen.LeaderFig = figure('MenuBar','none','Name','Experiment Leader Screen','NumberTitle','off','Color',[1 1 1],'Position',[608,100,500,500],'Units','normalized');
                % Create figure plot, labels and limits
                Screen.axesLeader = subplot(1,1,1,'Parent',Screen.LeaderFig);
                hold on; grid on;
                Screen.plotLeader = plot(Screen.plotBuffer(:,1),Screen.plotBuffer(:,1),'LineWidth',2,'Color',[0 0.4470 0.7410]);
                % Note negative limits such that leader can always see current state, also during transient periods
                xlabel('Reflexive Stiffness [Nm/rad/s]');
                xlim([-10 40]);
                ylabel('Intrinsic Stiffness [Nm/rad]');
                ylim([-50 400]);
            end
            varargout = {Screen};
        end
    elseif (nargin == 3)
        if (strcmp(varargin(1),'editTarget'))
            % Edit the torque target to either 0 or -5Nm
            % Get function inputs
            Screen = varargin{2};
            newTarget = varargin{3};

            % Set new y-axis data for both upper and lower bound of target
            set(Screen.targetUp,'YData',[newTarget+1 newTarget+1]);
            set(Screen.targetLow,'YData',[newTarget-1 newTarget-1]);
            varargout = {Screen};
        end
    elseif (nargin == 4)
        if (strcmp(varargin(1),'addState'))
            % Add new state, results of last 60s hold period, to both subject and experiment leader screen
            % Get function inputs
            TrialSettings = varargin{2};
            Screen = varargin{3};
            newState = varargin{4};

            % Generate color either red or blue depending on average torque
            r = 0; g = 0; b = 0; %#ok<NASGU>
            if (newState(1) > -2.5)
                isZeroTorque = 1;
                r = 1; g = 0; b = 0;
            else
                isZeroTorque = 0;
                r = 0; g = 0; b = 1;
            end

            % Add new torque state to experiment leader screen
            if (isfield(Screen,'LeaderFig'))
                plot(Screen.axesLeader,newState(3),newState(2),'x','Color',[r g b],'MarkerSize',12);
            end

            % For session 1 a line is plotted on the screen, for all other
            % sessions just a marker is placed on the screen
            if (TrialSettings.Session == 1)
                % Plot on top or bottom of screen depending on torque target
                if (isZeroTorque)
                    yPlot = [-2.5 3];
                else
                    yPlot = [-8 -2.5];
                end
            else
                % Plot at average torque
                yPlot = newState(1);
            end
            if (regexp(TrialSettings.subjectScreen,'Reflexive'))
                xPlot = newState(3);
            elseif (regexp(TrialSettings.subjectScreen,'Intrinsic'))
                xPlot = newState(2);
            end
            % Add state depending on trial settings at either reflexive or intrinsic value
            if (TrialSettings.Session == 1)
                plot(Screen.axesSubject,[xPlot xPlot],yPlot,'k--','LineWidth',2);
            else
                plot(Screen.axesSubject,xPlot,yPlot,'ko','MarkerSize',16);
            end
            varargout = {Screen};
        end
    elseif (nargin == 5)
        if strcmp(varargin(1),'update')
            % Update already exisiting lines, markers and strings with new data
            % Get function inputs
            TrialSettings = varargin{2};
            Screen = varargin{3};
            data = varargin{4};
            newTime = varargin{5};
            if (~isempty(newTime))
                % Update hold time, if given as non-empty input
                set(Screen.holdTime,'String',num2str(newTime));
            end
            % Update local matrix used for plotting (remove as much data as is
            % added from the flush)
            Screen.plotBuffer = [Screen.plotBuffer((size(data,1)+1):end,:); data];

            % For negative data points present a marker at x=0 to keep torque
            % visualized to subject
            if (Screen.plotBuffer(end,2) < 0)
                plotHeadIntrinsic = 0;
            else
                plotHeadIntrinsic = Screen.plotBuffer(end,2);
            end
            if (Screen.plotBuffer(end,3) < 0)
                plotHeadReflexive = 0;
            else
                plotHeadReflexive = Screen.plotBuffer(end,3);
            end
            % Update all signals within monitor one-by-one and set all markers
            if (regexp(TrialSettings.subjectScreen,'Reflexive'))
                set(Screen.plotDynamic,'XData',Screen.plotBuffer(:,3),'YData',Screen.plotBuffer(:,1));
                set(Screen.plotHead,'XData',plotHeadReflexive,'YData',Screen.plotBuffer(end,1));
            elseif (regexp(TrialSettings.subjectScreen,'Intrinsic'))
                set(Screen.plotDynamic,'XData',Screen.plotBuffer(:,2),'YData',Screen.plotBuffer(:,1));
                set(Screen.plotHead,'XData',plotHeadIntrinsic,'YData',Screen.plotBuffer(end,1));
            end
            if (isfield(Screen,'LeaderFig'))
                set(Screen.plotLeader,'XData',Screen.plotBuffer(:,3),'YData',Screen.plotBuffer(:,2));
            end
            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        end
    end
end