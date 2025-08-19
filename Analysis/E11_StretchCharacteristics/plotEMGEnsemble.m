function plotEMGEnsemble(DataEMG,EMGEns,redCondOrder)
%plotEMGEnsemble Plot EMG ensemble data
%   Plot all the EMG data, raw and aligned/sorted into ensembles at
%   stretch/perturbation onset.
%
%	SYNTAX
%   plotEMGEnsemble(DataEMG,EMGEns,redCondOrder)
%
%	INPUTS
%   DataEMG      = Selection of EMG signals (struct)
%   EMGEns       = Aligned and sorted EMG signals (struct)
%   redCondOrder = Order of all feasible conditions [duration,maxVel,maxAcc] [s,rad/s,rad/s^2] (Nx3 double)

    % EMG Sample timing consistency
    figure('Name','EMG Sample timing consistency');
        hold on;
        diffSawtooth = diff(DataEMG.sawtooth);
        isMissingSample = (diffSawtooth ~= 2) & (diffSawtooth ~= -62);
        plot(diffSawtooth);
        plot(find(isMissingSample),diffSawtooth(isMissingSample),'x','LineWidth',2);
        xlabel('Samples [-]')
        ylabel('\Delta Samples [-]')
        title('Missing samples?')
        pause;
        close(gcf)
        
    % Check for dorsiflexion EMG responses
    figure('Name','Check for dorsiflexion EMG responses');
    subplot(2,2,1)
        hold on; grid on;
        plot(EMGEns.tSeg,mean(EMGEns.rise.solReflex,2))
        title('Soleus')
        ylabel('EMG [\muV]')
    subplot(2,2,2)
        hold on; grid on;
        plot(EMGEns.tSeg,mean(EMGEns.rise.taReflex,2))
        title('Tib. Ant.')
    subplot(2,2,3)
        hold on; grid on;
        plot(EMGEns.tSeg,mean(EMGEns.rise.gmReflex,2))
        plot(EMGEns.tSeg,mean(EMGEns.rise.glReflex,2))
        title('Gastroc. Med./Lat.')
        xlabel('Time [s]')
        ylabel('EMG [\muV]')
    subplot(2,2,4)
        hold on; grid on;
        plot(EMGEns.tSeg,EMGEns.rise.syncReflex)
        title('Sync. Position')
        xlabel('Time [s]')
        suptitle('Reflexes without Movement Artifacts?')
        pause;
        close(gcf)

    % Check for Soleus short/long difference
    figure('Name','Check for Soleus short/long duration difference');
        isShort = (redCondOrder(:,1) < 0.055);
        plot(EMGEns.tSeg,[mean(EMGEns.rise.solReflex(:,isShort),2) mean(EMGEns.rise.solReflex(:,~isShort),2)])
        legend({'Short < 55 ms','Long >= 55 ms'})
        xlabel('Time [s]')
        ylabel('EMG [\muV]')
        title('Difference short & long duration reflex?')
end