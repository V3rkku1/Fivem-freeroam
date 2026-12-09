-- Drift client: scores the slide every frame and drives the Forza-style chain popup (fr_ui push 'drift').
-- Banked chains go to the server (modes/drift/server.lua), which caps them.
local D, K = Modes.drift, Modes.drift.score

local function inDrift() local m = LocalPlayer.state.match return m and m.mode == 'drift' end
local function grade(n) local g = D.grades[1][2] for _, x in ipairs(D.grades) do if n >= x[1] then g = x[2] end end return g end
local function push(d) TriggerEvent('fr_ui:push', 'drift', d) end

-- Drift angle (deg) between where the car points and where it moves; 0 when slow or reversing.
local function slide(veh)
    local v = GetEntitySpeedVector(veh, true)   -- x = sideways, y = forward (car space)
    local speed = #v
    if speed < K.minSpeed or v.y < 0.5 or not IsVehicleOnAllWheels(veh) then return 0, speed end
    return math.deg(math.atan(math.abs(v.x), v.y)), speed
end

local zone, running
RegisterNetEvent('fr_drift:zone', function(z) zone = z end)
local function outside(veh)
    if not zone then return false end
    local c = GetEntityCoords(veh)
    return #(vector2(c.x, c.y) - vector2(zone.x, zone.y)) > zone.r
end

local function run()
    if running then return end
    running = true
    local chain, mult, secs, idle, body, lastVeh, shown, warned = 0.0, 1.0, 0.0, 0.0, nil, nil, 0, 0
    local function reset() chain, mult, secs, idle = 0.0, 1.0, 0.0, 0.0 end
    while inDrift() do
        Wait(0)
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        SetLocalPlayerAsGhost(D.ghost == true)
        if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then
            if chain > 0 then reset() push({ lost = true, label = D.text.lost }) end
        else
            if veh ~= lastVeh then lastVeh, body = veh, GetVehicleBodyHealth(veh) SetVehicleReduceGrip(veh, D.driftTyres == true) end
            local dt = GetFrameTime()
            local angle, speed = slide(veh)
            local hp = GetVehicleBodyHealth(veh)
            local crashed = body - hp >= K.crashDamage
            body = hp
            local out = outside(veh)
            if out and GetGameTimer() - (warned or 0) > 3000 then warned = GetGameTimer() FR.notify(D.text.outOfZone, 'warn') end
            if (crashed or out) and chain > 0 then
                reset()
                push({ lost = true, label = D.text.lost })
                PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
            elseif not out and angle >= K.minAngle and angle <= K.maxAngle then
                chain = chain + angle * speed * K.rate * dt
                secs, idle = secs + dt, 0.0
                mult = math.min(K.multMax, 1.0 + math.floor(secs) * K.multStep)
            elseif chain > 0 then
                idle = idle + dt
                if idle >= K.chainGap then
                    local pts = math.floor(chain * mult)
                    TriggerServerEvent('fr_gm:action', 'drift', { points = pts, secs = secs + idle })
                    push({ banked = pts, label = D.text.banked, grade = grade(pts) })
                    PlaySoundFrontend(-1, 'MEDAL_UP', 'HUD_MINI_GAME_SOUNDSET', true)
                    reset()
                end
            end
            if chain > 0 and GetGameTimer() - shown > 100 then   -- popup at 10 fps is enough
                shown = GetGameTimer()
                local total = math.floor(chain * mult)
                push({ chain = total, mult = mult, angle = math.floor(angle), grade = grade(total), fill = math.min(1, idle / K.chainGap) })
            end
        end
    end
    SetLocalPlayerAsGhost(false)
    push(false)
    zone, running = nil, false
end

AddStateBagChangeHandler('match', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, m)
    if m and m.mode == 'drift' then SetTimeout(500, function() CreateThread(run) end) end
end)
