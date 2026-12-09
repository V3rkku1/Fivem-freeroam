-- Freeroam client: spawn picker, interaction menu (M), passive ghosting, emotes, time/weather sync.
local S = Config.Strings
local firstSpawn, settings = true, {}

AddEventHandler('fr:client:ready', function(me) settings = me.settings or {} end)
RegisterNetEvent('fr_ui:push', function(kind, data) if kind == 'profile' then settings = data.settings or settings end end)

CreateThread(function()
    SetMaxWantedLevel(0)
    for i = 1, 15 do EnableDispatchService(i, false) end
    SetAudioFlag('PoliceScannerDisabled', true)
end)

-- Spawn picker: a list in the NUI, and an aerial game camera that flies to whichever point is selected.
local spawnCam, spawnPoints = nil, {}

local function stopSpawnCam()
    if not spawnCam then return end
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(spawnCam, false)
    spawnCam = nil
    ClearFocus()
end

local function aerial(p)
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', p.x - 90.0, p.y - 90.0, p.z + 110.0, 0.0, 0.0, 0.0, 50.0, false, 0)
    PointCamAtCoord(cam, p.x, p.y, p.z)
    SetFocusPosAndVel(p.x, p.y, p.z, 0.0, 0.0, 0.0)
    if spawnCam then
        local old = spawnCam
        SetCamActiveWithInterp(cam, old, 1200, 1, 1)
        SetTimeout(1300, function() DestroyCam(old, false) end)
    else
        SetCamActive(cam, true)
        RenderScriptCams(true, false, 0, true, true)
    end
    spawnCam = cam
end

local function pickSpawn(required)
    local points = {}
    for i, s in ipairs(Config.Spawns) do
        points[#points + 1] = { name = s.name, desc = s.desc, index = i, x = s.coords.x, y = s.coords.y, z = s.coords.z }
    end
    if GetResourceState('fr_housing') == 'started' then
        for _, h in ipairs(FR.await('house:mine') or {}) do
            table.insert(points, 1, { name = h.label, desc = S.myApartment, house = h.id, x = h.x, y = h.y, z = h.z, home = true })
        end
    end
    local last = FR.await('freeroam:lastPos')
    if last then table.insert(points, 1, { name = S.lastLocation, desc = S.lastLocationDesc, last = true, x = last.x, y = last.y, z = last.z }) end
    spawnPoints = points
    aerial(points[1])
    TriggerEvent('fr_ui:open', 'spawn', { points = points, required = required })
end
RegisterNetEvent('fr_freeroam:pickSpawn', pickSpawn)

-- Death: WASTED shard, then respawn on a street near the death point (or the picker).
local R = Config.Respawn

local function wasted(killer)
    local sf = RequestScaleformMovie('MP_BIG_MESSAGE_FREEMODE')
    FR.waitFor(function() return HasScaleformMovieLoaded(sf) end, 1000)
    BeginScaleformMovieMethod(sf, 'SHOW_SHARD_WASTED_MP_MESSAGE')
    ScaleformMovieMethodAddParamTextureNameString('~r~' .. S.wasted)
    ScaleformMovieMethodAddParamTextureNameString(killer and S.killedBy:format(killer) or '')
    EndScaleformMovieMethod()
    AnimpostfxPlay('DeathFailMPIn', 0, true)
    PlaySoundFrontend(-1, 'Bed', 'WastedSounds', true)
    local untilAt, pick = GetGameTimer() + Config.RespawnDelay, R.mode ~= 'near'
    while GetGameTimer() < untilAt do
        DrawScaleformMovieFullscreen(sf, 255, 255, 255, 255, 0)
        if R.mode == 'near' then
            FR.help(S.pickHint)
            if IsControlJustPressed(0, 22) then pick = true end
        end
        Wait(0)
    end
    AnimpostfxStop('DeathFailMPIn')
    SetScaleformMovieAsNoLongerNeeded(sf)
    return pick
end

local function nearPoint(from)
    for _ = 1, 15 do
        local a, d = math.random() * 2.0 * math.pi, R.minDist + math.random() * (R.maxDist - R.minDist)
        local ok, node, heading = GetClosestVehicleNodeWithHeading(from.x + math.cos(a) * d, from.y + math.sin(a) * d, from.z, 1, 3.0, 0)
        if ok then
            local safe, c = GetSafeCoordForPed(node.x, node.y, node.z + 1.0, true, 16)
            local p = safe and c or node
            if #(p - from) <= R.maxDist + 40.0 then return { x = p.x, y = p.y, z = p.z + 1.0, w = heading } end
        end
    end
end

local function protect()
    CreateThread(function()
        local ped, untilAt = PlayerPedId(), GetGameTimer() + R.protect
        SetEntityInvincible(ped, true)
        while GetGameTimer() < untilAt and not IsPedShooting(ped) do
            SetEntityAlpha(ped, (GetGameTimer() // 150) % 2 == 0 and 120 or 255, false)
            Wait(0)
        end
        ResetEntityAlpha(ped)
        SetEntityInvincible(ped, false)
    end)
end

RegisterNetEvent('fr_freeroam:dead', function(killer)
    local from = GetEntityCoords(PlayerPedId())
    local pick = wasted(killer)
    if not IsEntityDead(PlayerPedId()) or LocalPlayer.state.bucket ~= 0 then return end
    local c = not pick and nearPoint(from)
    if not c or not FR.await('freeroam:respawnNear', c) then return pickSpawn(true) end
    exports.fr_core:spawn(c)
    FR.await('freeroam:spawned')
    protect()
end)

AddEventHandler('fr_ui:nui:freeroam:openSpawn', function(_, cb) pickSpawn(IsEntityDead(PlayerPedId())); cb(true) end)

AddEventHandler('fr_ui:nui:freeroam:spawnFocus', function(data, cb)
    local p = spawnPoints[FR.int(data.i, 0, #spawnPoints - 1) and data.i + 1 or 0]
    if p and spawnCam then aerial(p) end
    cb(true)
end)

AddEventHandler('fr_ui:closed', function(layer) if layer == 'spawn' then stopSpawnCam() end end)

AddEventHandler('fr_ui:nui:freeroam:spawn', function(data, cb)
    local p = spawnPoints[FR.int(data.i, 0, #spawnPoints - 1) and data.i + 1 or 0]
    if not p then return cb(false) end
    local c = FR.await('freeroam:spawn', { index = p.index, house = p.house, last = p.last })
    if not c then return cb(false) end
    DoScreenFadeOut(250)
    FR.waitFor(IsScreenFadedOut, 1000)
    cb(true)
    stopSpawnCam()
    exports.fr_core:spawn(c, { ground = true })
    FR.await('freeroam:spawned')
    if firstSpawn then
        firstSpawn = false
        if settings.hubOnLogin then TriggerEvent('fr_ui:open', 'hub', {}) end
    end
end)

-- Interaction menu -----------------------------------------------------------------------------
local perms
-- Root = a few categories (like vMenu); each opens a short list.
local function buildMenu()
    local inFreeroam = LocalPlayer.state.bucket == 0
    perms = perms or FR.await('freeroam:menuPerms') or {}
    local world = GetResourceState('fr_world') == 'started'
    local cats = { veh = {}, player = {}, travel = {}, jobs = {} }
    local function add(cat, it) cats[cat][#cats[cat] + 1] = it end

    add('veh', { label = S.menuVehicle, desc = S.menuVehicleDesc, ['local'] = 'garage:pvMenu' })
    if inFreeroam then
        for _, it in ipairs(MenuFeatures(perms)) do add(it.cat or 'player', it) end
        add('player', { label = S.menuPassive, desc = S.menuPassiveDesc, check = LocalPlayer.state.passive == true, call = 'freeroam:passive' })
        if world then add('player', { label = S.menuInventory, desc = S.menuInventoryDesc, call = 'world:inventory' }) end
        if world then add('player', { label = S.menuWalk, ['local'] = 'world:walkMenu' }) end
        add('travel', { label = S.menuSpawn, desc = S.menuSpawnDesc, ['local'] = 'freeroam:openSpawn', close = true })
        add('jobs', { label = S.menuEvent, desc = S.menuEventDesc, call = 'freeroam:event:join', close = true })
        if world then
            add('jobs', { label = S.menuOrg, desc = S.menuOrgDesc, call = 'org:menu' })
            add('jobs', { label = S.menuServices, desc = S.menuServicesDesc, call = 'world:services' })
        end
    end
    add('jobs', { label = S.menuDaily, desc = S.menuDailyDesc, call = 'daily:list' })
    if inFreeroam or LocalPlayer.state.house then
        add('player', { label = S.menuAppearance, ['local'] = 'creator:open', data = {}, close = true })
    end
    local emotes = {}
    for i, e in ipairs(Config.Emotes) do emotes[#emotes + 1] = { label = e.label, data = { index = i } } end
    add('player', { label = S.menuEmotes, desc = S.menuEmotesDesc, items = {
        { label = S.menuPlayEmote, list = emotes, ['local'] = 'freeroam:emote' },
        { label = S.menuStopEmote, ['local'] = 'freeroam:emote', data = { index = 0 } },
    } })

    local items = {}
    if LocalPlayer.state.house then items[#items + 1] = { icon = '🏠', label = S.menuHouse, ['local'] = 'house:menu' } end   -- built by fr_housing
    for _, c in ipairs({ { 'veh', '🚗', S.catVehicle, S.catVehicleDesc }, { 'player', '👤', S.catPlayer, S.catPlayerDesc },
                         { 'travel', '🗺', S.catTravel, S.catTravelDesc }, { 'jobs', '💼', S.catJobs, S.catJobsDesc } }) do
        if #cats[c[1]] > 0 then items[#items + 1] = { icon = c[2], label = c[3], desc = c[4], items = cats[c[1]] } end
    end
    items[#items + 1] = { icon = '⚙', label = S.menuSettings, ['local'] = 'freeroam:hubTab', data = { tab = 'settings' }, close = true }
    return { title = S.menuTitle, items = items }
end

RegisterCommand('fr_menu', function()
    if IsPauseMenuActive() or IsEntityDead(PlayerPedId()) then return end
    CreateThread(function() TriggerEvent('fr_ui:open', 'menu', buildMenu()) end)
end, false)
RegisterKeyMapping('fr_menu', 'Interaction menu', 'keyboard', 'M')

AddEventHandler('fr_ui:nui:freeroam:hubTab', function(data, cb) TriggerEvent('fr_ui:open', 'hub', { tab = data.tab }); cb(true) end)

local toolAt = 0
AddEventHandler('fr_ui:nui:freeroam:vehtool', function(data, cb)
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 or LocalPlayer.state.bucket ~= 0 then return cb(false) end
    if data.action == 'repair' then
        if GetGameTimer() < toolAt then return cb(false) end
        toolAt = GetGameTimer() + 10000
        SetVehicleFixed(veh)
        SetVehicleDeformationFixed(veh)
    elseif data.action == 'clean' then
        SetVehicleDirtLevel(veh, 0.0)
        WashDecalsFromVehicle(veh, 1.0)
    else
        SetVehicleOnGroundProperly(veh)
    end
    cb(true)
end)

AddEventHandler('fr_ui:nui:freeroam:emote', function(data, cb)
    local ped, e = PlayerPedId(), Config.Emotes[FR.int(data.index, 0, #Config.Emotes) or 0]
    ClearPedTasks(ped)
    if e and not IsPedInAnyVehicle(ped, false) then
        if e.scenario then
            TaskStartScenarioInPlace(ped, e.scenario, 0, true)
        else
            RequestAnimDict(e.dict)
            FR.waitFor(function() return HasAnimDictLoaded(e.dict) end, 2000)
            TaskPlayAnim(ped, e.dict, e.anim, 8.0, -8.0, -1, e.flag or 0, 0, false, false, false)
            RemoveAnimDict(e.dict)
        end
    end
    cb(true)
end)

-- Passive mode: ghosting plus no firing while enabled ---------------------------------------------
local passiveLoop = false
AddStateBagChangeHandler('passive', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, on)
    SetLocalPlayerAsGhost(on == true)
    SetGhostedEntityAlpha(Config.Passive.alpha)
    if not on or passiveLoop then return end
    passiveLoop = true
    CreateThread(function()
        while LocalPlayer.state.passive do
            DisablePlayerFiring(PlayerId(), true)
            DisableControlAction(0, 140, true)
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)
            Wait(0)
        end
        passiveLoop = false
    end)
end)

-- Time and weather: server publishes state; clients follow it -------------------------------------
local function applyWeather(w)
    if not w then return end
    SetWeatherTypeOvertimePersist(w, 15.0)
    SetForceVehicleTrails(w == 'XMAS')
    SetForcePedFootstepsTracks(w == 'XMAS')
end
AddStateBagChangeHandler('weather', 'global', function(_, _, w) applyWeather(w) end)

CreateThread(function()
    applyWeather(GlobalState.weather)
    while true do
        local c = GlobalState.clock
        if c then
            local m = c.freeze and c.base or math.floor(c.base + (GetCloudTimeAsInt() - c.at) / c.spm) % 1440
            NetworkOverrideClockTime(m // 60, m % 60, 0)
        end
        Wait(2000)
    end
end)
