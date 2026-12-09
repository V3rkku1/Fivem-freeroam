-- Derby: everyone in a car inside the arena; out of car, wrecked or out of bounds too long = eliminated.
local D = Modes.derby

local function alive(m) local n, last = 0, nil m:each(function(src, p) if p.alive then n = n + 1; last = src end end) return n, last end

local function eliminate(m, src)
    local p = m.players[src]
    if not p.alive then return end
    p.alive = false
    p.score = m.count - alive(m)
    m:notify(D.text.eliminated:format(p.name), 'warn')
    if p.vehicle then FR.deleteEntity(p.vehicle) end
    local n, last = alive(m)
    if n <= 1 then return m:finish(last) end
    m:spectate(src, last)
end

function D.onStart(m)
    local c = m.map.center
    local ring = GMU.ring(c, m.map.radius * 0.6, m.count)
    local i = 0
    m:each(function(src, p)
        i = i + 1
        p.out, p.outZone = 0, 0
        m:spawn(src, ring[i], { vehicle = { model = D.vehicles[math.random(#D.vehicles)] }, freeze = D.startFreeze, weapons = {} })
    end)
    m:world({ zones = { { x = c.x, y = c.y, z = c.z, radius = m.map.radius, color = { 255, 181, 71, 50 } } },
        blips = { { x = c.x, y = c.y, z = c.z, radius = m.map.radius, color = 47 } } })
    m.data.goAt = os.time() + D.startFreeze + 2
end

function D.onPlayerDeath(m, src) eliminate(m, src) end
function D.onPlayerLeave(m)
    local n, last = alive(m)
    if n <= 1 and m.count > 0 then m:finish(last) end
end

function D.onTick(m)
    if os.time() < m.data.goAt then return end
    local c = m.map.center
    m:each(function(src, p)
        if not p.alive then return end
        local veh = p.vehicle
        local ok = veh and DoesEntityExist(veh) and GetVehiclePedIsIn(GetPlayerPed(src), false) == veh and GetVehicleEngineHealth(veh) > 0
        p.out = ok and 0 or p.out + 1
        p.outZone = FR.near(src, c, m.map.radius, true) and 0 or p.outZone + 1
        if p.outZone > 0 then FR.notify(src, D.text.outOfZone, 'warn') end
        if p.out >= D.outTime or p.outZone >= D.zoneTime then eliminate(m, src) end
    end)
    if m.state == 'running' then m:hud({ scores = { { label = D.text.alive, value = alive(m) } } }) end
end

function D.onTimeout(m)
    local best, bestHp = nil, -1
    m:each(function(_, p)
        local hp = p.alive and p.vehicle and DoesEntityExist(p.vehicle) and GetVehicleBodyHealth(p.vehicle) or -1
        if hp > bestHp then best, bestHp = p.src, hp end
    end)
    m:finish(best)
end

GM.registerMode(D)
