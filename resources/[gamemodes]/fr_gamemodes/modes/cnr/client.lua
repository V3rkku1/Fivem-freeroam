-- Cops & Robbers client: loot slowdown, spike strip tyre bursts, air-unit line of sight, PIT detection.
-- Each loop only runs while its condition holds (carrying, spikes nearby, air role, cop role).
local D = Modes.cnr
local me = ('player:%d'):format(GetPlayerServerId(PlayerId()))
local spikes = {}

local function inCnr() local m = LocalPlayer.state.match return m and m.mode == 'cnr' end
local function robberIds()
    local out = {}
    for _, pl in ipairs(GetActivePlayers()) do
        local role = D.roles[Player(GetPlayerServerId(pl)).state.role or '']
        if role and role.team == 'robbers' then out[#out + 1] = pl end
    end
    return out
end

-- Carrying a cash bag: slightly slower on foot.
AddStateBagChangeHandler('loot', me, function(_, _, carrying)
    if not carrying then return end
    CreateThread(function()
        while LocalPlayer.state.loot do
            SetPedMoveRateOverride(PlayerPedId(), D.carrySpeed)
            Wait(0)
        end
    end)
end)

-- Spike strips: burst any tyre of the car we drive that rolls over one.
local WHEELS = { { 'wheel_lf', 0 }, { 'wheel_rf', 1 }, { 'wheel_lr', 4 }, { 'wheel_rr', 5 } }
local spikeLoop = false
RegisterNetEvent('fr_cnr:spikes', function(list)
    spikes = list or {}
    if spikeLoop or #spikes == 0 then return end
    spikeLoop = true
    CreateThread(function()
        while #spikes > 0 and inCnr() do
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                for _, s in ipairs(spikes) do
                    local sv = vector3(s.x, s.y, s.z)
                    if #(GetEntityCoords(veh) - sv) < 8.0 then
                        for _, w in ipairs(WHEELS) do
                            local bone = GetEntityBoneIndexByName(veh, w[1])
                            if bone ~= -1 and #(GetWorldPositionOfEntityBone(veh, bone) - sv) < 2.2 then
                                SetVehicleTyreBurst(veh, w[2], false, 1000.0)
                            end
                        end
                    end
                end
                Wait(100)
            else
                Wait(500)
            end
        end
        spikeLoop = false
    end)
end)

-- Role-based loops: air unit reports line of sight, cops detect PITs.
AddStateBagChangeHandler('role', me, function(_, _, role)
    local r = D.roles[role or '']
    if not r or r.team ~= 'cops' then return end
    CreateThread(function()
        local touch = {}
        while LocalPlayer.state.role == role and inCnr() do
            local ped = PlayerPedId()
            local myVeh = GetVehiclePedIsIn(ped, false)
            if role == 'air' then
                local seen = {}
                for _, pl in ipairs(robberIds()) do
                    local rp = GetPlayerPed(pl)
                    if #(GetEntityCoords(rp) - GetEntityCoords(ped)) <= D.losRange and HasEntityClearLosToEntity(ped, rp, 17) then
                        seen[#seen + 1] = GetPlayerServerId(pl)
                    end
                end
                if #seen > 0 then TriggerServerEvent('fr_gm:action', 'los', { list = seen }) end
                Wait(1000)
            elseif myVeh ~= 0 and GetEntitySpeed(myVeh) > 8.0 then
                local now = GetGameTimer()
                for _, pl in ipairs(robberIds()) do
                    local rv = GetVehiclePedIsIn(GetPlayerPed(pl), false)
                    local id = GetPlayerServerId(pl)
                    if rv ~= 0 and IsEntityTouchingEntity(myVeh, rv) and not touch[id] then
                        touch[id] = { at = now, h = GetEntityHeading(rv) }
                    end
                    local t = touch[id]
                    if t and rv ~= 0 then
                        local dh = math.abs((GetEntityHeading(rv) - t.h + 180.0) % 360.0 - 180.0)
                        if dh > 80.0 then
                            TriggerServerEvent('fr_gm:action', 'pit', { target = id })
                            touch[id] = nil
                        elseif now - t.at > 3000 then
                            touch[id] = nil
                        end
                    end
                end
                Wait(200)
            else
                Wait(1000)
            end
        end
    end)
end)
