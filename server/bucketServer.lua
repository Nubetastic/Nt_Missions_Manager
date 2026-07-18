
RegisterNetEvent('Nt_Missions_Manager:PlayerBucket', function()
    local player = source
    TriggerClientEvent('bucketManager:client:receiveBucket', player, GetPlayerRoutingBucket(player))
end)

RegisterNetEvent('Nt_Missions_Manager:setBucket', function(bucketId)
    local player = source
    bucketId = tonumber(bucketId)
    
    if not bucketId or bucketId < 0 then
        print("^1[ERROR] Invalid bucket ID: " .. tostring(bucketId) .. "^0")
        return
    end
    
    print("^3Setting Player ID " .. tostring(player) .. " to Bucket: " .. tostring(bucketId) .. "^0")
    SetPlayerRoutingBucket(player, bucketId)
end)