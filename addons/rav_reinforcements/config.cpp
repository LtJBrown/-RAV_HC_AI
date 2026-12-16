#include "script_component.hpp"

class CfgPatches {
    class rav_reinforcements {
        name = "RAV HC AI - Reinforcements";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"rav_core", "rav_commander"};
        author = "RAV HC AI Development";
    };
};

class CfgFunctions {
    class rav {
        class reinforcements {
            file = "\z\rav\addons\reinforcements\functions";
            class registerReserve {};
            class unregisterReserve {};
            class requestReinforcements {};
            class processReinforcements {};
            class generateReinforcementNeeds {};
            class releaseReserve {};
        };
    };
};
