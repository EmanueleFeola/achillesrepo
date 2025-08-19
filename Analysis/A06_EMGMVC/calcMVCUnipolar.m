function [MVC,lowPassTA] = calcMVCUnipolar(EMGData,TrialSettings,SessionSettings)
%calcMVCUnipolar Calculate MVC value for unipolar EMG
%   Process unipolar EMG data, preferable equal to general EMG processing 
%   within study (reconstruct bipolar, high-pass filter, rectify, low-pass 
%   filter) to calculate maximum value as MVC.
%
%	SYNTAX
%   [MVC,lowPassTA] = calcMVCUnipolar(EMGData,TrialSettings,SessionSettings)
%
%	INPUTS
%   EMGData         = EMG measurement dataset (MxN double)
%   TrialSettings   = All settings used for current trial in AchillesGUI (struct)
%   SessionSettings = All settings used for current session in AchillesGUI (struct)
%
%   OUTPUTS
%   MVC       = Maximum Voluntary Contraction (double)
%   lowPassTA = Processed EMG data (reconstruct bipolar, high-pass filt., rect., low-pass filt.) (Mx1 double) 

    % High-pass filter and rectify EMG signal (1st EMG channel)
    [bHpFilt,aHpFilt] = butter(TrialSettings.filtOrder,TrialSettings.filtHP/(TrialSettings.fsEMG/2),'high');
    [bLpFilt,aLpFilt] = butter(TrialSettings.filtOrder,TrialSettings.filtLP/(TrialSettings.fsEMG/2),'low');

    % Create Bipolar equivalent
    bipolarEMG = mean([EMGData(SessionSettings.TAchannels(1,1),:);EMGData(SessionSettings.TAchannels(1,2),:);...
        EMGData(SessionSettings.TAchannels(1,3),:);EMGData(SessionSettings.TAchannels(1,4),:)])...
        - mean([EMGData(SessionSettings.TAchannels(2,1),:);EMGData(SessionSettings.TAchannels(2,2),:);...
        EMGData(SessionSettings.TAchannels(2,3),:);EMGData(SessionSettings.TAchannels(2,4),:)]);
    
    % High-pass filter and rectify EMG signal
    taEMG = abs(filtfilt(bHpFilt,aHpFilt,bipolarEMG));
    % Apply low-pass filter and take maximum as MVC
    lowPassTA = filtfilt(bLpFilt, aLpFilt,taEMG);
    % Obtain maximum value as MVC (note, without first 3 seconds due to transient (filter) effects)
    if (max(movmedian(lowPassTA,2048/8))-SessionSettings.EMGbaseline > SessionSettings.MVC)
        MVC = max(movmedian(lowPassTA,2048/8))-SessionSettings.EMGbaseline; % Also remove baseline here
    end

    % Create visual for all other channels bipolar
    restEMGs = abs(filtfilt(bHpFilt,aHpFilt,EMGData(129:131,:)'));
    envRestEMG = filtfilt(bLpFilt, aLpFilt,restEMGs);
    % Create visual for all other channels unipolar
    solChannels = SessionSettings.TAchannels + 64;
    solBipolar = mean([EMGData(solChannels(1,1),:);EMGData(solChannels(1,2),:);...
        EMGData(solChannels(1,3),:);EMGData(solChannels(1,4),:)])...
        - mean([EMGData(solChannels(2,1),:);EMGData(solChannels(2,2),:);...
        EMGData(solChannels(2,3),:);EMGData(solChannels(2,4),:)]);
    solEMG = abs(filtfilt(bHpFilt,aHpFilt,solBipolar));
    lowPassSol = filtfilt(bLpFilt, aLpFilt,solEMG);

    % Plot the results for other bipolar/unipolar channels
    figure;
        hold on;
        plot(lowPassTA-SessionSettings.EMGbaseline, 'LineWidth', 1.5);
        plot(lowPassSol, 'LineWidth', 1.5);
        plot(envRestEMG(:,1), 'LineWidth', 1.5);
        plot(envRestEMG(:,2), 'LineWidth', 1.5);
        plot(envRestEMG(:,3), 'LineWidth', 1.5);
        hold off;
        title('MVC');
        legend('TA', 'Sol', 'GL', 'GM', 'Per', 'location', 'north');