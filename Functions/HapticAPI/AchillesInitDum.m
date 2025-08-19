function AchillesInitDum(varargin)
% AchillesInit V2.2 by Moog b.v. & UT
%
% AchillesInit is a function that gives the handles to the functions
% Set(),Get(),Start(),Stop(),Create(),Remove() and connects MATLAB to the
% real-time. Every function has pointer input arguments that are followed 
% by one or more variable input arguments. After a pointer argument all 
% input arguments are considered variable input arguments until another 
% pointer argument is entered or the function is closed. This enables the
% configuration of several settings in the Achilles with one call to the
% function.
%
% Create() is a function to create effects in the virtual model of the
% real-time. The pointer input arguments are 'spring' to create a spring
% effect, 'damper' to create a damper effect, 'biastorque' to create a
% biastorque, 'shaker' to create a shaker effect. The variable input
% argument is the user specified name in a string format for the effect. As
% the effect is created it becomes a pointer input argument for other
% functions.
%  
% Remove() is a function to remove certain entities in the system. The
% pointer input arguments are 'drivefile' to remove the drivefile from the
% real-time, 'effectname' (= actual effect you created) to remove the
% specified effect, 'effects' to remove all the effects, 'all' to remove 
% all effects and the drivefile.
% 
% Set() is the function to configure the settings of the Achilles. The
% pointer input arguments are 'inertia' to set the virtual inertia, 'state'
% to set the state of the system, 'workspace' to define the location of the
% software endstops, 'drivefile' to set the drivefile in the real-time,
% 'drivefile gain' to set the gain of the drivefile, 'drivefile
% fadingduration' to set the time to reach the gain of the drivefile, 
% 'dataloggerFlush' to set the flush recording settings of the real-time, 
% 'dataloggerThread' to set the thread recording settings of the real-time, 
% 'effectname' (= actual name of the effect you created) to set the 
% parameters of the specified effect, 'analogue_#' (# = desired channel 
% number) to set the properties of the analogue ports.
% The variable input arguments for these pointer input arguments are:
%
% POINTER INPUT ARGUMENTS       VARIABLE INPUT ARGUMENTS
% 'state'                    -> 'state'                                                     str
% 'inertia'                  -> 'value'                                                     double
% 'maxtorque'                -> 'value'                                                     double
% 'workspace'                -> ['minvalue','maxvalue']                                     double
% 'drivefile'                -> 'filename',{'torque','position','velocity','acceleration'}  str str
% 'drivefile gain'           -> 'value'                                                     double
% 'drivefile fadingduration' -> 'value'                                                     double
% 'dataloggerFlush'          -> 'max flushsize value','sub samplerate value','variable'     int int str
% 'dataloggerThread'         -> 'sub samplerate value','file location','variable'           int int str
% 'effectname'               -> 'property','value'                                          str double
% 'analogue_#'               -> 'enabled','output_signal_type','constant_value',            int str double
%                               'output_signal_minimum','output_signal_maximum'             double double
%
% The created effects each have specific set of properties that can be set
% using this function. The properties for each effect are:
%
% EFFECT TYPE  EFFECT PROPERTIES
% 'spring'  -> 'pos', 'vel', 'stiffness', 'dampfactor',
%              'deadband', 'effectmaxtorque'
% 'damper'  -> 'pos', 'vel', 'dampcoef','coulombthreshold'
% 'torque'  -> 'pos', 'vel', 'torque'
% 'shaker'  -> 'pos', 'vel', 'frequency1', 'frequency2',
%              'posmax', 'velmax', 'accmax', 'isSweep',
%              'sweepRepeatNum', 'stiffness',
%              'dampfactor', 'deadband', 'effectmaxtorque'
%  
% [] = Get() is a function to get values of the settings and sensors in the
% Achilles system. The pointer input arguments are 'inertia' to get the 
% virtual inertia value, 'state' to get the current state of the system, 
% 'workspace' to get the location of the software endstops, 'drivefile 
% gain' gives the current value of the drivefile gain, 'datalogger' gives 
% the matrix with the recorded parameters in the real-time, 'effectname' 
% (= actual name of the effect you created) gives all parameters of the 
% specified effect, 'analogue_#' (# = desired channel number) gives the 
% parameters of the analogue ports, 'measpos' gives the measured position 
% of the footplate, 'meastorque' gives the measured torque on the 
% footplate, 'modelpos' is the position of the footplate in the internal 
% model of the real-time, 'modelvel' is the velocity of the footplate in 
% the internal model of the real-time, 'modelacc' is the acceleration of 
% the footplate in the internal model of the real-time.
% The return values of the pointer input arguments are of the following
% types:
%
% POINTER INPUT ARUGMENT       RETURN VALUE TYPE
% 'state'                   -> string
% 'inertia'                 -> double
% 'measpos'                 -> double
% 'meastorque'              -> double
% 'modelpos'                -> double
% 'modelvel'                -> double
% 'modelacc'                -> double
% 'maxtorque'               -> double
% 'workspace'               -> vector containing two doubles
% 'drivefile gain'          -> double
% 'drivefile fadingduration'-> double
% 'dataloggerFlush'         -> matrix containing doubles
% 'effectname'              -> structure containing all properties
% 'analogue_#'              -> structure containing all properties
%  
% Start() is a function to start/enable certain properties in the system.
% The pointer input arguments are 'drivefile' to play the drive-file,
% 'dataloggerFlush' to start the flush recording of data in the real-time, 
% 'dataloggerFlush' to start the thread recording of data in the real-time, 
% 'effectname' (= actual name of the effect you created) to enable the 
% specified effect that is created (default is disabled).
%  
% Stop() is a function to stop/disable certain properties in the system. 
% The pointer input arguments are 'drivefile' to stop the drive-file,
% 'dataloggerFlush' to stop the flush recording of data in the real-time, 
% 'dataloggerThread' to stop the thread recording of data in the real-time, 
% 'effectname' (= actual effect you created) to disable the specified 
% effect that is created.

% History:  05-10-2011 V1.0 Correct handling and structure of functions
%           10-10-2011 V1.1 Opening of device and datalogger are synced
%                           with the library to prohibit the connection
%                           error and the order of execution in the set
%                           function is corrected to first statement to
%                           last instead of last to first.
%           10-10-2011 V1.2 The acceptation of drivefile gain and drivefile
%                           fadingduration is repaired.
%           12-10-2011 V1.3 DLL changes for better connection order
%           14-10-2011 V1.4 Setting the maxtorque of the spring is
%                           decoupled from the global maxtorque.
%           17-10-2011 V1.5 Tested and several function input faults are
%                           solved.
%           19-10-2011 V1.6 Position mode implemented in the Set() function
%                           for the drivefile.
%           04-11-2011 V1.7 Name change implemented and new error
%                           reporting.
%           04-11-2011 V2.0 KL  Distinction between flush and thread logging.
%                               Max flush size for variable size flushing.
%           25-05-2018 V2.1 RvtV MOOG update to 64-bit API. Library loading 
%                                depends on system architecture. Drivefiles
%                                can be defined as vel./acc. for pos. mode.
%           17-10-2018 V2.2 RvtV Added programable commands for the
%                                analogue input/output panel (if available)

%% Declare function handles and variables
    % Load library depending on system architecture
    if strcmp(computer,'PCWIN')
        hapticLibrary = 'HapticAPI';
    else
        hapticLibrary = 'HapticAPI64';
    end
%     % Only load libraries when not loaded yet
%     if ~libisloaded(hapticLibrary)
%         if strcmp(computer,'PCWIN')
%             loadlibrary( hapticLibrary , @HapticAPIHeader32 );
%         else
%             loadlibrary( hapticLibrary , @HapticAPIHeader64 );
%         end
%     end
    
    % Declare global variables for use in the 'base' workspace
    global Achilles Set Get Start Stop Create Remove
    
    % Link function handle to function
    Set = @AchillesSet;
    Get = @AchillesGet;
    Start = @AchillesStart;
    Stop = @AchillesStop;
    Create = @AchillesCreate;
    Remove = @AchillesRemove;

    % Transport function handles to the 'base' workspace
    evalin('base','global Set Get Start Stop Create Remove Achilles');
    
    % Load initial values of function variables
    Achilles = struct();
    Achilles.Version                       = 'V2.2'; % Declare version number as stated in the help (check this in text above)
    Achilles.retVal                        = 0;  % Initial return value of the haSendCommand
    Achilles.AchillesDeviceHandle          = -1; % Handle to connect to device
    Achilles.DataLoggerThreadHandle        = -1; % Handle to connect to DataLoggerThread
    Achilles.DataLoggerFlushHandle         = -1; % Handle to connect to DataLoggerFlush
    if strcmp(computer,'PCWIN')
        Achilles.DataLoggerThreadHandleProcess = libpointer('uint32Ptr', 0); % Handle to connect to process of DataLoggerThread
    else
        Achilles.DataLoggerThreadHandleProcess = libpointer('uint64Ptr', 0); % Handle to connect to process of DataLoggerThread
    end
    
    if isempty(varargin)
        Achilles.AchillesIPAddress = '10.30.203.125'; % Device IP Address if not given
    else
        Achilles.AchillesIPAddress = varargin{1}; % Device IP Adress if given
    end
    
    Achilles.dummyStr                = '                                                                                                '; % Give a empty dummy string for API to fill
    Achilles.responsein              = '                                                                                                '; % Give a empty matrixColumnCount string for API to fill
    Achilles.matrixFlushColumnCount  = 0; % Initial number of columns in Flushvector
    Achilles.matrixThreadColumnCount = 0; % Initial number of columns in Threadvector
    Achilles.dummy                   = 0; % Dummy value for return vectors
    Achilles.dummy2                  = 0; % Dummy value for return vectors
    Achilles.EffectProperties        = {'stiffness','dampfactor','deadband','effectmaxtorque','dampcoef','coulombthreshold','torque','frequency1',...
                                        'frequency2','posmax','velmax','accmax','isSweep','sweepRepeatNum',...
                                        'enabled','pos','vel'}; % Namelist of effectproperties to distinguish pointer input arguments
    Achilles.EffectNames             = {}; % Inital list of names of all effects
    Achilles.AnalogueProperties      = {'meas_input','enabled','output_signal_type','constant_value','output_signal_minimum','output_signal_maximum'}; % Namelist of analogueproperties to distinguish pointer input arguments
    Achilles.CheckSet                = [{'inertia','maxtorque','state','workspace','drivefile','drivefile gain','drivefile fadingduration',...
                                        'dataloggerFlush','dataloggerThread','torquecompensation'},...
                                        strcat('analogue_',cellfun(@num2str,(num2cell((1:8)))','UniformOutput',false))']; % Namelist of all pointer input arguments for the Set() function
    Achilles.Inputnr                 = []; % Initial vector containing the place numbers of pointer input arguments in the Set() function
    Achilles.CmdSize                 = 90; % Size of the drive-file samples vector send from API to real-time
    Achilles.dt                      = 1/2048;
    Achilles.I_virt                  = 0.07;
    Achilles.hapticLibrary           = hapticLibrary;
    
%     % Load Device handle for control
%     [Achilles.AchillesDeviceHandle, Achilles.AchillesIPAddress] = calllib( Achilles.hapticLibrary, 'haDeviceOpen', Achilles.AchillesIPAddress );
% 
%     % Load DataLogger handles for both Thread DataLogging & Flush Datalogging 
%     [Achilles.DataLoggerThreadHandle, Achilles.AchillesIPAddress] = calllib( Achilles.hapticLibrary, 'haDataLoggerOpen', Achilles.AchillesIPAddress );    
%     [Achilles.DataLoggerFlushHandle, Achilles.AchillesIPAddress] = calllib( Achilles.hapticLibrary, 'haDataLoggerOpen', Achilles.AchillesIPAddress );
   
    % Display that the loading of Achilles init is done
    disp(['Achilles Dummy Functions {Set,Get,Start,Stop,Create,Remove} ',Achilles.Version,' for MATLAB ready...'])

    %% Set function
    function AchillesSet(varargin)
                
        % Check for numbers and vector in the input and covert them to strings
        for i=1:nargin
            if isnumeric(varargin{i})
                if length(varargin{i})>1
                    varargin{i}=['[',num2str(varargin{i}(1)),',0,',num2str(varargin{i}(2)),']'];
                else
                    varargin{i}=num2str(varargin{i});
                end
            end
        end
        
        % Set all the inputs in one string with spaces
        Input = cell(varargin);
        
        % Create a list of all pointer input arguments
        checklist = [Achilles.CheckSet,Achilles.EffectNames];

        % Find number and index of the matching pointer input arguments
        nr =[];
        for k = 1:nargin
                nr_new = strcmp(Input(k),checklist);
                nr = [nr;nr_new]; %#ok<AGROW>
        end
        
        if ~any(nr)
            fprintf(2,'---ERROR: No valid input arguments detected in Set() function!')
            return
        end
        
        % Put the index numbers in ascending order
        [Achilles.Inputnr,~] = find(nr);
        Achilles.Inputnr = sort(Achilles.Inputnr,'ascend');
        
        % Create a new cell array containing the Input cut at their pointer
        % input arguments
        for l = length(Achilles.Inputnr):-1:1
            Input_new{l} = Input(Achilles.Inputnr(l):end);
            Input(Achilles.Inputnr(l):end) = [];
        end
        
        % Send all the commands for all the pointer input arguments
        for j=1:length(Input_new)
            % Check if point input argument is 'dataloggerThread' for a special
            % command to the real-time
            if strcmp(Input_new{j}{1},'dataloggerThread')
                                
%                 % Send command to real-time to remove all parameters
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerRemoveAllParameters', Achilles.DataLoggerThreadHandle );
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Remove All Parameters in Set(''dataloggerThread'') function failed! \n')
%                 end
                Achilles.matrixThreadColumnCount = 0;
            
%                 % Configure datalogger subsamplerate and file location
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerConfigure', Achilles.DataLoggerThreadHandle, 2048, str2double(Input_new{j}{2}), true);
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Configure Datalogger in Set(''dataloggerThread'') function failed! \n The subsample ratio and/or file location are not correctly defined.\n')
%                 end
                Achilles.DataLoggerThreadLocation = (Input_new{j}{3});
                % Add the parameters to the recordig list in the real-time
                for k=4:length(Input_new{j})
                    
                    Achilles.matrixThreadColumnCount = Achilles.matrixThreadColumnCount + 1;
%                     [Achilles.retVal, ~, Achilles.responseout, Achilles.matrixThreadColumnCount] = calllib( Achilles.hapticLibrary, 'haDataLoggerAddParameter', Achilles.DataLoggerThreadHandle, Input_new{j}{k} , Achilles.matrixThreadColumnCount);
%                     if Achilles.retVal == -1
%                         fprintf(2,['---ERROR: Configure Datalogger in Set(''dataloggerThread'') function failed! \n The given parameter ',Achilles.responseout,' does not exist in the real-time!\n'])
%                     end
                end
                
            % Check if point input argument is 'dataloggerFlush' for a special
            % command to the real-time
            elseif strcmp(Input_new{j}{1},'dataloggerFlush')
                                
%                 % Send command to real-time to remove all parameters
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerRemoveAllParameters', Achilles.DataLoggerFlushHandle );
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Remove All Parameters in Set(''dataloggerFlush'') function failed! \n')
%                 end
                Achilles.matrixFlushColumnCount = 0;
            
%                 % Configure datalogger flushsize and samplerate
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerConfigure', Achilles.DataLoggerFlushHandle, str2double(Input_new{j}{2}), str2double(Input_new{j}{3}), true);
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Configure Datalogger in Set(''dataloggerFlush'') function failed! \n The max flushsize and samplerate are not correctly defined.\n')
%                 end
                
                Achilles.maxFlushSize = str2double(Input_new{j}{2});
                % Add the parameters to the recordig list in the real-time
                for k=4:length(Input_new{j})
                    
                    Achilles.matrixFlushColumnCount = Achilles.matrixFlushColumnCount + 1;
%                     [Achilles.retVal, ~, Achilles.responseout, Achilles.matrixFlushColumnCount] = calllib( Achilles.hapticLibrary, 'haDataLoggerAddParameter', Achilles.DataLoggerFlushHandle, Input_new{j}{k} , Achilles.matrixFlushColumnCount);
%                     if Achilles.retVal == -1
%                         fprintf(2,['---ERROR: Configure Datalogger in Set(''dataloggerFlush'') function failed! \n The given parameter ',Achilles.responseout,' does not exist in the real-time!\n'])
%                     end
                    
                end
%             % Check if pointer input argument is 'effectname' for a special
%             % command to the real-time
%             elseif any(strcmp(Input_new{j}{1},Achilles.EffectNames))
% 
%                 for m=2:2:length(Input_new{j})
%                     if strcmp(Input_new{j}{m},'effectmaxtorque')
%                         % Send command to real-time
%                         [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set ',Input_new{j}{1},' maxtorque ',Input_new{j}{m+1}], Achilles.responsein);
%                         if Achilles.retVal == -1
%                             fprintf(2,['---ERROR: Setting the effectmaxtorque of effect in Set(''effectname'') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                         end
%                     else
%                         % Send command to real-time
%                         [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set ',Input_new{j}{1},' ',Input_new{j}{m},' ',Input_new{j}{m+1}], Achilles.responsein);
%                         if Achilles.retVal == -1
%                             fprintf(2,['---ERROR: Setting the effectproperty in Set(''effectname'') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                         end
%                     end
%                 end
%                 
%             % Check if pointer input argument is 'analogue' for a special
%             % command to the real-time
%             elseif regexp(Input_new{j}{1},'analogue')
% 
%                 for m=2:2:length(Input_new{j})
%                     % Send command to real-time
%                     [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set analogue_io.',Input_new{j}{1},'.',Input_new{j}{m},' ',Input_new{j}{m+1}], Achilles.responsein);
%                     if Achilles.retVal == -1
%                         fprintf(2,['---ERROR: Setting the analogueproperty in Set(''',Input_new{j}{1},''') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                     end
%                 end
%                 
%             % Check if pointer input argument is 'drivefile' for a special
%             % command to the real-time
%             elseif strcmp(Input_new{j}{1},'drivefile')
%                 
%                 % Remove the old drivefile
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, 'remove drivefile', Achilles.responsein);
%                  if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Removing old drivefile in Set(''drivefile'') failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                     return
%                  end
%                 
%                 % Import the new drivefile as vector
%                 Vector = importdata(Input_new{j}{2});
%                 Vector = reshape(Vector,length(Vector),1);
%                 
%                 if length(Input_new{j}) > 2
%                     if any(strcmp(Input_new{j}{3},{'position','velocity','acceleration'}))
%                         if strcmp(Input_new{j}{3},'position')
%                             Vector = Vector - Vector(1); % begin at the start position
%                             v = diff(Vector)/Achilles.dt; % differentiate the accelerations
%                             a = diff(v)/Achilles.dt; % differentiate the velocities
%                         elseif strcmp(Input_new{j}{3},'velocity')
%                             a = diff(Vector)/Achilles.dt; % differentiate the velocities
%                         elseif strcmp(Input_new{j}{3},'acceleration')
%                             a = Vector;
%                         end
%                         % Create torques by multiplying with inertia
%                         Vector = a*Achilles.I_virt; 
%                         
%                         % Changing the inertia to the correct value for a
%                         % position/velocity/acceleration drive-file
%                         [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set inertia ',num2str(Achilles.I_virt)], Achilles.responsein);
%                         if Achilles.retVal == -1
%                             fprintf(2,['---ERROR: Configuring virtual inertia failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                             return
%                         end
%                     end
%                 end
% 
%                 % Reshape the vector and cut them at the maximum length of one sample.
%                 l = length(Vector);
%                 n = ceil(l/Achilles.CmdSize);
%                 m = Achilles.CmdSize;
%                 A = zeros(n*m,1);
%                 A(1:l) = Vector;
%                 A = reshape(A,m,n)';

%                 % Send commands to real-time
%                 for q = 1:n
%                     % Check if the size of the samples is not larger than
%                     % 2047 characters, MATLAB will stall if it is
%                     if size(['set drivefile samples ','[',sprintf('%.16f,',A(q,1:(size(A,2)-1))),sprintf('%.16f',A(q,size(A,2))),']'],2) > 2047
%                         fprintf(2,'---ERROR:drivefile samples too large, downsize the maximum send samples to the real-time!\n')
%                         return
%                     else
%                         [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set drivefile samples ','[',sprintf('%f,',A(q,1:(size(A,2)-1))),sprintf('%f',A(q,size(A,2))),']'], Achilles.responsein);
%                         if Achilles.retVal == -1
%                             fprintf(2,['---ERROR: Sending the drive-file samples in Set(''drivefile'') failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                             return
%                         end
%                     end
%                 end
% 
%             % For all other pointer input arguments the same callib
%             % commandos are used
%             else
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set ',Input_new{j}{1},' ',Input_new{j}{2}], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Setting ',Input_new{j}{1},' in Set() function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                     return
%                 end
%                 % When the state is changed to init the system has to hold
%                 % the script before other lines can be read until the
%                 % system is done with the init
%                 % after the init the available workspace is returned
%                 if strcmp(Input_new{j}{2},'init')
%                     state = 'init';
%                     while strcmp(state,'init')
%                         state = Get('state');
%                     end
%                     [maxWorkspace] = Get('workspace'); %#ok<NASGU>
%                 end
            end
        end
    end

%% Get function
    function varargout = AchillesGet(varargin)
        
        % As the Get() function only uses pointer input arguments and no
        % variable input arguments it executes the same for all inputs
        for i=1:nargin
            
            % Check if pointer input argument is 'datalogger' for a special
            % command to the real-time
            if strcmp(varargin{i},'dataloggerFlush')
                
                % Get the recorded data from the real-time and reshape to
                % correct matrix
%                 myVector = zeros(Achilles.maxFlushSize*Achilles.matrixFlushColumnCount,1,'double');
%                 [Achilles.retVal, ~, Achilles.responseout] = calllib( Achilles.hapticLibrary, 'haDataLoggerFlushVector', Achilles.DataLoggerFlushHandle, myVector);
%                 myVector = Achilles.responseout(1:Achilles.retVal*Achilles.matrixFlushColumnCount);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Gettin the flushvector from the real-time in Get(''dataloggerFlush'') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                 end
                pause(0.05)
                varargout{i} = randn(round(0.05*2048),Achilles.matrixFlushColumnCount); %#ok<AGROW>
                
%             % Check if pointer input argument is 'effectname' for a special
%             % command to the real-time
%             elseif any(strcmp(varargin{i},Achilles.EffectNames))
%                 % Get a response for all possible effect properties
%                 for j=1:length(Achilles.EffectProperties)
%                     if strcmp(Achilles.EffectProperties{j},'effectmaxtorque')
%                         [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['get ',varargin{i},' maxtorque'], Achilles.responsein);
%                     else
%                         [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['get ',varargin{i},' ',Achilles.EffectProperties{j}], Achilles.responsein);
%                     end
%                     if strcmp(computer,'PCWIN')
%                         snipIndices = strfind(Achilles.responseout,'"');
%                         Achilles.responseout = Achilles.responseout(snipIndices(1)+1:snipIndices(2)-1);
%                     end
%                     % Only return the response of the real-time returns a
%                     % value instead of an error
%                     if ~strcmp(strtok(Achilles.responseout),'---ERROR:')
%                         if any(strcmp(Achilles.EffectProperties{j},{'enabled','isSweep'}))
%                             varargout{i}.(Achilles.EffectProperties{j}) = sscanf(Achilles.responseout,'%s');
%                         else
%                             varargout{i}.(Achilles.EffectProperties{j}) = sscanf(Achilles.responseout,'%f');
%                         end
%                     end
%                 end
%                 
%             % Check if pointer input argument is 'analogue' for a special
%             % command to the real-time
%             elseif regexp(varargin{i},'analogue')
%                 % Get a response for all possible effect properties
%                 for j=1:length(Achilles.AnalogueProperties)
%                     [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['get analogue_io.',varargin{i},'.',Achilles.AnalogueProperties{j}], Achilles.responsein);
%                     if Achilles.retVal == -1
%                         fprintf(2,['---ERROR: Getting ',varargin{i},' in Get(''',varargin{i},''') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                         break;
%                     end
%                     
%                     if strcmp(computer,'PCWIN')
%                         snipIndices = strfind(Achilles.responseout,'"');
%                         Achilles.responseout = Achilles.responseout(snipIndices(1)+1:snipIndices(2)-1);
%                     end
%                     if any(strcmp(Achilles.AnalogueProperties{j},{'enabled','output_signal_type'}))
%                         varargout{i}.(Achilles.AnalogueProperties{j}) = sscanf(Achilles.responseout,'%s');
%                     else
%                         varargout{i}.(Achilles.AnalogueProperties{j}) = sscanf(Achilles.responseout,'%f');
%                     end
%                 end
%                 
            % Check if pointer input argument is 'state' to return a string
            % to the workspace
            elseif strcmp(varargin{i},'state')
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['get ',varargin{i}], Achilles.responsein); 
%                 if strcmp(computer,'PCWIN')
%                     snipIndices = strfind(Achilles.responseout,'"');
%                     Achilles.responseout = Achilles.responseout(snipIndices(1)+1:snipIndices(2)-1);
%                 end
                varargout{i} = 'offline'; %#ok<AGROW>
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Getting state in Get(''state'') function failed! \n Real-time response: ',varargout{i},'\n'])
%                 end
            % Check if pointer input argument is 'workspace' to return a
            % vector with the workspace limits
            elseif strcmp(varargin{i},'workspace')
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['get ',varargin{i}], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Getting workspace in Get(''workspace'') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                 end
%                 if strcmp(computer,'PCWIN')
%                     snipIndices = strfind(Achilles.responseout,'"');
%                     Achilles.responseout = Achilles.responseout(snipIndices(1)+1:snipIndices(2)-1);
%                 end
                varargout{i} = [-pi pi]; %#ok<AGROW>
                
            % All other pointer input arguments return the values in the
            % same manner
            else
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['get ',varargin{i}], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Getting ',varargin{i},' in Get(''',varargin{i},''') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                 end
%                 if strcmp(computer,'PCWIN')
%                     snipIndices = strfind(Achilles.responseout,'"');
%                     Achilles.responseout = Achilles.responseout(snipIndices(1)+1:snipIndices(2)-1);
%                 end
%                 varargout{i}= sscanf(Achilles.responseout,'%f'); %#ok<AGROW>
                if (strcmp(varargin{i},'inertia'))
                    varargout{i} = Achilles.I_virt; %#ok<AGROW>
                elseif (strcmp(varargin{i},'drivefile gain'))
                    varargout{i} = 1; %#ok<AGROW>
                elseif (strcmp(varargin{i},'measpos'))
                    varargout{i} = randn; %#ok<AGROW>
                elseif (strcmp(varargin{i},'meastorque'))
                    varargout{i} = randn; %#ok<AGROW>
                elseif (strcmp(varargin{i},'modelpos'))
                    varargout{i} = randn; %#ok<AGROW>
                elseif (strcmp(varargin{i},'modelvel'))
                    varargout{i} = randn; %#ok<AGROW>
                elseif (strcmp(varargin{i},'modelacc'))
                    varargout{i} = randn; %#ok<AGROW>
                end
            end
        end
    end

%% Start function
    function AchillesStart(varargin)

%         % As the Start() function only uses pointer input arguments and no
%         % variable input arguments it executes the same for all inputs
%         for i=1:nargin
%             
%             % Check if pointer input argument is 'dataloggerFlush' for special
%             % command to the real-time
%             if strcmp(varargin{i},'dataloggerFlush')
%                 % Send command to real-time.
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerStart', Achilles.DataLoggerFlushHandle);
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Starting datalogger in Start(''dataloggerFlush'') function failed!\n')
%                 end
%                 
%            % Check if pointer input argument is 'dataloggerThread' for special
%            % command to the real-time
%             elseif strcmp(varargin{i},'dataloggerThread')
%                 % Send command to real-time.
%                 [Achilles.retVal, Achilles.responseout, Achilles.DataLoggerThreadLocation, Achilles.DataLoggerThreadHandleProcess] = calllib( Achilles.hapticLibrary, 'haDataLoggerStartThread', Achilles.DataLoggerThreadHandle, Achilles.DataLoggerThreadLocation, Achilles.DataLoggerThreadHandleProcess );
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Starting datalogger thread in Start(''dataloggerThread'') function failed!\n')
%                 end
%             
%                    
%             % All other pointer input arguments can be send in the same
%             % manner
%             else
%                 % Send command to real-time
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set ',varargin{i},' enable'], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Starting ',varargin{i},' failed in Start(''',varargin{i},''') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                 end
%             end
%         end
    end

%% Stop function
    function AchillesStop(varargin)
        
%         % As the Stop() function only uses pointer input arguments and no
%         % variable input arguments it executes the same for all inputs
%         for i=1:nargin
%             % Check if pointer input argument is 'dataloggerFlush' for special
%             % command to the real-time            
%             if strcmp(varargin{i},'dataloggerFlush')
%                 % Send command to real-time
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerStop', Achilles.DataLoggerFlushHandle );
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Stopping datalogger in Stop(''dataloggerFlush'') function failed!\n')
%                 end
%                 
%             % Check if pointer input argument is 'dataloggerThread' for special
%             % command to the real-time            
%             elseif strcmp(varargin{i},'dataloggerThread')
%                 % Send command to real-time
%                 [Achilles.retVal, ~] = calllib( Achilles.hapticLibrary, 'haDataLoggerStopThread', Achilles.DataLoggerThreadHandle, Achilles.DataLoggerThreadHandleProcess );
%                 if Achilles.retVal == -1
%                     fprintf(2,'---ERROR: Stopping datalogger in Stop(''dataloggerThread'') function failed!\n');
%                 end
%                 
%             % Check if pointer input argument is 'drivefile' for special
%             % command to the real-time               
%             elseif strcmp(varargin{i},'drivefile')
%                 % Send command to real-time
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set ',varargin{i},' disable'], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Stopping drivefile in Stop(''drivefile'') function failed! \n Real-time response: ',Achilles.responseout,'\n']);
%                 end
%                 
%             % All other pointer input arguments can be send in the same
%             % manner 
%             else
%                 % Send command to real-time
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['set ',varargin{i},' disable'], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Stopping ',varargin{i},' in Stop(''',varargin{i},''') function failed! \n Real-time response: ',Achilles.responseout,'\n']);
%                 end
%             end
%         end
    end

%% Create function
    function AchillesCreate(varargin)
        
        % All commands are the same for all the pointer input arguments
        for i=1:2:nargin
            
            % Set the of the new effect in the Achilles.EffectNames cellarray
            Achilles.EffectNames{length(Achilles.EffectNames)+1}=varargin{i+1};

%             % Send command to real-time
%             [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['create ',varargin{i},' ',varargin{i+1}], Achilles.responsein);
%             if Achilles.retVal == -1
%                 fprintf(2,['---ERROR: Creating ',varargin{i},' in Create(''',varargin{i},''') function failed! \n Real-time response: ',Achilles.responseout,'\n']);
%             end
        end
    end

%% Remove function
    function AchillesRemove(varargin)
        
        % All commands are the same for all the pointer input arguments
        for i=1:nargin
            
            % Check if input is effectname, a special command is send for
            % this input argument
            if any(strcmp(varargin{i},Achilles.EffectNames))
                
                % Delete the effectnames from the effectnames vector in
                % MATLAB
                temp = strcmp(varargin{i},Achilles.EffectNames);
                [row,~] = find(temp);
                Achilles.EffectNames(row) = [];
                
%                 % Send command to real-time
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['remove ',varargin{i}], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Removing ',varargin{i},' in Remove(''',varargin{i},''') function failed! \n Real-time response: ',Achilles.responseout,'\n']);
%                 end
            % Check if input is 'all', a special command is send for this input argument    
            elseif strcmp(varargin{i},'all')
%                  % Send command to real-time
%                  % Remove all effects
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, 'remove all', Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Removing all effects in Remove(''all'') function failed! \n Real-time response: ',Achilles.responseout,'\n']);
%                 end
                % Empty the effectnames vector in MATLAB
                Achilles.EffectNames = {};
%                 % Removing drive-file
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, 'remove drivefile', Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Removing drive-file in Remove(''all'') function failed! \n Real-time response: ',Achilles.responseout,'\n']);
%                 end
            % Check if input is 'effects', a special command is send for this input argument    
            elseif strcmp(varargin{i},'effects')
%                 % Send command to real-time
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, 'remove all', Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Removing effects in Remove(''effects'') function failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                 end
                % Empty the effectnames vector in MATLAB
                Achilles.EffectNames = {};
%              % For all other input arguments
%             else
%                 % Send command to real-time for all other inputs
%                 [Achilles.retVal, ~, Achilles.dummyStr, Achilles.responseout] = calllib (Achilles.hapticLibrary, 'haDeviceSendString', Achilles.AchillesDeviceHandle, ['remove ',varargin{i}], Achilles.responsein);
%                 if Achilles.retVal == -1
%                     fprintf(2,['---ERROR: Removing ',varargin{i},' in Remove(''',varargin{i},''') failed! \n Real-time response: ',Achilles.responseout,'\n'])
%                 end
            end
        end
    end
end