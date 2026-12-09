-- Overhead player tags (name + rank), GTA Online style. Only for nearby players you can see.
local tags = {}   -- player index -> { tag, text }
local RANGE = 40.0

local function clear(pl)
    local t = tags[pl]
    if t then RemoveMpGamerTag(t.tag) tags[pl] = nil end
end

CreateThread(function()
    while true do
        local me, myPed = PlayerId(), PlayerPedId()
        local pos, seen = GetEntityCoords(myPed), {}
        for _, pl in ipairs(GetActivePlayers()) do
            if pl ~= me then
                local ped = GetPlayerPed(pl)
                local near = #(GetEntityCoords(ped) - pos) < RANGE and HasEntityClearLosToEntity(myPed, ped, 17)
                if near and not IsEntityVisible(ped) then near = false end
                if near then
                    local st = Player(GetPlayerServerId(pl)).state
                    local text = ('%s%s%s%s'):format(st.title and ('[%s] '):format(st.title) or '', st.name or GetPlayerName(pl), st.org and (' [%s]'):format(st.org.name) or '', st.badsport and ' [BAD SPORT]' or '')
                    local t = tags[pl]
                    if not t or t.text ~= text or t.ped ~= ped or not IsMpGamerTagActive(t.tag) then
                        clear(pl)
                        local tag = CreateMpGamerTag(ped, text, false, false, '', 0)
                        tags[pl] = { tag = tag, text = text, ped = ped }
                        t = tags[pl]
                    end
                    SetMpGamerTagVisibility(t.tag, 0, true)        -- name
                    SetMpGamerTagVisibility(t.tag, 2, true)        -- health/armour bar
                    SetMpGamerTagAlpha(t.tag, 2, 255)
                    SetMpGamerTagVisibility(t.tag, 4, NetworkIsPlayerTalking(pl))   -- speaker icon
                    SetMpGamerTagVisibility(t.tag, 7, true)        -- rank badge
                    SetMpGamerTagMultiplayerHealthBarColour(t.tag, 129)
                    SetMpGamerTagWantedLevel(t.tag, 0)
                    SetMpGamerTagBigText(t.tag, tostring(st.level or 1))
                    seen[pl] = true
                end
            end
        end
        for pl in pairs(tags) do if not seen[pl] then clear(pl) end end
        Wait(250)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for pl in pairs(tags) do clear(pl) end
end)
