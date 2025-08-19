%% Clean start
clc, clearvars, close all;
% Reboot Achilles and Turn key 0->I->II to enable
% First, run AchillesGUI('ipAddress','10.30.203.126') and initialize

% Run this code in sections

%% Drivefile
% Run section, to check whether the drivefile and settings work. Follow 
% instructions on screen, no warnings should be displayed.
profileOut = [zeros(2048,1); linspace(0,0.1,2048)'; linspace(0.1,-0.1,2048)'; linspace(-0.1,0,2048)'; zeros(2048,1)];
[b,a] = butter(2,40/1024);
profileOut = filter(b,a,profileOut);
% Save/Set parameters required by AchillesSet function
save('pos','profileOut');
Drivefile = 'pos.mat';
% Set & Start created drivefile
Set('drivefile',Drivefile,'position',...
    'drivefile gain',1,...
    'drivefile fadingduration',0.3,...
    'state','position');
if (Get('drivefile gain') ~= 1)
    warning('Default "drivefile gain" not set to 1')
end
if (Get('drivefile fadingduration') ~= 0.3)
    warning('Could not set "drivefile fadingduration" to 0.3')
end
disp('Check if the drivefile gain increases 1 -> 1.5 -> 2 over 3 series')
Start('drivefile')
pause(7);

Set('drivefile gain',1.5)
if (Get('drivefile gain') ~= 1.5)
    warning('Default "drivefile gain" not set to 1.5')
end
Start('drivefile')
pause(7);

Set('drivefile gain',2)
if (Get('drivefile gain') ~= 2)
    warning('Default "drivefile gain" not set to 2')
end
Start('drivefile')
pause(7);
Set('state','off')

%% Datalogger Thread
% Run section, to check whether the datalogger thread and settings work. No 
% warnings should be displayed.
logname = 'logtemp';
Set('dataloggerThread',1,logname,...
    'sampletime');
Start('dataloggerThread');
pause(3)
Stop('dataloggerThread');
data = load(logname);
if (abs(1/mean(diff(data))-2048) > 1)
    warning('DataloggerThread not set to 2048 Hz')
end

Set('dataloggerThread',2,logname,...
    'sampletime');
Start('dataloggerThread');
pause(3)
Stop('dataloggerThread');
data = load(logname);
if (abs(1/mean(diff(data))-1024) > 1)
    warning('DataloggerThread not set to 1024 Hz')
end

%% Datalogger Flush
% Run section, to check whether the datalogger flush and settings work. No 
% warnings should be displayed.
Set('dataloggerFlush',768,1,...
    'sampletime');
Start('dataloggerFlush');
pause(1.1)
data = Get('dataloggerFlush');
Stop('dataloggerFlush');

if (abs(1/mean(diff(data))-2048) > 1)
    warning('DataloggerFlush not set to 2048 Hz')
end
if (numel(data) ~= 768)
    warning('DataloggerFlush size not set to 768')
end

Set('dataloggerFlush',512,2,...
    'sampletime');
Start('dataloggerFlush');
pause(1.1)
data = Get('dataloggerFlush');
Stop('dataloggerFlush');

if (abs(1/mean(diff(data))-1024) > 1)
    warning('DataloggerFlush not set to 1024 Hz')
end
if (numel(data) ~= 512)
    warning('DataloggerFlush size not set to 512')
end
