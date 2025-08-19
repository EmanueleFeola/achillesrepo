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
        
        title('Satisfactory execution (Risetime, Overshoot)?; Reflexive torque visible?')
        xlim([6 10])
        pause;
        close(gcf)

    % Ensemble position/torque responses
    figure('Name','Ensemble aligned position/torque responses');
    % Position
    subplot(2,1,1)
        hold on, box off
        plot(MechEns.tSeg,MechEns.rise.pos);
        xlim([-0.1 0.1])
        ylabel('Position [rad]')
    % Torque
    subplot(2,1,2)
        hold on, box off
        plot(MechEns.tSeg,MechEns.rise.tq)
        xlim([-0.1 0.1])
        xlabel('Time [s]')
        ylabel('Torque [Nm]')
        pause;
        close(gcf)
end