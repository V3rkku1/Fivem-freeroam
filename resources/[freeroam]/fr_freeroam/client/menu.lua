-- M menu features (vMenu-like): vehicle spawner, vehicle options, teleport, noclip, player options.
-- The server decides who sees what (Config.MenuPerms); these toggles are client-side like vMenu's.
local S = Config.Strings
local noclip, god, invisible = false, false, false
local BLOCKED = {}
for _, m in ipairs(Config.Spawner.blacklist) do BLOCKED[joaat(m)] = true end

local CLASSES = { 'Compacts', 'Sedans', 'SUVs', 'Coupes', 'Muscle', 'Sports Classics', 'Sports', 'Super', 'Motorcycles', 'Off-road',
    'Industrial', 'Utility', 'Vans', 'Cycles', 'Boats', 'Helicopters', 'Planes', 'Service', 'Emergency', 'Military', 'Commercial',
    'Trains', 'Open Wheel' }

-- Built once from the game's own vehicle list, so DLC and addon cars show up without a config list.
local byClass
local function spawnerClasses()
    if byClass then return byClass end
    local groups = {}
    for _, model in ipairs(GetAllVehicleModels()) do
        local hash = joaat(model)
        if not BLOCKED[hash] then
            local class = GetVehicleClassFromName(hash) + 1
            local label = GetLabelText(GetDisplayNameFromVehicleModel(hash))
            if label == 'NULL' then label = model end
            groups[class] = groups[class] or {}
            table.insert(groups[class], { label = label, right = model:lower(), call = 'freeroam:vehicle', data = { model = model:lower() }, close = true })
        end
    end
    byClass = {}
    for i, name in ipairs(CLASSES) do
        local list = groups[i]
        if list then
            table.sort(list, function(a, b) return a.label < b.label end)
            byClass[#byClass + 1] = { label = name, right = tostring(#list), items = list }
        end
    end
    return byClass
end

local function currentVeh() return GetVehiclePedIsIn(PlayerPedId(), false) end

local function teleport(x, y, z, findGround)
    local ped = PlayerPedId()
    DoScreenFadeOut(250)
    Wait(250)
    if findGround then
        for h = 1000.0, 0.0, -50.0 do
            SetPedCoordsKeepVehicle(ped, x, y, h)
            RequestCollisionAtCoord(x, y, h)
            Wait(30)
            local ok, gz = GetGroundZFor_3dCoord(x, y, h, false)
            if ok then z = gz + 1.0 break end
        end
    end
    SetPedCoordsKeepVehicle(ped, x, y, z or 100.0)
    DoScreenFadeIn(250)
end

-- Noclip ------------------------------------------------------------------------------------------
local SPEED = { 0.4, 1.5, 4.0 }   -- normal, Shift, Shift+Alt per frame
local function setNoclip(on)
    noclip = on
    if not on then return end
    CreateThread(function()
        local ent
        while noclip and LocalPlayer.state.bucket == 0 do
            local ped = PlayerPedId()
            local e = IsPedInAnyVehicle(ped, false) and currentVeh() or ped
            if e ~= ent then
                if ent then SetEntityCollision(ent, true, true); FreezeEntityPosition(ent, false) end
                ent = e
            end
            SetEntityCollision(ent, false, false)
            FreezeEntityPosition(ent, true)
            SetEntityInvincible(ent, true)
            for _, c in ipairs({ 30, 31, 32, 33, 34, 35, 21, 19, 22, 36, 44 }) do DisableControlAction(0, c, true) end
            local rot = GetGameplayCamRot(2)
            local rx, rz = math.rad(rot.x), math.rad(rot.z)
            local fwd = vector3(-math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx))
            local right = vector3(math.cos(rz), math.sin(rz), 0.0)
            local move = fwd * (GetDisabledControlNormal(0, 32) - GetDisabledControlNormal(0, 33))
                + right * (GetDisabledControlNormal(0, 35) - GetDisabledControlNormal(0, 34))
                + vector3(0.0, 0.0, (IsDisabledControlPressed(0, 22) and 1.0 or 0.0) - (IsDisabledControlPressed(0, 36) and 1.0 or 0.0))
            local speed = SPEED[IsDisabledControlPressed(0, 21) and (IsDisabledControlPressed(0, 19) and 3 or 2) or 1]
            local p = GetEntityCoords(ent) + move * speed
            SetEntityCoordsNoOffset(ent, p.x, p.y, p.z, true, true, true)
            SetEntityHeading(ent, rot.z)
            Wait(0)
        end
        noclip = false
        if ent then
            SetEntityCollision(ent, true, true)
            FreezeEntityPosition(ent, false)
            SetEntityInvincible(ent, ent == PlayerPedId() and god)
        end
    end)
end

-- Turn everything off when leaving freeroam (gamemodes, garages).
AddStateBagChangeHandler('bucket', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, b)
    if b == 0 then return end
    noclip = false
    if god then god = false; SetEntityInvincible(PlayerPedId(), false) end
    if invisible then invisible = false; SetEntityVisible(PlayerPedId(), true, false) end
end)

local perms = {}
AddEventHandler('fr:client:ready', function() CreateThread(function() perms = FR.await('freeroam:menuPerms') or perms end) end)
RegisterCommand('fr_noclip', function()
    if perms.noclip and LocalPlayer.state.bucket == 0 then setNoclip(not noclip) end
end, false)
RegisterKeyMapping('fr_noclip', 'Toggle noclip (if allowed)', 'keyboard', 'F2')

-- Menu items, inserted into the M menu by buildMenu ------------------------------------------------
function MenuFeatures(p)
    perms = p or {}
    local items = {}
    if perms.spawner then
        local quick = {}
        for _, v in ipairs(Config.Vehicles) do quick[#quick + 1] = { label = v.label, data = { model = v.model } } end
        local sub = {
            { label = S.menuSpawnName, desc = S.menuSpawnNameDesc, input = 'adder', ['local'] = 'freeroam:spawnModel', close = true },
            { label = S.menuQuick, list = quick, call = 'freeroam:vehicle', close = true },
        }
        for _, c in ipairs(spawnerClasses()) do sub[#sub + 1] = c end
        items[#items + 1] = { cat = 'veh', label = S.menuSpawner, desc = S.menuSpawnerDesc, items = sub }
    else
        local quick = {}
        for _, v in ipairs(Config.Vehicles) do quick[#quick + 1] = { label = v.label, data = { model = v.model } } end
        items[#items + 1] = { cat = 'veh', label = S.menuSpawnVeh, desc = S.menuSpawnVehDesc, list = quick, call = 'freeroam:vehicle', close = true }
    end
    if perms.vehicle then
        items[#items + 1] = { cat = 'veh', label = S.menuVehOptions, desc = S.menuVehOptionsDesc, items = {
            { label = S.menuRepair, ['local'] = 'freeroam:vehtool', data = { action = 'repair' } },
            { label = S.menuClean, ['local'] = 'freeroam:vehtool', data = { action = 'clean' } },
            { label = S.menuFlip, ['local'] = 'freeroam:vehtool', data = { action = 'flip' } },
            { label = S.menuDelete, call = 'freeroam:deleteVeh', close = true },
        } }
    end
    if perms.teleport then
        local locs = {}
        for _, s in ipairs(Config.Spawns) do locs[#locs + 1] = { label = s.name, right = s.desc, ['local'] = 'freeroam:tpCoords', data = { x = s.coords.x, y = s.coords.y, z = s.coords.z }, close = true } end
        items[#items + 1] = { cat = 'travel', label = S.menuTeleport, desc = S.menuTeleportDesc, items = {
            { label = S.menuTpWaypoint, ['local'] = 'freeroam:tpWaypoint', close = true },
            { label = S.menuTpPlayer, ['local'] = 'freeroam:tpPlayers' },
            { label = S.menuTpLocation, items = locs },
        } }
    end
    if perms.noclip then
        items[#items + 1] = { cat = 'travel', label = S.menuNoclip, desc = S.menuNoclipDesc, check = noclip, ['local'] = 'freeroam:noclip' }
    end
    if perms.player then
        items[#items + 1] = { cat = 'player', label = S.menuPlayer, items = {
            { label = S.menuGod, check = god, ['local'] = 'freeroam:god' },
            { label = S.menuInvisible, check = invisible, ['local'] = 'freeroam:invisible' },
            { label = S.menuHeal, ['local'] = 'freeroam:heal' },
        } }
    end
    return items
end

-- NUI handlers (the page sends these through fr_ui) -----------------------------------------------
local function on(name, fn) AddEventHandler('fr_ui:nui:freeroam:' .. name, fn) end

on('spawnModel', function(d, cb)
    local model = type(d.text) == 'string' and d.text:lower():gsub('%s', '') or ''
    local hash = joaat(model)
    if model == '' or not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then FR.notify(S.badModel, 'error') return cb(false) end
    if BLOCKED[hash] then FR.notify(S.blockedModel, 'error') return cb(false) end
    cb(FR.await('freeroam:vehicle', { model = model }) == true)
end)

on('tpWaypoint', function(_, cb)
    local blip = GetFirstBlipInfoId(8)
    if not perms.teleport or not DoesBlipExist(blip) then FR.notify(S.noWaypoint, 'error') return cb(false) end
    local c = GetBlipInfoIdCoord(blip)
    cb(true)
    teleport(c.x, c.y, nil, true)
end)

on('tpCoords', function(d, cb)
    if not perms.teleport then return cb(false) end
    cb(true)
    teleport(d.x + 0.0, d.y + 0.0, d.z + 0.0, true)
end)

on('tpPlayers', function(_, cb)
    local list = FR.await('freeroam:players') or {}
    local items = {}
    for _, p in ipairs(list) do items[#items + 1] = { label = p.name, right = '#' .. p.id, ['local'] = 'freeroam:tpPlayer', data = { id = p.id }, close = true } end
    if #items == 0 then items[1] = { label = S.noPlayers } end
    cb({ title = S.menuTpPlayer, items = items })
end)

on('tpPlayer', function(d, cb)
    local c = FR.await('freeroam:playerCoords', d.id)
    if not c then return cb(false) end
    cb(true)
    teleport(c.x, c.y, c.z + 1.0, false)
end)

on('noclip', function(d, cb) if not perms.noclip then return cb(false) end setNoclip(d.on == true); cb(true) end)

on('god', function(d, cb)
    if not perms.player then return cb(false) end
    god = d.on == true
    SetEntityInvincible(PlayerPedId(), god)
    cb(true)
end)

on('invisible', function(d, cb)
    if not perms.player then return cb(false) end
    invisible = d.on == true
    SetEntityVisible(PlayerPedId(), not invisible, false)
    cb(true)
end)

on('heal', function(_, cb)
    if not perms.player then return cb(false) end
    local ped = PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 100)
    cb(true)
end)

-- Chat commands (same permissions as the M menu). Admin money/XP commands live in fr_core.
local function nui(name, data) TriggerEvent('fr_ui:nui:freeroam:' .. name, data or {}, function() end) end
local function inFR() return LocalPlayer.state.bucket == 0 and not LocalPlayer.state.garage end
local COMMANDS = {
    { 'tpm', 'Teleport to your map waypoint', {}, 'teleport', function() nui('tpWaypoint') end },
    { 'tp', 'Teleport to a player or coordinates', { { name = 'id | x y z' } }, 'teleport', function(a)
        if #a >= 3 then teleport(tonumber(a[1]) or 0.0, tonumber(a[2]) or 0.0, tonumber(a[3]), false)
        elseif tonumber(a[1]) then
            local c = FR.await('freeroam:playerCoords', math.tointeger(tonumber(a[1])))
            if c then teleport(c.x, c.y, c.z + 1.0, false) else FR.notify(S.notFound, 'error') end
        else FR.notify(S.usage:format('/tp <id> | /tp <x> <y> <z>'), 'error') end
    end },
    { 'car', 'Spawn a vehicle by model name', { { name = 'model', help = 'e.g. adder' } }, 'spawner', function(a)
        if a[1] then nui('spawnModel', { text = a[1] }) else FR.notify(S.usage:format('/car <model>'), 'error') end
    end },
    { 'dv', 'Delete your spawned vehicle', {}, 'vehicle', function() FR.await('freeroam:deleteVeh') end },
    { 'fix', 'Repair your vehicle', {}, 'vehicle', function()
        if GetVehiclePedIsIn(PlayerPedId(), false) == 0 then return FR.notify(S.notInVehicle, 'error') end
        nui('vehtool', { action = 'repair' })
    end },
    { 'noclip', 'Toggle noclip', {}, 'noclip', function() setNoclip(not noclip) end },
    { 'heal', 'Restore health and armor', {}, 'player', function() nui('heal') end },
    { 'god', 'Toggle god mode', {}, 'player', function() nui('god', { on = not god }) end },
}
for _, c in ipairs(COMMANDS) do
    local name, _, _, perm, fn = table.unpack(c)
    RegisterCommand(name, function(_, args)
        CreateThread(function()
            if not perms[perm] or not inFR() then return FR.notify(S.noPerm, 'error') end
            fn(args)
        end)
    end, false)
end

-- Chat suggestions; re-sent if chat restarts.
local function suggest()
    for _, c in ipairs(COMMANDS) do TriggerEvent('chat:addSuggestion', '/' .. c[1], c[2], c[3]) end
    TriggerEvent('chat:addSuggestion', '/money', 'Admin: give money', { { name = 'amount' }, { name = 'id', help = 'optional, default you' } })
    TriggerEvent('chat:addSuggestion', '/xp', 'Admin: give XP', { { name = 'amount' }, { name = 'id', help = 'optional, default you' } })
end
CreateThread(function() Wait(2000) suggest() end)
AddEventHandler('onClientResourceStart', function(res) if res == 'chat' then suggest() end end)
