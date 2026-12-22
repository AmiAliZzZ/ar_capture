--[[ for more info github.com/AmirALiZzZ
AmirALiZzZ ]]
local RES = GetCurrentResourceName()
local FILE = 'data/zones.json'
local FLAG_RANGE = 3.5

local Zones, Players, Stats, Rate = {}, {}, {}, {}
local active, endsAt, ready, round = false, 0, false, 0
local Leader
local SETTINGS_FILE = 'data/settings.json'
local Settings = {
    minutes = Config.DefaultMinutes, captureSeconds = Config.CaptureSeconds,
    maxPlayers = Config.MaxPlayerInZone, spawnHeight = math.floor(Config.SpawnHeight),
}

local function anyEnabled()
    for _, z in pairs(Zones) do
        if z.enabled then return true end
    end
    return false
end

local function L(key, ...)
    local s = Config.Locale[key] or key
    if select('#', ...) > 0 then return s:format(...) end
    return s
end

local function notify(src, key, ...)
    if src == 0 then return print('[ar_capture] ' .. L(key, ...)) end
    TriggerClientEvent('ar_capture:notify', src, L(key, ...))
end

local function throttled(src, key, ms)
    local bucket, now = Rate[src], GetGameTimer()
    if not bucket then
        bucket = {}
        Rate[src] = bucket
    end
    if bucket[key] and now - bucket[key] < ms then return true end
    bucket[key] = now
    return false
end

local function remaining()
    return math.max(0, endsAt - os.time())
end

local function save()
    local out = {}
    for id, z in pairs(Zones) do
        out[tostring(id)] = { label = z.label, world = z.world, x = z.coords.x, y = z.coords.y, z = z.coords.z, enabled = z.enabled }
    end
    return SaveResourceFile(RES, FILE, next(out) and json.encode(out) or '{}', -1)
end

local function loadSettings()
    local ok, data = pcall(json.decode, LoadResourceFile(RES, SETTINGS_FILE) or '{}')
    if not ok or type(data) ~= 'table' then return end
    for key in pairs(Settings) do
        Settings[key] = math.tointeger(tonumber(data[key])) or Settings[key]
    end
end

local function loadZones()
    local raw = LoadResourceFile(RES, FILE)
    local ok, data = pcall(json.decode, raw or '{}')
    if not ok or type(data) ~= 'table' then
        if raw then SaveResourceFile(RES, FILE .. '.broken', raw, -1) end
        return print('[ar_capture] data/zones.json is invalid')
    end
    for id, z in pairs(data) do
        local n = math.tointeger(tonumber(id))
        if n and type(z) == 'table' and tonumber(z.x) and tonumber(z.y) and tonumber(z.z) then
            Zones[n] = {
                label = tostring(z.label or n),
                world = math.floor(tonumber(z.world) or 300),
                coords = vector3(z.x + 0.0, z.y + 0.0, z.z + 0.0),
                enabled = z.enabled ~= false,
                captureBy = 'N/A',
            }
        end
    end
end

local function count(zoneId)
    local n = 0
    for _, p in pairs(Players) do
        if p.zone == zoneId then n = n + 1 end
    end
    return n
end

local function toZone(zoneId, event, ...)
    for src, p in pairs(Players) do
        if p.zone == zoneId then TriggerClientEvent(event, src, ...) end
    end
end

local function flagOwner()
    return Leader and Leader.name or 'N/A'
end

local function snapshot(viewer)
    local me = Bridge.Identifier(viewer)
    local zones = {}
    for id, z in pairs(Zones) do
        if z.enabled then
            zones[#zones + 1] = {
                id = id, label = z.label, world = z.world,
                x = z.coords.x, y = z.coords.y, z = z.coords.z,
                captureBy = z.captureBy, mine = z.owner == me,
                players = count(id), max = Settings.maxPlayers,
            }
        end
    end
    table.sort(zones, function(a, b) return a.id < b.id end)
    return {
        zones = zones, time = active and remaining() or nil,
        captureSeconds = Settings.captureSeconds, spawnHeight = Settings.spawnHeight,
    }
end

local function stats(src)
    local id = Bridge.Identifier(src)
    local s = Stats[id]
    if not s then
        s = { kills = 0, deaths = 0 }
        Stats[id] = s
    end
    s.name = Bridge.Name(src)
    return s, id
end

local function pushStats(src, s)
    TriggerClientEvent('ar_capture:updateKillDeath', src, { kills = s.kills, deaths = s.deaths })
end

local function scoreboard(viewer)
    local me = Bridge.Identifier(viewer)
    local list = {}
    for id, s in pairs(Stats) do
        list[#list + 1] = { name = s.name, kills = s.kills, deaths = s.deaths, me = id == me }
    end
    table.sort(list, function(a, b)
        if a.kills ~= b.kills then return a.kills > b.kills end
        if a.deaths ~= b.deaths then return a.deaths < b.deaths end
        return a.name < b.name
    end)
    local top = {}
    for i, row in ipairs(list) do
        row.rank = i
        if i <= 20 or row.me then top[#top + 1] = row end
    end
    return { players = top, total = #list }
end

local function cancelContest(src)
    local p = Players[src]
    if not p or not p.since then return end
    p.since = nil
    for other, o in pairs(Players) do
        if other ~= src and o.zone == p.zone and o.since then return end
    end
    toZone(p.zone, 'ar_capture:clearContested')
end

local function remove(src)
    local p = Players[src]
    if not p then return end
    cancelContest(src)
    Players[src] = nil
    return p
end

local function leave(src)
    local p = remove(src)
    if not p then return end
    SetPlayerRoutingBucket(src, p.bucket)
    TriggerClientEvent('ar_capture:changeworld', src, p.bucket)
end

local function onFlag(src)
    local p = Players[src]
    local z = p and Zones[p.zone]
    if not active or not z or p.dead or z.owner == p.id then return end
    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return end
    if GetPlayerRoutingBucket(src) ~= z.world then return end
    if #(GetEntityCoords(ped) - z.coords) > FLAG_RANGE then return end
    return p, z
end

local function capture(src, p, z)
    z.captureBy, z.owner = Bridge.Name(src), p.id
    for _, other in pairs(Players) do
        if other.zone == p.zone then other.since = nil end
    end
    TriggerClientEvent('ar_capture:ChangeCaptureHandler', -1, p.zone, z.captureBy, src)
    toZone(p.zone, 'ar_capture:clearContested')
end

local function stop()
    if not active then return end
    active = false
    local ended = round
    TriggerClientEvent('ar_capture:CaptureEnded', -1)
    TriggerClientEvent('ar_capture:notify', -1, L('ended', flagOwner()))
    for _, p in pairs(Players) do p.since = nil end
    SetTimeout(6000, function()
        if round ~= ended or active then return end
        for src in pairs(Players) do leave(src) end
    end)
end

local function start(minutes)
    for src in pairs(Players) do
        TriggerClientEvent('ar_capture:forceExit', src)
        leave(src)
    end
    minutes = math.min(math.max(math.floor(tonumber(minutes) or Settings.minutes), 1), 600)
    round = round + 1
    active, endsAt = true, os.time() + minutes * 60
    Stats, Leader = {}, nil
    for id, z in pairs(Zones) do
        z.captureBy, z.owner = 'N/A', nil
        TriggerClientEvent('ar_capture:ChangeCaptureHandler', -1, id, 'N/A')
    end
    TriggerClientEvent('ar_capture:CaptureStarted', -1, remaining())
    TriggerClientEvent('ar_capture:flagOwner', -1, flagOwner())
    TriggerClientEvent('ar_capture:announce', -1, L('announce'), L('announce_sub', minutes))
end

local function on(name, ms, fn)
    RegisterNetEvent('ar_capture:' .. name, function(...)
        local src = source
        if not ready or (ms > 0 and throttled(src, name, ms)) then return end
        fn(src, ...)
    end)
end

on('menu', 500, function(src)
    if active and Bridge.Can(src, 'join') then
        TriggerClientEvent('ar_capture:openMenu', src, snapshot(src))
    end
end)

on('refresh', 1500, function(src)
    TriggerClientEvent('ar_capture:state', src, snapshot(src))
end)

on('board', 1000, function(src)
    if Players[src] then TriggerClientEvent('ar_capture:board', src, scoreboard(src)) end
end)

on('ready', 2000, function(src)
    if active then
        TriggerClientEvent('ar_capture:CaptureStarted', src, remaining())
    end
end)

on('join', 1000, function(src, zoneId)
    local function deny(key)
        notify(src, key)
        TriggerClientEvent('ar_capture:joinDenied', src)
    end
    if not Bridge.Can(src, 'join') then return deny('no_permission') end
    if not active then return deny('not_active') end
    zoneId = type(zoneId) == 'number' and math.tointeger(zoneId)
    local z = zoneId and Zones[zoneId]
    if not z or not z.enabled then return deny('zone_missing') end
    local current = Players[src]
    if (not current or current.zone ~= zoneId) and count(zoneId) >= Settings.maxPlayers then
        return deny('zone_full')
    end
    local bucket = current and current.bucket or GetPlayerRoutingBucket(src)
    remove(src)
    local s, id = stats(src)
    Players[src] = { zone = zoneId, id = id, dead = false, bucket = bucket }
    SetPlayerRoutingBucket(src, z.world)
    TriggerClientEvent('ar_capture:changeworld', src, z.world)
    TriggerClientEvent('ar_capture:teleport', src, zoneId, snapshot(src), flagOwner())
    pushStats(src, s)
end)

on('exit', 0, leave)
on('stopContest', 0, cancelContest)

on('contest', 500, function(src)
    local p = onFlag(src)
    if not p or p.since then return end
    p.since = GetGameTimer()
    toZone(p.zone, 'ar_capture:setFlagContested', Bridge.Name(src))
end)

local function registerDeath(src, victim, killerId, weapon)
    if not active or Players[src] ~= victim or victim.dead then return end
    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) > 101 then return false end
    cancelContest(src)
    victim.dead = true

    local vs = stats(src)
    vs.deaths = vs.deaths + 1
    pushStats(src, vs)

    local entry = {
        victim = vs.name, victimId = src, distance = 0,
        weapon = type(weapon) == 'string' and weapon:sub(1, 24) or 'Unknown',
    }
    killerId = type(killerId) == 'number' and math.tointeger(killerId)
    local killer = killerId and killerId ~= src and Players[killerId]
    if killer and killer.zone == victim.zone then
        local ks, id = stats(killerId)
        ks.kills = ks.kills + 1
        entry.killer, entry.killerId = ks.name, killerId
        local kped = GetPlayerPed(killerId)
        if kped ~= 0 then entry.distance = #(GetEntityCoords(kped) - GetEntityCoords(ped)) end
        pushStats(killerId, ks)
        if not Leader or Leader.id == id or ks.kills > Leader.kills then
            Leader = { id = id, kills = ks.kills, name = ks.name }
            TriggerClientEvent('ar_capture:flagOwner', -1, Leader.name)
        end
    end
    toZone(victim.zone, 'ar_capture:killFeed', entry)
end

on('reportKill', 1000, function(src, killerId, weapon)
    local victim = Players[src]
    if not victim then return end
    if registerDeath(src, victim, killerId, weapon) == false then
        SetTimeout(800, function() registerDeath(src, victim, killerId, weapon) end)
    end
end)

local function command(name, action, fn)
    RegisterCommand(name, function(src, args)
        if not ready then return end
        if action and not Bridge.Can(src, action) then return notify(src, 'no_permission') end
        fn(src, args)
    end, false)
end

command(Config.Commands.menu, 'join', function(src)
    if src == 0 then return end
    if not active then
        if not Config.AutoStart then return notify(src, 'not_active') end
        if not anyEnabled() then return notify(src, 'no_zones') end
        start()
    end
    TriggerClientEvent('ar_capture:openMenu', src, snapshot(src))
end)

command(Config.Commands.leave, nil, function(src)
    if src == 0 then return end
    TriggerClientEvent('ar_capture:forceExit', src)
    leave(src)
end)

local function cleanLabel(value)
    if type(value) ~= 'string' then return '' end
    local label = value:gsub('[%c<>~]', ''):match('^%s*(.-)%s*$')
    local ok, cut = pcall(utf8.offset, label, 41)
    if not ok then return '' end
    return cut and label:sub(1, cut - 1) or label
end

local function clamp(value, low, high, fallback)
    value = math.tointeger(math.floor(tonumber(value) or fallback))
    if not value then return math.floor(fallback) end
    return math.min(math.max(value, low), high)
end

local function adminState(src, key, ok, open)
    local zones = {}
    for id, z in pairs(Zones) do
        zones[#zones + 1] = { id = id, label = z.label, world = z.world, enabled = z.enabled, players = count(id) }
    end
    table.sort(zones, function(a, b) return a.id < b.id end)
    local can = {}
    for _, action in ipairs({ 'setzone', 'delzone', 'start', 'stop' }) do can[action] = Bridge.Can(src, action) end
    TriggerClientEvent('ar_capture:adminState', src, {
        zones = zones, active = active, time = active and remaining() or 0, settings = Settings, can = can,
        message = key and { text = L(key), ok = ok } or nil,
    }, open == true)
end

local function commit(id, zone)
    local backup = Zones[id]
    Zones[id] = zone
    if save() then return true end
    Zones[id] = backup
    return false
end

local ops = {}

function ops.refresh(src)
    adminState(src)
end

function ops.save(src, data)
    if not Bridge.Can(src, 'setzone') then return adminState(src, 'no_permission') end
    if active then return adminState(src, 'active') end
    local id = math.tointeger(tonumber(data.id))
    local old = id and Zones[id]
    if id and not old then return adminState(src, 'zone_missing') end
    if not id then
        for i = 1, 999 do
            if not Zones[i] then
                id = i
                break
            end
        end
    end
    local label = cleanLabel(data.label)
    local world = math.tointeger(tonumber(data.world))
    if not id or label == '' or not world or world < 1 or world > 63000 then return adminState(src, 'bad_input') end
    local coords = old and old.coords
    if not old or data.move == true then
        local ped = GetPlayerPed(src)
        if ped == 0 then return adminState(src, 'save_failed') end
        coords = GetEntityCoords(ped)
    end
    local enabled = data.enabled ~= false
    if not commit(id, { label = label, world = world, coords = coords, enabled = enabled, captureBy = 'N/A' }) then
        return adminState(src, 'save_failed')
    end
    adminState(src, 'saved', true)
end

function ops.delete(src, data)
    if not Bridge.Can(src, 'delzone') then return adminState(src, 'no_permission') end
    if active then return adminState(src, 'active') end
    local id = math.tointeger(tonumber(data.id))
    if not id or not Zones[id] then return adminState(src, 'zone_missing') end
    if not commit(id, nil) then return adminState(src, 'save_failed') end
    adminState(src, 'saved', true)
end

function ops.goto_zone(src, data)
    local z = Zones[math.tointeger(tonumber(data.id)) or 0]
    if not z then return adminState(src, 'zone_missing') end
    if Players[src] then return adminState(src, 'in_capture') end
    TriggerClientEvent('ar_capture:goto', src, z.coords)
end

function ops.start(src, data)
    if not Bridge.Can(src, 'start') then return adminState(src, 'no_permission') end
    if active then return adminState(src, 'active') end
    if not anyEnabled() then return adminState(src, 'no_zones') end
    Settings.minutes = clamp(data.minutes, 1, 600, Settings.minutes)
    Settings.captureSeconds = clamp(data.captureSeconds, 3, 120, Settings.captureSeconds)
    Settings.maxPlayers = clamp(data.maxPlayers, 1, 128, Settings.maxPlayers)
    Settings.spawnHeight = clamp(data.spawnHeight, 30, 500, Settings.spawnHeight)
    SaveResourceFile(RES, SETTINGS_FILE, json.encode(Settings), -1)
    start(Settings.minutes)
    adminState(src)
end

function ops.stop(src)
    if not Bridge.Can(src, 'stop') then return adminState(src, 'no_permission') end
    if not active then return adminState(src, 'not_active') end
    stop()
    adminState(src)
end

on('admin', 250, function(src, op, data)
    local fn = type(op) == 'string' and ops[op]
    if not fn then return end
    if not Bridge.Can(src, 'admin') then return notify(src, 'no_permission') end
    fn(src, type(data) == 'table' and data or {})
end)

command(Config.Commands.admin, 'admin', function(src)
    if src ~= 0 then adminState(src, nil, nil, true) end
end)

if Config.LegacyCommands then
    command(Config.Commands.setzone, 'setzone', function(src, args)
        if src == 0 then return end
        local id, world = math.tointeger(tonumber(args[1])), math.tointeger(tonumber(args[2]))
        local label = table.concat(args, ' ', 3):gsub('[%c<>~]', '')
        label = label:sub(1, utf8.offset(label, 41) and utf8.offset(label, 41) - 1 or #label)
        if not id or id < 1 or id > 999 or not world or world < 1 or world > 63000 or label == '' then
            return notify(src, 'usage_setzone')
        end
        if active then return notify(src, 'active') end
        local ped = GetPlayerPed(src)
        if ped == 0 then return end
        local backup = Zones[id]
        Zones[id] = { label = label, world = world, coords = GetEntityCoords(ped), enabled = true, captureBy = 'N/A' }
        if not save() then
            Zones[id] = backup
            return notify(src, 'save_failed')
        end
        notify(src, 'zone_saved', id)
    end)

    command(Config.Commands.delzone, 'delzone', function(src, args)
        local id = math.tointeger(tonumber(args[1]))
        if not id or not Zones[id] then return notify(src, 'zone_missing') end
        if active then return notify(src, 'active') end
        local backup = Zones[id]
        Zones[id] = nil
        if not save() then
            Zones[id] = backup
            return notify(src, 'save_failed')
        end
        notify(src, 'zone_deleted', id)
    end)

    command(Config.Commands.start, 'start', function(src, args)
        if active then return notify(src, 'active') end
        if not anyEnabled() then return notify(src, 'no_zones') end
        start(args[1])
    end)

    command(Config.Commands.stop, 'stop', function(src)
        if not active then return notify(src, 'not_active') end
        stop()
    end)
end

exports('Start', function(minutes)
    if not ready or active or not anyEnabled() then return false end
    start(minutes)
    return true
end)
exports('Stop', stop)
exports('IsActive', function() return active end)

AddEventHandler('playerDropped', function()
    local src = source
    remove(src)
    Rate[src] = nil
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    for src, p in pairs(Players) do SetPlayerRoutingBucket(src, p.bucket) end
end)

CreateThread(function()
    Bridge.Init()
    loadZones()
    loadSettings()
    ready = true
    local tick = 0
    while true do
        Wait(250)
        if active then
            local now = GetGameTimer()
            for src, p in pairs(Players) do
                if p.since then
                    local ok, z = onFlag(src)
                    if not ok then
                        cancelContest(src)
                    elseif now - p.since >= Settings.captureSeconds * 1000 then
                        capture(src, p, z)
                    end
                end
            end
            tick = tick + 1
            if tick % 4 == 0 and remaining() <= 0 then stop() end
        end
    end
end)
