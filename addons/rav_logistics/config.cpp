#include "script_component.hpp"

class CfgPatches {
    class rav_logistics {
        name = "RAV HC AI - Logistics";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"rav_core"};
        author = "RAV HC AI Development";
    };
};

class CfgFunctions {
    class rav {
        class logistics {
            file = "\\z\\rav\\addons\\logistics\\functions";
            class registerSupplyPoint {};
            class unregisterSupplyPoint {};
            class addSupplyStock {};
            class requestSupply {};
            class processSupplyRequests {};
        };
    };
};
