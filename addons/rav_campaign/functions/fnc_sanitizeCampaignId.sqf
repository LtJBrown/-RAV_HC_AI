/*
    Convert a campaign name into a stable profileNamespace key suffix.
*/
params [["_value", "RAV_CAMPAIGN", [""]]];
private _allowed = [];
{
    private _code = _x;
    if (_code >= 65 && {_code <= 90}) then {_code = _code + 32;};
    if ((_code >= 97 && {_code <= 122}) || {_code >= 48 && {_code <= 57}} || {_code isEqualTo 95}) then {
        _allowed pushBack _code;
    } else {
        _allowed pushBack 95;
    };
} forEach (toArray _value);
private _result = toString _allowed;
if (_result isEqualTo "") then {_result = "rav_campaign";};
_result
