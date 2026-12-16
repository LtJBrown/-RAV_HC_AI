#include "script_component.hpp"

class CfgPatches {
    class rav_transport {
        name = "RAV HC AI - Transport";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"rav_core"};
        author = "RAV HC AI Development";
    };
};

class CfgFunctions {
    class rav {
        class transport {
            file = "\\z\\rav\\addons\\transport\\functions";
            class registerTransport {};
            class unregisterTransport {};
            class requestTransport {};
            class processTransport {};
            class cancelTransport {};
            class releaseTransport {};
        };
    };
};
