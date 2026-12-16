/*
    Post-initialization entry point. All CfgFunctions have been compiled.
*/
if (isServer) then {
    [] call rav_fnc_initServer;
};
true
