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
            file = "\\z\\rav\\addons\\core\\functions";
            class initServer {};
            class serverLoop {};
            class collectSnapshot {};
            class log {};
        };
    };
};

// Remote-execution policy is intentionally not defined by this addon.
// Mission authors retain control of their mission-wide CfgRemoteExec whitelist.
