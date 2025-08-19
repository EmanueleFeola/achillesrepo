function [signal] = multiSinePerturbation(T,TPer,dt,msAmpl,msSeed)
%multiSinePerturbation Generate multisine perturbation
%   Generate a bandpass (1-20Hz flat power spectrum, all freq excited)
%   multisine perturbation signal. The signal slowly fades in and out for 
%   the first/last 4 seconds.
%
%	SYNTAX
%   [signal] = multiSinePerturbation(T,dt,msAmpl,msSeed)
%
%	INPUTS
%	T      = Total duration of the perturbation signal [s] (double)
%   dt     = Sampling time [s] (double)
%   msAmpl = Amplitude (maximum - minimum) of perturbation signal (double)
%   msSeed = Seed of random number generator used to generate frequency phases (int)
%
%   OUTPUT
%   signal = Perturbation signal (Mx1 double)

    % Set perturbation seed for reproducability
    rng(msSeed);
    % Set general parameters
    fs = 1/dt;               % Sampling frequency [Hz]
    NPer = TPer*fs;          % Number of smaples per period
    N = T*fs;                % Total number of samples
    fPer = (0:NPer-1)'/TPer; % Frequency vector for 1 period [Hz]
    % Allocate frequency domain multisine perturbation (1 period)
    U = zeros(NPer,1);
    % Generate multisine signal
    freqBand = find(fPer >= 1 & fPer <= 20);           % Find all frequency indices between 1-20Hz
    U(freqBand) = exp(1i*(2*pi*rand(size(freqBand)))); % Generate random phase multisine
    u = NPer*real(ifft(U));                            % Convert to time domain signal
    u = repmat(u,T/TPer,1);                            % Repeat multiple periods
    % Scale signal to desired amplitude
    uAmpl = max(u) - min(u);
    signal = u/uAmpl*msAmpl;
    % Generate cosine-shaped signal fade in/out
    fadeIn = 1/2-cos(linspace(0,pi,4*2048)')/2;
    fadeOut = 1/2+cos(linspace(0,pi,4*2048)')/2;
    % Slowly fade in and out of signal (4 seconds)
    fade = [fadeIn; ones(N-numel(fadeIn)-numel(fadeOut),1); fadeOut];
    signal = fade.*signal;
end