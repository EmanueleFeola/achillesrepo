% c2dzoh.m
%
% Author:       A. Klomp (LUMC)
% Created:      March 5th 2009
% Last Changed: March 23th 2009
%
% Purpose: 
% Transform a continuous time filter to a discrete time filter by a zero
% order hold z transform, analogous to the book "Computer Controlled
% Systems - theory and design" by Astrom and Wittenmark.
%
% [B,A] = C2DZOH(WN,ZETA,TS) creates discrete time filter coefficients by
% use of zero order hold sampling with sampling interval TS. WN is the
% eigenfrequency of the filter in rad/s, ZETA the damping. The
% corresponding continuous time filter is given by:
%
%               wn^2
%     ------------------------
%     s^2 + 2 zeta wn s + wn^2
%
% The outputs B and A are the numerator and denominator coefficients
% respectively. These can be used in the FILTER function directly, i.e.:
%
%     a(1)*y(n) = b(1)*x(n) + b(2)*x(n-1) + ... + b(nb+1)*x(n-nb)
%                           - a(2)*y(n-1) - ... - a(na+1)*y(n-na)

function [b,a] = c2dzoh(wn,zeta,TS)

if zeta < 1 && zeta >0;
    w1 = wn*sqrt(1-zeta^2);
    bet = cos(w1*TS);
    gam = sin(w1*TS);
    alp = exp(-zeta*wn*TS);

    th = zeta*wn*gam/w1;

    a1 = -2*alp*bet;
    a2 = alp^2;

    b1 = 1-alp*(bet+th);
    b2 = a2+alp*(th-bet);

    b = [0 b1 b2];
    a = [1 a1 a2];
else % Changed the critically damped system 23-03-2009, by AK 
    alp = exp(-wn*TS);
    ap = [1 -alp];
    b = [0 1-alp*(1+wn*TS) alp*(alp+wn*TS-1)]; 
    a = conv(ap,ap);
end
