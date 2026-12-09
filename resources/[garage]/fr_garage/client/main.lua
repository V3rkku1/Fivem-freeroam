-- Garage client: entrance/exit prompts, drive-out, personal vehicle blip and remote actions,
-- mechanic delivery driving, police seize, coordinate helper.
local S = Config.Strings
local PV = nil      -- { net, id, label }
local pvBlip, pvBlipEntity = nil, false

local function inFreeroam() return LocalPlayer.state.bucket == 0 and not LocalPlayer.state.garage end
local function garage() return LocalPlayer.state.garage end

-- Garage blips: mine = green and always on the map, for sale = white nearby only, bundled (not mine) = none.
local garageBlips = {}
RegisterNetEvent('fr_garage:owned', function(ids)
    local mine = {}
    for _, id in ipairs(ids or {}) do mine[id] = true end
    for _, b in pairs(garageBlips) do RemoveBlip(b) end
    garageBlips = {}
    for _, p in ipairs(Config.Properties) do
        if mine[p.id] or not p.bundled then
            local b = AddBlipForCoord(p.entrance.x, p.entrance.y, p.entrance.z)
            SetBlipSprite(b, 357)
            SetBlipColour(b, mine[p.id] and 2 or 0)
            SetBlipScale(b, mine[p.id] and 0.9 or 0.65)
            SetBlipAsShortRange(b, not mine[p.id])
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName((mine[p.id] and S.myGarage or S.garageForSale):format(p.label))
            EndTextCommandSetBlipName(b)
            garageBlips[p.id] = b
        end
    end
end)

AddEventHandler('fr_ui:nui:garage:gps', function(d, cb)
    for _, p in ipairs(Config.Properties) do if p.id == d.id then SetNewWaypoint(p.entrance.x, p.entrance.y) end end
    cb(true)
end)

-- Entrances (walk or drive in) and the impound lot blip.
CreateThread(function()
    for _, p in ipairs(Config.Properties) do
        FR.point({
            coords = p.entrance, radius = 4.0, label = S.enterGarage, cond = inFreeroam,
            onPress = function()
                local ped = PlayerPedId()
                local veh = GetVehiclePedIsIn(ped, false)
                local r = FR.await('garage:enter', { property = p.id, drive = veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped })
                if type(r) == 'table' and r.items then TriggerEvent('fr_ui:open', 'menu', r) end
            end,
        })
    end
    local c = Config.Impound.lot
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, 67)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(S.impoundLot)
    EndTextCommandSetBlipName(b)
    for _, i in pairs(Config.Interiors) do
        if i.ipl then
            RequestIpl(i.ipl)
            local id = GetInteriorAtCoords(i.anchor.x, i.anchor.y, i.anchor.z)
            if id ~= 0 then
                for _, set in ipairs(Config.OfficeGarageSets) do ActivateInteriorEntitySet(id, set) end
                RefreshInterior(id)
            end
        end
    end
end)

-- Inside: exit door, elevator, drive-out key. Spots come from the saved layout (GlobalState.frLayouts) or config.
local function onFoot() return garage() and not IsPedInAnyVehicle(PlayerPedId(), false) end
local FAR = vector3(0.0, 0.0, -1000.0)
local exits, elevators = {}, {}
local function v3(t) return t and vector3(t.x, t.y, t.z) end
local function applyLayouts(saved)
    for name, i in pairs(Config.Interiors) do
        local l = (saved or {})[name] or {}
        exits[name].coords = v3(l.entry) or v3(i.entry) or FAR
        elevators[name].coords = v3(l.elevator) or i.elevator or FAR
    end
end
for name in pairs(Config.Interiors) do
    exits[name] = { coords = FAR, radius = 1.5, label = S.leaveGarage,
        cond = function() return onFoot() and garage().interior == name end,
        onPress = function() FR.await('garage:leave', {}) end }
    elevators[name] = { coords = FAR, radius = 1.5, label = S.elevator,
        cond = function() return onFoot() and garage().interior == name and garage().floors > 1 end,
        onPress = function()
            local items = {}
            for f = 1, garage().floors do
                items[#items + 1] = { label = S.floor:format(f), right = f == garage().floor and '•' or '', call = 'garage:floor', data = { floor = f }, close = true }
            end
            TriggerEvent('fr_ui:open', 'menu', { title = S.elevatorTitle, items = items })
        end }
    FR.point(exits[name])   -- the loop reads p.coords every pass, so applyLayouts can move them
    FR.point(elevators[name])
end
applyLayouts(GlobalState.frLayouts)
AddStateBagChangeHandler('frLayouts', 'global', function(_, _, v) applyLayouts(v) end)

local driveLoop = false
AddStateBagChangeHandler('garage', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, g)
    if not g or driveLoop or not g.owner then return end
    driveLoop = true
    CreateThread(function()
        while LocalPlayer.state.garage do
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                FR.help(S.driveOut)
                if IsControlJustPressed(0, 71) then
                    DoScreenFadeOut(300)
                    FR.waitFor(IsScreenFadedOut, 600)
                    FR.await('garage:leave', { drive = true })
                    DoScreenFadeIn(300)
                end
                Wait(0)
            else
                Wait(500)
            end
        end
        driveLoop = false
    end)
end)

-- Personal vehicle blip: follows the entity when streamed, else the server's last position.
local function clearBlip() if pvBlip then RemoveBlip(pvBlip) pvBlip = nil end end
local function styleBlip(b)
    SetBlipSprite(b, 225)
    SetBlipColour(b, 3)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(S.yourVehicle)
    EndTextCommandSetBlipName(b)
end

RegisterNetEvent('fr_garage:active', function(net, id, label)
    clearBlip()
    PV = net and { net = net, id = id, label = label } or nil
end)

RegisterNetEvent('fr_garage:pvpos', function(pos)
    if not PV then return end
    local local_ = NetworkDoesNetworkIdExist(PV.net) and NetToVeh(PV.net) or 0
    local wantEntity = local_ ~= 0 and DoesEntityExist(local_)
    if pvBlip and pvBlipEntity == wantEntity then
        if not wantEntity then SetBlipCoords(pvBlip, pos.x, pos.y, pos.z) end
        return
    end
    clearBlip()
    pvBlip, pvBlipEntity = wantEntity and AddBlipForEntity(local_) or AddBlipForCoord(pos.x, pos.y, pos.z), wantEntity
    styleBlip(pvBlip)
end)

CreateThread(function()
    while not LocalPlayer.state.name do Wait(1000) end
    local a = FR.await('garage:active')
    if a then PV = a end
end)

-- Personal vehicle menu (opened from the interaction menu).
local function pvItems()
    if not PV then return { title = S.pvTitle, items = { { label = S.noPv } } } end
    return { title = PV.label, items = {
        { label = S.lock, call = 'garage:remote', data = { action = 'lock' } },
        { label = S.engine, ['local'] = 'garage:remote', data = { action = 'engine' } },
        { label = S.lights, ['local'] = 'garage:remote', data = { action = 'lights' } },
        { label = S.horn, ['local'] = 'garage:remote', data = { action = 'horn' } },
        { label = S.doorsOpen, ['local'] = 'garage:remote', data = { action = 'open' } },
        { label = S.doorsClose, ['local'] = 'garage:remote', data = { action = 'close' } },
        { label = S.returnGarage, call = 'garage:return', data = { id = PV.id }, close = true },
    } }
end

AddEventHandler('fr_ui:nui:garage:pvMenu', function(_, cb)
    local m = pvItems()
    local list = FR.await('garage:list')
    local stored, wrecked = {}, {}
    for _, v in ipairs(list and list.vehicles or {}) do
        if v.status == 'stored' then
            stored[#stored + 1] = { label = v.label, right = '$' .. list.fees.mechanic, call = 'garage:mechanic', data = { id = v.id }, close = true }
        elseif v.status == 'destroyed' then
            wrecked[#wrecked + 1] = { label = v.label, right = '$' .. (v.claimPaid and 0 or list.fees.claim), call = 'garage:claim', data = { id = v.id, instant = false }, close = true }
        end
    end
    m.items[#m.items + 1] = { label = S.requestVehicle, items = #stored > 0 and stored or { { label = S.noneAvailable } } }
    m.items[#m.items + 1] = { label = S.insurance, items = #wrecked > 0 and wrecked or { { label = S.noneAvailable } } }
    cb(m)
end)

AddEventHandler('fr_ui:nui:garage:remote', function(d, cb)
    local veh = PV and NetworkDoesNetworkIdExist(PV.net) and NetToVeh(PV.net) or 0
    if veh == 0 or #(GetEntityCoords(veh) - GetEntityCoords(PlayerPedId())) > 150.0 then FR.notify(S.tooFar, 'error') return cb(false) end
    NetworkRequestControlOfEntity(veh)
    FR.waitFor(function() return NetworkHasControlOfEntity(veh) end, 1000)
    if d.action == 'engine' then
        SetVehicleEngineOn(veh, not GetIsVehicleEngineRunning(veh), false, true)
    elseif d.action == 'lights' then
        local _, on, high = GetVehicleLightsState(veh)
        SetVehicleLights(veh, (on == 1 or high == 1) and 1 or 2)
    elseif d.action == 'horn' then
        StartVehicleHorn(veh, 1000, GetHashKey('HELDDOWN'), false)
    elseif d.action == 'open' then
        for door = 0, 5 do SetVehicleDoorOpen(veh, door, false, false) end
    elseif d.action == 'close' then
        SetVehicleDoorsShut(veh, false)
    end
    cb(true)
end)

-- Mechanic delivery: the NPC drives up to the player, gets out and walks off.
RegisterNetEvent('fr_garage:delivery', function(vehNet, pedNet)
    if not FR.waitFor(function() return NetworkDoesNetworkIdExist(vehNet) and NetworkDoesNetworkIdExist(pedNet) end, 8000) then return end
    local veh, ped = NetToVeh(vehNet), NetToPed(pedNet)
    NetworkRequestControlOfEntity(ped)
    FR.waitFor(function() return NetworkHasControlOfEntity(ped) end, 2000)
    SetBlockingOfNonTemporaryEvents(ped, true)
    local deadline = GetGameTimer() + 60000
    local target = GetEntityCoords(PlayerPedId())
    TaskVehicleDriveToCoordLongrange(ped, veh, target.x, target.y, target.z, 15.0, 786603, 12.0)
    while DoesEntityExist(ped) and GetGameTimer() < deadline and #(GetEntityCoords(veh) - GetEntityCoords(PlayerPedId())) > 15.0 do Wait(500) end
    if not DoesEntityExist(ped) then return end
    TaskLeaveVehicle(ped, veh, 0)
    Wait(2000)
    TaskWanderStandard(ped, 10.0, 10)
    SetPedAsNoLongerNeeded(ped)
    FR.notify(S.delivered, 'success')
end)

RegisterNetEvent('fr_garage:repair', function()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 then SetVehicleFixed(veh) SetVehicleDeformationFixed(veh) end
end)

-- /impound: seize the vehicle in front of you (server checks the ace).
RegisterCommand('impound', function()
    local ped = PlayerPedId()
    local from = GetEntityCoords(ped)
    local to = GetOffsetFromEntityInWorldCoords(ped, 0.0, 6.0, 0.0)
    local ray = StartShapeTestCapsule(from.x, from.y, from.z, to.x, to.y, to.z, 1.5, 2, ped, 7)
    local status, hit, ent
    repeat Wait(0) status, hit, _, _, ent = GetShapeTestResult(ray) until status ~= 1
    if hit == 1 and IsEntityAVehicle(ent) then TriggerServerEvent('fr_garage:seize', VehToNet(ent)) end
end, false)

-- /frpos: print position and heading (for calibrating config coordinates).
RegisterCommand('frpos', function()
    local ped = PlayerPedId()
    local ent = GetVehiclePedIsIn(ped, false) ~= 0 and GetVehiclePedIsIn(ped, false) or ped
    local c = GetEntityCoords(ent)
    print(('vector4(%.2f, %.2f, %.2f, %.1f)'):format(c.x, c.y, c.z, GetEntityHeading(ent)))
end, false)
