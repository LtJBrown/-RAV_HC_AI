/*
    Returns current physical ammunition by magazine class.
    Result: HashMap magazineClass -> available round count.
*/
params [["_gun", objNull, [objNull]]];
private _result = createHashMap;
if (isNull _gun || {!alive _gun}) exitWith {_result};
{
    private _magazine = _x param [0, "", [""]];
    private _rounds = _x param [1, 0, [0]];
    if (_magazine isNotEqualTo "") then {
        _result set [_magazine, (_result getOrDefault [_magazine, 0]) + (_rounds max 0)];
    };
} forEach (magazinesAmmoFull _gun);
_result
