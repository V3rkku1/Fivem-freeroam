-- Namespaced world markers pushed by servers: blips, zones (cylinders) and one active checkpoint.
-- TriggerClientEvent('fr:world:set', src, ns, { blips = {...}, zones = {...}, checkpoint = {...} | false })
-- Each key present replaces that part of the namespace; absent keys stay as they are.
local sets = {}

local function makeBlip(b)
    local h
    if b.player then
        local pl = GetPlayerFromServerId(b.player)
        if pl == -1 or pl == PlayerId() then return end
        h = AddBlipForEntity(GetPlayerPed(pl))
    elseif b.net then
        if not NetworkDoesNetworkIdExist(b.net) then return end
        h = AddBlipForEntity(NetToEnt(b.net))
    elseif b.radius then
        h = AddBlipForRadius(b.x, b.y, b.z, b.radius)
        SetBlipAlpha(h, b.alpha or 90)
    else
        h = AddBlipForCoord(b.x, b.y, b.z)
    end
    if b.sprite and not b.radius then SetBlipSprite(h, b.sprite) end
    SetBlipColour(h, b.color or 0)
    if b.scale then SetBlipScale(h, b.scale) end
    if b.label then
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(b.label)
        EndTextCommandSetBlipName(h)
    end
    if b.route then SetBlipRoute(h, true); SetBlipRouteColour(h, b.color or 0) end
    if b.flash then SetBlipFlashes(h, true) end
    if b.short then SetBlipAsShortRange(h, true) end
    return h
end

local function clearBlips(s) for _, h in ipairs(s.blipHandles or {}) do RemoveBlip(h) end s.blipHandles = {} end
local function clearCheckpoint(s) if s.cpHandle then DeleteCheckpoint(s.cpHandle) end s.cpHandle, s.cp = nil, nil end

local zoneLoop, cpLoop = false, false

local function anyZones()
    for _, s in pairs(sets) do if s.zones and #s.zones > 0 then return true end end
end

local function startZoneLoop()
    if zoneLoop then return end
    zoneLoop = true
    CreateThread(function()
        while anyZones() do
            local pos, drew = GetEntityCoords(PlayerPedId()), false
            for _, s in pairs(sets) do
                for _, z in ipairs(s.zones or {}) do
                    if #(pos.xy - vector2(z.x, z.y)) < z.radius + 250.0 then
                        local c = z.color or { 120, 170, 255, 70 }
                        DrawMarker(1, z.x, z.y, z.z - 30.0, 0, 0, 0, 0, 0, 0, z.radius * 2, z.radius * 2, z.height or 80.0,
                            c[1], c[2], c[3], c[4], false, false, 2, false, nil, nil, false)
                        drew = true
                    end
                end
            end
            Wait(drew and 0 or 500)
        end
        zoneLoop = false
    end)
end

local function startCpLoop()
    if cpLoop then return end
    cpLoop = true
    CreateThread(function()
        while true do
            local active = false
            local pos = GetEntityCoords(PlayerPedId())
            for ns, s in pairs(sets) do
                local cp = s.cp
                if cp then
                    active = true
                    if not cp.sent and #(pos.xy - vector2(cp.x, cp.y)) <= cp.radius and math.abs(pos.z - cp.z) < 15.0 then
                        cp.sent = true
                        PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
                        TriggerServerEvent('fr:world:hit', ns, cp.idx)
                    end
                end
            end
            if not active then break end
            Wait(50)
        end
        cpLoop = false
    end)
end

RegisterNetEvent('fr:world:set', function(ns, data)
    local s = sets[ns] or {}
    sets[ns] = s
    if data.blips then
        clearBlips(s)
        for _, b in ipairs(data.blips) do s.blipHandles[#s.blipHandles + 1] = makeBlip(b) end
    end
    if data.zones then s.zones = data.zones; startZoneLoop() end
    if data.checkpoint ~= nil then
        clearCheckpoint(s)
        local cp = data.checkpoint
        if cp then
            local n = cp.next or cp
            local c = cp.color or { 255, 200, 60, 140 }
            s.cpHandle = CreateCheckpoint(cp.type or (cp.next and 2 or 4), cp.x, cp.y, cp.z, n.x, n.y, n.z,
                cp.radius, c[1], c[2], c[3], c[4], 0)
            SetCheckpointCylinderHeight(s.cpHandle, 8.0, 8.0, cp.radius)
            s.cp = cp
            startCpLoop()
        end
    end
end)

RegisterNetEvent('fr:world:clear', function(ns)
    local s = sets[ns]
    if not s then return end
    clearBlips(s)
    clearCheckpoint(s)
    sets[ns] = nil
end)
