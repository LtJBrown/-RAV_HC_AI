# Transport management API

RAV transport moves existing server-local AI groups using registered vehicles. It does not create vehicles, spawn units, or teleport passengers. All positions are ATL arrays. Run API calls on the server.

## Register a transport vehicle

```sqf
[westTruck, "GENERAL", 8, 60] call rav_fnc_registerTransport;
[westTruck, "MECHANIZED", 10, 85] call rav_fnc_registerTransport;
```

Arguments: vehicle, role, cargo capacity, selection priority. Set capacity explicitly when vehicle config cargo capacity is inaccurate. A `GENERAL` asset can satisfy any requested role.

## Request transport

```sqf
[
    "MOVE_ALPHA_TO_BRAVO",
    west,
    getPosATL pickupMarker,
    getPosATL destinationMarker,
    [alphaInfantryGroup],
    "GENERAL",
    900
] call rav_fnc_requestTransport;
```

Arguments: unique request ID, side, pickup ATL position, destination ATL position, passenger group array, required role, and request lifetime in seconds. Reusing an existing request ID is rejected. Requests are processed during commander cycles.

## Release, unregister, or cancel

```sqf
[westTruck] call rav_fnc_releaseTransport; // after confirming passengers are no longer aboard
[westTruck] call rav_fnc_unregisterTransport;
["MOVE_ALPHA_TO_BRAVO"] call rav_fnc_cancelTransport;
```

An assigned asset cannot be unregistered. `releaseTransport` manually resets an asset after mission-side recovery and refuses to release it while living passengers remain aboard. A request can only be cancelled while queued or after reaching a terminal failure/expiry state.

## Request states

- `QUEUED`: waiting for a compatible asset.
- `TO_PICKUP`: vehicle is moving to pickup.
- `BOARDING`: passenger groups have been ordered into cargo.
- `EN_ROUTE`: all living passengers are aboard and vehicle is moving to destination.
- `DISEMBARKING`: passengers have been ordered out.
- `COMPLETE`: all living passengers are out and the asset is available again.
- `EXPIRED`: request expired before dispatch.
- `FAILED`: vehicle or passenger workflow failed; mission-side recovery may be required.

## Limitations

- Ground transport only; no aircraft/LZ logic or threat-aware route planning.
- Passenger groups must be same-side, server-local, AI-only groups.
- Transport vehicles and their crew must remain server-local.
- The system does not automatically recover stranded passengers after vehicle loss or timeout.
- Test on a disposable mission before live use.
