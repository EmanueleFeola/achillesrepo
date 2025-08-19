function AchillesCloseDum
% AchillesClose V2.0 by Moog b.v. & UT
% 
% AchillesClose is a function that terminates the processes corresponding
% to the handles. The function AchillesClose must be used after every use
% of AchillesInit to prevent a build-up of processes in the real-time.

% History:  11-10-2011 V1.0 Created to prevent MATLAB from using wrong
%                           handles or creating new while the old are not
%                           deleted.
%           25-05-2018 V2.0 RvtV MOOG update to 64-bit API. Library loading 
%                                depends on system architecture.

    % Load the global structure Achilles
    global Achilles
    
%     % Only close Achilles processes, if actually initialized
%     if ~isfield(Achilles,'hapticLibrary')
%         disp('Achilles Functions were never loaded (AchillesInit), cannot unload/close')
%         return;
%     end
%     % Only load libraries when not loaded yet
%     if ~libisloaded(Achilles.hapticLibrary)
%         if strcmp(computer,'PCWIN')
%             loadlibrary( Achilles.hapticLibrary , @HapticAPIHeader32 );
%         else
%             loadlibrary( Achilles.hapticLibrary , @HapticAPIHeader64 );
%         end
%     end
    
%     % Delete DataLogger Flush handle for DataLogging
%     [Achilles.retVal] = calllib( Achilles.hapticLibrary, 'haDataLoggerClose', Achilles.DataLoggerFlushHandle );
%     if Achilles.retVal == -1
%         fprintf(2,'---ERROR: Closing the dataloggerFlush failed!')
%         return
%     end    
    Achilles.DataLoggerFlushHandle = -1;

%     % Delete DataLogger Thread handle for DataLogging
%     [Achilles.retVal] = calllib( Achilles.hapticLibrary, 'haDataLoggerClose', Achilles.DataLoggerThreadHandle );
%     if Achilles.retVal == -1
%         fprintf(2,'---ERROR: Closing the dataloggerThread failed!')
%         return
%     end    
    Achilles.DataLoggerThreadHandle = -1;

%     % Delete Device handle for control
%     [Achilles.retVal] = calllib( Achilles.hapticLibrary, 'haDeviceClose', Achilles.AchillesDeviceHandle );
%     if Achilles.retVal == -1
%         fprintf(2,'---ERROR: Closing the device failed!')
%         return
%     end
    Achilles.AchillesDeviceHandle = -1;

    % Remove function handles from workspace
    evalin('base','clear Set Get Start Stop Create Remove')

    % Unload library
%     unloadlibrary(Achilles.hapticLibrary)
    disp(['Achilles Dummy Functions ',Achilles.Version,' for MATLAB unloaded'])
end