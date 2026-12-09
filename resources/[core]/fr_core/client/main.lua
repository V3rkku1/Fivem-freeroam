-- Client session: handshake, death reports, spawning, vehicle props application.

-- Handshake once the network session is up; other client resources listen for 'fr:client:ready'.
CreateThread(function()
    while not NetworkIsPlayerActive(PlayerId()) do Wait(250) end
    local ped = PlayerPedId()
    SetEntityVisible(ped, false, false)
    FreezeEntityPosition(ped, true)
    local me
    repeat me = FR.await('core:ready') until me
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    TriggerEvent('fr_ui:push', 'profile', me)
    TriggerEvent('fr:client:ready', me)
end)

-- Death: report once per life; the server works out killer and weapon itself.
local dead = false
AddEventHandler('gameEventTriggered', function(name, args)
    if name ~= 'CEventNetworkEntityDamage' or dead or args[1] ~= PlayerPedId() or not IsEntityDead(args[1]) then return end
    dead = true
    TriggerServerEvent('fr:core:died')
    CreateThread(function()
        while IsEntityDead(PlayerPedId()) do Wait(500) end
        dead = false
    end)
end)

-- Spawn the local player at c = {x, y, z, w}. opts.ground snaps to the ground (generated points).
local modelSet = false
local function spawn(c, opts)
    opts = opts or {}
    DoScreenFadeOut(250)
    FR.waitFor(IsScreenFadedOut, 1000)
    if not modelSet then
        local hash = FR.loadModel(Config.PlayerModel)
        SetPlayerModel(PlayerId(), hash)
        SetModelAsNoLongerNeeded(hash)
        SetPedDefaultComponentVariation(PlayerPedId())
        modelSet = true
    end
    local x, y, z, h = c.x, c.y, c.z, c.w or c.h or 0.0
    RequestCollisionAtCoord(x, y, z)
    NetworkResurrectLocalPlayer(x, y, z, h, true, false)
    local ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, x, y, z, false, false, false)
    SetEntityHeading(ped, h)
    ClearPedTasksImmediately(ped)
    ClearPlayerWantedLevel(PlayerId())
    FR.waitFor(function() return HasCollisionLoadedAroundEntity(ped) end, 3000)
    if opts.ground then
        local ok, gz = GetGroundZFor_3dCoord(x, y, z + 100.0, false)
        if ok then SetEntityCoordsNoOffset(ped, x, y, gz + 0.2, false, false, false) end
    end
    SetEntityVisible(ped, true, false)
    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
    DoScreenFadeIn(250)
    return true
end
exports('spawn', spawn)

-- Vehicle props. Keys are strings because they round-trip through JSON.
local function setProps(veh, p)
    if not p or not DoesEntityExist(veh) then return end
    SetVehicleModKit(veh, 0)
    if p.plate then SetVehicleNumberPlateText(veh, p.plate) end
    if p.plateIndex then SetVehicleNumberPlateTextIndex(veh, p.plateIndex) end
    if p.colors then
        SetVehicleColours(veh, p.colors[1] or 0, p.colors[2] or 0)
        SetVehicleExtraColours(veh, p.colors[3] or 0, p.colors[4] or 0)
    end
    if p.wheelType then SetVehicleWheelType(veh, p.wheelType) end
    if p.tint then SetVehicleWindowTint(veh, p.tint) end
    for k, v in pairs(p.mods or {}) do SetVehicleMod(veh, tonumber(k), v, false) end
    if p.turbo ~= nil then ToggleVehicleMod(veh, 18, p.turbo) end
    if p.xenon ~= nil then ToggleVehicleMod(veh, 22, p.xenon) end
    if p.livery then SetVehicleLivery(veh, p.livery) end
    for k, on in pairs(p.extras or {}) do SetVehicleExtra(veh, tonumber(k), not on) end
end
exports('setProps', setProps)

-- Server-spawned vehicles carry their props in a state bag; whoever owns the entity applies them.
AddStateBagChangeHandler('fr:props', nil, function(bag, _, value)
    local ent = GetEntityFromStateBagName(bag)
    local deadline = GetGameTimer() + 5000
    while ent == 0 and GetGameTimer() < deadline do Wait(100); ent = GetEntityFromStateBagName(bag) end
    if ent == 0 then return end
    while not NetworkHasControlOfEntity(ent) and GetGameTimer() < deadline do
        if not DoesEntityExist(ent) then return end
        Wait(100)
    end
    if NetworkHasControlOfEntity(ent) then setProps(ent, value) end
end)

-- Vehicle type lookup for server-side CreateVehicleServerSetter.
local CLASS_TYPE = { [8] = 'bike', [13] = 'bike', [14] = 'boat', [15] = 'heli', [16] = 'plane', [21] = 'train' }
FR.clientCallback('vtype', function(hash)
    return CLASS_TYPE[GetVehicleClassFromName(hash)] or 'automobile'
end)

-- Small client callbacks the server uses for spawn positions.
FR.clientCallback('roadNode', function(minDist)
    local pos = GetEntityCoords(PlayerPedId())
    for i = math.floor(minDist / 10), 60 do
        local ok, node, heading = GetNthClosestVehicleNodeWithHeading(pos.x, pos.y, pos.z, i, 1, 3.0, 0)
        if ok and #(node - pos) >= minDist then return { x = node.x, y = node.y, z = node.z, w = heading } end
    end
end)

-- Put the local player into a server-spawned vehicle once it streams in.
RegisterNetEvent('fr:warp', function(net, seat)
    if not FR.waitFor(function() return NetworkDoesNetworkIdExist(net) and NetworkDoesEntityExistWithNetworkId(net) end, 5000) then return end
    local veh = NetToVeh(net)
    SetPedIntoVehicle(PlayerPedId(), veh, seat or -1)
    if NetworkHasControlOfEntity(veh) then SetVehicleOnGroundProperly(veh) end
    SetVehicleEngineOn(veh, true, true, false)
end)
