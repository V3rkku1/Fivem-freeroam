-- Practice bots: hostile AI peds spawned by this client inside the private match bucket.
-- cfg = { count, spawns[], goal?, ffa, weapons[], armor, accuracy, models[], respawn, color, name }
local bots, cfg, token = {}, nil, 0
local GROUP

local function clear()
    token = token + 1
    for _, b in ipairs(bots) do
        if b.blip then RemoveBlip(b.blip) end
        if DoesEntityExist(b.ped) then DeleteEntity(b.ped) end
    end
    bots, cfg = {}, nil
end

local function relationships(ffa)
    if not GROUP then
        local _, g = AddRelationshipGroup('FR_BOTS')
        GROUP = g
    end
    SetRelationshipBetweenGroups(5, GROUP, `PLAYER`)
    SetRelationshipBetweenGroups(5, `PLAYER`, GROUP)
    SetRelationshipBetweenGroups(ffa and 5 or 0, GROUP, GROUP)
end

local function task(b)
    local ped, g = b.ped, cfg.goal
    if g and #(GetEntityCoords(ped).xy - vector2(g.x, g.y)) > g.r * 0.7 and not IsPedInCombat(ped, 0) then
        TaskGoToCoordAnyMeans(ped, g.x + math.random(-6, 6), g.y + math.random(-6, 6), g.z, 2.0, 0, false, 786603, 0.0)
    elseif cfg.ffa or g then
        TaskCombatHatedTargetsAroundPed(ped, 300.0, 0)
    elseif not IsEntityDead(PlayerPedId()) then
        TaskCombatPed(ped, PlayerPedId(), 0, 16)
    else
        TaskCombatHatedTargetsAroundPed(ped, 300.0, 0)
    end
end

local function spawnBot(my)
    local s = cfg.spawns[math.random(#cfg.spawns)]
    local hash = FR.loadModel(cfg.models[math.random(#cfg.models)])
    if not hash or my ~= token then return end
    local x, y = s.x + math.random() * 4 - 2, s.y + math.random() * 4 - 2
    RequestCollisionAtCoord(x, y, s.z)
    local ok, gz = GetGroundZFor_3dCoord(x, y, s.z + 50.0, false)
    local ped = CreatePed(4, hash, x, y, (ok and gz or s.z) + 0.5, s.w, true, true)
    SetModelAsNoLongerNeeded(hash)
    if not FR.waitFor(function() return DoesEntityExist(ped) and NetworkGetEntityIsNetworked(ped) end, 3000) then
        print(('[fr_gamemodes] bot spawn failed at %.1f %.1f (entity lockdown or model)'):format(x, y))
        if DoesEntityExist(ped) then DeleteEntity(ped) end
        return
    end
    SetEntityAsMissionEntity(ped, true, true)
    SetPedRelationshipGroupHash(ped, GROUP)
    SetPedArmour(ped, cfg.armor)
    for i, w in ipairs(cfg.weapons) do
        GiveWeaponToPed(ped, joaat(type(w) == 'table' and w.name or w), 999, false, i == 1)
    end
    SetPedAccuracy(ped, cfg.accuracy)
    SetPedCombatAbility(ped, 2)
    SetPedCombatMovement(ped, 2)
    SetPedCombatRange(ped, 1)
    SetPedCombatAttributes(ped, 0, true)    -- use cover
    SetPedCombatAttributes(ped, 5, true)    -- fight armed peds when unarmed
    SetPedCombatAttributes(ped, 46, true)   -- always fight
    SetPedFleeAttributes(ped, 0, false)
    SetPedDropsWeaponsWhenDead(ped, false)
    SetPedSeeingRange(ped, 150.0)
    SetPedHearingRange(ped, 150.0)
    SetPedKeepTask(ped, true)
    local blip = AddBlipForEntity(ped)
    SetBlipColour(blip, cfg.color)
    SetBlipScale(blip, 0.7)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(cfg.name)
    EndTextCommandSetBlipName(blip)
    local net = PedToNet(ped)
    SetNetworkIdCanMigrate(net, false)
    TriggerServerEvent('fr_gm:bot', net)
    local b = { ped = ped, blip = blip, net = net, retaskAt = 0 }
    bots[#bots + 1] = b
    task(b)
end

local function killedByMe(ped)
    local k, me = GetPedSourceOfDeath(ped), PlayerPedId()
    if k == me then return true end
    return k ~= 0 and IsEntityAVehicle(k) and GetPedInVehicleSeat(k, -1) == me
end

RegisterNetEvent('fr_gm:bots', function(c)
    clear()
    if not c then return end
    cfg = c
    local my = token
    relationships(c.ffa)
    CreateThread(function()
        for _ = 1, c.count do
            if my ~= token then return end
            spawnBot(my)
            Wait(250)
        end
        -- Grace period: the match state bag can land after this event.
        FR.waitFor(function() return LocalPlayer.state.match ~= nil end, 5000)
        while my == token and LocalPlayer.state.match do
            local now = GetGameTimer()
            for i = #bots, 1, -1 do
                local b = bots[i]
                if not DoesEntityExist(b.ped) then
                    table.remove(bots, i)
                    SetTimeout(cfg.respawn * 1000, function() if my == token then spawnBot(my) end end)
                elseif IsEntityDead(b.ped) then
                    if not b.dead then
                        b.dead = true
                        if killedByMe(b.ped) then TriggerServerEvent('fr_gm:botKilled', b.net) end
                        if b.blip then RemoveBlip(b.blip) b.blip = nil end
                        local ped = b.ped
                        SetTimeout(4000, function() if DoesEntityExist(ped) then DeleteEntity(ped) end end)
                    end
                elseif now >= b.retaskAt then
                    b.retaskAt = now + 4000
                    if not IsPedInCombat(b.ped, 0) then task(b) end
                end
            end
            Wait(500)
        end
        if my == token then clear() end
    end)
end)

RegisterNetEvent('fr_gm:leave', clear)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then clear() end end)
