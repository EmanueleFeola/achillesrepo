classdef PostSignalMonitor < AchillesGUI.SignalMonitor
%PostSignalMonitor Edit/Visualization of signals after experiment
% Class to create and edit the signal monitor for post-trial visualization 
% of measured and processed signals during expirements. The data is
% displayed in various axes, which can be zoomed in/out and panned.
% Moreover, the x-axes of all plots can be linked.
%
% Note, only signals selected within the protocol editor, i.e. signals
% which are actually saved, can be selected. Moreover, processed signals
% (based on set of available signals) can be added via a pop-up window.
%
%PostSignalMonitor Properties:
%  AchData               - Data matrix with Achilles signals 
%  AxesGroup             - AchillesGUI.AxesGroup array used for visualization
%  ButGroupEnable        - Component to enable/disable monitor
%  ButGroupManageEdit    - Component to manage edit method of monitor
%  ButGroupProcess       - AchillesGUI.SMButtonGroup component to manage processed variables
%  ButGroupTrial         - AchillesGUI.TrialButtonGroup component to manage trial buttons
%  CheckBoxEdit          - Check box to toggle editability
%  editFieldName         - Name of the field name managing monitor edit mode
%  EMGData               - Data matrix with EMG signals 
%  Figure                - Parent figure
%  GUIWindow             - AchillesGUI.GUIWindow subclass parent
%  isAxesLinked          - True if display of x-axis of all axes is linked
%  isOffline             - True if window is solely aimed at editing the monitor
%  isTrialEdit           - True if only info-structure of selected trial is edited
%  ListSelectAxesCurrent - Pop-up menu to select current axes
%  ListSelectAxesTotal   - Pop-up menu to select amount of axes displayed
%  ListSelectProtocol    - Pop-up menu with available protocols
%  PanMode               - Pan mode object to customize interactive behavior
%  pathProtocol          - Path to protocol folder
%  pathProtocolFile      - Path to protocol file
%  pathProtocolList      - Path to protocol list folder
%  ProcessData           - Data matrix with processed signals
%  Protocol              - Information about protocol and its trials
%  protocolName          - Name of current protocol
%  SecondsEdit           - Edit box to select the number of seconds displayed
%  SubPanAch             - Panel to support Achilles signal selection
%  SubPanAxes            - Panel to support axes array visualization
%  SubPanEMG             - Panel to support EMG signal selection
%  SubPanProcess         - Panel to support selection of process variables
%  SubPanProtContents    - Panel to support protocol content (trial) visualization
%  SubPanSettings        - Panel to support signal monitor settings
%  subStructName         - Name of the intermediate info-structure level
%  TableTrialSettings    - Table with trial settings and corrsponding values
%  TreeAchSignals        - AchillesGUI.SMSignaltree checkbox tree for Achilles signal selection
%  TreeEMGSignals        - AchillesGUI.SMSignaltree checkbox tree for EMG signal selection
%  trialSelected         - Indices of selected trial button
%  ZoomMode              - Zoom mode object to customize interactive behavior
%
%PostSignalMonitor Public Methods:
%  fcnDisplayTrial     - Updates visualization after trial selection in protocol contents
%  fcnResizeTableTrial - Resize the cell width of trial settings/values table
%  fcnStoreProtocol    - Stores protocol into all relevent children

    properties (SetAccess = protected)
        % Data matrix with Achilles signals
        AchData
        % True if display of x-axis of all axes is linked
        isAxesLinked
        % Data matrix with EMG signals
        EMGData
        % Pan mode object to customize interactive behavior
        PanMode
        % Data matrix with processed signals
        ProcessData
        % Zoom mode object to customize interactive behavior
        ZoomMode
    end
    properties (Constant)
        % Name of the intermediate info-structure level
        subStructName = 'PostSignalMonitor';
        % Name of the field name managing monitor edit mode
        editFieldName = 'PostSMEdit';
    end
    properties (Dependent)
        % True if only info-structure of selected trial is edited
        isTrialEdit
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = PostSignalMonitor(GUIWindow,EMGData,AchData,ProcessData)
            % Constructor PostSignalMonitor class
            % Calls constructor of its superclass and adds icons for zoom,
            % pan and linked axes functionality. Moreover, all measured and
            % processed data is loaded into the monitor, if online.
            %
            %  SYNTAX
            %  [obj] = PostSignalMonitor(GUIWindow)
            %
            %  INPUTS
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %  EMGData     = Data matrix with EMG signals (MxN double)
            %  AchData     = Data matrix with Achilles signals (MxN double)
            %  ProcessData = Data matrix with Processed signals (MxN double)
            %
            %  OUTPUT
            %  obj = PostSignalMonitor Object
            
            % Call superclass constructor
            obj = obj@AchillesGUI.SignalMonitor(GUIWindow,'Post-Trial');
            % Get icon images from standard matlab directory
            [~,iconDir] = ipticondir;
            [picPointer,~,~]    = imread([iconDir '\tool_pointer.png']);
            [picZoomIn,~,~]     = imread([iconDir '\tool_zoom_in.png']);
            [picZoomOut,~,~]    = imread([iconDir '\tool_zoom_out.png']);
            [picHand,~,~]       = imread([iconDir '\tool_hand.png']);
            [picPlotLinked,~,~] = imread([iconDir '\tool_plot_linked.png']);
            % Resize the image and convert to double between 0.0 and 1.0
            picPointer    = double(imresize(picPointer,[25.4 25.4]))/2^16;
            picZoomIn     = double(imresize(picZoomIn,[25.4 25.4]))/2^16;
            picZoomOut    = double(imresize(picZoomOut,[25.4 25.4]))/2^16;
            picHand       = double(imresize(picHand,[25.4 25.4]))/2^16;
            picPlotLinked = double(imresize(picPlotLinked,[25.4 25.4]))/2^16;
            
            % Create all pushbuttons to control axis behavior for monitor
            uicontrol('Parent',obj.SubPanAxes,'Style','pushbutton','Units','normalized','Position',[0.685 0.96 0.0507 0.04],'CData',picPointer,'TooltipString','Pointer',...
                'Callback',{@obj.fcnSelectPointer});
            uicontrol('Parent',obj.SubPanAxes,'Style','pushbutton','Units','normalized','Position',[0.74 0.96 0.0507 0.04],'CData',picZoomIn,'TooltipString','Zoom in',...
                'Callback',{@obj.fcnToggleZoomIn});
            uicontrol('Parent',obj.SubPanAxes,'Style','pushbutton','Units','normalized','Position',[0.795 0.96 0.0507 0.04],'CData',picZoomOut,'TooltipString','Zoom out',...
                'Callback',{@obj.fcnToggleZoomOut});
            uicontrol('Parent',obj.SubPanAxes,'Style','pushbutton','Units','normalized','Position',[0.85 0.96 0.0507 0.04],'CData',picHand,'TooltipString','Pan',...
                'Callback',{@obj.fcnTogglePan});
            uicontrol('Parent',obj.SubPanAxes,'Style','pushbutton','Units','normalized','Position',[0.905 0.96 0.0507 0.04],'CData',picPlotLinked,'TooltipString','Link x-axes',...
                'Callback',{@obj.fcnToggleLinkAxes});
            % Store the zoom and pan mode objects of the monitor figure
            obj.ZoomMode = zoom(obj.Figure);
            obj.PanMode = pan(obj.Figure);
            % Initialize linked flag is false
            obj.isAxesLinked = 0;
            
            if (~obj.isOffline)
                if (nargin == 4)
                    % Store data matrices in online mode (protocol player)
                    obj.EMGData = EMGData;
                    obj.AchData = AchData;
                    obj.ProcessData = ProcessData;
                    % Draw intial plot based on original settings
                    obj.AxesGroup.fcnDrawLines(obj.EMGData,obj.AchData,obj.ProcessData);
                else
                    % Provide user feedback why post-trial monitor did not start
                    GUIWindow.fcnAddInfo({'--- ERROR --- (PostSignalMonitor)','Online Post-trial signal monitor has to be called together with data matrices as input'},0)
                end
            end
        end
        
        %%% GET/SET METHODS %%%
        function isTrialEdit = get.isTrialEdit(obj)
            if (strcmp(obj.Protocol.PostSMEdit,'Trial'))
                isTrialEdit = 1;
            elseif (strcmp(obj.Protocol.PostSMEdit,'Protocol'))
                isTrialEdit = 0;
            end
        end
    end
        
    methods (Access = private)
        %%% ORDINARY METHODS %%%
        function fcnToggleLinkAxes(obj,Handle,Event) %#ok<INUSD>
            % Toggles link between the x-axis on/off for axes manipulation
            %
            %  SYNTAX
            %  fcnToggleLinkAxes(obj,Handle,Event)
            %  obj.fcnToggleLinkAxes(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (obj.isAxesLinked)
                linkaxes(obj.AxesGroup.Axes,'off');
            else
                linkaxes(obj.AxesGroup.Axes,'x');
            end
            obj.isAxesLinked = ~obj.isAxesLinked;
        end
        
        function fcnTogglePan(obj,Handle,Event) %#ok<INUSD>
            % Toggles panning on/off for axes manipulation
            % Ensures that zoom is disabled
            %
            %  SYNTAX
            %  fcnTogglePan(obj,Handle,Event)
            %  obj.fcnTogglePan(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (strcmp(get(obj.PanMode,'Enable'),'off'))
                % Ensure that zooming is disabled
                set(obj.ZoomMode,'Enable','off')
                % Turn panning on
                set(obj.PanMode,'Enable','on');
            elseif (strcmp(get(obj.PanMode,'Enable'),'on'))
                % Turn panning off
                set(obj.PanMode,'Enable','off');
            end
        end
        
        function fcnSelectPointer(obj,Handle,Event) %#ok<INUSD>
            % Select basic pointer for axes manipulation
            % Ensures that both zoom in/out and panning are disabled
            %
            %  SYNTAX
            %  fcnSelectPointer(obj,Handle,Event)
            %  obj.fcnSelectPointer(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            % Turn panning off
            set(obj.PanMode,'Enable','off');
            % Turn zoom off
            set(obj.ZoomMode,'Enable','off');
        end
        
        function fcnToggleZoomIn(obj,Handle,Event) %#ok<INUSD>
            % Toggles the zoom in on/off for axes manipulation
            % Ensures that panning is disabled or changes direction of the
            % zoom when required
            %
            %  SYNTAX
            %  fcnToggleZoomIn(obj,Handle,Event)
            %  obj.fcnToggleZoomIn(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (strcmp(get(obj.ZoomMode,'Enable'),'off'))
                % Ensure that panning is disabled
                set(obj.PanMode,'Enable','off')
                % Turn zoom in on
                set(obj.ZoomMode,'Direction','in','Enable','on');
            elseif (strcmp(get(obj.ZoomMode,'Enable'),'on'))
                if (strcmp(get(obj.ZoomMode,'Direction'),'out'))
                    % Switch direction of zoom
                    set(obj.ZoomMode,'Direction','in');
                else
                    % Turn zoom off
                    set(obj.ZoomMode,'Enable','off');
                end
            end
        end
        
        function fcnToggleZoomOut(obj,Handle,Event) %#ok<INUSD>
            % Toggles the zoom out on/off for axes manipulation
            % Ensures that panning is disabled or changes direction of the
            % zoom when required
            %
            %  SYNTAX
            %  fcnToggleZoomOut(obj,Handle,Event)
            %  obj.fcnToggleZoomOut(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIControl Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            if (strcmp(get(obj.ZoomMode,'Enable'),'off'))
                % Ensure that panning is disabled
                set(obj.PanMode,'Enable','off')
                % Turn zoom out on
                set(obj.ZoomMode,'Direction','out','Enable','on');
            elseif (strcmp(get(obj.ZoomMode,'Enable'),'on'))
                if (strcmp(get(obj.ZoomMode,'Direction'),'in'))
                    % Switch direction of zoom
                    set(obj.ZoomMode,'Direction','out');
                else
                    % Turn zoom off
                    set(obj.ZoomMode,'Enable','off');
                end
            end
        end
    end
end