--[[ for more info github.com/AmirALiZzZ
AmirALiZzZ ]]
ClientBridge = {}

local function started(r) return GetResourceState(r) == 'started' end

function ClientBridge.Notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

local function dead()
    return IsPedDeadOrDying(PlayerPedId(), true)
end

function ClientBridge.Revive()
    if not dead() then return end
    local framework = false
    if started('esx_ambulancejob') then
        TriggerEvent('esx_ambulancejob:revive')
        framework = true
    end
    if started('qb-ambulancejob') or started('qbx_medical') then
        TriggerEvent('hospital:client:Revive')
        framework = true
    end
    TriggerEvent('medic:revive', true)
    if framework then
        local limit = GetGameTimer() + 4000
        while GetGameTimer() < limit and (dead() or not IsScreenFadedIn()) do Wait(100) end
    else
        Wait(300)
    end
    if dead() then
        local ped = PlayerPedId()
        local c = GetEntityCoords(ped)
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, GetEntityHeading(ped), true, false)
        ClearPedBloodDamage(PlayerPedId())
    end
    if IsScreenFadedOut() then DoScreenFadeIn(500) end
end

function ClientBridge.InfiniteAmmo()
    return Config.InfiniteAmmo and not started('ox_inventory')
end
