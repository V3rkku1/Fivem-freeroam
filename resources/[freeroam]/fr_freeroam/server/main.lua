-- Freeroam world (bucket 0): spawns, loadouts, passive mode, free vehicles, time and weather.
local Loadouts, PassiveAt, TeleportAt, FreeVeh, VehAt, Dead, DiedAt = {}, {}, {}, {}, {}, {}, {}
local WEAPONS, VEHICLES = {}, {}
for _, w in ipairs(Config.Weapons) do WEAPONS[w.name] = w end
for _, v in ipairs(Config.Vehicles) do VEHICLES[v.model] = v end
local BLOCKED = {}
for _, m in ipairs(Config.Spawner.blacklist) do BLOCKED[m] = true end

-- M menu permission: true = everyone, string = ace.
local function can(src, feature)
    local p = Config.MenuPerms[feature]
    return p == true or (type(p) == 'string' and IsPlayerAceAllowed(src, p))
end

local function inFreeroam(src) return FR.bucket(src) == 0 and not Player(src).state.garage end

-- Weapons with a price must be bought (Ammu-Nation in fr_world) before they can go in the loadout.
local function owns(src, name)
    local w = WEAPONS[name]
    if not w or not w.price then return w ~= nil end
    for _, n in ipairs(exports.fr_core:getExtra(src, 'weapons') or {}) do if n == name then return true end end
    return false
end

local function giveLoadout(src)
    local list = {}
    local level = (exports.fr_core:getProfile(src) or {}).level or 1
    for _, name in ipairs(Loadouts[src] or Config.DefaultLoadout) do
        if WEAPONS[name] and (WEAPONS[name].rank or 1) <= level and owns(src, name) then list[#list + 1] = { name = WEAPONS[name].name, ammo = WEAPONS[name].ammo } end
    end
    FR.giveWeapons(src, list, true)
end

AddEventHandler('fr:bus:playerReady', function(src, pid)
    local row = MySQL.scalar.await('SELECT weapons FROM player_loadouts WHERE player_id = ?', { pid })
    Loadouts[src] = row and json.decode(row) or Config.DefaultLoadout
    Dead[src] = true -- first spawn is free
    if exports.fr_core:needsCharacter(src) then return end   -- the creator runs first
    TriggerClientEvent('fr_freeroam:pickSpawn', src, true)
end)

AddEventHandler('fr:bus:characterDone', function(src)
    Dead[src] = true
    TriggerClientEvent('fr_freeroam:pickSpawn', src, true)
end)

AddEventHandler('playerDropped', function()
    local src = source
    FR.deleteEntity(FreeVeh[src])
    Loadouts[src], PassiveAt[src], TeleportAt[src], FreeVeh[src], VehAt[src], Dead[src], DiedAt[src] = nil, nil, nil, nil, nil, nil, nil
end)

-- Spawning ------------------------------------------------------------------------------------
-- data: spawn index (number) or { index = n } or { house = id } (an apartment the player owns).
FR.callback('freeroam:spawn', function(src, data)
    local index, house = data, nil
    if type(data) == 'table' then index, house = data.index, data.house end
    local s = Config.Spawns[FR.int(index, 1, #Config.Spawns) or 0]
    if type(data) == 'table' and data.last then
        local l = exports.fr_core:getExtra(src, 'lastPos')
        s = l and { coords = vector3(l.x, l.y, l.z) } or nil
    end
    if house and GetResourceState('fr_housing') == 'started' then
        local c = exports.fr_housing:entrance(src, house)
        s = c and { coords = c } or nil
    end
    if not s or not inFreeroam(src) then return nil end
    if not Dead[src] then
        local left = Config.TeleportCooldown - (os.time() - (TeleportAt[src] or 0))
        if left > 0 or FE.isIn(src) then
            FR.notify(src, Config.Strings.teleportCooldown:format(math.max(left, 0)), 'error')
            return nil
        end
    end
    Dead[src], TeleportAt[src] = nil, os.time()
    return s.coords
end, 2)

-- Last location: saved on leave (freeroam only, alive), offered once in the spawn picker.
AddEventHandler('fr:bus:playerDropped', function(src)
    if not inFreeroam(src) or Player(src).state.house or Dead[src] then return end
    local c = FR.coords(src)
    if c.z > -50.0 then exports.fr_core:setExtra(src, 'lastPos', { x = c.x, y = c.y, z = c.z }) end
end)
FR.callback('freeroam:lastPos', function(src) return exports.fr_core:getExtra(src, 'lastPos') end, 1)

-- GTA Online style respawn: the client picks a street node near where it died; only distance is checked here.
FR.callback('freeroam:respawnNear', function(src, c)
    local at = DiedAt[src]
    if not Dead[src] or not at or not inFreeroam(src) or type(c) ~= 'table' then return false end
    if type(c.x) ~= 'number' or type(c.y) ~= 'number' or type(c.z) ~= 'number' then return false end
    if #(vector3(c.x, c.y, c.z) - at) > Config.Respawn.maxDist + 60.0 then return false end
    Dead[src], DiedAt[src] = nil, nil
    return true
end, 1)

-- Called by any client resource after it respawned the player into freeroam.
FR.callback('freeroam:spawned', function(src)
    if inFreeroam(src) then giveLoadout(src) end
    return true
end, 1)

AddEventHandler('fr:bus:playerDied', function(src, killer)
    if FR.bucket(src) ~= 0 then return end
    Dead[src], DiedAt[src] = true, FR.coords(src)
    FE.onDeath(src, killer)
    if killer then
        local feed = { killer = exports.fr_core:getName(killer), victim = exports.fr_core:getName(src) }
        for _, id in ipairs(GetPlayers()) do
            if GetPlayerRoutingBucket(id) == 0 then FR.push(tonumber(id), 'kill', feed) end
        end
    end
    TriggerClientEvent('fr_freeroam:dead', src, killer and killer ~= src and exports.fr_core:getName(killer) or nil)
end)

-- Loadouts -------------------------------------------------------------------------------------
FR.callback('freeroam:state', function(src)
    local weapons, vehicles = {}, {}
    for _, w in ipairs(Config.Weapons) do weapons[#weapons + 1] = { name = w.name, label = w.label, rank = w.rank or 1, price = w.price, owned = owns(src, w.name) } end
    for _, v in ipairs(Config.Vehicles) do vehicles[#vehicles + 1] = { model = v.model, label = v.label } end
    return {
        passive = Player(src).state.passive == true,
        cooldown = math.max(0, Config.Passive.cooldown - (os.time() - (PassiveAt[src] or 0))),
        event = FE.view(src),
        weapons = weapons,
        loadout = Loadouts[src] or Config.DefaultLoadout,
        max = Config.MaxLoadout,
        level = (exports.fr_core:getProfile(src) or {}).level or 1,
        vehicles = vehicles,
    }
end, 2)

FR.callback('freeroam:loadout:set', function(src, data)
    if type(data) ~= 'table' or type(data.weapons) ~= 'table' or #data.weapons > Config.MaxLoadout then return false end
    local list, seen = {}, {}
    local level = (exports.fr_core:getProfile(src) or {}).level or 1
    for _, name in ipairs(data.weapons) do
        if not WEAPONS[name] or seen[name] or (WEAPONS[name].rank or 1) > level or not owns(src, name) then return false end
        seen[name] = true
        list[#list + 1] = name
    end
    Loadouts[src] = list
    MySQL.insert('INSERT INTO player_loadouts (player_id, weapons) VALUES (?, ?) ON DUPLICATE KEY UPDATE weapons = VALUES(weapons)',
        { exports.fr_core:getPlayerId(src), json.encode(list) })
    if inFreeroam(src) then giveLoadout(src) end
    FR.notify(src, Config.Strings.loadoutSaved, 'success')
    return true
end, 0.5)

-- Passive mode: server-side damage cancel + client ghosting ---------------------------------------
FR.callback('freeroam:passive', function(src, data)
    local on = type(data) == 'table' and data.on == true
    if not inFreeroam(src) then return false end
    local left = Config.Passive.cooldown - (os.time() - (PassiveAt[src] or 0))
    if left > 0 then FR.notify(src, Config.Strings.passiveCooldown:format(left), 'error') return false end
    if on and FE.isIn(src) then FR.notify(src, Config.Strings.passiveEvent, 'error') return false end
    PassiveAt[src] = os.time()
    Player(src).state:set('passive', on, true)
    FR.notify(src, on and Config.Strings.passiveOn or Config.Strings.passiveOff, 'info')
    return true
end, 1)

AddEventHandler('weaponDamageEvent', function(sender, ev)
    if Player(sender).state.passive then return CancelEvent() end
    for _, id in ipairs(ev.hitGlobalIds or { ev.hitGlobalId }) do
        local ent = NetworkGetEntityFromNetworkId(id)
        if ent ~= 0 and GetEntityType(ent) == 1 and IsPedAPlayer(ent) and Player(NetworkGetEntityOwner(ent)).state.passive then
            return CancelEvent()
        end
    end
end)

-- Free vehicles --------------------------------------------------------------------------------
FR.callback('freeroam:vehicle', function(src, data)
    local model = type(data) == 'table' and FR.str(data.model, 32)
    model = model and model:lower()
    local free = model and VEHICLES[model]
    if not inFreeroam(src) or not model or not model:match('^[%w_]+$') then return false end
    if not free and (BLOCKED[model] or not can(src, 'spawner')) then return false end
    local cd = free and Config.VehicleCooldown or Config.Spawner.cooldown
    local left = cd - (os.time() - (VehAt[src] or 0))
    if left > 0 then FR.notify(src, Config.Strings.vehicleCooldown:format(left), 'error') return false end
    VehAt[src] = os.time()
    FR.deleteEntity(FreeVeh[src])
    local ped = GetPlayerPed(src)
    local veh, net = FR.spawnVehicle(src, model, GetEntityCoords(ped), GetEntityHeading(ped), 0)
    if not veh then return false end
    FreeVeh[src] = veh
    Entity(veh).state:set('fr:spawned', true, false)   -- not sellable to Simeon (fr_world)
    TriggerClientEvent('fr:warp', src, net)
    return true
end, 1)

-- Deletes only the player's own free/spawned vehicle, so garage vehicles stay in sync.
FR.callback('freeroam:deleteVeh', function(src)
    if not FreeVeh[src] or not DoesEntityExist(FreeVeh[src]) then return false end
    FR.deleteEntity(FreeVeh[src])
    FreeVeh[src] = nil
    return true
end, 1)

FR.callback('freeroam:menuPerms', function(src)
    local r = {}
    for k in pairs(Config.MenuPerms) do r[k] = can(src, k) end
    return r
end, 2)

FR.callback('freeroam:players', function(src)
    if not can(src, 'teleport') then return false end
    local list = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if id ~= src and FR.bucket(id) == 0 then list[#list + 1] = { id = id, name = GetPlayerName(id) } end
    end
    return list
end, 2)

FR.callback('freeroam:playerCoords', function(src, target)
    target = FR.int(target, 1)
    if not target or not can(src, 'teleport') or not inFreeroam(src) or not GetPlayerName(target) or FR.bucket(target) ~= 0 then return false end
    local c = FR.coords(target)
    return { x = c.x, y = c.y, z = c.z }
end, 2)

-- Time and weather -----------------------------------------------------------------------------
GlobalState.weather = Config.Weather.start
GlobalState.clock = { base = Config.Time.start * 60, at = os.time(), freeze = false, spm = Config.Time.secondsPerMinute }

local function currentMinutes()
    local c = GlobalState.clock
    if c.freeze then return c.base end
    return math.floor(c.base + (os.time() - c.at) / c.spm) % 1440
end

CreateThread(function()
    while true do
        Wait(Config.Weather.cycleMinutes * 60000)
        local list = Config.Weather.cycle
        GlobalState.weather = list[math.random(#list)]
    end
end)

FR.callback('admin:worldState', function(src)
    if not FR.isAdmin(src) then return nil end
    return { weathers = Config.Weather.types, weather = GlobalState.weather, hour = currentMinutes() // 60, freeze = GlobalState.clock.freeze }
end, 2)

FR.callback('admin:world', function(src, data)
    if not FR.isAdmin(src) or type(data) ~= 'table' then return false end
    for _, w in ipairs(Config.Weather.types) do
        if w == data.weather then GlobalState.weather = w end
    end
    local hour = FR.int(data.hour, 0, 23)
    GlobalState.clock = { base = hour and hour * 60 or currentMinutes(), at = os.time(), freeze = data.freeze == true, spm = Config.Time.secondsPerMinute }
    return true
end, 2)

exports('giveLoadout', giveLoadout)

-- For fr_world (Ammu-Nation): weapon list with ownership, and re-giving the loadout after a purchase.
exports('weaponShop', function(src)
    local list = {}
    for _, w in ipairs(Config.Weapons) do
        if w.price then list[#list + 1] = { name = w.name, label = w.label, price = w.price, rank = w.rank or 1, owned = owns(src, w.name), ammo = w.ammo } end
    end
    return list
end)
exports('refreshLoadout', function(src) if inFreeroam(src) then giveLoadout(src) end end)
