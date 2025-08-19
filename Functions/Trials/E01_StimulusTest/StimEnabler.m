classdef StimEnabler < AchillesGUI.HiddenHandle
%StimEnabler Class to enable/disable stimulation via GUI callback, requires pass by reference

    properties
        % Flag that stimulation is enabled (if true)
        isEnabled = 0;
    end
    
    %%% ORDINARY METHODS %%%
    methods        
        function fcnEnable(obj,Handle,Event) %#ok<INUSD>
            % Sets stimulation flag to enabled
            %
            %  SYNTAX
            %  fcnEnable(obj,Handle,Event)
            %  obj.fcnEnable(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIButtongroup Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            obj.isEnabled = 1;
        end
        
        function fcnDisable(obj,Handle,Event) %#ok<INUSD>
            % Sets stimulation flag to disabled
            %
            %  SYNTAX
            %  fcnDisable(obj,Handle,Event)
            %  obj.fcnDisable(Handle,Event)
            %
            %  INPUTS
            %  Handle = Info regarding handle that triggered callback (UIButtongroup Object) [unused]
            %  Event  = Info regarding event trigger (ActionData Object) [unused]
            
            obj.isEnabled = 0;
        end
    end
end
