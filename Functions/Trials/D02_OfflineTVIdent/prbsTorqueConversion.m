function [tqPRBS] = prbsTorqueConversion(posPRBS,dt,virtI,virtB,virtK)
%prbsTorqueConversion Convert position-based PRBS to torque equivalent
%   Converts a given position-based PRBS signal to the torque-based
%   equivalent taking the dynamics of the haptic virtual environment, in
%   which the perturbations is to be executed, into account.
%
%	SYNTAX
%   [tqPRBS] = prbsPerturbation(posPRBS,dt,virtI,virtB,virtK)
%
%	INPUTS
%   posPRBS = Pseudo-random binary sequency position perturbation signal (Mx1 double)
%   dt      = Sampling time [s] (double)
%   virtI   = Inertia of the virtual controller [kg m^2] (double)
%   virtB   = Damping of the virtual controller [Nm/rad/s] (double)
%   virtK   = Stiffness of the virtual controller [Nm/rad] (double)
%
%   OUTPUT
%   tqPRBS = Pseudo-random binary sequency torque-equivalent perturbation signal (Mx1 double)

    % Store virtual parameters in rational transfer function (b,a)
    A = [virtI virtB virtK];
    B = 1;
    H = tf(B,A);

    % In order to multiply the inverse of the admittance controller with the
    % low pass filter, it is necessary to transform the transfer function (in
    % the Laplace domain) to the Z-transform. This is done with the command c2d
    H_inv = H^-1;
    H_inv_z = c2d(H_inv, dt, 'tustin');

    % maxflat command allows to design filters with the desired number of poles
    % and zeros. In this case, the filter should have two more poles than zeros
    % (to have a proper TF).
    fc = 40;
    [virtB,C] = maxflat(0,2,2*fc*dt);
    H_filter_z = tf(virtB,C,dt);
    H_final_z = H_filter_z*H_inv_z;

    % Obtaining the parameters of the filter (discrete domain because 'filter'
    % command works with coefficients in this domain)
    B = H_final_z.Numerator;
    B = B{1};
    A = H_final_z.Denominator;
    A = A{1};
    % Obtain the torque-equivalent PRBS via the designed filter
    tqPRBS = filter(B,A,posPRBS);
end