% CreateSignal.m
%
% Author:       A. Klomp (LUMC)
% Edited by:    P. Hordijk (TUD)
% Created:      August 2008
% Last changed: November 18th 2015
%
% Purpose: Signal creator.
%
% Input: Params structure, containing the buildup of the signal. More on
% this is still to be written.

function Signal = CreateSignal_R(params)
signalpara.step = params.Step;
signalpara.initialangle = params.initialangle;
signalpara.initialcond = params.initialcond;
% params = TestStruct(1,TestNo).TestSettings;
tsignal.Time = 0;
psignal = tsignal; Signal = tsignal;
countSign = 0;

for part = 1:length(params.Signal);
    tsignal.Signal = [];
    s = params.Signal(part);
    s = char(s);
    %     spara = params.(part);
    posMin = findstr(s, '-');
    posPlus = findstr(s, '+');
    posMult = findstr(s, '*');
    posDev = findstr(s, '/');
    posPow = findstr(s, '^');
    Signpos = [0 sort([posMin posPlus posMult posDev posPow]) size(s,2)+1];
    if ~isempty(sort(Signpos(2:end-1)));
        % If a signal is a linear combination of multiple signals
        for count = 1:length(Signpos(2:end-1+1));   % For each seperate signal included in this linear comb. (..create the signal)
            signalname = strtrim(s(Signpos(count)+1:Signpos(count+1)-1)); % Get the name of the signal
            countSign = countSign+1;            % Add 1 to the signal counter
            para = fieldnames(params);          % Get áll fieldnames in the parameter vector
            for count1 = 1:length(para);        % Check for every fieldname...
                numpres = strfind(para{count1},num2str(countSign)); % ...if the corresponding number can be found:
                parameter = (char(para(count1)));% This would be that parameter
                if (~isempty(numpres) &&... % if the value is present
                        (length(numpres)==1 &&... % and only once
                        numpres == length(para{count1})+1-length(num2str(countSign))) &&... % and correctly positioned
                        length(parameter)>=(numpres-1) &&... % and the preceding element exists in the parameter
                        isempty(str2num(parameter(numpres-1)))); % and the preceding element is a character
                    % ..then it does end with the corresponding number!
                    parameter = (char(para(count1)));
                    Parameter = parameter(1:end-length(num2str(countSign))); % And this the parameter name without numbers
                    signalpara.(Parameter) = params.(char(para(count1))); % This is its value
                end
                %             signal = signal_gen(signalname,[signalpara Repfinder.(signalname)]);
                %             Signal = [Signal sum(signal,2)];
            end
            [psignal timeoffsetn] = signal_gen_R(signalname,signalpara); % Create a part of the signal.
            figure, plot(tsignal/2048,psignal)
            if count == length(Signpos(2:end-1+1));
                signalpara.timeoffset = timeoffsetn;
            end
            
            tsignal.Time = psignal.Time;
            if isempty(tsignal.Signal);
                tsignal.Signal= psignal.Signal;
            else
                switch s(Signpos(count)); % Create the transformed signal, depending on the sign
                    case '+'
                        tsignal.Signal = tsignal.Signal+psignal.Signal;
                    case '-'
                        tsignal.Signal = tsignal.Signal-psignal.Signal;
                    case '*'
                        tsignal.Signal = tsignal.Signal.*psignal.Signal;
                    case '/'
                        tsignal.Signal = tsignal.Signal./psignal.Signal;
                    case '^'
                        tsignal.Signal = tsignal.Signal.^psignal.Signal;
                end
            end
        end
        psignal = tsignal;
    else
        countSign = countSign+1;
        signalname = strtrim(s);
        para = fieldnames(params);
        
        for count = 1:length(para);
            %numpres = strfind(char(para(count)),num2str(countSign));
            numpres = strfind(para{count},num2str(countSign));
            parameter = (char(para(count)));
            %             (~isempty(numpres) && length(numpres)==1) && (numpres(end) ==
            %             length(char(para(count))))
            
            if (~isempty(numpres) &&... % if the value is present
                    (length(numpres)==1 &&... % and only once
                    numpres == length(para{count})+1-length(num2str(countSign))) &&... % and correctly positioned
                    length(parameter)>=(numpres-1) &&... % and the preceding element exists in the parameter
                    isempty(str2num(parameter(numpres-1)))); % and the preceding element is a character
                % ..then it does end with the corresponding number!
                Parameter = parameter(1:end-length(num2str(countSign))); % And this the parameter name without numbers
                signalpara.(Parameter) = params.(char(para(count))); % This is its value
            end
        end
        if ~exist('signalpara','var');
            signalpara = [];
        end
        [psignal timeoffset] = signal_gen_R(signalname,signalpara); % Create a part of the signal.
        signalpara.timeoffset = timeoffset;
    end
    if Signal.Time == 0;
        lasttimeinst        = 0; % Add initial time offset
        Signal.Signal       = 0;
    else
        lasttimeinst        = Signal.Time(end); % Add previous offset
    end
    Signal.Time         = [Signal.Time psignal.Time(2:end)+lasttimeinst];
    
    switch lower(char(params.Mode))
        case 'force'
            translim = 0.5;
        case 'position'
            translim = 5*pi/180;
    end
    
    if Signal.Signal(end) ~= psignal.Signal(1) &&...
            abs(Signal.Signal(end)-psignal.Signal(1)) > translim &&...
            Signal.Time(end-length(psignal.Time(2:end)+lasttimeinst))~=0;
        % Detect noncontinuous signal transitions of sizes larger than
        % translim and skip the first occurence.
        %         disp('');
        %         continuwithjump = input(sprintf(['Jump at the signal transition detected at t = ' num2str(lasttimeinst) ' sec. Jump size is '...
        %             num2str(psignal.Signal(1)-Signal.Signal(end)) ' while in ' char(params.Mode)...
        %             ' mode.\nDo you still wish to continue? y/n [n]: ']),'s');
        continuwithjump = 'y';
        if isempty(continuwithjump);
            continuwithjump = 'n';
            trig = 1;
        end
        switch lower(continuwithjump);
            case 'y';
            case 'n';
                h=warndlg(sprintf('Program manually terminated!'),'');
                uiwait(h);
                Signal.terminateflag = 1;
                trig = 1;
                return
            otherwise
                disp(sprintf('Please answer with y or n'))
        end
    end
    Signal.Signal       = psignal.Signal;%[Signal.Signal psignal.Signal(2:end)];
end
Signal.Time         = Signal.Time;
% if isfield(params,'initialcond') && ~isempty(params.initialcond)
%     Signal.Signal       = Signal.Signal+params.initialcond;
% end
if isfield(params,'filter') && isfield(params.filter,'filterfunc') && isfield(params.filter,'freq') &&...
        ~isempty(params.filter.filterfunc) && ~isempty(params.filter.freq)
    if ~isfield(params.filter,'filtertype') || strcmp(params.filter.filtertype,'butter'); % filtfilt or filter
        if ~isfield(params.filter,'order') || ~isempty(params.filter.order);
            params.filter.order = 2;
        end
        [b, a] = butter(params.filter.order,params.filter.freq/1024);
    elseif strcmp(params.filter.filtertype,'2ndorder')
        if ~isfield(params.filter,'damping')
            params.filter.damping = 1;
        end
        wn   = params.filter.freq*2*pi;
        zeta = params.filter.damping;
        [b,a] = dZOHLpFilter(wn,zeta,1/1024);
    end
    
    if ~isfield(params.filter,'filterfunc') || strcmp(params.filter.filterfunc,'filter'); % filtfilt or filter
        Signal.Signal = filter(b,a,Signal.Signal-Signal.Signal(1))+Signal.Signal(1);
    elseif strcmp(params.filter.filterfunc,'filtfilt')
        Signal.Signal = filtfilt(b,a,Signal.Signal-Signal.Signal(1))+Signal.Signal(1);
    end
end