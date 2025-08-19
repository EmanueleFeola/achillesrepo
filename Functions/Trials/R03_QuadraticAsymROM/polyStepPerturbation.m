function [posSignal] = polyStepPerturbation(numPert,dt,stepAmpl,maxVel,holdVector)
%polyStepPerturbation Generate polynomial-based step perturbation
%   Generate a step perturbation signal based-on a polynomial shape with
%   given amplitude for a maximum velocity and minimum jerk trajectory. The
%   signal is of ramp-hold-return form and can be repeated multiple times
%   with a specified rest period between perturbations.
%   N.B. StepAmplitude is approximation with about 0.1% error
%
%	SYNTAX
%   [posSignal] = polyStepPerturbation(numPert,dt,stepAmpl,maxVel,holdDuration)
%
%	INPUTS
%	numPert        = Total number of perturbation in signal [-] (double)
%   dt             = Sampling time [s] (double)
%   stepAmpl       = Amplitude of the step perturbation [rad] (double)
%   maxVel         = Maximum velocity reached [rad/s] (double)
%   holdVector     = Duration of rest periods at [start, top, between-repetions/end] [s] (3x1 double)
%
%   OUTPUT
%   posSignal = Polynomial perturbation position signal (Mx1 double)

    % Roughly estimate duration until midpoint of step
    tMidPoint = (0.5*stepAmpl)/(0.5*maxVel);

    % Polynomial coefficient generation for profile upto midpoint
    % First three coeffients are 0 as starting point has p=0,v=0,a=0, other
    % coefficients are computed by solving linear equations of 6th-order
    % polynomial and its first/second order derivatives
    KPol6 = [tMidPoint^5 tMidPoint^4 tMidPoint^3; 5*tMidPoint^4 4*tMidPoint^3 3*tMidPoint^2; 20*tMidPoint^3 12*tMidPoint^2 6*tMidPoint];
    xPol6 = [stepAmpl/2; maxVel; 0];
    coeffPol6 = [KPol6\xPol6; 0; 0; 0];
    
    % Compute rising edge of perturbation until midpoint
    posRiseMid = polyval(coeffPol6,0:dt:tMidPoint)';
    % Flip edge to obtain remainder of rising edge
    posRise = [posRiseMid; flip(-posRiseMid(1:end-1))+2*posRiseMid(end)];
    % Flip rising edge to obtain falling edge for full perturbation
    posStepReturn = [posRise; posRise(end)*ones(round(holdVector(2)/dt),1); flip(posRise)];
    
    % Generate full (series of) step perturbation
    posSignal = [zeros(round(holdVector(1)/dt),1); posStepReturn];
    for ii = 2:numPert
        posSignal = [posSignal; zeros(round(holdVector(3)/dt),1); posStepReturn]; %#ok<AGROW>
    end
    posSignal = [posSignal; zeros(round(holdVector(3)/dt),1)];
end