-- Extras (client): armored truck, hidden packages, time trial, quick-use keys, walk style, vehicle lock,
-- abilities, notification history, phone apps (Pegasus, abilities, awards, more). Server side: server/world_extras.lua.
local S = Config.Strings
local FAR = vector3(0.0, 0.0, -1000.0)
local function inFreeroam() return LocalPlayer.state.bucket == 0 and not LocalPlayer.state.garage and not LocalPlayer.state.house end
local function money(n) return tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end
local function blip(c, sprite, color, label)
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, sprite)
    SetBlipColour(b, color)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(b)
    return b
end

-- Armored truck: a local (non-networked) van at GlobalState.frTruck, prompt at its back doors.
local truck = { coords = FAR, radius = 2.0, label = S.truckPrompt, cond = function() return inFreeroam() and GlobalState.frTruck and not GlobalState.frTruck.busy end,
    onPress = function() FR.await('world:truck') end }
FR.point(truck)
local truckBlip, truckVeh
local function setTruck(t)
    if truckBlip then RemoveBlip(truckBlip) truckBlip = nil end
    if truckVeh then DeleteEntity(truckVeh) truckVeh = nil end
    truck.coords = FAR
    if not t then return end
    truckBlip = blip(t, 67, 2, S.truck)
    SetBlipFlashes(truckBlip, true)
    CreateThread(function()
        local hash = FR.loadModel('stockade')
        local cur = GlobalState.frTruck
        if not hash or not cur or cur.id ~= t.id or truckVeh then return end
        truckVeh = CreateVehicle(hash, t.x, t.y, t.z, t.w, false, false)
        SetModelAsNoLongerNeeded(hash)
        SetVehicleOnGroundProperly(truckVeh)
        SetVehicleDoorsLocked(truckVeh, 2)
        FreezeEntityPosition(truckVeh, true)
        truck.coords = GetOffsetFromEntityInWorldCoords(truckVeh, 0.0, -4.2, 0.0)
    end)
end
setTruck(GlobalState.frTruck)
AddStateBagChangeHandler('frTruck', 'global', function(_, _, v)
    if v and truckVeh and GlobalState.frTruck and GlobalState.frTruck.id == v.id then
        SetVehicleDoorOpen(truckVeh, 2, false, false) SetVehicleDoorOpen(truckVeh, 3, false, false)   -- busy: doors open
        return
    end
    setTruck(v)
end)

-- Hidden packages: no blips, a prompt when you are on top of one you have not found.
CreateThread(function()
    Wait(5000)
    local found = {}
    for _, i in ipairs(FR.await('world:packages') or {}) do found[i] = true end
    for i, c in ipairs(Config.Packages.points) do
        if not found[i] then
            local p
            p = { coords = c, radius = 1.5, label = S.package, cond = function() return not found[i] and inFreeroam() end,
                onPress = function() if FR.await('world:package', i) then found[i] = true p.coords = FAR end end }
            FR.point(p)
        end
    end
end)

-- Time trial: start in a vehicle at the start marker, race to the finish.
local T = Config.TimeTrial
local trialOn = false
CreateThread(function()
    local b = blip(T.start, 315, 5, ('%s: %s'):format(S.trial, T.label))
    SetBlipAsShortRange(b, true)
end)
FR.point({ coords = T.start, radius = 6.0, label = S.trialPrompt,
    cond = function() return not trialOn and inFreeroam() and GetPedInVehicleSeat(GetVehiclePedIsIn(PlayerPedId(), false), -1) == PlayerPedId() end,
    onPress = function()
        if not FR.await('world:trialStart') then return end
        trialOn = true
        SetNewWaypoint(T.finish.x, T.finish.y)
        local cp = CreateCheckpoint(4, T.finish.x, T.finish.y, T.finish.z, 0.0, 0.0, 0.0, 12.0, 255, 200, 0, 150, 0)
        TriggerEvent('fr_ui:push', 'hud', { title = S.trial, objective = S.trialGo .. ' · ' .. S.trialPar:format(T.par), time = T.par })
        CreateThread(function()
            local untilAt = GetGameTimer() + T.par * 2000
            while trialOn do
                Wait(250)
                if #(GetEntityCoords(PlayerPedId()) - T.finish) < 12.0 then FR.await('world:trialEnd') break end
                if GetGameTimer() > untilAt or IsEntityDead(PlayerPedId()) or not inFreeroam() then FR.await('world:trialCancel') break end
            end
            trialOn = false
            DeleteCheckpoint(cp)
            TriggerEvent('fr_ui:push', 'hud', false)
        end)
    end })

-- Quick use: J eats your best snack, K puts on your best armor.
for kind, key in pairs({ snack = 'J', armor = 'K' }) do
    RegisterCommand('fr_quick_' .. kind, function()
        if IsEntityDead(PlayerPedId()) then return end
        local it = FR.await('world:quickUse', kind)
        if it then ApplyItem(it) end
    end, false)
    RegisterKeyMapping('fr_quick_' .. kind, kind == 'snack' and 'Eat best snack' or 'Wear best armor', 'keyboard', key)
end

-- Walk style (saved on this PC).
local function setWalk(i)
    local w = Config.WalkStyles[i]
    if not w then return end
    SetResourceKvpInt('fr_walk', i)
    local ped = PlayerPedId()
    if w.clip == '' then ResetPedMovementClipset(ped, 0.25) return end
    RequestAnimSet(w.clip)
    if FR.waitFor(function() return HasAnimSetLoaded(w.clip) end, 2000) then SetPedMovementClipset(ped, w.clip, 0.25) end
end
AddEventHandler('fr_ui:nui:world:walk', function(d, cb) setWalk(FR.int(d.i, 1, #Config.WalkStyles)) cb(true) end)
AddEventHandler('playerSpawned', function() local i = GetResourceKvpInt('fr_walk') if i > 1 then SetTimeout(1000, function() setWalk(i) end) end end)
function WalkMenu()   -- global: also opened from the F1 Player category (fr_freeroam)
    local items, cur = {}, math.max(1, GetResourceKvpInt('fr_walk'))
    for i, w in ipairs(Config.WalkStyles) do items[#items + 1] = { label = w.label, check = i == cur, ['local'] = 'world:walk', data = { i = i }, close = true } end
    return { title = S.walkStyle, items = items }
end

-- Lock / unlock the last vehicle you drove (within 30 m).
AddEventHandler('fr_ui:nui:world:lock', function(_, cb)
    cb(true)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, true)
    if veh == 0 or #(GetEntityCoords(veh) - GetEntityCoords(ped)) > 30.0 then FR.notify(S.noVeh, 'error') return end
    NetworkRequestControlOfEntity(veh)
    FR.waitFor(function() return NetworkHasControlOfEntity(veh) end, 1000)
    local lock = GetVehicleDoorLockStatus(veh) ~= 2
    SetVehicleDoorsLocked(veh, lock and 2 or 1)
    SetVehicleLights(veh, 2) Wait(200) SetVehicleLights(veh, 0)
    PlaySoundFromEntity(-1, 'Remote_Control_Fob', ped, 'PI_Menu_Sounds', true, 0)
    FR.notify(lock and S.locked or S.unlocked, 'info')
end)

-- Bull shark: damage modifiers while the server-set state is on.
AddStateBagChangeHandler('bullShark', ('player:%s'):format(GetPlayerServerId(PlayerId())), function(_, _, on)
    local a, me = Config.Abilities.bullShark, PlayerId()
    SetPlayerWeaponDamageModifier(me, on and a.damage or 1.0)
    SetPlayerMeleeWeaponDamageModifier(me, on and a.damage or 1.0)
    SetPlayerWeaponDefenseModifier(me, on and a.defense or 1.0)
end)

-- Notification history (last 30), shown in the phone.
local history = {}
AddEventHandler('fr_ui:notify', function(text)
    table.insert(history, 1, { label = (tostring(text):gsub('~.-~', '')) })
    history[31] = nil
end)
AddEventHandler('fr_ui:nui:world:notifs', function(_, cb)
    cb({ title = S.notifications, items = #history > 0 and history or { { label = S.noNotifications } } })
end)

-- Report: pick a player, type a reason.
AddEventHandler('fr_ui:nui:world:reportList', function(_, cb)
    local items = {}
    for _, pl in ipairs(GetActivePlayers()) do
        if pl ~= PlayerId() then
            local id = GetPlayerServerId(pl)
            items[#items + 1] = { label = Player(id).state.name or GetPlayerName(pl), input = S.reportReason, call = 'world:report', data = { target = id }, close = true }
        end
    end
    cb({ title = S.report, items = #items > 0 and items or { { label = '-' } } })
end)

-- ATM hack: sends the ATM spot next to you.
AddEventHandler('fr_ui:nui:world:atmHack', function(_, cb)
    local pos = GetEntityCoords(PlayerPedId())
    cb(FR.await('world:atmHack', { x = pos.x, y = pos.y, z = pos.z }))
end)

-- Phone apps added by this file (client/activities.lua puts them on the home screen).
function PhoneExtras()
    local peg, ab = {}, Config.Abilities
    for i, v in ipairs(Config.Pegasus) do peg[#peg + 1] = { label = v.label, right = '$' .. money(v.price), call = 'world:pegasus', data = { i = i }, close = true } end
    return {
        { icon = '🚁', label = S.pegasus, desc = S.pegasusDesc, items = peg },
        { icon = '🦈', label = S.abilities, items = {
            { label = S.offRadar, desc = S.offRadarDesc:format(ab.offRadar.secs, money(ab.offRadar.price)), call = 'world:ability', data = { kind = 'offRadar' }, close = true },
            { label = S.bullShark, desc = S.bullSharkDesc:format(ab.bullShark.secs, money(ab.bullShark.price)), call = 'world:ability', data = { kind = 'bullShark' }, close = true } } },
        { icon = '🏆', label = S.awards, call = 'world:awards' },
        { icon = '🔔', label = S.notifications, ['local'] = 'world:notifs' },
        { icon = '🔑', label = S.lockVeh, ['local'] = 'world:lock' },
        { icon = '🚩', label = S.report, ['local'] = 'world:reportList' },
    }
end
AddEventHandler('fr_ui:nui:world:walkMenu', function(_, cb) cb(WalkMenu()) end)
