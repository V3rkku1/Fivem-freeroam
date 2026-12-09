-- Generic match client: spawn, freeze, ghosting, spectate, leave, action keys, teammate blips.
-- Mode-specific clients live in modes/<id>/client.lua.
local spectating = false

local function stopSpectate()
    if not spectating then return end
    spectating = false
    local ped = PlayerPedId()
    NetworkSetInSpectatorMode(false, ped)
    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
end

local frozenUntil = 0
local function freezeFor(sec)
    local first = frozenUntil < GetGameTimer()
    frozenUntil = GetGameTimer() + sec * 1000
    if not first then return end
    CreateThread(function()
        local held = {}
        while GetGameTimer() < frozenUntil do
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local ent = veh ~= 0 and veh or ped
            FreezeEntityPosition(ent, true)
            held[ent] = true
            Wait(100)
        end
        for ent in pairs(held) do if DoesEntityExist(ent) then FreezeEntityPosition(ent, false) end end
    end)
end

RegisterNetEvent('fr_gm:spawn', function(c, opts)
    stopSpectate()
    exports.fr_core:spawn(c, { ground = opts.ground })
    if opts.ghost then
        SetLocalPlayerAsGhost(true)
        SetTimeout(opts.ghost * 1000, function() SetLocalPlayerAsGhost(false) end)
    end
    if opts.freeze then freezeFor(opts.freeze) end
    TriggerServerEvent('fr_gm:spawned')
end)

RegisterNetEvent('fr_gm:freeze', freezeFor)

RegisterNetEvent('fr_gm:spectate', function(target)
    if not target then return stopSpectate() end
    local pl = GetPlayerFromServerId(target)
    local ped = PlayerPedId()
    if IsEntityDead(ped) then
        local c = GetEntityCoords(ped)
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, 0.0, true, false)
        ped = PlayerPedId()
    end
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    if pl ~= -1 then NetworkSetInSpectatorMode(true, GetPlayerPed(pl)) end
    spectating = true
end)

RegisterNetEvent('fr_gm:leave', function(prev)
    stopSpectate()
    frozenUntil = 0
    SetLocalPlayerAsGhost(false)
    if prev then exports.fr_core:spawn(prev, {}) end
    FR.await('freeroam:spawned')
end)

-- Action keys, interpreted by the server-side mode.
for action, key in pairs({ primary = Config.Keys.primary, secondary = Config.Keys.secondary, tertiary = Config.Keys.tertiary }) do
    RegisterCommand('+gm_' .. action, function()
        if LocalPlayer.state.match then TriggerServerEvent('fr_gm:action', action, {}) end
    end, false)
    RegisterCommand('-gm_' .. action, function() end, false)
    RegisterKeyMapping('+gm_' .. action, 'Gamemode: ' .. action .. ' action', 'keyboard', key)
end

-- Teammate blips while in a match (only players streamed in; refreshed every 2s).
local blips = {}
local function clearBlips() for _, b in pairs(blips) do RemoveBlip(b) end blips = {} end
AddStateBagChangeHandler('match', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, match)
    if not match then return clearBlips() end
    CreateThread(function()
        Wait(500)
        while LocalPlayer.state.match do
            local myTeam, seen = LocalPlayer.state.team, {}
            if myTeam then
                for _, pl in ipairs(GetActivePlayers()) do
                    local st = Player(GetPlayerServerId(pl)).state
                    if pl ~= PlayerId() and st.team == myTeam then
                        local ped = GetPlayerPed(pl)
                        if not blips[pl] or GetBlipInfoIdEntityIndex(blips[pl]) ~= ped then
                            if blips[pl] then RemoveBlip(blips[pl]) end
                            blips[pl] = AddBlipForEntity(ped)
                            SetBlipColour(blips[pl], st.teamBlip or 0)
                            SetBlipScale(blips[pl], 0.8)
                        end
                        seen[pl] = true
                    end
                end
            end
            for pl, b in pairs(blips) do if not seen[pl] then RemoveBlip(b) blips[pl] = nil end end
            Wait(2000)
        end
        clearBlips()
    end)
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then stopSpectate() clearBlips() end
end)
