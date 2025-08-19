function [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer)
%fcnInitEMG Initializes the EMG device used 
%   Function initializes the EMG device for use within a trial. Moreover,
%   feedback is provided to the user about the outcome of the
%   initialization. Note, currently only TMSi Porti & Refa are supported.
%
%	SYNTAX
%   [TrialSettings,Sampler,EMGData,isStopTrial] = fcnInitEMG(TrialSettings,ProtocolPlayer)
%
%	INPUTS
%	TrialSettings  = Settings of the trial being executed (struct)
%	ProtocolPlayer = User interface used during trial execution (AchillesGUI.ProtocolPlayer Object)
%
%	OUTPUTS
%	TrialSettings = Settings of the trial being executed (struct)
%	Sampler       = Object providing sampling capabilities for TMSi EMG device (TMSi.Sampler Object)
%	EMGData       = Allocated matrix to be filled with EMG data (MxN double)
%	isStopTrial   = True if user requests the trial to be stopped (int)
    
    %%% Load TMSi library and check if a device is available
    % By default the code should try and connect the device
    isConnectDevice = 1;
    if (TrialSettings.EMGEnabled)
        % Initialize Standard Porti7 or Refa settings
        library = TMSi.Library('usb'); % Setup library and choose connection type

        % Find device to connect to, keep on trying every second (max of 20s)
        i = 0;
        while (numel(library.devices) == 0)
            library.refreshDevices();
            pause(1);
            i = i+1;
            if (i >= 20)
                % Cannot find device within 20 trials, empty outputs, do
                % not try and connect device afterwards
                Sampler = [];
                EMGEnabled = 0;
                messageEMG = sprintf('--- ERROR --- (fcnInitEMG)\n EMG-system is not connected yet.\nPlease check your installation and wiring.');
                EMGData = [];
                isConnectDevice = 0;
                break;
            end
        end
    else
        % If EMG is disabled within the trial settings, empty outputs, do
        % not try and connect device afterwards
        Sampler = [];
        EMGEnabled = 0;
        messageEMG = {'EMG disabled for current trial'};
        EMGData = [];
        isConnectDevice = 0;
    end
    
    %%% Try to create the device/sampler and connect and start the sampler
    if (isConnectDevice)
        try
            % Get first device an retrieve information about device.
            Device = library.getFirstDevice();
            % Create a sampler with which we are going to retrieve samples.
            Sampler = Device.createSampler();
            try
                % Set settings for sampler.
                Sampler.setSampleRate(TrialSettings.fsEMG);
                % Connect to device through the sampler.
                Sampler.connect();
                % Start sampling.
                Sampler.start();
                % Set function output and allocate EMG data matrix
                EMGEnabled = 1;
                messageEMG = {'EMG Initialized'};
                EMGData = zeros(size(TrialSettings.EMGLibrary,1),TrialSettings.fsEMG*(round(TrialSettings.maxDuration*1.1)));
            catch matlabException
                % Error during sampling, empty outputs + message
                Sampler = [];
                EMGEnabled = 0;
                messageEMG = sprintf('--- ERROR --- (fcnInitEMG)\n While trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message);
                EMGData = [];
                % Stop sampler and disconnect the device again
                Sampler.stop();
                Sampler.disconnect();
            end        
        catch matlabException
            % Error during device/sampler creation, empty outputs + message
            Sampler = [];
            EMGEnabled = 0;
            messageEMG = sprintf('--- ERROR --- (fcnInitEMG)\n While trying to create device/sampler.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message);
            EMGData = [];
        end
    end
    
    %%% Process EMG initialization
    % By default the trial should not be stopped
    isStopTrial = 0;
    % Provide user feedback on outcome of EMG initialization
    ProtocolPlayer.fcnAddInfo(messageEMG,0);
    if (TrialSettings.EMGEnabled ~= EMGEnabled)
        % Ask whether user wants to stop or continue without EMG, while EMG
        % was set to be enabled
        buttonPressed = ProtocolPlayer.fcnPromptButtons('Continue without EMG?',{'Yes','No'});
        buttonPressed = buttonPressed(2);
        % If user answers 'Yes', buttonPressed = 1
        % else            'No',  buttonPressed = 2
        if (buttonPressed == 1)
            % Store new EMG disabled setting within trial
            TrialSettings.EMGEnabled = EMGEnabled;
            % Provide user feedback on continuation
            ProtocolPlayer.fcnAddInfo({'--- INFO ---','Trial continues without EMG measurement'},0);
        elseif (buttonPressed == 2)
            % Set stop trial flag to true
            isStopTrial = 1;
            % Provide user feedback on continuation
            ProtocolPlayer.fcnAddInfo({'--- INFO ---','Trial aborted'},0);
        end
    end
end