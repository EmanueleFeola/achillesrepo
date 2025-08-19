function [posSignal,redCondOrder] = sineStepSeriesPerturbation(dt,condOrder,holdDuration,waitInterval)
%sineStepSeriesPerturbation Generate series of sinusoidal-based step perturbations
%   Generate a series of step perturbations based-on a sinusoidal shape 
%   with given duration for a maximum acceleration/velocity. The 
%   perturbations are of ramp-hold-return form (with flexible duration of 
%   hold period and period between perturbations).
%
%	SYNTAX
%   [posSignal,redCondOrder] = sineStepSeriesPerturbation(dt,condOrder,holdDuration,waitInterval)
%
%	INPUTS
%   dt           = Sampling time [s] (double)
%   condOrder    = Order of all conditions [duration,maxVel,maxAcc] [s,rad/s,rad/s^2] (Nx3 double)
%   holdDuration = Duration of 'hold' period at top of ramp [s] (double)
%   waitInterval = Interval of wait period range between pertubations [s] (2x1 double)
%
%   OUTPUT
%   posSignal    = Polynomial perturbation position signal (Mx1 double)
%   redCondOrder = Order of all feasible conditions [duration,maxVel,maxAcc] [s,rad/s,rad/s^2] (Nx3 double)

    % Pre-allocate empty position signal, define return duration
    posSignal = [];
    feasibleIdxs = false(size(condOrder,1),1);
    returnDuration = 400; % [samples]
    
    % Create rising and falling part of acceleration peak
    accRiseAccEdge = (1/2-cos(linspace(0,pi,6)')/2);
    accRiseDecEdge = (1/2+cos(linspace(0,pi,6)')/2);
    
    for ii = 1:size(condOrder,1)
        % Get condition parameters
        duration = condOrder(ii,1); maxVel = condOrder(ii,2); maxAcc = condOrder(ii,3);
        % Create full acceleration peak using condition's acceleration
        accMinRise = maxAcc*[accRiseAccEdge; accRiseDecEdge; -accRiseAccEdge; -accRiseDecEdge];

        % Change velocity of perturbation (constant acceleration)
        velMinRise  = cumsum(accMinRise*dt);
        minVel      = max(velMinRise);
        constantAcc = ones(round((maxVel-minVel)/(maxAcc*dt)),1);   
        accVelRise  = maxAcc*[accRiseAccEdge; constantAcc; accRiseDecEdge; -accRiseAccEdge; -constantAcc; -accRiseDecEdge];

        % Change duration of perturbation (constant velocity)
        if (round(duration/dt-numel(accVelRise)) >= 0)
            feasibleIdxs(ii) = true;
            constantVel = zeros(round(duration/dt-numel(accVelRise)),1);
            accRiseEdge = maxAcc*[accRiseAccEdge; constantAcc; accRiseDecEdge; constantVel; -accRiseAccEdge; -constantAcc; -accRiseDecEdge];

            % Generate velocity and position perturbations
            velRiseEdge  = cumsum(accRiseEdge)*dt;
            posRiseEdge = cumsum(velRiseEdge)*dt;
            riseAmpl = posRiseEdge(end);
            % Acceleration profile to return to initial position
            posFallEdge = riseAmpl*(1/2+cos(linspace(0,pi,returnDuration)')/2);

            % Ramp-hold-and-return motion
            waitSamples = round((waitInterval(1) + diff(waitInterval)*rand)/dt);
            posRampHoldReturn = [posRiseEdge; riseAmpl*ones(round(holdDuration/dt),1); posFallEdge];
            posSignal = [posSignal; zeros(waitSamples,1); posRampHoldReturn]; %#ok<AGROW>
        end
    end
    % Convert position to single continuous signal and pad with zeros and start/end
    posSignal = [zeros(2*2048,1); posSignal(:); zeros(2*2048,1)];
    % Save order of all feasible conditions
    redCondOrder = condOrder(feasibleIdxs,:);
end