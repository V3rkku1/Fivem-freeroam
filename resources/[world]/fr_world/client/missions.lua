-- Mission runner: plays the steps the server sends (see Config.Contacts for the step types).
-- Fails on death, leaving freeroam, losing the mission car or the time limit.
local S = Config.Strings
local running, quit = false, false

local function v3(c) return vector3(c.x, c.y, c.z) end
local function ground(c)
    local ok, z = GetGroundZFor_3dCoord(c.x, c.y, c.z + 50.0, false)
    return vector3(c.x, c.y, ok and z or c.z)
end
local function mark(c, sprite, color, label)
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, sprite)
    SetBlipColour(b, color)
    SetBlipRoute(b, true)
    SetBlipRouteColour(b, color)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(b)
    return b
end
local function near(c, r) local p = GetEntityCoords(PlayerPedId()) return #(p.xy - c.xy) < r and math.abs(p.z - c.z) < 15.0 end

RegisterNetEvent('fr_world:mission', function(m)
    if running then return end
    running, quit = true, false
    local ctx, deadline = { peds = {} }, GetGameTimer() + m.time * 1000
    local blipNow

    -- Waits until done() is true; false on any fail condition.
    local function wait(done)
        while true do
            Wait(250)
            local ped = PlayerPedId()
            if quit or IsEntityDead(ped) or LocalPlayer.state.bucket ~= 0 or GetGameTimer() > deadline then return false end
            if ctx.veh and (not DoesEntityExist(ctx.veh) or IsEntityDead(ctx.veh)) then return false end
            if done(ped) then return true end
        end
    end
    local function hud(label, secs)
        TriggerEvent('fr_ui:push', 'hud', { title = m.title, objective = label, time = secs or (deadline - GetGameTimer()) // 1000 })
    end

    local run = {
        go = function(s)
            local c = v3(s.c)
            blipNow = mark(c, 1, 5, S.mGoal)
            return wait(function(ped)
                if s.veh and GetVehiclePedIsIn(ped, false) ~= ctx.veh then return false end
                DrawMarker(1, c.x, c.y, c.z - 1.0, 0, 0, 0, 0, 0, 0, 6.0, 6.0, 1.5, 255, 200, 0, 120, false, false, 2, false, nil, nil, false)
                return near(c, 6.0)
            end)
        end,
        car = function(s)
            local c = ground(s.c)
            local hash = FR.loadModel(s.model)
            ctx.veh = CreateVehicle(hash, c.x, c.y, c.z + 0.5, s.c.w or 0.0, true, false)
            SetModelAsNoLongerNeeded(hash)
            SetVehicleOnGroundProperly(ctx.veh)
            SetEntityAsMissionEntity(ctx.veh, true, true)
            blipNow = AddBlipForEntity(ctx.veh)
            SetBlipSprite(blipNow, 225)
            SetBlipColour(blipNow, 3)
            SetBlipRoute(blipNow, true)
            return wait(function(ped) return GetVehiclePedIsIn(ped, false) == ctx.veh end)
        end,
        kill = function(s)
            local c = ground(s.c)
            blipNow = mark(c, 84, 1, S.mTarget)
            if not wait(function() return near(c, 120.0) end) then return false end
            RemoveBlip(blipNow) blipNow = nil
            local peds = SpawnHostiles(c, s.n, 10.0)
            for _, p in ipairs(peds) do ctx.peds[#ctx.peds + 1] = p end
            return wait(function()
                for _, p in ipairs(peds) do if DoesEntityExist(p) and not IsEntityDead(p) then return false end end
                return true
            end)
        end,
        collect = function(s)
            local c = ground(s.c)
            blipNow = mark(c, 478, 2, S.mPackage)
            local hash = FR.loadModel('prop_ld_case_01')
            local obj = CreateObject(hash, c.x, c.y, c.z, false, false, false)
            PlaceObjectOnGroundProperly(obj)
            local ok = wait(function() return near(c, 2.0) end)
            DeleteEntity(obj)
            if ok then PlaySoundFrontend(-1, 'PICK_UP', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true) end
            return ok
        end,
        hold = function(s)
            local c = v3(s.c)
            blipNow = mark(c, 1, 5, S.mGoal)
            if not wait(function() return near(c, 10.0) end) then return false end
            if s.stars then TriggerEvent('fr_world:wanted', s.stars) end
            hud(s.label, s.secs)
            local untilAt = GetGameTimer() + s.secs * 1000
            return wait(function()
                DrawMarker(1, c.x, c.y, c.z - 1.0, 0, 0, 0, 0, 0, 0, 20.0, 20.0, 1.0, 255, 200, 0, 60, false, false, 2, false, nil, nil, false)
                if not near(c, 10.0) then quit = true return false end
                return GetGameTimer() > untilAt
            end)
        end,
        lose = function()
            return wait(function() return GetPlayerWantedLevel(PlayerId()) == 0 end)
        end,
    }

    local ok = true
    for _, s in ipairs(m.steps) do
        hud(s.label)
        FR.notify(s.label, 'info')
        ok = run[s.t] and run[s.t](s)
        if blipNow then RemoveBlip(blipNow) blipNow = nil end
        if not ok then break end
    end

    TriggerEvent('fr_ui:push', 'hud', false)
    if ok then FR.await('mission:done') else FR.await('mission:fail') FR.notify(S.mFailed, 'error') end
    local veh, peds = ctx.veh, ctx.peds
    SetTimeout(30000, function()
        if veh and DoesEntityExist(veh) and GetVehiclePedIsIn(PlayerPedId(), false) ~= veh then DeleteEntity(veh) end
        for _, p in ipairs(peds) do if DoesEntityExist(p) then DeleteEntity(p) end end
    end)
    running = false
end)

-- "Quit job" row in the M menu while a mission runs.
AddEventHandler('fr_ui:nui:mission:quit', function(_, cb) quit = true cb(true) end)
function MissionRunning() return running end
