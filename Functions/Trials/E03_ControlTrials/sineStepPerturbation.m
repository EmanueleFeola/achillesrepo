function [posSignal] = sineStepPerturbation(dt,stepAmpl,maxVel,maxAcc,holdDuration)
%sineStepPerturbation Generate sinusoidal-based step perturbation
%   Generate a step perturbation signal based-on a sinusoidal shape with
%   given amplitude for a maximum acceleration/velocity. The signal is of
%   ramp-hold-return form (with flexible duration of hold period).
%
%	SYNTAX
%   [posSignal] = sineStepPerturbation(dt,stepAmpl,maxVel,maxAcc,holdDuration)
%
%	INPUTS
%   dt           = Sampling time [s] (double)
%   stepAmpl     = Amplitude of the step perturbation [rad] (double)
%   maxVel       = Maximum velocity reached [rad/s] (double)
%   maxAcc       = Maximum acceleration reached [rad/s^2] (double)
%   holdDuration = Duration of 'hold' period at top of ramp [s] (double)
%
%   OUTPUT
%   posSignal = Polynomial perturbation position signal (Mx1 double)

    % Define return duration
    returnDuration = 400; % [samples]
    
    % Create rising and falling part of acceleration peak
    accRiseAccEdge = (1/2-cos(linspace(0,pi,6)')/2);
    accRiseDecEdge = (1/2+cos(linspace(0,pi,6)')/2);
    accMinRise = maxAcc*[accRiseAccEdge; accRiseDecEdge; -accRiseAccEdge; -accRiseDecEdge];

    % Change velocity of perturbation (constant acceleration)
    velMinRise  = cumsum(accMinRise*dt);
    minVel      = max(velMinRise);
    constantAcc = ones(round((maxVel-minVel)/(maxAcc*dt)),1);   
    accVelRise  = maxAcc*[accRiseAccEdge; constantAcc; accRiseDecEdge; -accRiseAccEdge; -constantAcc; -accRiseDecEdge];
    
    % Change amplitude of perturbation (constant velocity)
    velVelRise  = cumsum(accVelRise*dt);
    posVelRise  = cumsum(velVelRise*dt);
    maxVel      = max(velVelRise);
    minAmpl     = max(posVelRise);
    constantVel = zeros(round((stepAmpl-minAmpl)/(maxVel*dt)),1);
    accRiseEdge = maxAcc*[accRiseAccEdge; constantAcc; accRiseDecEdge; constantVel; -accRiseAccEdge; -constantAcc; -accRiseDecEdge];

    % Generate velocity and position perturbations
    velRiseEdge  = cumsum(accRiseEdge)*dt;
    posRiseEdge = cumsum(velRiseEdge)*dt;
    riseAmpl = posRiseEdge(end);
    % Acceleration profile to return to initial position
    posFallEdge = riseAmpl*(1/2+cos(linspace(0,pi,returnDuration)')/2);

    % Ramp-hold-and-return motion
    posSignal = [zeros(3,1); posRiseEdge; riseAmpl*ones(round(holdDuration/dt),1); posFallEdge; zeros(3,1)];
end