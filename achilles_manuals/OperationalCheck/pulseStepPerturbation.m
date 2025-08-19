function posSignal = pulseStepPerturbation(numPert,dt,pspAmpl,pspSeed,pspTEdge,pspTStep,pspFiltFc)
%pulseStepPerturbation Generate pulse-step perturbation
%   Generate a pulse-step perturbation signal consisting of two building
%   blocks pulses, ~40ms ramp-hold-return, and steps, ~pspTStep s ramp-hold
%   return. The signal consists of a random sequence of pulses and steps
%   with a random pause of 0 to 200ms between each block. Rate-limited
%   block signal is filtered with 2nd order, critically damped filter to
%   reduce potential oscillations.
%
%	SYNTAX
%   posSignal = pulseStepPerturbation(numPert,dt,pspAmpl,pspSeed,pspTEdge,pspTStep,pspFiltFc)
%
%	INPUTS
%	numPert   = Total number of perturbation in signal [-] (double)
%   dt        = Sampling time [s] (double)
%   pspAmpl   = Amplitude (maximum - minimum) of perturbation signal [rad] (double)
%   pspSeed   = Seed of random number generator used to generate frequency phases (int)
%   pspTEdge  = Duration of single (rising or falling) edge [s] (double)
%               Note: Best if integer multiple of sampling time dt
%   pspTStep  = Total step duration [s] (double)
%   pspFiltFc = Cut-off frequency for critically damped low-pass filter [Hz]
%
%   OUTPUT
%   posSignal = Polynomial perturbation position signal (Mx1 double)

    % Set perturbation seed for reproducability
    rng(pspSeed);
    % Compute rising edge of perturbation (position, velocity & acceleration)
    nRamp = 17;
    posRiseEdge = pspAmpl*[(1:nRamp)'/(nRamp+1); ones((pspTEdge/dt)-(nRamp-1),1)];
    % Compute falling edge of perturbation (position, velocity & acceleration)
    posFallEdge = pspAmpl*[(nRamp:-1:1)'/(nRamp+1); zeros((pspTEdge/dt)-(nRamp-1),1)];
    
    % Pre-allocate all pulse/step perturbation profiles
    tBlock = pspTStep + 0.04;
    posPulse = zeros(round(tBlock/dt),1);
    posStep = zeros(round(tBlock/dt),1);
    nPoly = numel([posRiseEdge;posFallEdge]);
    nPulse = ceil(pspTStep/dt);
    
    % Transform edges into pulse and step perturbations
    % Pulse: direct succesion of rising and falling edge
    posPulse(1:nPoly) = [posRiseEdge; posFallEdge];
    % Step: pause between rising and falling edge for total duration of pspTStep s
    posStep(1:nPulse) = [posRiseEdge; pspAmpl*ones(nPulse-nPoly,1); posFallEdge];
    
    % Randomly generate combination of pulses and steps
    posSignal = [];
    for ii = 1:numPert
        % Add random time between 0-200ms between every step/pulse
        waitSamples = round((0.2/dt)*rand);
        posSignal = [posSignal; zeros(waitSamples,1)]; %#ok<AGROW>
        % Add either a step or a pulse, based on rng
        if (rand <= 0.5)
            posSignal = [posSignal; posPulse]; %#ok<AGROW>
        else
            posSignal = [posSignal; posStep]; %#ok<AGROW>
        end
    end
    
    % Low-pass filter position signal if required by the shape
    omega_n = pspFiltFc*2*pi; 
    [tfFiltNum,tfFiltDen] = dZOHLpFilter(omega_n,1,dt);
    posSignal = filter(tfFiltNum,tfFiltDen,posSignal);
    
    % Subtract half of the signal amplitude to center perturbation about 0                                                                                   95
	posSignal = posSignal - pspAmpl/2;
end