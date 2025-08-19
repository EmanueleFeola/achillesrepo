function M=readlog(filestring,n)
%% filestring= full filename, n=number of columns;
[fid,~]=fopen(filestring);

h = waitbar(0,'Storing data, please wait');
% read contents of logger
X=textscan(fid,'%s','BufSize',4095^2);
A=X{:};
% find start of data
waitbar(0.3,h);

idx1=[];
ii=0;
while isempty(idx1)&& ii<length(A);
    ii=ii+1;
    if strcmp(cell2mat(A(ii)),'[DATA]')==1;
        idx1=ii;
    end
end

waitbar(0.6,h);

% some checks
idxM1=idx1+1:length(A);
N=length(idxM1);
if rem(N,n) ~= 0
    disp('number of columns does not match data size-> check data file')
    M=[];
else
    M=reshape(str2double(A(idxM1))',n,N/n)';
    disp(['Data length = ' num2str(N/n) ' Samples with ' num2str(n) ' columns'])
end

waitbar(1,h)
close(h)
