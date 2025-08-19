function AchillesGUI(varargin)
%AchillesGUI GUI for Achilles ankle perturbator experiments
% Graphical User Interface (GUI) in support of experiments with the
% Achilles ankle perturbator device (MOOG, Nieuw-Vennep, the Netherlands).
% GUI includes a main window, protocol editor, (live/post-trial) signal 
% monitor and protocol player. Use of EMG measurement equiment is also 
% integrated, although currently only the TMSi Porti & Refa is supported.
% Moreover, the GUI can be used in combination with the MonkeyBusiness game
% from Motek, this also requires D-Flow software.
%
% General information about the GUI and the Achilles can be found via the 
% Git repository on <a href="https://bitbucket.org/ctw-bw/achillesperturbatorgui">BitBucket</a>. 
% The "A00_TrialExplanation.m" and "A00_TrialTemplate.m" files can be used 
% to start of creating your own trials. Specific programming related
% information on the object-oriented GUI code can be found via the doc/help
% of Matlab, e.g. <a href="matlab:
% doc('AchillesGUI.MainWindow')">AchillesGUI.MainWindow</a>.
%
%  SYNTAX
%  AchillesGUI(Name,Value)
%   e.g. AchillesGUI()                                          % Loads all default options
%        AchillesGUI('ipAddress','10.30.203.126','EMG','Refa')  % Loads default mbMode option
%        AchillesGUI('mbMode',1)                                % Loads default ipAddress and EMG options
%
%  INPUTS (Name-Value Pairs)
%  ipAddress = IP-address of the Achilles to connect to (string)
%    '10.30.203.125' {default}
%  mbMode    = GUI mode in combination with Motek's MonkeyBusiness Game (int)
%    0 = Full GUI functionality, no MonkeyBusiness connection available {default}
%    1 = Full GUI functionality, MonkeyBusiness connection available
%  EMG       = EMG system used in combination with Achilles (string)
%    'Porti' = TMSi Porti system {default}
%    'Refa'  = TMSi Refa system

%  History: 11-09-17 V0.0   Received RobinGUI from Stijn van Eesbeek.
%           03-01-18 V0.1   Rename to AchillesGUI, fully revised user
%                           interface with additional features on signal
%                           selection, storage and visualization before,
%                           during and after experimental trials.
%                           Compatible/Tested with R2010b up to R2015b
%           11-06-20 V1.0.0 Integrated new (64-bit) API from MOOG, new
%                           directory structure for functions and analysis,
%                           commenting/documentation/versioning completed,
%                           analogue/digital I/O-panel available, EMG: TMSi
%                           Porti and Refa available, Motek MonkeyBusiness
%                           game available.
%                           Compatible: R2012b and up 
%                           Tested: R2012 up to R2017b
    
    %% Clean Start
    % Create input parser
    p = inputParser;
    addParameter(p,'ipAddress','10.30.203.126',@ischar);
    addParameter(p,'mbMode',0,@(x) isnumeric(x) && isscalar(x));
    addParameter(p,'EMG','Porti',@(x) ischar(x));
    parse(p,varargin{:})
    % Close all windows and clear variables
    setappdata(0,'inputGUI',p);
	close all; clear all; %#ok<CLALL>
    % Avoid constant warning meassage about: MATLAB future changes &
    % loadlibrary parse warnings
    warning('off','MATLAB:hg:WillBeRemovedReplaceWith');
    warning('off','MATLAB:loadlibrary:parsewarnings');
    
    %% Set Achilles Parameters
    % Add global handles for Achilles
	global Set Get Start Stop Create Remove Achilles %#ok<NUSED>
    % Add directories to search path
	addpath([cd '\Classes']);
	addpath([cd '\Functions\General']);
	addpath([cd '\Functions\HapticAPI']);
	addpath([cd '\Trials']);
    if (exist('C:\Program Files\TMSi PC-Driver','dir'))
        addpath('C:\Program Files\TMSi PC-Driver');
    end
    
    % Call main window of the GUI (gateway to all other windows and all
    % functionality)
    p = getappdata(0,'inputGUI');
    AchillesGUI.MainWindow(p.Results.ipAddress,p.Results.mbMode,p.Results.EMG);
end