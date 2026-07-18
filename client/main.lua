local function checkMissionLocation(coords, radius)
    local result = nil
    local done = false
    
    local uniqueId = "check_" .. GetGameTimer() .. "_" .. math.random(100000, 999999)
    
    RegisterNetEvent(uniqueId, function(isReserved)
        result = isReserved
        done = true
    end)
    
    TriggerServerEvent('Nt_Missions_Manager:CheckMissionLocation', coords, radius, uniqueId)
    
    local timeout = GetGameTimer() + 5000
    while not done and GetGameTimer() < timeout do
        Wait(0)
    end
        
    return result or false
end

exports("CheckMissionLocation", checkMissionLocation)

--[[
RegisterCommand("MMCheck", function()
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then
        return
    end

    local coords = GetEntityCoords(ped)
    local radius = 5.0
    local isReserved = exports["Nt_Missions_Manager"]:CheckMissionLocation(coords, radius)
    local status = isReserved and "reserved" or "available"

    print(("[Nt_Missions_Manager] /MMCheck location is %s."):format(status))
end, false)

RegisterCommand("MMPrint", function(_, args)
    local scriptName = args[1]
    if not scriptName or scriptName == "" then
        print("[Nt_Missions_Manager] Usage: /MMPrint <script_name>")
        return
    end

    TriggerServerEvent("Nt_Missions_Manager:ReportScriptReservations", scriptName)
end, false)

--]]

RegisterNetEvent("Nt_Missions_Manager:ScriptReservationsReport", function(scriptName, reservations)
    if type(scriptName) ~= "string" or scriptName == "" then
        return
    end

    if not reservations or #reservations == 0 then
        print(("[Nt_Missions_Manager] No reservations found for %s."):format(scriptName))
        return
    end

    print(("[Nt_Missions_Manager] Reservations for %s:"):format(scriptName))
    for index, reservation in ipairs(reservations) do
        local coords = reservation.coords
        local coordText
        if coords then
            coordText = ("x=%.2f y=%.2f z=%.2f"):format(coords.x or 0.0, coords.y or 0.0, coords.z or 0.0)
        else
            coordText = "unknown"
        end

        local radiusValue = tonumber(reservation.radius) or 0.0
        print(("[Nt_Missions_Manager]  %d: %s radius=%.2f"):format(index, coordText, radiusValue))
    end
end)
