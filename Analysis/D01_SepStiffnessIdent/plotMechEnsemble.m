function plotMechEnsemble(DataMech,MechEns)
%plotMechEnsemble Plot (bio)mechanical ensemble data
%   Plot all the (bio)mechanical data, raw and aligned/sorted into 
%   ensembles at stretch/perturbation onset.
%
%	SYNTAX
%   plotMechEnsemble(DataMech,MechEns)
%
%	INPUTS
%	DataMech = Selection of (bio)mechanical signals (struct)
%   MechEns  = Aligned and sorted (bio)mechanical signals (struct)

    % Achilles sample timing consistency
    figure('Name','Achilles sample timing consistency');
        hold on;
        plot(diff(DataMech.t));
        xlabel('Time [s]')
        ylabel('\DeltaTime [s]')
        title('Consistent Sample timing?')
        pause;
        close(gcf)
        
    % Position/Torque references and signals
      % Zoom for perturbation execution; Visibility reflexive torque
    figure('Name','Position/Torque references and signals');
        hold on;
        yyaxis left;
        plot(DataMech.t,[DataMech.posRef,DataMech.posMeas]);
        xlabel('Time [s]')
        ylabel('Position [rad]')
        yyaxis right;
        plot(DataMech.t,DataMech.tqMeas);
        ylabel('Torque [Nm]')
        title('Visible Drift?')
        pause;
        
        title('Satisfactory execution (Risetime, Overshoot)?')
        xlim([0 3])
        pause;
        
        title('Reflexive torque visible? only after dorsiflexion?')
        xlim([10 20])
        pause;
        close(gcf)

    % Ensemble averaged position/velocity/acceleration/torque responses from pulses
    figure('Name','Ensemble averaged position/velocity/acceleration/torque responses from pulses');
    subplot(2,2,1)
        hold on; grid on;
        plot(MechEns.tSeg,mean(MechEns.rise.pos(:,MechEns.StretchIdxs.nPulse),2)); 
        ylabel('Position [rad]')
        xlim([-0.02 0.25])
    subplot(2,2,2)
        hold on; grid on;
        plot(MechEns.tSeg,mean(MechEns.rise.vel(:,MechEns.StretchIdxs.nPulse),2));
        ylabel('Velocity [rad/s]')
        xlim([-0.02 0.25])
    subplot(2,2,3)
        hold on; grid on;
        plot(MechEns.tSeg,mean(MechEns.rise.acc(:,MechEns.StretchIdxs.nPulse),2)); 
        xlabel('Time [s]')
        ylabel('Acceleration [rad/s^2]')
        xlim([-0.02 0.25])
    subplot(2,2,4)
        hold on; grid on;
        plot(MechEns.tSeg,mean(MechEns.rise.tq(:,MechEns.StretchIdxs.nPulse),2));
        xlabel('Time [s]')
        ylabel('Torque [Nm]')
        xlim([-0.02 0.25])
        suptitle('Reflexive torque visible in ensemble average?')
        pause;
        close(gcf)
end