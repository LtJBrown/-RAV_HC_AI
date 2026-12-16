/*
    Run an on-demand server-side integrity audit of RAV mission state.
    Usage: [] call rav_fnc_runDiagnostics;
    Returns a HashMap containing ok, counts, warnings, and checkedAt.
    This function observes state only; it does not repair or mutate mission records.
*/
if (!isServer) exitWith {createHashMapFromArray [["ok", false], ["error", "SERVER_ONLY"]]};

private _warnings = [];
private _counts = createHashMap;

private _objectives = missionNamespace getVariable ["rav_objectives", []];
_counts set ["objectives", count _objectives];
{
    if (isNil {_x get "id"} || {(_x getOrDefault ["id", ""]) isEqualTo ""}) then {
        _warnings pushBack "Objective record is missing an ID.";
    };
    if (isNil {_x get "position"} || {count (_x getOrDefault ["position", []]) < 2}) then {
        _warnings pushBack format ["Objective %1 has no valid position.", _x getOrDefault ["id", "UNKNOWN"]];
    };
} forEach _objectives;

private _reserves = missionNamespace getVariable ["rav_reinforcement_reserves", createHashMap];
private _reserveAvailable = 0;
private _reserveDeployed = 0;
{
    private _record = _reserves get _x;
    private _group = _record getOrDefault ["group", grpNull];
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    if (_status isEqualTo "AVAILABLE") then {_reserveAvailable = _reserveAvailable + 1};
    if (_status isEqualTo "DEPLOYED") then {_reserveDeployed = _reserveDeployed + 1};
    if (isNull _group) then {
        _warnings pushBack format ["Reserve %1 references a null group.", _x];
    } else {
        if (_status isEqualTo "AVAILABLE" && {!local _group}) then {
            _warnings pushBack format ["Available reserve %1 is not server-local.", _x];
        };
    };
} forEach (keys _reserves);
_counts set ["reserves", count _reserves];
_counts set ["reservesAvailable", _reserveAvailable];
_counts set ["reservesDeployed", _reserveDeployed];

private _assets = missionNamespace getVariable ["rav_transport_assets", createHashMap];
private _assetsAvailable = 0;
private _assetsAssigned = 0;
{
    private _record = _assets get _x;
    private _vehicle = _record getOrDefault ["vehicle", objNull];
    private _status = _record getOrDefault ["status", "UNKNOWN"];
    if (_status isEqualTo "AVAILABLE") then {_assetsAvailable = _assetsAvailable + 1};
    if (_status in ["ASSIGNED", "SUPPLY_DELIVERY"]) then {_assetsAssigned = _assetsAssigned + 1};
    if (isNull _vehicle) then {
        _warnings pushBack format ["Transport asset %1 references a null vehicle.", _x];
    } else {
        if (_status isEqualTo "AVAILABLE" && {!alive _vehicle}) then {
            _warnings pushBack format ["Available transport asset %1 references a destroyed vehicle.", _x];
        };
        if (_status isEqualTo "AVAILABLE" && {!local _vehicle}) then {
            _warnings pushBack format ["Available transport asset %1 is not server-local.", _x];
        };
    };
} forEach (keys _assets);
_counts set ["transportAssets", count _assets];
_counts set ["transportAvailable", _assetsAvailable];
_counts set ["transportAssigned", _assetsAssigned];

private _points = missionNamespace getVariable ["rav_supply_points", createHashMap];
{
    private _pointId = _x;
    private _point = _points get _pointId;
    private _stock = _point getOrDefault ["stock", createHashMap];
    {
        private _amount = _stock getOrDefault [_x, -1];
        if !(_amount isEqualType 0 && {_amount >= 0}) then {
            _warnings pushBack format ["Supply point %1 has invalid %2 stock.", _pointId, _x];
        };
    } forEach ["AMMO", "FUEL", "REPAIR", "MEDICAL"];
} forEach (keys _points);
_counts set ["supplyPoints", count _points];

private _deliveries = missionNamespace getVariable ["rav_supply_deliveries", createHashMap];
private _deliveriesActive = 0;
private _deliveriesFailed = 0;
private _deliveriesReserved = 0;
{
    private _delivery = _deliveries get _x;
    private _status = _delivery getOrDefault ["status", "UNKNOWN"];
    if (_status in ["QUEUED", "WAITING_STOCK", "WAITING_ASSET", "TO_SOURCE", "LOADING", "TO_DESTINATION", "UNLOADING"]) then {
        _deliveriesActive = _deliveriesActive + 1;
    };
    if (_status isEqualTo "FAILED") then {_deliveriesFailed = _deliveriesFailed + 1};
    if (_delivery getOrDefault ["stockReserved", false]) then {_deliveriesReserved = _deliveriesReserved + 1};
    if (_status isEqualTo "FAILED" && {_delivery getOrDefault ["stockReserved", false]}) then {
        _warnings pushBack format ["Failed delivery %1 still has reserved stock; reconcile it explicitly.", _x];
    };
} forEach (keys _deliveries);
_counts set ["supplyDeliveries", count _deliveries];
_counts set ["deliveriesActive", _deliveriesActive];
_counts set ["deliveriesFailed", _deliveriesFailed];
_counts set ["deliveriesWithReservedStock", _deliveriesReserved];

private _result = createHashMapFromArray [
    ["ok", count _warnings isEqualTo 0],
    ["checkedAt", diag_tickTime],
    ["counts", _counts],
    ["warnings", _warnings]
];

["Diagnostics complete: %1 warning(s), %2 objective(s), %3 reserve(s), %4 transport asset(s), %5 supply point(s), %6 delivery record(s).", [count _warnings, count _objectives, count _reserves, count _assets, count _points, count _deliveries]] call rav_fnc_log;
{
    ["DIAGNOSTIC WARNING: %1", [_x]] call rav_fnc_log;
} forEach _warnings;

missionNamespace setVariable ["rav_last_diagnostics", _result];
_result
