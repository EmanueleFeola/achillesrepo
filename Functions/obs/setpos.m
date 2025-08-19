  
function setpos(x0,k1,k2,Set,Get,Start,Remove,Stop,Create)
%% Bring to zero position
   %create virtual environment
%    x0=0;
%    k1=10;
%    k2=100
    Ke = k1;            %stiffness after release
    Ie = 0.1;           %inertia (original value = 0.1)
    Be = 1;             %damping (original value = 0)
    steps=100;          %No. discrete 'stiffening' steps
    Startposition = x0; 
    Set('state','torque')

    Remove('all')
    Create('spring','MySpring')
    Create('damper','MyDamper')

    %set virtual environment
    Set('MySpring','pos',Startposition,'stiffness',Ke,'effectmaxtorque',100,'dampfactor',0)
    Set('MyDamper','dampcoef',Be)

    Start('MySpring','MyDamper')

    Set('inertia',Ie)

    Kt=logspace(log10(Ke),log10(k2),steps);
%     It=logspace(log10(Ie),log10(100),steps);
    Bt=logspace(log10(10),log10(100),steps);
    disp('Stiffening spring...')
    h = waitbar(0,'Setting Position, please wait');

    for ii=1:length(Kt)
        Kcur=Kt(ii);
        Bcur=Bt(ii);
%         Icur=It(ii);
        Set('MySpring','pos',Startposition,'stiffness',Kcur,'effectmaxtorque',100,'dampfactor',0)
        Set('MyDamper','dampcoef',Bcur)
%         Set('inertia',Icur)

        waitbar(ii/length(Kt),h);
        pause(1/steps);
    end
    close(h);
    %% wait for zero speed to set position mode
    fixed=0;
    while fixed==0
        dtdum=0.01;
        x1=Get('measpos');
        pause(dtdum);
        x2=Get('measpos');
        v=(x2-x1)/dtdum;
        if v<0.0001;
           Set('state','off')
           Set('state','position')
           fixed=1;
        end
     end
    disp('Achilles in position mode')

%     Stop('MySpring','MyDamper')
% Remove('all')
