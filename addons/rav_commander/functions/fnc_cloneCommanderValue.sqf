/* Deep-copy RAV state containers while retaining live Arma object references. */
params ["_value"];
if (_value isEqualType []) exitWith {
    private _copy = [];
    { _copy pushBack ([_x] call rav_fnc_cloneCommanderValue); } forEach _value;
    _copy
};
if (_value isEqualType createHashMap) exitWith {
    private _copy = createHashMap;
    {
        _copy set [_x, [_value get _x] call rav_fnc_cloneCommanderValue];
    } forEach (keys _value);
    _copy
};
_value
