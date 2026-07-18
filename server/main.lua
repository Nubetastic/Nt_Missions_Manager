local reservations = {}
local reservationsByHost = {}
local randomSeeded = false
local debug = false

local function ensureRandomSeeded()
    if randomSeeded then
        return
    end
    randomSeeded = true
    math.randomseed(GetGameTimer())
    math.random()
    math.random()
    if debug then
        print('[Nt_Missions_Manager] Random generator seeded')
    end
end

local function generateReservationId()
    ensureRandomSeeded()
    local id
    repeat
        id = string.format("loc:%d:%d", GetGameTimer(), math.random(100000, 999999))
    until not reservations[id]
    if debug then
        print(('[Nt_Missions_Manager] Generated reservation id %s'):format(id))
    end
    return id
end

local function normalizeCoords(coords)
    if not coords then
        return nil
    end
    local coordsType = type(coords)
    if coordsType == "vector3" then
        return coords
    end
    if coordsType == "table" then
        local x = coords.x or coords[1]
        local y = coords.y or coords[2]
        local z = coords.z or coords[3]
        x = tonumber(x)
        y = tonumber(y)
        z = tonumber(z)
        if x and y and z then
            return vector3(x + 0.0, y + 0.0, z + 0.0)
        end
    end
    return nil
end

local function calculateDistance(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function recordReservation(reservationId, data)
    reservations[reservationId] = data
    local hostKey = data.hostId
    if hostKey then
        local hostBucket = reservationsByHost[hostKey]
        if not hostBucket then
            hostBucket = {}
            reservationsByHost[hostKey] = hostBucket
        end
        hostBucket[reservationId] = true
    end
    if debug then
        print(('[Nt_Missions_Manager] Recorded %s for host %s'):format(reservationId, hostKey or 'none'))
    end
end

local function detachReservation(reservationId, reason)
    local reservation = reservations[reservationId]
    if not reservation then
        return nil
    end
    reservations[reservationId] = nil
    local hostKey = reservation.hostId
    if hostKey then
        local hostBucket = reservationsByHost[hostKey]
        if hostBucket then
            hostBucket[reservationId] = nil
            if not next(hostBucket) then
                reservationsByHost[hostKey] = nil
            end
        end
    end
    if reason and debug then
        print(('[Nt_Missions_Manager] Released %s (%s)'):format(reservationId, reason))
    end
    return reservation
end

local function reserveMissionLocation(scriptName, hostId, coords, radius, timeoutSeconds)
    if type(scriptName) ~= "string" or scriptName == "" then
        return false, "invalid_script"
    end
    if debug then
        print(('[Nt_Missions_Manager] Reserve request from %s with host %s'):format(scriptName, hostId or 'none'))
    end
    local hostKey
    if hostId ~= nil and hostId ~= "" then
        local numericHost = tonumber(hostId)
        if not numericHost or not GetPlayerName(numericHost) then
            if debug then
                print(('[Nt_Missions_Manager] Reserve request failed invalid host %s'):format(tostring(hostId)))
            end
            return false, "invalid_host"
        end
        hostKey = tostring(numericHost)
    end
    local normalizedCoords = normalizeCoords(coords)
    if not normalizedCoords then
        if debug then
            print(('[Nt_Missions_Manager] Reserve request failed invalid coords from %s'):format(scriptName))
        end
        return false, "invalid_coords"
    end
    local numericRadius = tonumber(radius)
    if not numericRadius or numericRadius <= 0 then
        if debug then
            print(('[Nt_Missions_Manager] Reserve request failed invalid radius from %s'):format(scriptName))
        end
        return false, "invalid_radius"
    end
    local numericTimeout = tonumber(timeoutSeconds)
    if not numericTimeout or numericTimeout <= 0 then
        if debug then
            print(('[Nt_Missions_Manager] Reserve request failed invalid timeout from %s'):format(scriptName))
        end
        return false, "invalid_timeout"
    end
    local timeoutMs = math.floor(numericTimeout * 1000)
    for _, reservation in pairs(reservations) do
        local distance = calculateDistance(reservation.coords, normalizedCoords)
        if distance <= reservation.radius + numericRadius then
            if debug then
                print(('[Nt_Missions_Manager] Reserve request for %s blocked by existing reservation %s'):format(scriptName, reservation.scriptName or 'unknown'))
            end
            return false, "location_blocked"
        end
    end
    local reservationId = generateReservationId()
    local data = {
        scriptName = scriptName,
        hostId = hostKey,
        coords = normalizedCoords,
        radius = numericRadius,
        expiresAt = GetGameTimer() + timeoutMs
    }
    recordReservation(reservationId, data)
    if debug then
        print(('[Nt_Missions_Manager] Reserved %s for %s'):format(reservationId, scriptName))
    end
    return true, reservationId
end

local function isMissionLocationReserved(coords, radius)
    local normalizedCoords = normalizeCoords(coords)
    if not normalizedCoords then
        if debug then
            print('[Nt_Missions_Manager] Check request failed invalid coords')
        end
        return false, "invalid_coords"
    end
    local numericRadius = tonumber(radius)
    if not numericRadius or numericRadius <= 0 then
        if debug then
            print('[Nt_Missions_Manager] Check request failed invalid radius')
        end
        return false, "invalid_radius"
    end
    for _, reservation in pairs(reservations) do
        local distance = calculateDistance(reservation.coords, normalizedCoords)
        if distance <= reservation.radius + numericRadius then
            if debug then
                print('[Nt_Missions_Manager] Check request location is reserved')
            end
            return true
        end
    end
    return false
end

local function clearScriptReservations(scriptName)
    if type(scriptName) ~= "string" or scriptName == "" then
        return
    end
    local pending = {}
    for reservationId, reservation in pairs(reservations) do
        if reservation.scriptName == scriptName then
            pending[#pending + 1] = reservationId
        end
    end
    for _, reservationId in ipairs(pending) do
        detachReservation(reservationId, "cleared_by_script_bulk")
    end
    if debug then
        print(('[Nt_Missions_Manager] Cleared %d reservations for %s'):format(#pending, scriptName))
    end
end

local function clearMissionLocation(scriptName, reservationId)
    if type(scriptName) ~= "string" or scriptName == "" then
        return
    end
    if type(reservationId) ~= "string" or reservationId == "" then
        if debug then
            print(('[Nt_Missions_Manager] Clear request failed invalid reservationId from %s'):format(scriptName))
        end
        return
    end
    local reservation = reservations[reservationId]
    if not reservation then
        if debug then
            print(('[Nt_Missions_Manager] Clear request failed reservation not found from %s'):format(scriptName))
        end
        return
    end
    if reservation.scriptName ~= scriptName then
        if debug then
            print(('[Nt_Missions_Manager] Clear request failed script mismatch for %s'):format(scriptName))
        end
        return
    end
    detachReservation(reservationId, "cleared_by_script")
    if debug then
        print(('[Nt_Missions_Manager] Cleared reservation %s for %s'):format(reservationId, scriptName))
    end
end

exports("ReserveMissionLocation", reserveMissionLocation)
exports("ClearMissionLocation", clearMissionLocation)
exports("ClearScriptReservations", clearScriptReservations)

RegisterNetEvent('Nt_Missions_Manager:CheckMissionLocation', function(coords, radius, responseId)
    local isReserved, _ = isMissionLocationReserved(coords, radius)
    TriggerClientEvent(responseId, source, isReserved)
end)

RegisterNetEvent('Nt_Missions_Manager:ReportScriptReservations', function(scriptName)
    if type(scriptName) ~= "string" or scriptName == "" then
        return
    end

    local matches = {}
    for _, reservation in pairs(reservations) do
        if reservation.scriptName == scriptName then
            matches[#matches + 1] = {
                coords = reservation.coords,
                radius = reservation.radius
            }
        end
    end

    TriggerClientEvent('Nt_Missions_Manager:ScriptReservationsReport', source, scriptName, matches)
end)

AddEventHandler("playerDropped", function()
    local hostKey = tostring(source)
    local hostBucket = reservationsByHost[hostKey]
    if not hostBucket then
        return
    end
    local pending = {}
    for reservationId in pairs(hostBucket) do
        pending[#pending + 1] = reservationId
    end
    if debug then
        print(('[Nt_Missions_Manager] Player %s dropped with %d reservations'):format(hostKey, #pending))
    end
    for _, reservationId in ipairs(pending) do
        detachReservation(reservationId, "host_disconnected")
    end
end)

CreateThread(function()
    while true do
        Wait(60000)
        local now = GetGameTimer()
        local expired = {}
        for reservationId, reservation in pairs(reservations) do
            if now >= reservation.expiresAt then
                expired[#expired + 1] = reservationId
            end
        end
        if debug and #expired > 0 then
            print(('[Nt_Missions_Manager] Expiring %d reservations'):format(#expired))
        end
        for _, reservationId in ipairs(expired) do
            detachReservation(reservationId, "timeout_reached")
        end
    end
end)
