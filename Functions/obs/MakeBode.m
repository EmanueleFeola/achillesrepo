function varargout = MakeBode(varargin)
% [mHest,mf,mCoh] = MakeBode(fs,nBands,x,y,r) is a function to make a Bode
% plot of an open loop system or closed loop system (adding r).

    fs = varargin{1};
    nBands = varargin{2};
    x = varargin{3};
    y = varargin{4};


    N = length(x);
    T = N/fs;
    Nmax = N/2;

    X = fft(detrend(x),N);
    Y = fft(detrend(y),N);
    f = (0:1/T:fs)';
    
    X = X(1:Nmax);
    Y = Y(1:Nmax);
    f = f(1:Nmax);

    Sxx = 1/N*conj(X).*X;
    Sxy = 1/N*conj(X).*Y;
    Syy = 1/N*conj(Y).*Y;

    mSxy=freqAvg(Sxy,nBands);
    mSxx=freqAvg(Sxx,nBands);
    mSyy=freqAvg(Syy,nBands);
    mf = freqAvg(f,nBands);

    if nargin == 5
        r = varargin{5};
        R = fft(detrend(r),N);
        R = R(1:Nmax);
        Srx = 1/N*conj(R).*X;
        Sry = 1/N*conj(R).*Y;
        Srr = 1/N*conj(R).*R;
        mSrx=freqAvg(Srx,nBands);
        mSry=freqAvg(Sry,nBands);
        mSrr=freqAvg(Srr,nBands);
    end
    
    if nargin == 4
        varargout{1} = mSxy./mSxx;
        varargout{2} = mf;
        varargout{3} = (abs(mSxy).^2)./(mSxx.*mSyy);
        varargout{4} = f;
        varargout{5} = Sxx;
        varargout{6} = Sxy;
    elseif nargin == 5
        varargout{1} = mSry./mSrx;
        varargout{2} = mf;
        varargout{3} = (abs(mSrx).^2)./(mSrr.*mSxx);
        varargout{4} = f;
        varargout{5} = Srx;
        varargout{6} = Sry;
    end
    %%
    function [out] = freqAvg(in,nrbands)
    %
    % function [out] = freqAvg(in,nrbands)
    %
    % Averages the input 'in' over the number of frequency bands 'nrbands'
    % version: February 15, 2007

        N2 = length(in);

        [m,n]   = size(in);

        % 'in' should be a vector (not an array)
        if m > n
            in=in.';
        end


        Nmod    = floor((N2/nrbands));   % number of remaining frequencies after averaging
        tmp     = zeros(nrbands,Nmod);	% initialization of temporary matrix for averaging: nrband rows and nmod columns
        tmp(:)  = in(1:nrbands*Nmod);   % arrange the samples of 'in' in the elements of tmp.
        out     = mean(tmp,1);          % average over columns and make it a vector

        % If the input was a column vector, out needs to be transposed
        if m > n
            out = out.';
        end
    end
end