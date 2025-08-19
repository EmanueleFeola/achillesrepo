function [varargout] = taskScreen(varargin)
%taskScreen Subject biofeedback screen for H-reflex stimulus test
%   The subject/researcher are provided with feedback on EMG measured
%   directly after electrical stimulation to elicit the H-reflex.
%
%	SYNTAX
%   [Screen] = taskScreen('initialize',TrialSettings,StimEnablerObj)
%   [Screen] = taskScreen('update',Screen,data)
%   taskScreen('close',Screen)
%
%	INPUTS
%	TrialSettings  = All settings used for current trial in AchillesGUI (struct)
%   StimEnablerObj = Object to enable/disable stimulation (StimEnabler Object)
%   Screen         = Handles and values of all variables of biofeedback screen (struct)
%   data           = New data matrix for biofeedback (agonist, antagonist) (Mx2 double)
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
            StimEnablerObj = varargin{3};
            
            % Subject Screen
            Screen.SubjectFig = figure('MenuBar','none','Name','BioFeedback','NumberTitle','off','Color',[1 1 1],'Units','normalized');
            % Place screen on second monitor
            set(0,'Units','normalized');
            monPos = get(0,'MonitorPositions');
            % Select correct method of placing screen position depending on computer used
            set(Screen.SubjectFig,'Position',monPos(2,:));

            % Create main figure panels
            Screen.SubPanControl = uipanel('Position',[0 0 0.2 1],'BackgroundColor','w');
            Screen.SubPanText    = uipanel('Position',[0.8 0 0.2 1],'BackgroundColor','w');
            Screen.SubPanPlot    = uipanel('Position',[0.2 0.15 0.6 0.7],'BackgroundColor','w');
            % Create static/dynamic text
            uicontrol('Parent',Screen.SubPanText,'Style','text','String','Trials Completed: ','HorizontalAlignment','left','FontSize',40,'Units','normalized','Position',[0.1 0.75 0.8 0.2],'BackgroundColor','w');
            Screen.trialCounter = 0;
            Screen.trialCount = uicontrol('Parent',Screen.SubPanText,'Style','text','String',num2str(Screen.trialCounter),'FontSize',40,'Units','normalized','Position',[0.4 0.7 0.2 0.1],'BackgroundColor','w');
            % Create start/stop buttons
            Screen.startStim = uicontrol('Parent',Screen.SubPanControl,'Style','pushbutton','String','Start','Units','normalized','Position',[0 0.9 1 0.1],...
                'Callback',{@StimEnablerObj.fcnEnable});
            Screen.stopStim = uicontrol('Parent',Screen.SubPanControl,'Style','pushbutton','String','Stop','Units','normalized','Position',[0 0.8 1 0.1],...
                'Callback',{@StimEnablerObj.fcnDisable});
            
            % Time axis plot
            Screen.t = (floor(TrialSettings.reflexWindow(1)*TrialSettings.fsEMG):ceil(TrialSettings.reflexWindow(2)*TrialSettings.fsEMG))'/TrialSettings.fsEMG;
            % Create agonist figure plot, labels and limits
            Screen.axesAgonist = subplot(2,1,1,'Parent',Screen.SubPanPlot);
            hold on;
            Screen.plotAgonist = plot(Screen.t,zeros(size(Screen.t)));
            xlim(TrialSettings.reflexWindow)
            title('Agonist')
            xlabel('Time [s]')
            ylabel('EMG [\muV]','FontSize',20)
            set(gca,'FontSize',25);
            
            % Create antagonist figure plot, labels and limits
            Screen.axesAntagonist = subplot(2,1,2,'Parent',Screen.SubPanPlot);
            hold on;
            Screen.plotAntagonist = plot(Screen.t,zeros(size(Screen.t)));
            % Set correct x/y-label and -limits
            xlim(TrialSettings.reflexWindow)
            title('Antagonist')
            xlabel('Time [s]')
            ylabel('EMG [\muV]','FontSize',20)
            set(gca,'FontSize',25);
            
            varargout = {Screen};
        elseif strcmp(varargin(1),'update')
            % Update already exisiting lines with new data
            % Get function inputs
            Screen = varargin{2};
            data = varargin{3};
            
            % Update data
            set(Screen.plotAgonist,'ydata',data(:,1));
            set(Screen.plotAntagonist,'ydata',data(:,2));
            % Update trial counter
            Screen.trialCounter = Screen.trialCounter + 1;
            set(Screen.trialCount,'String',num2str(Screen.trialCounter));

            % Update figure windows and process any pending callbacks
            drawnow;

            varargout = {Screen};
        end
    end
end