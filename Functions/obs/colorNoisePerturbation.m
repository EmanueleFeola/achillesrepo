function [signal] = colorNoisePerturbation(T,dt,cnAmpl,cnSeed)
%colorNoisePerturbation Generate coloured noise perturbation
%   Generate a bandpass filtered (1-20Hz 2nd-order butterworth) white noise
%   perturbation signal. The signal slowly fades in and out for the
%   first/last 4 seconds.
%
%	SYNTAX
%   [signal] = colorNoisePerturbation(T,dt,cnAmpl,cnSeed)
%
%	INPUTS
%	T      = Total duration of the perturbation signal [s] (double)
%   dt     = Sampling time [s] (double)
%   cnAmpl = Amplitude (maximum - minimum) of perturbation signal (double)
%   cnSeed = Seed of random number generator used to generate white noise (int)
%
%   OUTPUT
%   signal = Perturbation signal (Mx1 double)

    % Set perturbation seed for reproducability
    rng(cnSeed);
    % Set general parameters
    fs = 1/dt; % Sampling frequency [Hz]
    N = T*fs;  % Total number of samples
    % Generate coloured noise signal, use 2*N samples for filtering and 
    % only use last N samples to avoid transient effects
    [b,a] = butter(2,[1 20]/(fs/2),'bandpass');
    uWhite = randn(N*2,1);
    uColor = filtfilt(b,a,uWhite);
    % Scale signal to desired amplitude
    uAmpl = max(uColor(N+1:end)) - min(uColor(N+1:end));
    signal = uColor(N+1:end)/uAmpl*cnAmpl;
    % Generate cosine-shaped signal fade in/out
    fadeIn = 1/2-cos(linspace(0,pi,4*2048)')/2;
    fadeOut = 1/2+cos(linspace(0,pi,4*2048)')/2;
    % Slowly fade in and out of signal (4 seconds)
    fade = [fadeIn; ones(N-numel(fadeIn)-numel(fadeOut),1); fadeOut];
    signal = fade.*signal;
end