function [posSignal,velSignal,accSignal] = blockPerturbation(numPert,blockSeed,dt,velConst,posConst)
%rampPerturbation Generate filtered block-based ramp perturbation
%   Generate a filtered block-based ramp perturbation signal, based on 
%   acceleration characteristics of besself filtered block shapes
%
%	SYNTAX
%   [posSignal,velSignal,accSignal] = blockPerturbation(numPert,blockSeed,dt,percAcc,velConst,posConst)
%
%	INPUTS
%	numPert  = Total number of perturbation in signal [s] (double)
%   blockSeed = Seed of random number generator used to generate perturbations [#] (int) 
%   dt       = Sampling time [s] (double)
%   velConst = Number of samples of constant maximum velocity [#] (int)
%   posConst = Number of samples of constant position before return [#] (int)
%
%   OUTPUT
%   posSignal = Ramp perturbation position signal (Mx1 double)
%   velSignal = Ramp perturbation velocity signal (Mx1 double)
%   accSignal = Ramp perturbation acceleration signal (Mx1 double)

    % Set perturbation seed for reproducability
    rng(blockSeed)
    % Create input signal filter and position amplitude
    [actA,actB,actC,actD] = besself(8,69*2*pi);
    addVel = 2.7132;
    actD = [actD; actC*actB; actC*actA*actB]; % Adaptation to obtain velocity/acceleration
    actC = [actC; actC*actA; actC*actA^2];
    sysFilt = ss(actA,actB,actC,actD);
    posTop = 0.0349 + velConst*addVel*dt;
    
    % Generate combination of ramp and return
    posSignal = posTop*ones(5*2048,1);
    for ii = 1:numPert
        % Include waiting period of posConst + 0-200ms between every block
        waitSamples = round((0.2/dt)*rand + posConst);
        posSignal = [posSignal; zeros(waitSamples,1); posTop*ones(posConst,1)]; %#ok<AGROW>
    end
    posSignal = [posSignal; zeros(1/dt,1)];
    posSignal = -posSignal + max(posSignal);
    
    t = (0:numel(posSignal)-1)'*dt;
    ulimit = rateLimiter(posSignal,1.2,-3.1,dt);
    signal = lsim(sysFilt,ulimit,t);
    posSignal = signal(:,1);
    velSignal = signal(:,2);
    accSignal = signal(:,3);
end

function y = rateLimiter(x,posLimit,negLimit,dt)
%rateLimiter Limit rate of change of signal
%   The rate limiter limits the first derivative of the input signal. The 
%   output changes no faster than the specified limit. The positive and
%   negative maximum rates can differ.
%
%	SYNTAX
%   y = rateLimiter(x,poslimit,neglimit,dt)
%
%	INPUTS
%   x        = Input signal (Mx1 double)
%   posLimit = Positive rate limit (double)
%   negLimit = Negative rate limit (double)
%   dt       = Sampling time [s] (double)
%
%   OUTPUT
%   y = Rate limited output signal (Mx1 double)

    % Copy original input signal into output
    y = x;
    for ii = 2:numel(x)
        % Compute rate of input wrt (limited) output
        rate = (x(ii) - y(ii-1))/dt;
        % Compensate if computed rate exceeds one of the limits
        if (rate > posLimit)
            y(ii) = dt*posLimit + y(ii-1);
        elseif (rate < negLimit)
            y(ii) = dt*negLimit + y(ii-1);
        end
    end
end