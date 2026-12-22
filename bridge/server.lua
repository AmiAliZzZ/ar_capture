--[[ for more info github.com/AmirALiZzZ
AmirALiZzZ ]]
Bridge = { name = 'standalone' }

local ESX, QB

local function alive(r)
    local s = GetResourceState(r)
    return s == 'started' or s == 'starting'
end

local function present(r)
    local s = GetResourceState(r)
    return s ~= 'missing' and s ~= 'unknown'
end

local function detect()
    if Config.Framework ~= 'auto' then return Config.Framework end
    if alive('qbx_core') then return 'qbx' end
    if alive('qb-core') then return 'qb' end
    if alive('es_extended') then return 'esx' end
    if alive('essentialmode') and not present('es_extended') then return 'ess' end
    return 'standalone'
end

local function getESX()
    local ok, o = pcall(function() return exports.es_extended:getSharedObject() end)
    if ok and o then return o end
    o = nil
    TriggerEvent('esx:getSharedObject', function(x) o = x end)
    return o
end

function Bridge.Init()
    local expected = present('qbx_core') or present('qb-core') or present('es_extended') or present('essentialmode')
    local name, tries = detect(), 0
    while name == 'standalone' and Config.Framework == 'auto' and expected and tries < 100 do
        Wait(100)
        tries, name = tries + 1, detect()
    end
    if name == 'esx' then
        for _ = 1, 50 do
            ESX = getESX()
            if ESX then break end
            Wait(100)
        end
        if not ESX then name = 'standalone' end
    elseif name == 'qb' then
        local ok, o = pcall(function() return exports['qb-core']:GetCoreObject() end)
        QB = ok and o or nil
        if not QB then name = 'standalone' end
    end
    Bridge.name = name
    print(('[ar_capture] framework: %s'):format(name))
end

local function fetch(src)
    if Bridge.name == 'esx' then return ESX.GetPlayerFromId(src) end
    if Bridge.name == 'qb' then return QB.Functions.GetPlayer(src) end
    if Bridge.name == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    if Bridge.name == 'ess' then
        local user
        TriggerEvent('es:getPlayerFromId', src, function(u) user = u end)
        return user
    end
end

local function player(src)
    local ok, p = pcall(fetch, src)
    return ok and p or nil
end

local function read(obj, getter, field)
    if not obj then return nil end
    if obj[getter] then
        local ok, v = pcall(obj[getter])
        if ok and v ~= nil then return v end
    end
    return obj[field]
end

function Bridge.Identifier(src)
    local p = player(src)
    local id
    if p and p.PlayerData then
        id = p.PlayerData.citizenid
    elseif p then
        id = read(p, 'getIdentifier', 'identifier')
    end
    return id or GetPlayerIdentifierByType(src, 'license') or ('src:' .. src)
end

function Bridge.Name(src)
    local p = player(src)
    local name
    local c = p and p.PlayerData and p.PlayerData.charinfo
    if c then
        name = ((c.firstname or '') .. ' ' .. (c.lastname or ''))
    elseif Bridge.name == 'esx' and p then
        name = read(p, 'getName', 'name')
    end
    if type(name) ~= 'string' or not name:find('%S') then name = GetPlayerName(src) end
    return name or ('ID ' .. src)
end

function Bridge.Can(src, action)
    if src == 0 then return true end
    local groups = Config.Access[action]
    if not groups then return false end
    local allowed = {}
    for _, g in ipairs(groups) do allowed[g] = true end
    for _, owned in ipairs(GetPlayerIdentifiers(src)) do
        for _, id in ipairs(Config.AdminIdentifiers or {}) do
            if owned == id then return true end
        end
    end
    if allowed.user or IsPlayerAceAllowed(src, Config.AcePermission) then return true end
    if Bridge.name == 'esx' or Bridge.name == 'ess' then
        local p = player(src)
        if p then
            local level = tonumber(read(p, 'getPermissions', 'permission_level'))
            if level and level >= Config.AdminLevel then return true end
            if allowed[read(p, 'getGroup', 'group') or ''] then return true end
        end
    end
    for _, g in ipairs(groups) do
        if Bridge.name == 'qb' then
            local ok, has = pcall(QB.Functions.HasPermission, src, g)
            if ok and has then return true end
        end
        if IsPlayerAceAllowed(src, g) or IsPlayerAceAllowed(src, 'group.' .. g) then return true end
    end
    return false
end
