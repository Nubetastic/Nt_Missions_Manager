# Nt Missions Manager Exports

Server-side scripts can reserve shared mission locations through the exports defined in `server/main.lua`. Reservations can optionally tie to a host player ID, are blocked by radius, and are automatically cleaned up when the host disconnects, when the timeout expires, or when the owning script releases them manually.

## ReserveMissionLocation

```
local success, result = exports['Nt_Missions_Manager']:ReserveMissionLocation(
    scriptName, hostId, coords, radius, timeoutSeconds
)
```

- `scriptName` (string): Unique identifier for the calling resource or subsystem. Only this script can release the reservation early.
- `hostId` (number|string or `nil`, optional): Server ID of the mission host. Supply it to enable automatic cleanup when that player drops; pass `nil` to skip host tracking for reservations not tied to a specific player.
- `coords` (`vector3` or table): Center point of the mission location. Tables should supply `x`, `y`, and `z` fields or array indexes.
- `radius` (number): Reservation radius in meters. Overlapping radii are rejected.
- `timeoutSeconds` (number): Duration before the reservation auto-expires. The manager checks expirations every 60 seconds.

Returns:
- `success` (boolean): `true` when the reservation is accepted.
- `result` (string): Reservation ID when successful, otherwise an error code (`invalid_script`, `invalid_host`, `invalid_coords`, `invalid_radius`, `invalid_timeout`, or `location_blocked`). Store the ID if you plan to clear the reservation manually.

Example:

```
local hostId = source
local coords = vector3(-271.5, 716.2, 114.2)
local radius = 150.0
local timeout = 900 -- 15 minutes

local ok, reservationId = exports['Nt_Missions_Manager']:ReserveMissionLocation(
    'nt_hunt_mission', hostId, coords, radius, timeout
)

if not ok then
    print(('[nt_hunt_mission] Could not reserve location (%s)'):format(reservationId))
    return
end

print(('Reserved hunt location %s'):format(reservationId))
```

## CheckMissionLocation
Client Side
```
local isReserved = exports['Nt_Missions_Manager']:CheckMissionLocation(coords, radius)
```

- `coords` (`vector3` or table): Location center to probe.
- `radius` (number): Radius in meters of the area you plan to use.

Returns `true` when any active reservation overlaps the supplied radius. Returns `false` when the spot is clear or when the input is invalid (check server console in debug mode for error details). This is useful for lightweight checks when you do not need to reserve the location.

## ClearMissionLocation

```
exports['Nt_Missions_Manager']:ClearMissionLocation(scriptName, reservationId)
```

- `scriptName` (string): Must match the name used during reservation; requests from other scripts are rejected.
- `reservationId` (string): The reservation ID returned by `ReserveMissionLocation`.

Call this when a mission ends early to release only that specific reservation location.

Example:

```
local ok, reservationId = exports['Nt_Missions_Manager']:ReserveMissionLocation(
    'nt_hunt_mission', hostId, coords, radius, timeout
)

if ok then
    -- ... do mission ...
    
    -- Clear when done
    exports['Nt_Missions_Manager']:ClearMissionLocation('nt_hunt_mission', reservationId)
end
```

## ClearScriptReservations

```
exports['Nt_Missions_Manager']:ClearScriptReservations(scriptName)
```

- `scriptName` (string): Script identifier used when reservations were created.

Use this during script startup to ensure no stale reservations remain from previous runs.

## Automatic Cleanup

- **Host disconnect**: Reservations with a host ID are released if that player leaves.
- **Timeout sweep**: A background thread releases reservations whose expiration time has passed, running once per minute.

Use these exports to coordinate mission locations across scripts and prevent overlapping encounters.
