--[[ for more info github.com/AmirALiZzZ
AmirALiZzZ ]]
local RADIUS = Config.ZoneRange / 2
local PARACHUTE = `gadget_parachute`
local CONTROLS = { 24, 25, 45, 69, 70, 92, 140, 141, 142, 143, 170, 257, 263, 264 }

local world, active, inCapture, zoneId, isDead = 0, false, false, nil, false
local dropping, protected, joining, dying = false, false, false, false
local zones, blips = {}, {}
local returnCoords
local dropToken, session, roundToken = 0, 0, 0
local boardOpen, hudHidden, adminOpen = false, false, false
local captureSeconds, spawnHeight = Config.CaptureSeconds, Config.SpawnHeight

local function nui(action, data)
    SendNUIMessage({ action = action, data = data or {} })
end

local WEAPON_LABELS = {}
do
    local list = {
        WEAPON_UNARMED = 'Fist', WEAPON_KNIFE = 'Knife', WEAPON_NIGHTSTICK = 'Nightstick', WEAPON_BAT = 'Bat',
        WEAPON_CROWBAR = 'Crowbar', WEAPON_HAMMER = 'Hammer', WEAPON_MACHETE = 'Machete',
        WEAPON_PISTOL = 'Pistol', WEAPON_PISTOL_MK2 = 'Pistol Mk2', WEAPON_COMBATPISTOL = 'Combat Pistol',
        WEAPON_APPISTOL = 'AP Pistol', WEAPON_PISTOL50 = 'Pistol .50', WEAPON_SNSPISTOL = 'SNS Pistol',
        WEAPON_HEAVYPISTOL = 'Heavy Pistol', WEAPON_VINTAGEPISTOL = 'Vintage Pistol', WEAPON_REVOLVER = 'Revolver',
        WEAPON_MICROSMG = 'Micro SMG', WEAPON_SMG = 'SMG', WEAPON_SMG_MK2 = 'SMG Mk2', WEAPON_ASSAULTSMG = 'Assault SMG',
        WEAPON_COMBATPDW = 'PDW', WEAPON_MACHINEPISTOL = 'Machine Pistol', WEAPON_MINISMG = 'Mini SMG',
        WEAPON_ASSAULTRIFLE = 'AK-47', WEAPON_ASSAULTRIFLE_MK2 = 'AK-47 Mk2', WEAPON_CARBINERIFLE = 'Carbine Rifle',
        WEAPON_CARBINERIFLE_MK2 = 'Carbine Mk2', WEAPON_ADVANCEDRIFLE = 'Advanced Rifle', WEAPON_SPECIALCARBINE = 'Special Carbine',
        WEAPON_BULLPUPRIFLE = 'Bullpup Rifle', WEAPON_COMPACTRIFLE = 'Compact Rifle', WEAPON_MILITARYRIFLE = 'Military Rifle',
        WEAPON_PUMPSHOTGUN = 'Pump Shotgun', WEAPON_SAWNOFFSHOTGUN = 'Sawed-Off', WEAPON_ASSAULTSHOTGUN = 'Assault Shotgun',
        WEAPON_BULLPUPSHOTGUN = 'Bullpup Shotgun', WEAPON_HEAVYSHOTGUN = 'Heavy Shotgun', WEAPON_DBSHOTGUN = 'Double Barrel',
        WEAPON_MG = 'MG', WEAPON_COMBATMG = 'Combat MG', WEAPON_GUSENBERG = 'Gusenberg',
        WEAPON_SNIPERRIFLE = 'Sniper Rifle', WEAPON_HEAVYSNIPER = 'Heavy Sniper', WEAPON_MARKSMANRIFLE = 'Marksman Rifle',
        WEAPON_GRENADE = 'Grenade', WEAPON_MOLOTOV = 'Molotov', WEAPON_STICKYBOMB = 'Sticky Bomb', WEAPON_FLARE = 'Flare',
        WEAPON_RPG = 'RPG', WEAPON_RUN_OVER_BY_CAR = 'Vehicle', WEAPON_RAMMED_BY_CAR = 'Vehicle',
        WEAPON_FALL = 'Fall', WEAPON_EXPLOSION = 'Explosion', WEAPON_DROWNING = 'Drowning', WEAPON_FIRE = 'Fire',
    }
    for name, label in pairs(list) do
        WEAPON_LABELS[joaat(name) & 0xFFFFFFFF] = label
    end
end

local function weaponLabel(hash)
    return WEAPON_LABELS[(hash or 0) & 0xFFFFFFFF] or 'Unknown'
end

local function release()
    if not adminOpen then SetNuiFocus(false, false) end
end

local function setState(state)
    if not state then return end
    captureSeconds = state.captureSeconds or captureSeconds
    spawnHeight = state.spawnHeight or spawnHeight
    zones = {}
    for _, z in ipairs(state.zones or {}) do
        z.coords = vector3(z.x, z.y, z.z)
        zones[z.id] = z
    end
    if state.time then
        active = true
        nui('setTimer', { seconds = state.time })
    end
end

local function menuZones()
    local list = {}
    for id, z in pairs(zones) do
        list[#list + 1] = { id = id, zoneLabel = z.label, playerCount = z.players, maxPlayerCount = z.max, owner = z.captureBy }
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

local function setProtected(value)
    if protected == value then return end
    protected = value
    SetEntityInvincible(PlayerPedId(), value)
    LocalPlayer.state:set('spawnProtection', value, true)
    TriggerEvent('setSpawnProtectCap', value)
end

local function randomAround(center, radius)
    local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * radius
    return center.x + math.cos(a) * r, center.y + math.sin(a) * r
end

local function dropIn(zone)
    dropToken = dropToken + 1
    local token, c = dropToken, zone.coords
    local function current() return token == dropToken and inCapture end

    dropping = true
    setProtected(false)
    setProtected(true)

    local ped = PlayerPedId()
    local x, y = randomAround(c, Config.SpawnRadius)
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, true)
    SetEntityCoordsNoOffset(ped, x, y, c.z + spawnHeight, false, false, false)
    SetEntityHeading(ped, GetHeadingFromVector_2d(c.x - x, c.y - y))
    RequestCollisionAtCoord(x, y, c.z)
    Wait(600)
    if not current() then
        FreezeEntityPosition(ped, false)
        return
    end
    GiveWeaponToPed(ped, PARACHUTE, 1, false, false)
    FreezeEntityPosition(ped, false)
    TaskSkyDive(ped)

    CreateThread(function()
        local began, opened = GetGameTimer(), false
        while current() and GetGameTimer() - began < 45000 do
            Wait(150)
            local me = PlayerPedId()
            local height = GetEntityHeightAboveGround(me)
            local state = GetPedParachuteState(me)
            if Config.AutoParachute and not opened and state < 1 and IsPedFalling(me)
                and (GetEntityCoords(me).z - c.z) <= Config.ParachuteOpenHeight then
                ForcePedToOpenParachute(me)
                opened = true
            end
            if GetGameTimer() - began > 1500 and state < 1 and not IsPedFalling(me)
                and not IsPedInParachuteFreeFall(me) and (height < 3.0 or IsEntityInWater(me)) then
                break
            end
        end
        if token ~= dropToken then return end
        dropping = false
        if not inCapture then return setProtected(false) end
        SetPedArmour(PlayerPedId(), 100)
        Wait(Config.SpawnProtection * 1000)
        if token == dropToken then setProtected(false) end
    end)
end

local function removeBlips()
    for _, b in ipairs(blips) do RemoveBlip(b) end
    blips = {}
end

local function createBlips()
    removeBlips()
    for _, z in pairs(zones) do
        local blip = AddBlipForCoord(z.coords.x, z.coords.y, z.coords.z)
        SetBlipSprite(blip, 378)
        SetBlipScale(blip, 1.1)
        SetBlipColour(blip, 1)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(z.label)
        EndTextCommandSetBlipName(blip)
        local area = AddBlipForRadius(z.coords.x, z.coords.y, z.coords.z, RADIUS)
        SetBlipColour(area, 1)
        SetBlipAlpha(area, 80)
        blips[#blips + 1] = blip
        blips[#blips + 1] = area
    end
end

local function onDeath()
    isDead = true
    dropToken = dropToken + 1
    dropping = false
    setProtected(false)
    nui('showDeathScreen')
    nui('stopCaptureTimer')

    local ped = PlayerPedId()
    local killer = GetPedSourceOfDeath(ped)
    local killerId
    if killer and killer ~= 0 and killer ~= ped then
        if IsEntityAVehicle(killer) then killer = GetPedInVehicleSeat(killer, -1) end
        if killer ~= 0 and killer ~= ped and IsPedAPlayer(killer) then
            local index = NetworkGetPlayerIndexFromPed(killer)
            if index ~= -1 then killerId = GetPlayerServerId(index) end
        end
    end
    local cause = weaponLabel(GetPedCauseOfDeath(ped))
    SetTimeout(300, function() TriggerServerEvent('ar_capture:reportKill', killerId, cause) end)
end

local function startLoops()
    session = session + 1
    local id = session
    local function running() return inCapture and id == session end
    local lastDamage, lastShot, healing, contesting = 0, 0, false, false

    local function heal(value)
        if healing == value then return end
        healing = value
        nui(value and 'showHeal' or 'hideHeal')
    end

    local handler = AddEventHandler('gameEventTriggered', function(name, args)
        if name == 'CEventNetworkEntityDamage' and args[1] == PlayerPedId() then
            lastDamage = GetGameTimer()
            heal(false)
        end
    end)

    CreateThread(function()
        while running() do
            local ped = PlayerPedId()
            local zone = zones[zoneId]
            if zone and zone.world == world then
                local c = zone.coords
                local g, b = 20, 35
                if zone.mine then g, b = 255, 255 end
                DrawMarker(1, c.x, c.y, c.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 100.0, 255, g, b, 110, false, false, 2, false, nil, nil, false)
                DrawMarker(1, c.x, c.y, c.z - 50.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Config.ZoneRange, Config.ZoneRange, 500.0, 255, g, b, 60, false, false, 2, false, nil, nil, false)
            end
            if IsPedShooting(ped) then
                lastShot = GetGameTimer()
                heal(false)
            end
            if dropping or protected then
                for i = 1, #CONTROLS do DisableControlAction(0, CONTROLS[i], true) end
                DisablePlayerFiring(PlayerId(), true)
            end
            Wait(0)
        end
    end)

    CreateThread(function()
        local reported, lastInside, retryAt = false, nil, 0
        while running() do
            local ped = PlayerPedId()
            local zone = zones[zoneId]
            local pedDead = IsPedDeadOrDying(ped, true)
            local now = GetGameTimer()

            if pedDead then
                if not reported and not joining and active then
                    reported = true
                    onDeath()
                end
            else
                reported = false
            end

            local onFlag = false
            if zone and zone.world == world and not joining and not dropping and not pedDead then
                local coords = GetEntityCoords(ped)
                if #(coords.xy - zone.coords.xy) <= RADIUS then
                    lastInside = coords
                else
                    local back = lastInside or zone.coords
                    SetEntityCoords(ped, back.x, back.y, back.z - 1.0, false, false, false, false)
                    SetPedToRagdoll(ped, 1500, 1500, 0, false, false, false)
                end
                onFlag = not zone.mine and #(coords - zone.coords) <= 1.8
            else
                lastInside = nil
            end

            if onFlag and not contesting and now >= retryAt then
                contesting = true
                retryAt = now + 1000
                nui('startCaptureTimer', { seconds = captureSeconds })
                TriggerServerEvent('ar_capture:contest')
            elseif contesting and onFlag and now - retryAt > captureSeconds * 1000 + 1000 then
                contesting = false
            elseif contesting and not onFlag then
                contesting = false
                nui('stopCaptureTimer')
                TriggerServerEvent('ar_capture:stopContest')
            end
            Wait(200)
        end
    end)

    CreateThread(function()
        while running() do
            local ped = PlayerPedId()
            local now = GetGameTimer()
            local health, max = GetEntityHealth(ped), GetEntityMaxHealth(ped)

            if not HasPedGotWeapon(ped, PARACHUTE, false) then GiveWeaponToPed(ped, PARACHUTE, 1, false, false) end
            local weapon = GetSelectedPedWeapon(ped)
            if ClientBridge.InfiniteAmmo() and weapon ~= `WEAPON_UNARMED` and weapon ~= `WEAPON_MOLOTOV` and weapon ~= `WEAPON_FLARE` then
                SetPedAmmo(ped, weapon, 50)
            end

            if not IsPedDeadOrDying(ped, true) and health < max and now - lastDamage >= 5000 and now - lastShot >= 5000 then
                heal(true)
                SetEntityHealth(ped, math.min(health + 1, max))
            else
                heal(false)
            end
            Wait(1000)
        end
        heal(false)
        RemoveEventHandler(handler)
    end)
end

local function exitCapture()
    if not inCapture then return end
    inCapture, joining, dropping, boardOpen = false, false, false, false
    dropToken = dropToken + 1
    zoneId = nil

    TriggerServerEvent('ar_capture:exit')
    release()
    removeBlips()
    nui('setVisible', { visible = false })
    nui('closeSpawnMenu')
    nui('closeScoreboard')
    nui('hideFlagOwner')
    nui('clearFlagContested')
    nui('clearKillFeed')
    nui('hideDeathScreen')
    nui('stopCaptureTimer')

    ClientBridge.Revive()
    isDead = false
    setProtected(false)
    FreezeEntityPosition(PlayerPedId(), false)
    if returnCoords then
        SetEntityCoords(PlayerPedId(), returnCoords.x, returnCoords.y, returnCoords.z - 0.9, false, false, false, false)
        returnCoords = nil
    end
    TriggerEvent('event', false)
    TriggerEvent('ar_capture:inCapture', false)
end

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(200) end
    Wait(2000)
    TriggerServerEvent('ar_capture:ready')
end)

RegisterNetEvent('ar_capture:changeworld', function(value) world = value end)
RegisterNetEvent('ar_capture:notify', function(msg) ClientBridge.Notify(msg) end)
RegisterNetEvent('ar_capture:forceExit', function() exitCapture() end)

RegisterNetEvent('ar_capture:CaptureStarted', function(time)
    active = true
    roundToken = roundToken + 1
    nui('setTimer', { seconds = time })
end)

RegisterNetEvent('ar_capture:openMenu', function(state)
    setState(state)
    if not active then return end
    adminOpen = false
    nui('closeAdmin')
    nui('setVisible', { visible = true })
    SetNuiFocus(true, true)
    nui('openSpawnMenu', { zones = menuZones(), canBackHome = inCapture })
end)

RegisterNetEvent('ar_capture:state', function(state)
    setState(state)
    nui('updateSpawnZones', { zones = menuZones() })
end)

RegisterNetEvent('ar_capture:ChangeCaptureHandler', function(index, owner, ownerSrc)
    local zone = zones[index]
    if not zone then return end
    zone.captureBy = owner or 'N/A'
    zone.mine = ownerSrc == GetPlayerServerId(PlayerId())
    if zone.mine and index == zoneId then nui('stopCaptureTimer') end
end)

RegisterNetEvent('ar_capture:flagOwner', function(name)
    if inCapture then nui('setFlagOwner', { owner = name }) end
end)

RegisterNetEvent('ar_capture:setFlagContested', function(attacker)
    nui('setFlagContested', { attacker = attacker })
end)

RegisterNetEvent('ar_capture:clearContested', function() nui('clearFlagContested') end)

RegisterNetEvent('ar_capture:killFeed', function(entry)
    if not inCapture then return end
    local me = GetPlayerServerId(PlayerId())
    entry.self = entry.killerId == me and 'killer' or entry.victimId == me and 'victim' or nil
    nui('killFeed', entry)
end)

RegisterNetEvent('ar_capture:updateKillDeath', function(data)
    nui('updateStats', data)
end)

RegisterNetEvent('ar_capture:board', function(data)
    if boardOpen then nui('openScoreboard', data) end
end)

RegisterNetEvent('ar_capture:teleport', function(id, state, owner)
    setState(state)
    local zone = zones[id]
    if not zone then return TriggerServerEvent('ar_capture:exit') end
    local first = not inCapture
    if first then returnCoords = GetEntityCoords(PlayerPedId()) end
    joining, inCapture, zoneId = true, true, id
    dropToken = dropToken + 1
    local token = dropToken

    nui('setVisible', { visible = true })
    nui('hideDeathScreen')
    nui('stopCaptureTimer')
    nui('clearFlagContested')
    nui('clearKillFeed')
    nui('setFlagOwner', { owner = owner or 'N/A' })

    ClientBridge.Revive()
    if token ~= dropToken or not inCapture then return end
    isDead = false
    if first then
        TriggerEvent('event', true)
        TriggerEvent('ar_capture:inCapture', true)
        startLoops()
    end
    createBlips()
    TriggerEvent('holster:active', false)
    dropIn(zone)
    joining = false
    SetTimeout(10000, function() TriggerEvent('holster:active', true) end)
end)

RegisterNetEvent('ar_capture:joinDenied', function()
    Wait(1200)
    TriggerServerEvent('ar_capture:menu')
end)

RegisterNetEvent('ar_capture:CaptureEnded', function()
    active = false
    local ended = roundToken
    nui('closeSpawnMenu')
    release()
    Wait(5000)
    if roundToken ~= ended then return end
    exitCapture()
    nui('setVisible', { visible = false })
end)

RegisterNUICallback('requestSpawnZones', function(_, cb)
    TriggerServerEvent('ar_capture:refresh')
    cb('ok')
end)

RegisterNUICallback('spawnSelect', function(data, cb)
    cb('ok')
    release()
    local id = data and math.tointeger(tonumber(data.id))
    if id then TriggerServerEvent('ar_capture:join', id) end
end)

RegisterNUICallback('spawnCancel', function(_, cb)
    SetNuiFocus(false, false)
    if isDead and inCapture then
        nui('showDeathScreen')
    elseif not inCapture then
        nui('setVisible', { visible = false })
    end
    cb('ok')
end)

RegisterNUICallback('spawnBackHome', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
    exitCapture()
end)

RegisterNetEvent('ar_capture:announce', function(title, subtitle)
    PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
    nui('announce', { title = title, subtitle = subtitle })
end)

RegisterNetEvent('ar_capture:adminState', function(state, open)
    if open then
        adminOpen = true
        nui('closeSpawnMenu')
        SetNuiFocus(true, true)
    end
    if adminOpen then nui('adminState', state) end
end)

RegisterNetEvent('ar_capture:goto', function(coords)
    if inCapture then return end
    SetEntityCoords(PlayerPedId(), coords.x, coords.y, coords.z - 0.9, false, false, false, false)
end)

RegisterNUICallback('admin', function(data, cb)
    cb('ok')
    if adminOpen and data then TriggerServerEvent('ar_capture:admin', data.op, data) end
end)

RegisterNUICallback('adminClose', function(_, cb)
    cb('ok')
    adminOpen = false
    SetNuiFocus(false, false)
    if isDead and inCapture then nui('showDeathScreen') end
end)

RegisterCommand(Config.Commands.die, function()
    if dying or not inCapture or protected or dropping or isDead then return end
    dying = true
    local finish = GetGameTimer() + 5000
    CreateThread(function()
        while GetGameTimer() < finish and inCapture and not isDead do
            DisablePlayerFiring(PlayerId(), true)
            DisableControlAction(0, 30, true)
            DisableControlAction(0, 31, true)
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName(('Respawn in %d'):format(math.ceil((finish - GetGameTimer()) / 1000)))
            EndTextCommandDisplayHelp(0, false, false, -1)
            Wait(0)
        end
        if inCapture and not isDead then SetEntityHealth(PlayerPedId(), 0) end
        dying = false
    end)
end, false)

RegisterCommand('ar_capture_respawn', function()
    if isDead and inCapture then
        nui('hideDeathScreen')
        TriggerServerEvent('ar_capture:menu')
    end
end, false)

RegisterCommand('ar_capture_board', function()
    if not (active and inCapture) then return end
    boardOpen = not boardOpen
    if not boardOpen then return nui('closeScoreboard') end
    nui('openScoreboard')
    local id = session
    CreateThread(function()
        while boardOpen and inCapture and id == session do
            TriggerServerEvent('ar_capture:board')
            Wait(3000)
        end
    end)
end, false)

RegisterCommand('ar_capture_hud', function()
    if not active then return end
    hudHidden = not hudHidden
    nui('setTimerVisibility', { hidden = hudHidden })
end, false)

RegisterKeyMapping('ar_capture_respawn', 'Capture: respawn', 'keyboard', Config.Keys.respawn)
RegisterKeyMapping('ar_capture_board', 'Capture: scoreboard', 'keyboard', Config.Keys.scoreboard)
RegisterKeyMapping('ar_capture_hud', 'Capture: toggle HUD', 'keyboard', Config.Keys.hud)

AddStateBagChangeHandler('spawnProtection', nil, function(bagName, _, value)
    local player = GetPlayerFromStateBagName(bagName)
    if player == 0 or not value then return end
    CreateThread(function()
        local limit, ghost = GetGameTimer() + 60000, true
        Wait(100)
        local ped = GetPlayerPed(player)
        while NetworkIsPlayerActive(player) and GetGameTimer() < limit do
            ped = GetPlayerPed(player)
            SetEntityAlpha(ped, ghost and 120 or 255, false)
            ghost = not ghost
            Wait(400)
            local state = Player(GetPlayerServerId(player)).state.spawnProtection
            if not state then break end
        end
        ResetEntityAlpha(ped)
    end)
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    SetNuiFocus(false, false)
    removeBlips()
    if inCapture then
        SetEntityInvincible(PlayerPedId(), false)
        FreezeEntityPosition(PlayerPedId(), false)
        LocalPlayer.state:set('spawnProtection', false, true)
    end
end)
