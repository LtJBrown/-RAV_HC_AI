#include "script_component.hpp"

class CfgPatches {
    class rav_core {
        name = "RAV HC AI - Core";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"cba_main", "rav_main"};
        author = "RAV HC AI Development";
    };
};

class CfgFunctions {
    class rav {
        class core {
            file = "\z\rav\addons\core\functions";
            class preInit { preInit = 1; };
            class postInit { postInit = 1; };
            class initServer {};
            class serverLoop {};
            class collectSnapshot {};
            class log {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        mode = 1;
        jip = 0;
        class rav_fnc_requestStatus { allowedTargets = 1; };
    };
    class Commands {
        mode = 0;
        jip = 0;
    };
};
