function [posSignal] = prbsPerturbation(T,dt,prbsAmpl,prbsSeed,prbsSwitchTime)
%prbsPerturbation Generate pseudo-random binary sequence perturbation
%   Generate a pseudo-random binary sequency (PRBS) perturbation consisting
%   of two levels (zero and non-zero at set amplitude), switching between
%   the levels at the set switching rate. For smooth execution the PRBS is
%   first rate limited and then low-pass filtered.
%
%	SYNTAX
%   [posSignal] = prbsPerturbation(T,dt,prbsAmpl,prbsSeed,prbsSwitchTime)
%
%	INPUTS
%	T              = Total duration of perturbation in signal [s] (double)
%   dt             = Sampling time [s] (double)
%   prbsAmpl       = Amplitude (maximum - minimum) of perturbation signal [rad] (double)
%   prbsSeed       = Seed of random number generator to switch between levels (int)
%   prbsSwitchTime = Duration of level before new random level is selected [s] (double)
%
%   OUTPUT
%   posSignal = Pseudo-random binary sequency position perturbation signal (Mx1 double)

    % Set perturbation seed for reproducability
    rng(prbsSeed)

    % Pre-allocate matrix with length of binary level vs. number of levels required
    binaryLevels = zeros(round(prbsSwitchTime/dt),ceil(T/(round(prbsSwitchTime/dt)*dt)));
    % Randomly generate combination of binary level, always start at zero level
    for ii = 2:size(binaryLevels,2)
        if (rand > 0.5)
            % Switch to non-zero binary level 50% of time
            binaryLevels(:,ii) = prbsAmpl;
        end
    end
    PRBS = binaryLevels(:);
    % Rate-limit signal
    risingSlewRate = 0.5; fallingSlewRate = -0.5;
    PRBSRateLimited = rateLimiter(PRBS,risingSlewRate,fallingSlewRate,dt);
    % Low-pass filter signal
    [ALowFilt,BLowFilt,CLowFilt,DLowFilt] = besself(8,2*pi*40);
    posSignal = lsim(ss(ALowFilt,BLowFilt,CLowFilt,DLowFilt),PRBSRateLimited,(0:numel(PRBS)-1)*dt);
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

    % Pre-allocate output with original input
    y = x;
    for ii = 2:numel(x)
        % Compute rate of input wrt (limited) output
        rate = (x(ii) - y(ii-1))/dt;
        % Compensate copied output, only if computed rate exceeds limits
        if (rate > posLimit)
            % Positive rate limit
            y(ii) = dt*posLimit + y(ii-1);
        elseif (rate < negLimit)
            % Negative rate limit
            y(ii) = dt*negLimit + y(ii-1);
        end
    end
end