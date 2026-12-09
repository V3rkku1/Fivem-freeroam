-- GTA Online style map blips for other players in freeroam: name, heading cone, faded when passive, plane/heli/boat icons.
local blips = {}
local SPRITE = { [15] = 422, [16] = 423, [14] = 427 }   -- heli, plane, boat (vehicle class -> blip sprite)

local function name(b, pl)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(GetPlayerName(pl))
    EndTextCommandSetBlipName(b)
end

local function clear(pl) if blips[pl] then RemoveBlip(blips[pl]) blips[pl] = nil end end

CreateThread(function()
    while true do
        local seen, me = {}, PlayerId()
        if LocalPlayer.state.bucket == 0 and not LocalPlayer.state.garage then
            for _, pl in ipairs(GetActivePlayers()) do
                local ped = pl ~= me and GetPlayerPed(pl)
                if ped and DoesEntityExist(ped) then
                    seen[pl] = true
                    local b = blips[pl]
                    if not b or not DoesBlipExist(b) or GetBlipInfoIdEntityIndex(b) ~= ped then
                        clear(pl)
                        b = AddBlipForEntity(ped)
                        SetBlipCategory(b, 7)
                        ShowHeadingIndicatorOnBlip(b, true)
                        SetBlipScale(b, 0.85)
                        name(b, pl)
                        blips[pl] = b
                    end
                    local veh = GetVehiclePedIsIn(ped, false)
                    local sprite = veh ~= 0 and SPRITE[GetVehicleClass(veh)] or 1
                    if GetBlipSprite(b) ~= sprite then 
                        SetBlipSprite(b, sprite)
                        ShowHeadingIndicatorOnBlip(b, sprite == 1)
                        name(b, pl)   -- a sprite change resets the name
                    end
                    local st = Player(GetPlayerServerId(pl)).state
                    local mine = LocalPlayer.state.org
                    SetBlipAlpha(b, st.offRadar and 0 or st.passive and 110 or 255)   -- offRadar: phone ability (fr_world)
                    SetBlipColour(b, st.bounty and 1 or mine and st.org and st.org.boss == mine.boss and 27 or 0)   -- bounty red, own org purple
                    SetBlipFlashes(b, st.bounty ~= nil)
                end
            end
        end
        for pl in pairs(blips) do if not seen[pl] then clear(pl) end end
        Wait(1000)
    end
end)
