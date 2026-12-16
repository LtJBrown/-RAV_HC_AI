/*
    Fuses independent observer reports for one hostile group track.

    Input observations:
      [positionATL, errorMarginMetres, confidence0to1, observerGroupNetId]

    Position is inverse-error weighted. Confidence gains modestly from
    additional independent observer groups and is capped below certainty.
*/
if (!isServer) exitWith { createHashMap };
params [["_observations", [], [[]]]];

private _sumX = 0;
private _sumY = 0;
private _sumZ = 0;
private _sumWeight = 0;
private _weightedError = 0;
private _bestConfidence = 0;
private _sources = [];
private _validCount = 0;

{
    _x params [
        ["_position", [], [[]]],
        ["_errorMargin", 1000, [0]],
        ["_confidence", 0.1, [0]],
        ["_sourceId", "", [""]]
    ];

    if (count _position >= 2 && {(_position select 0) isEqualType 0} && {(_position select 1) isEqualType 0}) then {
        private _error = (_errorMargin max 25) min 5000;
        private _weight = 1 / (_error * _error);
        _sumX = _sumX + ((_position select 0) * _weight);
        _sumY = _sumY + ((_position select 1) * _weight);
        _sumZ = _sumZ + ((if (count _position > 2) then {_position select 2} else {0}) * _weight);
        _sumWeight = _sumWeight + _weight;
        _bestConfidence = _bestConfidence max ((_confidence max 0) min 0.95);
        if !(_sourceId isEqualTo "") then {
            _sources pushBackUnique _sourceId;
        };
        _validCount = _validCount + 1;
    };
} forEach _observations;

if (_validCount isEqualTo 0 || {_sumWeight <= 0}) exitWith { createHashMap };

private _sourceCount = count _sources;
private _sourceBonus = ((_sourceCount - 1) max 0) * 0.04;
private _fusedConfidence = (_bestConfidence + _sourceBonus) min 0.98;

createHashMapFromArray [
    ["position", [_sumX / _sumWeight, _sumY / _sumWeight, _sumZ / _sumWeight]],
    ["errorMargin", (sqrt (1 / _sumWeight)) max 25],
    ["confidence", _fusedConfidence],
    ["sourceCount", _sourceCount],
    ["observationCount", _validCount]
]
