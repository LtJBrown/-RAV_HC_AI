/* Apply side doctrine to otherwise conservative tactical decisions. */
if (!isServer) exitWith {createHashMap};
params [
    ["_objectives", [], [[]]],
    ["_assessments", createHashMap, [createHashMap]],
    ["_decisions", createHashMap, [createHashMap]],
    ["_strategicPicture", createHashMap, [createHashMap]]
];
private _doctrine = toUpper (missionNamespace getVariable ["rav_commander_doctrine", "AUTO"]);
if !(_doctrine in ["AUTO", "OFFENSIVE", "DEFENSIVE", "BALANCED"]) then {_doctrine = "AUTO";};
private _sideId = missionNamespace getVariable ["rav_commander_active_instance", ""];
private _instances = missionNamespace getVariable ["rav_commander_instances", createHashMap];
private _instance = _instances getOrDefault [_sideId, createHashMap];
private _side = _instance getOrDefault ["side", sideUnknown];
private _changed = 0;

{
    private _objective = _x;
    private _id = _objective getOrDefault ["id", ""];
    private _assessment = _assessments getOrDefault [_id, createHashMap];
    private _decision = _decisions getOrDefault [_id, createHashMap];
    if (_id isNotEqualTo "" && {count _decision > 0} && {(_objective getOrDefault ["side", sideUnknown]) isEqualTo _side}) then {
        private _threat = _assessment getOrDefault ["threatScore", 0];
        private _ratio = _assessment getOrDefault ["forceRatio", 99];
        private _confidence = _assessment getOrDefault ["attackTargetConfidence", 0];
        private _posture = _decision getOrDefault ["posture", "HOLD"];
        private _urgency = _decision getOrDefault ["urgency", 0];
        private _sectorId = _objective getOrDefault ["strategicSectorId", ""];
        private _sector = _strategicPicture getOrDefault [_sectorId, createHashMap];
        private _sectorStatus = _sector getOrDefault ["status", "NEUTRAL"];
        private _sectorOwner = _sector getOrDefault ["owner", sideUnknown];
        private _sectorPressure = _sectorStatus in ["CONTESTED", "CAPTURING"] || {
            _sectorOwner in [west, east, resistance] && {_sectorOwner isNotEqualTo _side}
        };

        switch (_doctrine) do {
            case "OFFENSIVE": {
                if (_threat >= 0.45 && {_confidence >= 0.25} && {_ratio >= 1.1}) then {
                    _posture = "ATTACK";
                    _urgency = (_urgency max 55) min 90;
                } else {
                    if (_threat >= 0.45 || {_sectorPressure}) then {
                        _posture = "REINFORCE";
                        _urgency = (_urgency max 55) min 85;
                    };
                };
            };
            case "DEFENSIVE": {
                if (_threat >= 0.45 || {_sectorPressure}) then {
                    if (_ratio < 1.25) then {
                        _posture = "DEFEND";
                        _urgency = (_urgency max 65) min 95;
                    } else {
                        _posture = "REINFORCE";
                        _urgency = (_urgency max 50) min 80;
                    };
                } else {
                    if (_posture isEqualTo "ATTACK") then {_posture = "HOLD";};
                };
            };
            case "BALANCED": {
                if (_sectorPressure) then {_urgency = (_urgency + 10) min 95;};
                if (_threat >= 0.45 && {_ratio < 0.9} && {!(_posture isEqualTo "DEFEND")}) then {
                    _posture = "DEFEND";
                    _urgency = (_urgency max 60) min 90;
                };
            };
            default {};
        };

        if (_posture isNotEqualTo (_decision getOrDefault ["posture", "HOLD"])) then {_changed = _changed + 1;};
        _decision set ["posture", _posture];
        _decision set ["urgency", _urgency];
        _decision set ["doctrine", _doctrine];
        _decision set ["sectorId", _sectorId];
        _decision set ["sectorControl", _sectorStatus];
        _decision set ["sectorPressure", _sectorPressure];
        _decision set ["strategicDecisionAt", diag_tickTime];
        _decisions set [_id, _decision];
    };
} forEach _objectives;
missionNamespace setVariable ["rav_tactical_decisions", _decisions];
createHashMapFromArray [["doctrine", _doctrine], ["decisionsAdjusted", _changed]]
