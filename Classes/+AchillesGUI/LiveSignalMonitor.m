classdef LiveSignalMonitor < AchillesGUI.SignalMonitor
%LiveSignalMonitor Edit/Visualization of signals during experiment
% Class to create and edit the signal monitor for live visualization of
% measured and processed signals during expirements. Due to the nature of
% the Achilles datalogger flush, the live signal monitor cannot be edited
% online.
%
% Note, only signals selected within the protocol editor, i.e. signals
% which are actually saved, can be selected. Moreover, processed signals
% (based on set of available signals) can be added via a pop-up window.
%
%LiveSignalMonitor Properties:
%  AxesGroup             - AchillesGUI.AxesGroup array used for visualization
%  ButGroupEnable        - Component to enable/disable monitor
%  ButGroupManageEdit    - Component to manage edit method of monitor
%  ButGroupProcess       - AchillesGUI.SMButtonGroup component to manage processed variables
%  ButGroupTrial         - AchillesGUI.TrialButtonGroup component to manage trial buttons
%  CheckBoxEdit          - Check box to toggle editability
%  editFieldName         - Name of the field name managing monitor edit mode
%  Figure                - Parent figure
%  GUIWindow             - AchillesGUI.GUIWindow subclass parent
%  isOffline             - True if window is solely aimed at editing the monitor
%  isTrialEdit           - True if only info-structure of selected trial is edited
%  ListSelectAxesCurrent - Pop-up menu to select current axes
%  ListSelectAxesTotal   - Pop-up menu to select amount of axes displayed
%  ListSelectProtocol    - Pop-up menu with available protocols
%  pathProtocol          - Path to protocol folder
%  pathProtocolFile      - Path to protocol file
%  pathProtocolList      - Path to protocol list folder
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
%
%LiveSignalMonitor Public Methods:
%  fcnDisplayTrial     - Updates visualization after trial selection in protocol contents
%  fcnResizeTableTrial - Resize the cell width of trial settings/values table
%  fcnStoreProtocol    - Stores protocol into all relevent children
%  fcnUpdatePlot       - Update all non-constant plots using flush data

    properties (Constant)
        % Name of the intermediate info-structure level
        subStructName = 'LiveSignalMonitor';
        % Name of the field name managing monitor edit mode
        editFieldName = 'LiveSMEdit';
    end
    properties (Dependent)
        % True if only info-structure of selected trial is edited
        isTrialEdit
    end
    
    methods
        %%% CONSTRUCTOR %%%
        function [obj] = LiveSignalMonitor(GUIWindow)
            % Constructor LiveSignalMonitor class
            % Calls constructor of its superclass and disable online edit
            %
            %  SYNTAX
            %  [obj] = LiveSignalMonitor(GUIWindow)
            %
            %  INPUT
            %  GUIWindow = GUIWindow subclass parent (AchillesGUI.GUIWindow subclass Object)
            %
            %  OUTPUT
            %  obj = LiveSignalMonitor Object
            
            % Call superclass constructor
            obj = obj@AchillesGUI.SignalMonitor(GUIWindow,'Live');
            % Disable edit option if online
            if (~obj.isOffline)
                set(obj.CheckBoxEdit,'Enable','off');
                set(obj.SecondsEdit,'Enable','off');
            end
        end
        
        function fcnUpdatePlot(obj,flushDataEMG,flushDataAch,flushDataProcess)
            % Update all non-constant plots using flush data
            %
            %  SYNTAX
            %  fcnUpdatePlot(obj,flushDataEMG,flushDataAch,flushDataProcess)
            %  obj.fcnUpdatePlot(flushDataEMG,flushDataAch,flushDataProcess)
            %
            %  INPUTS
            %  flushDataEMG     = Data matrix with new EMG signal samples (MxN double)
            %  flushDataAch     = Data matrix with new Achilles signal samples (MxN double)
            %  flushDataProcess = Data matrix with new Processed signal samples (MxN double)
            
            % Call method of axes group to execute update
            obj.AxesGroup.fcnUpdateLines(flushDataEMG,flushDataAch,flushDataProcess);
        end
        
        %%% GET/SET METHODS %%%
        function isTrialEdit = get.isTrialEdit(obj)
            if (strcmp(obj.Protocol.LiveSMEdit,'Trial'))
                isTrialEdit = 1;
            elseif (strcmp(obj.Protocol.LiveSMEdit,'Protocol'))
                isTrialEdit = 0;
            end
        end
    end
end