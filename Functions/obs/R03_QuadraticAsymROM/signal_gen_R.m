% Edited by:    P. Hordijk (TUD)
% Last changed: November 18th 2015

% signal_gen.m
% signal = signal_gen(signaltype,signalpara,tend,fs);
%
% produces structure: signal.Time signal.Signal
%
% signaltypes and needed parameters: 
% - constant: t0,value,fs,tend
% - ones: t0,fs,tend
% - sinus: t0,fs,tend,osin,asin,fsin,psin
% - ramp: t0,fs,ymax,ydot
% - ramphold: t0,fs,tend,ymax,ydot
% - piramid: t0,fs,ymax,ydot

function [signal timeoffset] = signal_gen_R(signaltype,signalpara)

if ~isfield(signalpara,'t0')
    signalpara.t0 = 0;
end
if ~isfield(signalpara,'fs')
%     signalpara.fs = 2048; % deze op 1 gezet, omdat drivefile van Achilles
%     in secondes is. Weer terugveranderd
signalpara.fs = 2048;
end
if ~isfield(signalpara,'timeoffset')
    signalpara.timeoffset = 0;
end

% If the signaltype is one known to be in a file, then check if the signal
% datafile (based on the signalpara) exists. If it does, load it, if it
% does not, give the option to create a signal. This procedure should only
% be adressed if the signal is stochastic. After creating a signal in this
% manner, show the signal in a plot and ask for approval. 

% for signalpart = 1:nrelements; reduce file size, increase complexity, by
% stating that some signals are combinations of others.

switch lower(signaltype)
    case 'constant'
        t0=signalpara.t0;                  % Ramp start time
        tos=signalpara.timeoffset;         % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                % Sampling time [sec]
        T = t0-tos:ts:signalpara.tend;       % Time vector
        y = signalpara.value*ones(1,length(T));

    case 'sinus'
        t0=signalpara.t0;                  % Ramp start time
        tos=signalpara.timeoffset;         % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                % Sampling time [sec]
        T = t0-tos:ts:signalpara.tend;   % Time vector
        y = signalpara.osin+signalpara.asin*sin(signalpara.fsin*2*pi*T+signalpara.psin*2*pi); 

    case 'ramp'
        t0=signalpara.t0;                  % Ramp start time
        tos=signalpara.timeoffset;         % Time offset due to previous signal parts
        ts=1/signalpara.fs;                % Sampling time [sec]
        if ~isfield(signalpara,'ymax') && isfield(signalpara,'tend');
         
        elseif isfield(signalpara,'ymax') && ~isfield(signalpara,'tend');
        tu = signalpara.ymax/signalpara.ydot;% Slope time
        T = t0-tos:ts:tu;
        y = signalpara.ydot*T(floor(t0/ts)+1:floor(tu/ts)+1);

        elseif isfield(signalpara,'ymax') && isfield(signalpara,'tend');
            tu = signalpara.ymax/signalpara.ydot;   % Slope time            
%             if signalpara.tend ~= tu;
%                 error('Time axis not correctly defined');
%                 return
%             end
        signalpara.tend = tu;
        T = t0-tos:ts:tu;
        y = signalpara.ydot*T(floor(t0/ts)+1:floor(tu/ts)+1);
        end
        
    case 'ramphold'
        t0=signalpara.t0;                  % Ramp start time
        tos=signalpara.timeoffset;         % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                % Sampling time [sec]
        tu=signalpara.ymax/signalpara.ydot; % Slope time
        if isnan(tu)
            tu = 0;
        end
%         if ~isfield(signalpara,'thold') && isfield(signalpara,'tend');
%             if tu < signalpara.tend
%                 T = [t0-tos:ts:signalpara.tend];       % Time vector
%                 u = signalpara.ydot*T(floor(t0/ts)+1:floor(tu/ts)+1);
%                 h = signalpara.ymax*ones(1,ceil((signalpara.tend-tu)*signalpara.fs));      
%                 y = [u h(2:end)];
%             else 
%                 T = [t0:ts:signalpara.tend];       % Time vector
%                 y = signalpara.ydot*T(floor(t0/ts)+1:floor(signalpara.tend/ts)+1);
%             end
%         elseif isfield(signalpara,'thold') && ~isfield(signalpara,'tend');
%                 th = signalpara.hold;
%                 signalpara.tend = tu+th;   
%                 T = [t0-tos:ts:signalpara.tend];       % Time vector
%                 u = signalpara.ydot*T(floor(t0/ts)+1:floor((tu+tos)/ts)+1);
%                 h = signalpara.ymax*ones(1,ceil((signalpara.tend-tu)*signalpara.fs));      
%                 y = [u h(2:end)];
%         else
        if isfield(signalpara,'thold') && isfield(signalpara,'tend');
                th = signalpara.thold;
                signalpara.tend = tu+th;
                T = t0-tos:ts:signalpara.tend;       % Time vector
                u = signalpara.ydot*T(1:floor((tu+tos)/ts)+1);
                h = signalpara.ymax+0*T(floor((tu+tos)/ts)+1:floor((tu+th+tos)/ts)+1);
                y = [u h(2:end)];
        end
    case 'rampholdreturn'        
        t0=signalpara.t0;                       % Ramp start time
        tos=signalpara.timeoffset;              % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                     % Sampling time [sec]
        tu = signalpara.ymax/signalpara.ydot;   % Slope time
        if isnan(tu)
            tu = 0;
        end
        tr = -signalpara.ymax/signalpara.ydotreturn;
        if isnan(tr)
            tr = 0;
        end
        th = signalpara.hold;
        signalpara.tend = tu+th+tr;   
        T = t0-tos:ts:signalpara.tend;        % Time vector
        u = signalpara.ydot*T(1:floor((tu+tos)/ts)+1);
        h = signalpara.ymax+0*T(floor((tu+tos)/ts)+1:floor((tu+th+tos)/ts)+1);
        r = signalpara.ymax... % value at cross-over
           -signalpara.ydotreturn*(tu+th)... % additional value at start
           +signalpara.ydotreturn*T(floor((tu+th+tos)/ts)+1:floor((tr+tu+th+tos)/ts)+1); % full ramp
        y = [u h(2:end) r(2:end)]; 
%         figure
%         plot(1:length(y),y)
%         signalpara
        case 'minjerk_peter' % step and return minimizing jerk
        [y, tv] = P1_MinJerk( signalpara );
        T = tv;
%         figure(9)
%         plot(Y)
%         xlabel('Time [s]')
%         ylabel('Position [rad]')
%         figure; plot(tv,y)
%         signalpara
%         SessionSettings=cell2mat(varargin(:,2));
%                 rommin1=-SessionSettings.ROM(1)-1*(pi/180);  
%         rommax1=-SessionSettings.ROM(2); 
%         
    case 'quadratic1' % Quadratic step and return
        [v,a]=RobUS_Parameters(signalpara);
        vmax = v(1);   % [deg/s]
        maxacc = a(1); % [deg/s^2]
        [y, tv] = R_Quadratic2( signalpara, vmax, maxacc );
        T = tv;
    case 'quadratic2' % Quadratic step and return
        [v,a]=RobUS_Parameters(signalpara);
        vmax = v(2);   % [deg/s]
        maxacc = a(2); % [deg/s^2]
        [y, tv] = R_Quadratic2( signalpara, vmax, maxacc );
        T = tv;
    case 'quadratic3' % Quadratic step and return
        [v,a]=RobUS_Parameters(signalpara);
        vmax = v(3);   % [deg/s]
        maxacc = a(3); % [deg/s^2]
        [y, tv] = R_Quadratic2( signalpara, vmax, maxacc );
        T = tv;
    case 'quadratic4' % Quadratic step and return
        [v,a]=RobUS_Parameters(signalpara);
        vmax = v(4);   % [deg/s]
        maxacc = a(4); % [deg/s^2]
        [y, tv] = R_Quadratic2( signalpara, vmax, maxacc );
        T = tv;
    case 'quadratic0' % Quadratic step and return
        [ ~, ~, a_US, v_US, ~, ~] = RobUS_Parameters( signalpara );
        vmax = v_US;   % [deg/s]
        maxacc = a_US; % [deg/s^2]
        [y, tv] = R_Quadratic( signalpara, vmax, maxacc );
        T = tv;
%     case 'rq2' % Quadratic step and return
%         [v,a]=RobUS_Parameters(signalpara);
%         vmax = v(4);   % [deg/s]
%         maxacc = a(4); % [deg/s^2]
%         [y, tv] = R_Quadratic2( signalpara, vmax, maxacc );
%         T = tv;
%     case 'cubicquadratic1' % Quadratic step and return
%         [v,a]=RobUS_Parameters(signalpara);
%         vmax = v(4);   % [deg/s]
%         maxacc = a(4); % [deg/s^2]
%         [y, tv] = R_CubicQuadratic( signalpara, vmax, maxacc );
%         T = tv;
    case 'quadasym1' % Quadratic asymmetric
        [ v, a, ~, ~, ar, os, ys, ysr] = RobUS_Parameters( signalpara );
        [y, T] = R_Quadratic_Asym( signalpara, v(1), a(1), ar(1), os(1), ys(1), ysr(1));
    case 'quadasym2' % Quadratic asymmetric
        [ v, a,  ~, ~, ar, os, ys, ysr] = RobUS_Parameters( signalpara );
        [y, T] = R_Quadratic_Asym( signalpara, v(2), a(2), ar(2), os(2), ys(2), ysr(2));
    case 'quadasym3' % Quadratic asymmetric
        [ v, a,  ~, ~, ar, os, ys, ysr] = RobUS_Parameters( signalpara );
        [y, T] = R_Quadratic_Asym( signalpara, v(3), a(3), ar(3), os(3), ys(3), ysr(3));
    case 'quadasym4' % Quadratic asymmetric
        [ v, a,  ~, ~, ar, os, ys, ysr] = RobUS_Parameters( signalpara );
        [y, T] = R_Quadratic_Asym( signalpara, v(4), a(4), ar(4), os(4), ys(4), ysr(4));
    case 'quadasym5' % Quadratic asymmetric
        [ v, a,  ~, ~,  ar, os, ys, ysr] = RobUS_Parameters( signalpara );
        [y, T] = R_Quadratic_Asym( signalpara, v(5), a(5), ar(5), os(5), ys(5), ysr(5));
%         figure(8); plot(((y)))
    case 'rhrminjerk'
        t0=signalpara.t0;                       % Ramp start time (DOES NOT WORK PROPERLY)
        tos=signalpara.timeoffset;              % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                     % Sampling time [sec]
        tu = signalpara.ymax/signalpara.ydot;   % Slope time
        if isnan(tu)
            tu = 0;
        end
        th = signalpara.hold;
        tr = signalpara.returntime;
        signalpara.tend = tu+th+tr;   
        T = t0-tos:ts:signalpara.tend;        % Time vector

        u = signalpara.ydot*T(1:floor((tu+tos)/ts)+1);
        h = signalpara.ymax+0*T(floor((tu+tos)/ts)+1:floor((tu+th+tos)/ts)+1);

        sigparr.xini = [signalpara.ymax 0 0];
        sigparr.xend = [0 0 0];
        sigparr.t0 = T(floor((tu+th+tos)/ts)+1);
        sigparr.tend = T(floor((tr+tu+th+tos)/ts)+1); % full ramp
        rsig = signal_gen('minjerk',sigparr);
        r = rsig.Signal;
        y = [u h(2:end) r(2:end)]; 
        
    case 'sinspike'
%         t0=signalpara.t0;                       % Ramp start time
        tos=signalpara.timeoffset;              % Time offset due to previous signal parts
        ts=1/signalpara.fs;                     % Sampling time [sec]
        tu =signalpara.tspan;   % Slope time
     
        if isnan(tu)
            tu = 0;
        end
        tr = signalpara.tspanreturn;
        if isnan(tr)
            tr = 0;
        end
        if ~isfield(signalpara,'hold')
            signalpara.hold = 0;
        end
        if ~isfield(signalpara,'pow')
            signalpara.pow = 1;
        end
        pow = signalpara.pow;
        th = signalpara.hold;
        signalpara.tend = tu+th+tr;   
        T = -tos:ts:signalpara.tend-tos;        % Time vector

        u = signalpara.ymax*(1+sin(-0.5*pi:0.5*pi/length(1:floor((tu)/ts)):0)).^pow;
        h = signalpara.ymax+0*T(floor((tu)/ts)+1:floor((tu+th)/ts)+1);
        r = signalpara.ymax*(1-sin( 0     :0.5*pi/length(1:floor((tr)/ts)):0.5*pi)).^pow;

        y = [u h(2:end) r(2:end)];
    case 'minjerk'
        t0=signalpara.t0;                  % Ramp start time
        tos=signalpara.timeoffset;         % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                % Sampling time [sec]
        T = t0-tos:ts:signalpara.tend;       % Time vector
        te = signalpara.tend;
        
        if ~isfield(signalpara,'xend') && ~isfield(signalpara,'ymax')
            signalpara.xend = [0 0 0];
        elseif ~isfield(signalpara,'xend')
            signalpara.xend = [signalpara.ymax 0 0];
        end
        if ~isfield(signalpara,'xini')
            signalpara.xini = [0 0 0];
        end
                
        A = [t0^5    t0^4   t0^3   t0^2 t0 1;
            5*t0^4  4*t0^3 3*t0^2 2*t0   1  0;
            20*t0^3 12*t0^2 6*t0   2*1    0  0;
            te^5    te^4   te^3   te^2 te 1;
            5*te^4  4*te^3 3*te^2 2*te   1  0;
            20*te^3 12*te^2 6*te   2*1    0  0];
        
        b = [signalpara.xini(1) signalpara.xini(2) signalpara.xini(3) signalpara.xend(1) signalpara.xend(2) signalpara.xend(3)]';
        S = A\b;
        
        y = S(1)*T.^5+S(2)*T.^4+S(3)*T.^3+S(4)*T.^2+S(5)*T+S(6);
        
    case 'piramid'
        ymax = max(min(signalpara.ymax,15),-15);
        if ~isfield(signalpara,'ydotreturn');
        signalpara.ydotreturn = -signalpara.ydot;
        end
        t0=signalpara.t0;                  % Ramp start time
        tos=signalpara.timeoffset;         % Time offset due to previous signal parts 
        ts=1/signalpara.fs;                % Sampling time [sec]
        tu = signalpara.ymax/signalpara.ydot;         % Slope-up time
        if isnan(tu)
            tu = 0;
        end
        tr = -signalpara.ymax/signalpara.ydotreturn;
        signalpara.tend=tu+tr;              % Signal end time
        T = t0-tos:ts:signalpara.tend;       % Time vector
        u = signalpara.ydot*T(1:floor((tu+tos)/ts)+1);
        r = signalpara.ymax... % value at cross-over
           -signalpara.ydotreturn*(tu)... % additional value at start
           +signalpara.ydotreturn*T(floor((tu+tos)/ts)+1:floor((tr+tu+tos)/ts)+1); % full ramp
        y = [u r(2:end)];  

    otherwise 
        fprintf(['Unknown signal generator: ' lower(signaltype)]);
end

timeoffset = signalpara.tend - T(end); % time offset for the next signal
    
signal = struct('Time',T,'Signal',y);
