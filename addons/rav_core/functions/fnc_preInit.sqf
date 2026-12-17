/*
    Pre-initialization: declare shared mission state only.
    World-dependent initialization starts in fnc_postInit after functions load.
*/
missionNamespace setVariable ["rav_core_initialized", false];
missionNamespace setVariable ["rav_core_version", "3.0.0"];
missionNamespace setVariable ["rav_core_debug", false];
true
