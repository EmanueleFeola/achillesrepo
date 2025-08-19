function [posSignal,velSignal,accSignal] = polyPerturbation(numPert,polySeed,dt,percAcc,velConst,posConst)
%rampPerturbation Generate polynomial-based ramp perturbation
%   Generate a polynomial-based ramp perturbation signal, based on 
%   acceleration characteristics of the pulseStepPerturbation of Trial D01
%
%	SYNTAX
%   [posSignal,velSignal,accSignal] = rampPerturbation(numPert,polySeed,dt,percAcc,velConst,posConst)
%
%	INPUTS
%	numPert  = Total number of perturbation in signal [s] (double)
%   polySeed = Seed of random number generator used to generate perturbations [#] (int) 
%   dt       = Sampling time [s] (double)
%   percAcc  = Percentage acceleration of D01 drivefile [%] (double)
%   velConst = Number of samples of constant maximum velocity [#] (int)
%   posConst = Number of samples of constant position before return [#] (int)
%
%   OUTPUT
%   posSignal = Ramp perturbation position signal (Mx1 double)
%   velSignal = Ramp perturbation velocity signal (Mx1 double)
%   accSignal = Ramp perturbation acceleration signal (Mx1 double)

    % Set perturbation seed for reproducability
    rng(polySeed)
    % Generate return perturbation
    returnTEdge = 31/2048;
    KPol6 = [returnTEdge^5 returnTEdge^4 returnTEdge^3; 5*returnTEdge^4 4*returnTEdge^3 3*returnTEdge^2; 20*returnTEdge^3 12*returnTEdge^2 6*returnTEdge]; 
    xPol6 = [1/180*pi; 0; 0]; 
    coeffPol6 = [KPol6\xPol6; 0; 0; 0]; derPol6 = polyder(coeffPol6)'; 
    derDerPol6 = polyder(derPol6)';
    % Generate ramp perturbations
    accStep = polyval(derDerPol6,0:dt:returnTEdge)';
    velStep = polyval(derPol6,0:dt:returnTEdge)';
    posStep = polyval(coeffPol6,0:dt:returnTEdge)';
    
    % Generate return perturbation
%     returnTEdge = 400/1024;
    KPol6 = [returnTEdge^5 returnTEdge^4 returnTEdge^3; 5*returnTEdge^4 4*returnTEdge^3 3*returnTEdge^2; 20*returnTEdge^3 12*returnTEdge^2 6*returnTEdge]; 
    xPol6 = [posStep(end); 0; 0]; 
    coeffPol6 = [KPol6\xPol6; 0; 0; 0]; derPol6 = polyder(coeffPol6)'; 
    derDerPol6 = polyder(derPol6)';
    % Compute position, velocity and acceleration profiles
    accReturn = polyval(-derDerPol6,0:dt:returnTEdge)';
    velReturn = polyval(-derPol6,0:dt:returnTEdge)';
    posReturn = posStep(end) + polyval(-coeffPol6,0:dt:returnTEdge)';
    
    % Generate combination of ramp and return
    posConst = 0;
    accRampReturn = [accStep; zeros(posConst,1); accReturn]; 
    velRampReturn = [velStep; zeros(posConst,1); velReturn];
    posRampReturn = [posStep; posStep(end)*ones(posConst,1); posReturn];
    
    % Generate combination of ramp and return
    initialSilent = 10/dt;
    posSignal = [posStep(end)*ones(initialSilent,1); posReturn];
    velSignal = [zeros(initialSilent,1); velReturn];
    accSignal = [zeros(initialSilent,1); accReturn]; 
    for ii = 1:numPert
        % Include waiting period of 200 to 400ms between every block
        waitSamples = round(2/dt);
        posSignal = [posSignal; zeros(waitSamples,1); posRampReturn]; %#ok<AGROW>
        velSignal = [velSignal; zeros(waitSamples,1); velRampReturn]; %#ok<AGROW>
        accSignal = [accSignal; zeros(waitSamples,1); accRampReturn]; %#ok<AGROW>
    end
    posSignal = [posSignal; zeros(1/dt,1)];
    velSignal = [velSignal; zeros(1/dt,1)];
    accSignal = [accSignal; zeros(1/dt,1)];
    
    posSignal = -posSignal + max(posSignal);
    velSignal = -velSignal;
    accSignal = -accSignal;
end