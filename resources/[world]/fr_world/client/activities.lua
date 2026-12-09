-- Wanted levels (the game's police), the iFruit phone (Up arrow), crate drops, Simeon dropoff, gang attacks.
local S = Config.Strings
local FAR = vector3(0.0, 0.0, -1000.0)
local function inFreeroam() return LocalPlayer.state.bucket == 0 and not LocalPlayer.state.garage and not LocalPlayer.state.house end

local function blip(c, sprite, color, label, short)
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, sprite)
    SetBlipColour(b, color)
    SetBlipAsShortRange(b, short ~= false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(b)
    return b
end

-- Wanted: enable dispatch only while wanted, then back to a cop-free freeroam.
local chased = false
RegisterNetEvent('fr_world:wanted', function(stars)
    if not inFreeroam() then return end
    local me = PlayerId()
    SetMaxWantedLevel(5)
    for i = 1, 15 do EnableDispatchService(i, true) end
    SetPlayerWantedLevel(me, math.max(GetPlayerWantedLevel(me), stars), false)
    SetPlayerWantedLevelNow(me, false)
    if chased then return end
    chased = true
    CreateThread(function()
        Wait(2000)
        while GetPlayerWantedLevel(me) > 0 and inFreeroam() do Wait(1000) end
        ClearPlayerWantedLevel(me)
        SetMaxWantedLevel(0)
        for i = 1, 15 do EnableDispatchService(i, false) end
        chased = false
    end)
end)
RegisterNetEvent('fr_world:clearWanted', function() ClearPlayerWantedLevel(PlayerId()) end)

-- iFruit phone: the menu with a phone skin, plus the phone in the ped's hand.
local phoneOpen = false
local function openPhone()
    if phoneOpen or IsPauseMenuActive() or IsEntityDead(PlayerPedId()) or not inFreeroam() then return end
    phoneOpen = true
    -- Not CreateMobilePhone: it draws GTA's own phone over ours. Just hold one.
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_MOBILE', 0, true) end
    PlaySoundFrontend(-1, 'Pull_Out', 'Phone_SoundSet_Default', true)
    local wanted = GetPlayerWantedLevel(PlayerId()) > 0
    local quitRow = MissionRunning() and { icon = '✖', label = S.mQuit, desc = S.mQuitDesc, ['local'] = 'mission:quit', close = true }
    local items = {
        quitRow or { icon = '🎮', label = S.jobs, ['local'] = 'freeroam:hubTab', data = { tab = 'gamemodes' }, close = true },
        { icon = '👥', label = S.contacts, items = {
            { label = S.mechanic, ['local'] = 'garage:pvMenu' },
            { label = S.gerald, call = 'mission:list', data = { contact = 'gerald' } },
            { label = S.martin, call = 'mission:list', data = { contact = 'martin' } },
            { label = S.ron, call = 'mission:list', data = { contact = 'ron' } },
            { label = S.oddJobs, call = 'mission:list', data = { contact = 'jobs' } },
            { label = S.lester, items = {
                { label = S.lesterDesc:format(Config.Cops.lesterFee), call = 'world:lester', data = { wanted = wanted }, close = true },
                { label = S.jobs, call = 'mission:list', data = { contact = 'lester' } } } },
            { label = S.merry, desc = S.merryDesc:format(Config.Merryweather.ammoFee), call = 'world:ammoDrop', close = true },
            { label = S.simeon, call = 'world:simeonInfo' },
            { label = S.mors, ['local'] = 'freeroam:hubTab', data = { tab = 'garage' }, close = true },
        } },
        { icon = '🏦', label = S.mazeBank, call = 'world:bankApp' },
        { icon = '💼', label = S.org, call = 'org:menu' },
        { icon = '🎯', label = S.services, call = 'world:services' },
        { icon = '📅', label = S.daily, call = 'daily:list' },
        { icon = '⚙', label = S.settings, ['local'] = 'freeroam:hubTab', data = { tab = 'settings' }, close = true },
    }
    for _, app in ipairs(PhoneExtras()) do table.insert(items, #items, app) end   -- before Settings
    TriggerEvent('fr_ui:open', 'menu', { title = S.phone, phone = true, items = items })
end
AddEventHandler('fr_ui:closed', function(layer)
    if layer ~= 'menu' or not phoneOpen then return end
    phoneOpen = false
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then ClearPedTasks(ped) end
    PlaySoundFrontend(-1, 'Put_Away', 'Phone_SoundSet_Default', true)
end)
RegisterCommand('fr_phone', openPhone, false)
RegisterKeyMapping('fr_phone', 'Phone', 'keyboard', 'UP')

-- Crate drops: GlobalState.frCrate holds the active one.
local crate = { coords = FAR, radius = 2.5, label = S.cratePick, cond = function() return inFreeroam() and GlobalState.frCrate ~= nil end,
    onPress = function() FR.await('world:crate') end }
FR.point(crate)
local crateBlip, crateObj
local function setCrate(c)
    if crateBlip then RemoveBlip(crateBlip) crateBlip = nil end
    if crateObj then DeleteEntity(crateObj) crateObj = nil end
    crate.coords = c and vector3(c.x, c.y, c.z) or FAR
    if not c then return end
    crateBlip = blip(crate.coords, 306, 2, S.crate, false)
    SetBlipFlashes(crateBlip, true)
    CreateThread(function()
        local hash = FR.loadModel('prop_box_ammo04a')
        local ok, gz = false, c.z
        for _ = 1, 20 do
            ok, gz = GetGroundZFor_3dCoord(c.x, c.y, c.z + 50.0, false)
            if ok then break end
            Wait(500)
        end
        if GlobalState.frCrate and GlobalState.frCrate.id == c.id then
            crateObj = CreateObject(hash, c.x, c.y, ok and gz or c.z, false, false, false)
            FreezeEntityPosition(crateObj, true)
            crate.coords = vector3(c.x, c.y, (ok and gz or c.z) + 1.0)
        end
    end)
end
setCrate(GlobalState.frCrate)
AddStateBagChangeHandler('frCrate', 'global', function(_, _, v) setCrate(v) end)

-- Simeon dropoff at the docks.
CreateThread(function()
    local d = Config.Simeon.dropoff
    blip(d, 225, 5, S.simeonBlip)
    FR.point({ coords = d, radius = 6.0, label = S.simeonDeliver,
        cond = function() local v = GetVehiclePedIsIn(PlayerPedId(), false) return inFreeroam() and v ~= 0 and GlobalState.frSimeon ~= nil end,
        onPress = function() FR.await('world:simeon') end })
end)
AddEventHandler('fr_ui:nui:world:simeonGps', function(_, cb) SetNewWaypoint(Config.Simeon.dropoff.x, Config.Simeon.dropoff.y) cb(true) end)

-- Gang attacks: entering a hideout asks the server; if we host, we spawn and arm the gang.
local G = Config.GangAttacks
-- Armed peds hostile to players, spread around c. Shared with client/missions.lua.
function SpawnHostiles(c, count, spread)
    local peds = {}
    local rel = joaat('FR_GANG')
    AddRelationshipGroup('FR_GANG')
    SetRelationshipBetweenGroups(5, rel, joaat('PLAYER'))
    SetRelationshipBetweenGroups(5, joaat('PLAYER'), rel)
    for n = 1, count do
        local hash = FR.loadModel(G.models[math.random(#G.models)])
        local a = n / count * 2.0 * math.pi
        local x, y = c.x + math.cos(a) * spread, c.y + math.sin(a) * spread
        local _, z = GetGroundZFor_3dCoord(x, y, c.z + 30.0, false)
        local ped = CreatePed(4, hash, x, y, (z ~= 0.0 and z or c.z) + 1.0, 0.0, true, true)
        SetModelAsNoLongerNeeded(hash)
        SetPedRelationshipGroupHash(ped, rel)
        GiveWeaponToPed(ped, joaat(G.weapons[math.random(#G.weapons)]), 250, false, true)
        SetPedArmour(ped, 50)
        SetPedCombatAttributes(ped, 46, true)
        SetPedDropsWeaponsWhenDead(ped, false)
        TaskCombatHatedTargetsAroundPed(ped, 80.0, 0)
        local b = AddBlipForEntity(ped)
        SetBlipColour(b, 1)
        SetBlipScale(b, 0.7)
        peds[#peds + 1] = ped
    end
    return peds
end

local function runGang(i, g)
    local peds = SpawnHostiles(g.c, G.peds, 18.0)
    local deadline = GetGameTimer() + G.timeout * 1000
    while GetGameTimer() < deadline do
        local alive = 0
        for _, p in ipairs(peds) do if DoesEntityExist(p) and not IsEntityDead(p) then alive = alive + 1 end end
        if alive == 0 then FR.await('world:gangDone', i) break end
        Wait(1000)
    end
    SetTimeout(20000, function() for _, p in ipairs(peds) do if DoesEntityExist(p) then DeleteEntity(p) end end end)
end

CreateThread(function()
    for _, g in ipairs(G.points) do blip(g.c, 84, 1, S.gangBlip) end
    local busy = false
    while true do
        Wait(2000)
        if not busy and inFreeroam() then
            local pos = GetEntityCoords(PlayerPedId())
            for i, g in ipairs(G.points) do
                if #(pos - g.c) < G.radius * 0.6 and FR.await('world:gangStart', i) then
                    busy = true
                    runGang(i, g)
                    busy = false
                    break
                end
            end
        end
    end
end)
