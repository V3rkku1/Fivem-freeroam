-- Vigilante client: F5 in a police car starts the mode; the network owner of each suspect ped drives its AI.
-- Tasks are re-applied when ownership migrates to us (tasks do not survive migration).
local D = Modes.vigilante
local suspects, tasked, blips = {}, {}, {}

RegisterCommand('fr_vigilante', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if LocalPlayer.state.match then return end
    if veh == 0 or GetVehicleClass(veh) ~= 18 or GetPedInVehicleSeat(veh, -1) ~= ped then
        return TriggerEvent('fr_ui:notify', D.text.getIn, 'error')
    end
    local model, pick = GetEntityModel(veh), 0
    for i, v in ipairs(D.vehicles) do if joaat(v.value) == model then pick = i - 1 end end
    FR.await('gm:queue', { mode = 'vigilante', opts = { vehicle = pick } })
end, false)
RegisterKeyMapping('fr_vigilante', 'Start Vigilante (in a police car)', 'keyboard', Config.Keys.vigilante)

local function clearBlips()
    for _, b in pairs(blips) do RemoveBlip(b) end
    blips = {}
end

local function task(ped, veh, s, seat)
    local me = PlayerPedId()
    local tp = GetPlayerFromServerId(s.target)
    local target = tp ~= -1 and GetPlayerPed(tp) or me
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedKeepTask(ped, true)
    if s.bail or not DoesEntityExist(veh) or GetVehiclePedIsIn(ped, false) ~= veh then
        if IsPedInAnyVehicle(ped, false) then TaskLeaveAnyVehicle(ped, 0, 256) Wait(1500) end
        if s.shoot then TaskCombatPed(ped, target, 0, 16) else TaskSmartFleePed(ped, target, 1000.0, -1, false, false) end
    elseif seat == -1 then
        SetDriverAbility(ped, 1.0)
        SetDriverAggressiveness(ped, 1.0)
        TaskVehicleMissionPedTarget(ped, veh, target, 8, 70.0, s.style, 500.0, 10.0, true)
    elseif s.shoot then
        TaskCombatPed(ped, target, 0, 16)
    end
end

local function run()
    while suspects do
        for _, s in ipairs(suspects) do
            local veh = NetworkDoesEntityExistWithNetworkId(s.veh) and NetToVeh(s.veh) or 0
            if veh ~= 0 and not blips[s.veh] and not s.bail then
                local b = AddBlipForEntity(veh)
                SetBlipSprite(b, 225) SetBlipColour(b, 1) SetBlipAsShortRange(b, false)
                blips[s.veh] = b
            elseif s.bail and blips[s.veh] then
                RemoveBlip(blips[s.veh]) blips[s.veh] = nil
            end
            for i, net in ipairs(s.peds) do
                local ped = NetworkDoesEntityExistWithNetworkId(net) and NetToPed(net) or 0
                if ped ~= 0 then
                    if s.bail and not blips[net] then
                        local b = AddBlipForEntity(ped)
                        SetBlipColour(b, 1) SetBlipScale(b, 0.7)
                        blips[net] = b
                    end
                    local phase = s.bail and 'foot' or 'car'
                    if not NetworkHasControlOfEntity(ped) then tasked[net] = nil
                    elseif tasked[net] ~= phase and not IsPedDeadOrDying(ped, true) then
                        tasked[net] = phase
                        CreateThread(function() task(ped, veh, s, i - 2) end)
                    end
                end
            end
        end
        Wait(1000)
    end
end

RegisterNetEvent('fr_vig:suspects', function(list)
    local first = not suspects
    clearBlips()
    if not list then suspects, tasked = nil, {} return end
    suspects = list
    -- Bailed state changes the phase, so tasks for those peds get re-issued on the next pass.
    if first then CreateThread(run) end
end)
