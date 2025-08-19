function plotStiffnessIdent(DataSysID)
%plotStiffnessIdent Plot stiffness identification results
%   Plot all the stiffness identification, with seperate intrinsic and
%   reflexive contributions.
%
%	SYNTAX
%   plotStiffnessIdent(DataSysID)
%
%	INPUT
%   DataSysID   = System Identification (seperate intrinsic/reflexive) results (struct)
      
    % System Identification Results (Intrinsic Stiffness & Reflexive Gain)
    figure('Name','System Identification (Stiffness & Refl. Gain)')
    subplot(2,1,1);
        hold on;
        plot(DataSysID.t,DataSysID.intrStiffness)
        xlabel('Time [s]')
        ylabel('Intrinsic Stiffness [Nm/rad]')
    subplot(2,1,2);
        hold on;
        plot(DataSysID.t,DataSysID.reflexive)
        xlabel('Time [s]')
        ylabel('Reflexive Gain [Nm/rad/s]')
end