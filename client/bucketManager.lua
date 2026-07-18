local previousBucket = 0
local currentBucket = 0

CreateThread(function()
    while true do
        TriggerServerEvent('Nt_Missions_Manager:PlayerBucket')
        Wait(1000)
        if currentBucket ~= previousBucket then
            print("^3[Bucket Manager] Switched from Bucket " .. tostring(previousBucket) .. " to Bucket " .. tostring(currentBucket) .. "^0")
            previousBucket = currentBucket
        end
    end
end)


RegisterNetEvent('bucketManager:client:receiveBucket', function(bucket)
    currentBucket = bucket
end)

RegisterCommand('SPBucket', function(source, args, rawCommand)
    if not args[1] then
        print("^3Usage: /SPBucket <bucket_id>^0")
        return
    end
    
    local bucketId = tonumber(args[1])
    if not bucketId then
        print("^1Error: Bucket ID must be a number^0")
        return
    end
    
    TriggerServerEvent('Nt_Missions_Manager:setBucket', bucketId)
end, false)