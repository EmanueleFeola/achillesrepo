function plotEMGEnsemble(DataMech,DataEMG,EMGEns)
%plotEMGEnsemble Plot EMG ensemble data
%   Plot all the EMG data, raw and aligned/sorted into ensembles at
%   stretch/perturbation onset.
%
%	SYNTAX
%   plotEMGEnsemble(DataMech,DataEMG,EMGEns)
%
%	INPUTS
%	DataMech = Selection of (bio)mechanical signals (struct)
%   DataEMG  = Selection of EMG signals (struct)
%   EMGEns   = Aligned and sorted EMG signals (struct)

    % EMG Sample timing consistency
    figure('Name','EMG Sample timing consistency');
        hold on;
        diffSawtooth = diff(DataEMG.rawSawtooth);
        isMissingSample = (diffSawtooth ~= 2) & (diffSawtooth ~= -62);
        plot(diffSawtooth);
        plot(find(isMissingSample),diffSawtooth(isMissingSample),'x','LineWidth',2);
        xlabel('Samples [-]')
        ylabel('\Delta Samples [-]')
        title('Missing samples?')
        pause;
        close(gcf)
        
    % Check EMG synchronization (start/end)
    figure('Name','Check EMG synchronization (start/end)');
    subplot(2,1,1)
        hold on;
        plot(DataMech.t,DataMech.sync,DataEMG.t,DataEMG.syncEMGScaled)
        legend({'Mechanical','EMG'})
        ylabel('Position [rad]')
        xlim([DataMech.t(1) DataMech.t(1)+7])
    subplot(2,1,2)
        hold on;
        plot(DataMech.t,DataMech.sync,DataEMG.t,DataEMG.syncEMGScaled)
        xlabel('Time [s]')
        ylabel('Position [rad]')
        xlim([DataMech.t(end)-7 DataMech.t(end)])
    subplot(2,1,1)
        title('Synchronized EMG signals at start/end?')
        pause;
        close(gcf)
        
    % Position/Torque & EMG (SOL/TA) signals
      % Zoom for visibility reflexive torque/EMG
    figure('Name','Position/Torque & EMG (SOL/TA) signals');
        hold on;
        plot(DataMech.t,DataMech.posMeas)
        plot(DataEMG.t,[DataEMG.sol./max(DataEMG.sol)/10,DataEMG.ta./max(DataEMG.ta)/10])
        plot(DataMech.t,(DataMech.tqMeas-DataMech.tqMeas(1))/max(DataMech.tqMeas)/10)
        legend({'Pos.','SOL','TA','Tq.'})
        xlabel('Time [s]')
        title('Reflexive EMG visible? only after dorsiflexion?')
        xlim([10 20])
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

    % Check for plantarflexion EMG responses
    figure('Name','Check for plantarflexion EMG responses');
    subplot(2,2,1)
        hold on; grid on;
        plot(EMGEns.tSeg,mean(EMGEns.stepFall.solReflex,2))
        title('Soleus')
        ylabel('EMG [\muV]')
    subplot(2,2,2)
        hold on; grid on;
        plot(EMGEns.tSeg,mean(EMGEns.stepFall.taReflex,2))
        title('Tib. Ant.')
    subplot(2,2,3)
        hold on; grid on;
        plot(EMGEns.tSeg,mean(EMGEns.stepFall.gmReflex,2))
        plot(EMGEns.tSeg,mean(EMGEns.stepFall.glReflex,2))
        title('Gastroc. Med./Lat.')
        xlabel('Time [s]')
        ylabel('EMG [\muV]')
    subplot(2,2,4)
        hold on; grid on;
        plot(EMGEns.tSeg,EMGEns.stepFall.syncReflex)
        title('Sync. Position')
        xlabel('Time [s]')
        suptitle('Plantarflexion EMG response visible?')
        pause;
        close(gcf)
end