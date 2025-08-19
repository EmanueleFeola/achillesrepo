classdef AxesGroup < AchillesGUI.HiddenHandle
%AxesGroup Class to create array of axes for signal plotting
% Class to create array of axes to display selected signals in (multiple)
% subplot(s). The signals to be displayed can be either static or regularly
% updated to show a 'live' plot. The class automates the x- and y-labels as
% well as any legends required.
%
%AxesGroup Properties:
%  Axes          - Main axes array used for visualization
%  currentAxis   - Current axis selected
%  DisplayStruct - Information about protocol or trial used for display
%  indexAch      - Indices of Achilles source library used
%  indexEMG      - Indices of EMG source library used
%  indexProcess  - Indices of processed source library used
%  Lines         - Array containing all lines plotted (corresponding to columns in plot buffer)
%  Parent        - Graphical parent
%  plotBuffer    - Cell array containing Y-data to be displayed
%  Protocol      - Information about protocol and its trials
%  SignalMonitor - AchillesGUI.SignalMonitor subclass parent
%  SubStruct     - Intermediate info-structure level, between protocol and library
%  subStructName - Name of the intermediate info-structure level
%
%AxesGroup Public Methods:
%  fcnDisplay           - Draws/Refreshes visualization of static parts of axes group
%  fcnDisplayVisibility - Switches visibility of axes group on/off
%  fcnDrawAxes          - Draws the number of axes provided by the user
%  fcnDrawLines         - Draws visualization of dynamic parts of axes group
%  fcnSelectAxis        - Selects clicked axis as current axis
%  fcnUpdateLines       - Refreshes visualization of dynamic parts of axes group

    properties
        % Information about protocol and its trials
        Protocol
    end
    properties (SetAccess = protected)
        % Main axes array used for visualization
        Axes
        % Current axes selected
        currentAxis
        % Information about protocol or trial used for display
        DisplayStruct
        % Indices of Achilles source library used
        indexAch
        % Indices of EMG source library used
        indexEMG
        % Indices of processed source library used
        indexProcess
        % Array containing all lines plotted (corresponding to columns in plot buffer)
        Lines
        % Graphical parent
        Parent
        % Cell array containing Y-data to be displayed
        plotBuffer
        % <a href="matlab: doc('AchillesGUI.SignalMonitor')">AchillesGUI.SignalMonitor</a> subclass parent
        SignalMonitor
        % Intermediate info-structure level, between protocol and library
        SubStruct
        % Name of the intermediate info-structure level
        subStructName
    end
    properties (Dependent)
        % Sampling time of Achilles
        fsAch
        % Sampling time of EMG
        fsEMG
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = AxesGroup(Parent,SignalMonitor,subStructName)
            % Constructor AxesGroup class
            %
            %  SYNTAX
            %  [obj] = AxesGroup(Parent,SignalMonitor,subStructName)
            %
            %  INPUT
            %  Parent        = Graphical parent (UIPanel Object)
            %  SignalMonitor = SignalMonitor parent (AchillesGUI.SignalMonitor subclass Object)
            %  subStructName = Name of the intermediate info-structure level (string)
            %
            %  OUTPUT
            %  obj = AxesGroup Object
            
            % Store handle to figure and SignalMonitor parent in object
            obj.Parent = Parent;
            obj.SignalMonitor = SignalMonitor;
            % Store sub-structure name to be used
            obj.subStructName = subStructName;
        end
        
        %%% GET/SET METHODS %%%
        function set.Protocol(obj,Protocol)
            obj.Protocol = Protocol;
            % Also update the information structure used for display
            fcnUpdateDisplayStruct(obj);
        end
        
        function [fsAch] = get.fsAch(obj)
            % Select info from display-level if known, otherwise retrieve from trial-level
            if (isfield(obj.SubStruct,'fsAch'))
                fsAch = obj.SubStruct.fsAch;
            else
                trialSelected = obj.SignalMonitor.trialSelected;
                fsAch = obj.SubStruct.TrialSettings{trialSelected(1),trialSelected(2)}.fsAch;
            end
        end
        function [fsEMG] = get.fsEMG(obj)
            % Select info from display-level if known, otherwise retrieve from trial-level
            if (isfield(obj.SubStruct,'fsEMG'))
                fsEMG = obj.SubStruct.fsEMG;
            else
                trialSelected = obj.SignalMonitor.trialSelected;
                fsEMG = obj.SubStruct.TrialSettings{trialSelected(1),trialSelected(2)}.fsEMG;
            end
        end
        
        %%% ORDINARY METHODS %%%         
        function fcnDisplay(obj)
            % Refreshes visualization of static parts of axes group
            %
            %  SYNTAX
            %  fcnDisplay(obj)
            %  obj.fcnDisplay()
            
            % Reset plot axes and clear all related object properties
            obj.fcnResetAxes();
            if (~isempty(obj.DisplayStruct))
                % Allocate libraries used to build y-labels & legends
                unitLibrary = cell(obj.DisplayStruct.nAxes,1);
                nameLibrary = cell(obj.DisplayStruct.nAxes,1);
                if (~isempty(obj.DisplayStruct.EMGLibrary))
                    % Build the y-label & legend libraries
                    [nameLibrary,unitLibrary] = fcnBuildAxesLibrary(obj,'EMGLibrary',nameLibrary,unitLibrary);
                end
                if (~isempty(obj.DisplayStruct.AchLibrary))
                    % Build the y-label & legend libraries
                    [nameLibrary,unitLibrary] = fcnBuildAxesLibrary(obj,'AchLibrary',nameLibrary,unitLibrary);
                end
                if (~isempty(obj.DisplayStruct.ProcessLibrary))
                    % Get which indices of the data matrix are used within the signal monitor
                    obj.indexProcess = (1:size(obj.DisplayStruct.ProcessLibrary,1))';
                    % Build the y-label & legend libraries
                    [nameLibrary,unitLibrary] = fcnBuildAxesLibrary(obj,'ProcessLibrary',nameLibrary,unitLibrary);
                end
                for ii = 1:obj.DisplayStruct.nAxes
                    if (~isempty(nameLibrary{ii}))
                        if (size(nameLibrary{ii},1) == 1)
                            % Single signal in axes is displayed on y-label
                            ylabel(obj.Axes(ii),strcat(nameLibrary{ii},{' '},unitLibrary{ii}));
                            legend(obj.Axes(ii),'off');
                        elseif (size(nameLibrary{ii},1) > 1)
                            if (numel(unique(unitLibrary{ii})) == 1)
                                % Unique unit is displayed on y-label, signals are given in legend
                                ylabel(obj.Axes(ii),['Response ' unitLibrary{ii}{1}]);
                                legend(obj.Axes(ii),nameLibrary{ii});
                            else
                                % Signals and corresponding units are given in legend
                                ylabel(obj.Axes(ii),'Response');
                                legend(obj.Axes(ii),strcat(nameLibrary{ii},{' '},unitLibrary{ii}));
                            end
                        end
                    end
                    if (ii == obj.DisplayStruct.nAxes)
                        % X-axis properties are set for bottom axis only
                        xlabel(obj.Axes(obj.DisplayStruct.nAxes),'Time [s]');
                        if (isnumeric(obj.DisplayStruct.nSecs))
                            % Provide global x-limits corresponding to
                            % number of seconds to be shown
                            xlim(obj.Axes(ii),[0 obj.DisplayStruct.nSecs])
                        end
                    else
                        set(obj.Axes(ii),'XTick',[]);
                    end
                end
                if (~obj.SignalMonitor.isOffline)
                    if (~isempty(obj.DisplayStruct.EMGLibrary))
                        % Get which indices of the data matrix are used within the signal monitor
                        % Note, the data matrix depends on the main EMG
                        % library, not the library within the signal monitor
                        if (isfield(obj.SubStruct,'EMGLibrary'))
                            [~,obj.indexEMG] = ismember(obj.DisplayStruct.EMGLibrary(:,1),obj.SubStruct.EMGLibrary(:,1));
                        else
                            trialSelected = obj.SignalMonitor.trialSelected;
                            [~,obj.indexEMG] = ismember(obj.DisplayStruct.EMGLibrary(:,1),obj.SubStruct.TrialSettings{trialSelected(1),trialSelected(2)}.EMGLibrary(:,1));                        
                        end
                    end
                    if (~isempty(obj.DisplayStruct.AchLibrary))
                        if (isa(obj.SignalMonitor,'AchillesGUI.LiveSignalMonitor'))
                            % Get which indices of the data matrix are used within the signal monitor
                            % Note, the data matrix depends on the combination of
                            % Online and Achilles libraries in the signal monitor
                            if (~isempty(obj.SubStruct.AchOnlineLibrary))
                                [memberIdx,~] = ismember(obj.DisplayStruct.AchLibrary(:,1),obj.SubStruct.AchOnlineLibrary(:,1));
                                flushLibrary = [obj.SubStruct.AchOnlineLibrary(:,1); obj.DisplayStruct.AchLibrary(~memberIdx,1)];
                            else
                                flushLibrary = obj.DisplayStruct.AchLibrary(:,1);
                            end
                            [~,obj.indexAch] = ismember(obj.DisplayStruct.AchLibrary(:,1),flushLibrary);
                        elseif (isa(obj.SignalMonitor,'AchillesGUI.PostSignalMonitor'))
                            % Note, the data matrix depends on the main Achilles 
                            % library, not the library within the signal monitor
                            [~,obj.indexAch] = ismember(obj.DisplayStruct.AchLibrary(:,1),obj.SubStruct.AchLibrary(:,1));
                        end
                    end
                    if (isa(obj.SignalMonitor,'AchillesGUI.LiveSignalMonitor'))
                        % Build special x-axis for visualization purposes, use
                        % low-level controls to reduce computational time
                        % Time vector used for x-axis for EMG and
                        % Achilles-based signals, are not updated during run
                        tEMG = (0:(2048/obj.fsEMG):(2048*obj.DisplayStruct.nSecs-1))';
                        tAch = (0:(2048/obj.fsAch):(2048*obj.DisplayStruct.nSecs-1))';
                        % Determine wheter lines in plots are of EMG or Achilles origin
                        idxEMG = (1:numel(obj.indexEMG))';
                        idxAch = ((1:numel(obj.indexAch))+numel(obj.indexEMG))';
                        for ii = 1:numel(obj.indexProcess)
                            % Origin of processed signals is in library explicitly
                            if (strcmp(obj.DisplayStruct.ProcessLibrary{ii,7},'EMG'))
                                idxEMG = [idxEMG; numel(obj.indexEMG)+numel(obj.indexAch)+ii]; %#ok<AGROW>
                            elseif (strcmp(obj.DisplayStruct.ProcessLibrary{ii,7},'Achilles'))
                                idxAch = [idxAch; numel(obj.indexEMG)+numel(obj.indexAch)+ii]; %#ok<AGROW>
                            end
                        end
                        % Allocate space in plot buffer
                        obj.plotBuffer = cell(numel(obj.Lines,1));
                        for ii = 1:numel(obj.Lines)
                            % Build plot buffer and draw all lines with zero vectors
                            if (any(ii == idxEMG))
                                obj.plotBuffer{ii} = NaN(size(tEMG));
                                set(obj.Lines(ii),'XData',tEMG,'YData',obj.plotBuffer{ii});
                            elseif (any(ii == idxAch))
                                obj.plotBuffer{ii} = NaN(size(tAch));
                                set(obj.Lines(ii),'XData',tAch,'YData',obj.plotBuffer{ii});
                            end
                        end
                        for ii = 1:obj.DisplayStruct.nAxes
                            % Set proper x-limits for all axes
                            xlim(obj.Axes(ii),[0 (2048*obj.DisplayStruct.nSecs)]);
                            if (ii == obj.DisplayStruct.nAxes)
                                % X-axis properties for bottom axis also use
                                % ticks and labels. Ticks are on multiples of
                                % 2048, their labels in seconds. Only the
                                % labels will be updated on the fly!
                                set(obj.Axes(ii),'XTick',0:2048:(2048*obj.DisplayStruct.nSecs-1));
                                set(obj.Axes(ii),'XTickLabel',-obj.DisplayStruct.nSecs:(-1/2048));
                            end
                        end
                    elseif (isa(obj.SignalMonitor,'AchillesGUI.PostSignalMonitor'))
                        if ((~isempty(obj.SignalMonitor.EMGData))...
                                || (~isempty(obj.SignalMonitor.AchData))...
                                || (~isempty(obj.SignalMonitor.ProcessData)))
                            % Call method of axes group to execute update,
                            % for post-trial monitor in online mode.
                            % Additional check to see if data matrices are
                            % already stored.
                            obj.fcnDrawLines(obj.SignalMonitor.EMGData,obj.SignalMonitor.AchData,obj.SignalMonitor.ProcessData);
                        end
                    end
                end
            end
            
            function [nameLibrary,unitLibrary] = fcnBuildAxesLibrary(obj,libraryName,nameLibrary,unitLibrary)
                % Builds the y-label & legend libraries
                %
                %  SYNTAX
                %  [nameLibrary,unitLibrary] = fcnBuildAxesLibrary(obj,libraryName,nameLibrary,unitLibrary)
                %
                %  INPUTS
                %  libraryName = Name of library containing signals to be processed (string)
                %  nameLibrary = Collection of signal names organised per axis (Mx1 cell)
                %  unitLibrary = Collection of signal units organised per axis (Mx1 cell)
                %
                %  OUTPUTS
                %  nameLibrary = Collection of signal names organised per axis (Mx1 cell)
                %  unitLibrary = Collection of signal units organised per axis (Mx1 cell)
                
                for jj = 1:size(obj.DisplayStruct.(libraryName))
                    % Get the axis number on which signal is shown
                    axesNumber = obj.DisplayStruct.(libraryName){jj,5};
                    % Draw mock-line for signal
                    obj.Lines(end+1,1) = plot(obj.Axes(axesNumber),0,0);
                    if (verLessThan('matlab','8.4'))
                        % Manually set a set of 7 line colors (new style)
                        % for old Matlab, newer versions automate this process
                        switch mod(numel(nameLibrary{axesNumber}),7)
                            case 0
                                set(obj.Lines(end),'Color',[0     0.447 0.741]);
                            case 1
                                set(obj.Lines(end),'Color',[0.85  0.325 0.098]);
                            case 2
                                set(obj.Lines(end),'Color',[0.929 0.694 0.125]);
                            case 3
                                set(obj.Lines(end),'Color',[0.494 0.184 0.556]);
                            case 4
                                set(obj.Lines(end),'Color',[0.466 0.674 0.188]);
                            case 5
                                set(obj.Lines(end),'Color',[0.301 0.745 0.933]);
                            case 6
                                set(obj.Lines(end),'Color',[0.635 0.078 0.184]);
                        end
                    end
                    % Store name and unit within correct part of library
                    nameLibrary{axesNumber} = [nameLibrary{axesNumber}; obj.DisplayStruct.(libraryName)(jj,1)];
                    unitLibrary{axesNumber} = [unitLibrary{axesNumber}; {['[' obj.DisplayStruct.(libraryName){jj,2} ']']}];
                end
            end
        end
        
        function fcnDisplayVisibility(obj,isVisible)
            % Switches visibility of axes group on/off
            %
            %  SYNTAX
            %  fcnDisplayVisibility(obj,isVisible)
            %  obj.fcnDisplayVisibility(isVisible)
            %
            %  INPUT
            %  isVisible = True if buttongroup has to be visible (int)
            
            % Enable/Disable tree based on function input
            if (isVisible)
                if (strcmp(get(obj.Axes,'Visible'),'off'))
                    set(obj.Axes,'Visible','on');
                    obj.fcnDisplay();
                end
            else
                if (strcmp(get(obj.Axes,'Visible'),'on'))
                    set(obj.Axes,'Visible','off');
                    for ii = 1:obj.DisplayStruct.nAxes
                        legend(obj.Axes(ii),'hide');
                    end
                end
            end
        end
               
        function fcnDrawAxes(obj)
            % Draws the number of axes provided by the user
            % The function also updates the visualization of the two
            % current/total axes pop-up menu in the signal monitor.
            %
            %  SYNTAX
            %  fcnDrawAxes(obj)
            %  obj.fcnDrawAxes()
            
            % Delete old axes and its property
            delete(obj.Axes);
            if (verLessThan('matlab','8.4'))
                obj.Axes = [];
            else
                obj.Axes = matlab.graphics.axis.Axes.empty;
            end
            
            % Only draw new set of axes, if there is info to display
            if (isempty(obj.DisplayStruct))                
                % Update the total/current axes displayed in pop-up menu
                set(obj.SignalMonitor.ListSelectAxesTotal,'Value',1);
                set(obj.SignalMonitor.ListSelectAxesCurrent,'String',1,'Value',1);
            else
                % Geometrics for button and box placement in axes panel
                distAxes     = 0.03;                                 % space between axes
                yPosAxes     = linspace(0.04,0.93,obj.DisplayStruct.nAxes+1)+distAxes;   % y positions of axes
                heightAxes   = yPosAxes(2) - yPosAxes(1) - distAxes; % height of boxes
                widthAxes    = 0.77;                                 % box width
                xBasePosAxes = 0.18;                                  % x base position

                % Axes array used for visualization of actual monitor signals
                for ii = 1:obj.DisplayStruct.nAxes
                    obj.Axes(ii,1) = axes('Parent',obj.Parent,'Position',[xBasePosAxes yPosAxes(obj.DisplayStruct.nAxes-ii+1) widthAxes heightAxes],...
                        'ButtonDownFcn',{@obj.fcnSelectAxis});
                end
                
                % Update the number of total axes displayed in pop-up menu
                set(obj.SignalMonitor.ListSelectAxesTotal,'Value',obj.DisplayStruct.nAxes);
                set(obj.SignalMonitor.ListSelectAxesCurrent,'String',1:obj.DisplayStruct.nAxes);
                % Select the first axis as current
                obj.fcnSelectAxis(obj.Axes(1));
                % Refreshes visualization of static parts of axes group
                obj.fcnDisplay();
            end
        end
        
        function fcnDrawLines(obj,EMGData,AchData,ProcessData)
            % Draws visualization of dynamic parts of axes group
            % Visualization is based on full data matrices (from thread)
            %
            %  SYNTAX
            %  fcnDrawLines(obj,EMGData,AchData,ProcessData)
            %  obj.fcnDrawLines(EMGData,AchData,ProcessData)
            %
            %  INPUTS
            %  EMGData     = Data matrix with EMG signals (MxN double)
            %  AchData     = Data matrix with Achilles signals (MxN double)
            %  ProcessData = Data matrix with Processed signals (MxN double)
            
            % Initiate time vectors used for x-axes
            if (~isempty(EMGData))
                % Time vector for EMG-based signals
                tEMG = (0:size(EMGData,2)-1)'/(obj.fsEMG);
            end
            if (~isempty(AchData))
                % Time vector for Achilles-based signals
                tAch = (0:size(AchData,1)-1)'/(obj.fsAch);
            end
            % Running counter over all signal origins (EMG/Achilles/Processed)
            ii = 0;
            if (~isempty(obj.indexEMG))
                for jj = obj.indexEMG'
                    % Update running counter
                    ii = ii+1;
                    % Plot the actual line
                    set(obj.Lines(ii),'XData',tEMG,'YData',EMGData(jj,:));
                end
            end
            if (~isempty(obj.indexAch))
                for jj = obj.indexAch'
                    % Update running counter
                    ii = ii+1;
                    % Plot the actual line
                    set(obj.Lines(ii),'XData',tAch,'YData',AchData(:,jj));
                end
            end
            if (~isempty(obj.indexProcess))
                for jj = obj.indexProcess'
                    % Update running counter
                    ii = ii+1;
                    % Plot the actual line
                    if (strcmp(obj.DisplayStruct.ProcessLibrary{jj,7},'EMG'))
                        if (exist('tEMG','var'))
                            % EMG-based signals
                            if (strcmp(obj.DisplayStruct.ProcessLibrary{jj,6},'Constant'))
                                set(obj.Lines(ii),'XData',[tEMG(1) tEMG(end)],'YData',[ProcessData{jj}(1) ProcessData{jj}(1)]);
                            else
                                set(obj.Lines(ii),'XData',tEMG,'YData',ProcessData{jj});
                            end
                        else
                            % Provide explanatory warning message
                            warndlg({'--- WARNING ---',[obj.DisplayStruct.ProcessLibrary{jj,1} ' cannot be visualized as EMG-based signal, no EMG data measured']})
                        end
                    elseif (strcmp(obj.DisplayStruct.ProcessLibrary{jj,7},'Achilles'))
                        if (exist('tAch','var'))
                            % Achilles-based signals
                            if (strcmp(obj.DisplayStruct.ProcessLibrary{jj,6},'Constant'))
                                set(obj.Lines(ii),'XData',[tAch(1) tAch(end)],'YData',[ProcessData{jj}(1) ProcessData{jj}(1)]);
                            else
                                set(obj.Lines(ii),'XData',tAch,'YData',ProcessData{jj});
                            end
                        else
                            % Provide explanatory warning message
                            warndlg({'--- WARNING ---',[obj.DisplayStruct.ProcessLibrary{jj,1} ' cannot be visualized as Achilles-based signal, no Achilles data measured']})
                        end
                    end
                end
            end
            if ((~isempty(obj.DisplayStruct)) && (isnumeric(obj.DisplayStruct.nSecs)))
                % Set x-axis limit to any numeric value provided,
                % non-numeric value indicates that entire plot is shown.
                for ii = 1:obj.DisplayStruct.nAxes
                    xlim(obj.Axes(ii),[0 obj.DisplayStruct.nSecs]);
                end
            end
        end
        
        function fcnSelectAxis(obj,Handle,Event) %#ok<INUSD>
            % Selects clicked axis as current axis
            % The visualization of the signal monitor is updated on 
            % selection.
            %
            %  SYNTAX
            %  fcnSelectAxis(obj,Handle,Event)
            %  obj.fcnSelectAxis(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object or Axes Object)
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (any(Handle == obj.Axes))
                % Check which axis was clicked for callback and store
                obj.currentAxis = find(Handle == obj.Axes);
                % Update visualization in pop-up menu
                set(obj.SignalMonitor.ListSelectAxesCurrent,'Value',obj.currentAxis);
            else
                % For non-empty axes objects, set current value to 
                % requested value via pop-up menu
                if (~isempty(obj.Axes))
                    obj.currentAxis = get(Handle,'Value');
                end
            end
        end
        
        function fcnUpdateLines(obj,flushDataEMG,flushDataAch,flushDataProcess)
            % Refreshes visualization of dynamic parts of axes group
            % Visualization is based on partial data matrices (from flush)
            % Only non-constant processed signals are updated by the
            % function.
            %
            %  SYNTAX
            %  fcnUpdateAxes(obj,flushDataEMG,flushDataAch,flushDataProcess)
            %  obj.fcnUpdateAxes(flushDataEMG,flushDataAch,flushDataProcess)
            %
            %  INPUTS
            %  flushDataEMG     = Data matrix with new EMG signal samples (MxN double)
            %  flushDataAch     = Data matrix with new Achilles signal samples (MxN double)
            %  flushDataProcess = Data matrix with new Processed signal samples (MxN double)
            
            % Running counter over all signal origins (EMG/Achilles/Processed)
            ii = 0;
            if (~isempty(obj.indexEMG))
                for jj = obj.indexEMG'
                    % Update running counter
                    ii = ii+1;
                    % Add new samples from flush to buffer, remove equivalent amount of samples
                    obj.plotBuffer{ii} = [obj.plotBuffer{ii}(size(flushDataEMG,2)+1:end); (flushDataEMG(jj,:))'];
                    % Refresh the actual line plotted
                    set(obj.Lines(ii),'YData',obj.plotBuffer{ii});
                end
            end
            if (~isempty(obj.indexAch))
                for jj = obj.indexAch'
                    % Update running counter
                    ii = ii+1;
                    % Add new samples from flush to buffer, remove equivalent amount of samples
                    obj.plotBuffer{ii} = [obj.plotBuffer{ii}(size(flushDataAch,1)+1:end); flushDataAch(:,jj)];
                    % Refresh the actual line plotted
                    set(obj.Lines(ii),'YData',obj.plotBuffer{ii});
                end
            end
            if (~isempty(obj.indexProcess))
                for jj = obj.indexProcess'
                    % Update running counter
                    ii = ii+1;
                    if (strcmp(obj.DisplayStruct.ProcessLibrary{jj,6},'Constant'))
                        % Only update plot at first call, plotBuffer still
                        % filled with NaNs
                        if (all(isnan(obj.plotBuffer{ii})))
                            % Add constant samples to buffer
                            obj.plotBuffer{ii} = [flushDataProcess{jj}(1) flushDataProcess{jj}(1)];
                            set(obj.Lines(ii),'XData',[0 2048*obj.DisplayStruct.nSecs-1],'YData',obj.plotBuffer{ii});
                        end
                    end
                    % Add new samples from flush to buffer, remove equivalent amount of samples
                    obj.plotBuffer{ii} = [obj.plotBuffer{ii}(numel(flushDataProcess{jj})+1:end); flushDataProcess{jj}];
                    % Refresh the actual line plotted
                    set(obj.Lines(ii),'YData',obj.plotBuffer{ii});
                end
            end
            % Update XTick labels if any line was drawn
            if (ii)
                if (~isempty(obj.indexEMG))
                    % Get new tick positions based on EMG (as EMG-based lines were drawn)
                    tick = get(obj.Axes(end),'XTick') - size(flushDataEMG,2)*(2048/obj.fsEMG);
                elseif (~isempty(obj.indexAch))
                    % Get new tick positions based on Achilles (as Achilles-based lines were drawn)
                    tick = get(obj.Axes(end),'XTick') - size(flushDataAch,1)*(2048/obj.fsAch);
                else
                    % Get new tick positions based on processed variable
                    if (strcmp(obj.DisplayStruct.ProcessLibrary{1,7},'EMG'))
                        tick = get(obj.Axes(end),'XTick') - numel(flushDataProcess{1})*(2048/obj.fsEMG);
                    elseif (strcmp(obj.DisplayStruct.ProcessLibrary{1,7},'Achilles'))
                        tick = get(obj.Axes(end),'XTick') - numel(flushDataProcess{1})*(2048/obj.fsAch);
                    end
                end
                % Update tick positions and, if necessary, their labels
                fcnUpdateTick(obj,tick);
            end
            
            function fcnUpdateTick(obj,tick)
                % Updates x-axis tick positions and, if necessary, their labels
                %
                %  SYNTAX
                %  fcnUpdateTick(obj,tick)
                %
                %  INPUTS
                %  tick = New position of tick labels (1xN double)
                
                % While the first tick is at a negative location (out-of-bounds)
                while (tick(1) < 0)
                    % Shift all labels with 2048 samples
                    tick = tick+2048;
                    % Add a second to all tick labels and set labels
                    tickLabels = str2num(get(obj.Axes(end),'XTickLabel')) + 1; %#ok<ST2NM>
                    set(obj.Axes(end),'XTickLabel',tickLabels);
                end
                % Set position of all ticks
                set(obj.Axes(end),'XTick',tick);
            end
        end
    end
    
    methods (Access = private)
        function fcnResetAxes(obj)
            % Reset plot axes and clear all related object properties
            %
            %  SYNTAX
            %  fcnResetAxes(obj)
            %  obj.fcnResetAxes
            
            % Clear line array
            if (verLessThan('matlab','8.1'))
                obj.Lines = [];
            else
                obj.Lines = gobjects(0,1);
            end
            % Clear index vectors
            obj.indexEMG = [];
            obj.indexAch = [];
            obj.indexProcess = [];
            if (~isempty(obj.DisplayStruct))
                % Clear all axes, retain callback and hold 'on' settings
                for ii = 1:obj.DisplayStruct.nAxes
                    cla(obj.Axes(ii),'reset');
                    set(obj.Axes(ii),'ButtonDownFcn',{@obj.fcnSelectAxis});
                    hold(obj.Axes(ii),'on');
                end
            end
        end
        
        function fcnUpdateDisplayStruct(obj)
            % Update information stucture used for display
            % The function can handle two situation: 1) the target library
            % is within a sub-structure; 2) the target library is directly
            % available within the protocol.
            %
            %  SYNTAX
            %  fcnUpdateDisplayStruct(obj)
            %  obj.fcnUpdateDisplayStruct()
            
            % Initialize sub-structure and display struct info-structures
            obj.DisplayStruct = struct.empty;
            obj.SubStruct = struct.empty;
            if (isfield(obj.Protocol,obj.subStructName))
                % Protocol-mode, thus top-level used for display
                obj.SubStruct = obj.Protocol;
            else
                trialSelected = obj.SignalMonitor.trialSelected;
                if (~isempty(trialSelected))
                    % Trial-mode, thus selected trial used for display
                    obj.SubStruct = obj.Protocol.TrialSettings{trialSelected(1),trialSelected(2)};
                end
            end
            if (~isempty(obj.SubStruct))
                % Copy library into displayStruct for visualization
                obj.DisplayStruct = obj.SubStruct.(obj.subStructName);
            end
        end
    end
end