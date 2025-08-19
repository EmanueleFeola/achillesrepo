function fcnCheckTMSi(channelSubset)
%fcnCheckTMSi Check EMG quality of TMSi devices for subset of channels
%	Function to check whether TMSi devices (e.g. Porti/Refa) and all 
%	connected cables are working correctly. Can be called from Achilles GUI
%	as well as seperately by running file without input. Channel subset to
%	show can be manually selected within this function file or given as
%   input to the function.
%
%	SYNTAX
%	fcnCheckTMSi(channelSubset)
%
%	INPUT
%   channelSubset = Array containing list of channels to show (1xL int) [optional]

    if (nargin == 0)
        % Show example range of available channels, if no subset is provided
        channelSubset = 1:34;
    end
    % Setup library and choose connection type ( 'usb', 'bluetooth', 'network' or 'wifi' ).
    library = TMSi.Library('usb');

    % Find device to connect to. Keep on trying every second.
    while numel(library.devices) == 0
        library.refreshDevices();
        pause(1);
    end

    try
        % Get first device an retrieve information about device.
        device = library.getFirstDevice();
        % Create a sampler with which we are going to retrieve samples.
        sampler = device.createSampler();
        try
            % Create a RealTimePlot.
            realTimePlot = TMSi.RealTimePlot('RealTimePlot Example', sampler.sample_rate, device.channels(channelSubset));
            realTimePlot.setWindowSize(30);
            realTimePlot.show();
            % Connect to device through the sampler.
            sampler.connect();
            % Start sampling.
            sampler.start();
            % Sample as long as plot is visible. Can be closed with 'q' or cross.
            while realTimePlot.is_visible
                samples = sampler.sample();
                % Append samples to plot.
                realTimePlot.append(samples(channelSubset, :));
                % Draw samples.
                realTimePlot.draw();
            end
        catch matlabException
            warndlg(sprintf('Error while trying to sample.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message));
        end

        % Stop sampler.
        sampler.stop();
        % Disconnect with device.
        sampler.disconnect();
    catch matlabException
        warndlg(sprintf('Error while trying to create device/sampler.\n\tIdentifier: %s\n\tMessage: %s\n', matlabException.identifier, matlabException.message));
    end

    % Cleanup library.
    library.destroy();
end