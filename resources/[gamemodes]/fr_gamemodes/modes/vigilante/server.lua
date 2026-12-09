-- Vigilante (PvE chase): AI suspects spawned server-side per level; owner clients run their driving tasks.
local D = Modes.vigilante
local T, R = D.text, D.reward

local function tier(level)
    local t
    for _, x in ipairs(D.tiers) do if level >= x.from then t = x end end
    return t
end

local function players(m)
    local l = m:list()
    table.sort(l)
    return l
end

local function broadcast(m)
    local list = {}
    for _, s in ipairs(m.data.suspects) do
        local peds = {}
        for _, e in ipairs(s.peds) do if e.state == 'free' then peds[#peds + 1] = e.net end end
        list[#list + 1] = { veh = s.net, peds = peds, target = s.target, shoot = s.shoot, style = s.style, bail = s.bailed }
    end
    m:each(function(src) TriggerClientEvent('fr_vig:suspects', src, list) end)
end

local function clearSuspects(m)
    for _, s in ipairs(m.data.suspects or {}) do
        for _, e in ipairs(s.peds) do FR.deleteEntity(e.ped) end
        FR.deleteEntity(s.veh)
    end
    m.data.suspects = {}
    m:each(function(src) TriggerClientEvent('fr_vig:suspects', src, false) end)
end

local function startLevel(m)
    if m.state ~= 'running' then return end
    local d, t = m.data, tier(m.data.level)
    local list = players(m)
    local cars = math.min(t.maxCars or t.cars, t.cars + (t.extraEvery and (d.level - t.from) // t.extraEvery or 0))
    d.suspects, d.levelArrests = {}, 0
    for i = 1, cars do
        local target = list[(i - 1) % #list + 1]
        local node = FR.awaitClient(target, 'roadNode', D.spawnDistance)
        if type(node) == 'table' and type(node.x) == 'number' then
            local veh, net = FR.spawnVehicle(target, t.vehicles[math.random(#t.vehicles)], node, node.w, m.bucket)
            if veh then
                m:entity(veh)
                local s = { veh = veh, net = net, peds = {}, target = target, shoot = t.shoot, style = t.style, far = 0 }
                for seat = -1, t.passengers - 1 do
                    local ped = CreatePedInsideVehicle(veh, 4, joaat(D.suspectPeds[math.random(#D.suspectPeds)]), seat, true, false)
                    local deadline = GetGameTimer() + 2000
                    while not DoesEntityExist(ped) and GetGameTimer() < deadline do Wait(0) end
                    if DoesEntityExist(ped) then
                        SetEntityRoutingBucket(ped, m.bucket)
                        SetEntityOrphanMode(ped, 2)
                        if t.shoot and seat >= 0 then GiveWeaponToPed(ped, joaat(D.suspectWeapon), 500, false, true) end
                        if t.armored then SetPedArmour(ped, 100) end
                        m:entity(ped)
                        s.peds[#s.peds + 1] = { ped = ped, net = NetworkGetNetworkIdFromEntity(ped), state = 'free' }
                    end
                end
                d.suspects[#d.suspects + 1] = s
            end
        end
    end
    local now = os.time()
    d.active, d.levelStart, d.limit = true, now, math.floor(t.time / d.diff)
    m.endsAt = now + d.limit
    d.startHealth = {}
    m:each(function(src, p)
        p.outT = 0
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        d.startHealth[src] = veh ~= 0 and GetVehicleBodyHealth(veh) or 0
    end)
    broadcast(m)
    m:notify(T.start:format(d.level, #d.suspects), 'warn')
end

local function fail(m, text)
    if not m.data.active then return end
    m.data.active = false
    m:notify(text, 'error')
    m:finish(nil)
end

local function cleared(m)
    local d, now = m.data, os.time()
    d.active, m.endsAt = false, nil
    local left = math.max(0, d.limit - (now - d.levelStart))
    local mult = math.min(R.maxMultiplier, 1 + d.streak * R.streakStep)
    local ms = (now - d.levelStart) * 1000
    m:each(function(src, p)
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        local noDamage = veh ~= 0 and GetVehicleBodyHealth(veh) >= (d.startHealth[src] or 1000) - 5
        local cash = math.floor((R.base + R.perLevel * d.level + left / d.limit * R.timeBonus + d.levelArrests * R.arrest
            + (noDamage and R.noDamage or 0)) * mult)
        local xp = math.floor(R.xpPerLevel * d.level * mult)
        exports.fr_core:addMoney(src, cash)
        exports.fr_core:addXP(src, xp)
        p.extra.cash = (p.extra.cash or 0) + cash
        p.extra.level = d.level
        p.score = p.score + d.level
        local st = exports.fr_core:getStats(src)
        if st then
            if d.level > st.vigilante_level then exports.fr_core:setStat(src, 'vigilante_level', d.level) end
            if st.vigilante_best_ms == 0 or ms < st.vigilante_best_ms then exports.fr_core:setStat(src, 'vigilante_best_ms', ms) end
        end
        FR.notify(src, T.cleared:format(d.level, cash, xp, mult), 'success')
    end)
    clearSuspects(m)
    d.streak, d.level = d.streak + 1, d.level + 1
    d.nextAt = now + D.intermission
    SetTimeout(D.intermission * 1000, function() startLevel(m) end)
end

function D.onStart(m)
    local list = players(m)
    local host = m.players[list[1]]
    m.data = { level = host.opts.startLevel or 1, diff = host.opts.difficulty or 1.0, streak = 0, suspects = {}, newCarAt = {} }
    local ring = GMU.ring(host.prev, 8.0, #list)
    for i, src in ipairs(list) do
        local p = m.players[src]
        p.extra.level, p.extra.arrests, p.extra.cash = m.data.level - 1, 0, 0
        m:spawn(src, ring[i], { vehicle = { model = p.opts.vehicle or D.vehicles[1].value }, ground = true })
    end
    m.data.nextAt = os.time() + 4
    SetTimeout(4000, function() startLevel(m) end)
end

function D.spawnPoint(m, src)
    local c = FR.coords(src)
    return vector4(c.x, c.y, c.z, GetEntityHeading(GetPlayerPed(src)))
end
function D.spawnOpts(m, src) return { vehicle = { model = m.players[src].opts.vehicle or D.vehicles[1].value }, ground = true } end

function D.onAction(m, src, action)
    local p, ped = m.players[src], GetPlayerPed(src)
    if action == 'secondary' then
        if os.time() - (m.data.newCarAt[src] or 0) < D.newCarCooldown then return end
        m.data.newCarAt[src] = os.time()
        if p.vehicle then FR.deleteEntity(p.vehicle) end
        m:spawn(src, D.spawnPoint(m, src), D.spawnOpts(m, src))
        return
    end
    if action ~= 'primary' or not m.data.active or GetVehiclePedIsIn(ped, false) ~= 0 then return end
    local pos = GetEntityCoords(ped)
    for _, s in ipairs(m.data.suspects) do
        for _, e in ipairs(s.peds) do
            if e.state == 'free' and GetVehiclePedIsIn(e.ped, false) == 0 and GetEntityHealth(e.ped) > 0
                and #(GetEntityCoords(e.ped) - pos) <= D.arrestRadius then
                e.state = 'arrested'
                ClearPedTasksImmediately(e.ped)
                FreezeEntityPosition(e.ped, true)
                local ped2 = e.ped
                SetTimeout(2500, function() FR.deleteEntity(ped2) end)
                p.extra.arrests = p.extra.arrests + 1
                p.objectives = p.objectives + 2
                m.data.levelArrests = m.data.levelArrests + 1
                exports.fr_core:addStat(src, 'arrests', 1)
                FR.notify(src, T.arrest, 'success')
                return broadcast(m)
            end
        end
    end
end

local function nearestPlayer(m, c)
    local best, bd = nil, math.huge
    m:each(function(src)
        local d = #(FR.coords(src) - c)
        if d < bd then best, bd = src, d end
    end)
    return best, bd
end

function D.onTick(m)
    local d = m.data
    if not d.active then
        if d.nextAt then m:hud({ title = D.name, info = { { label = T.level, value = d.level } }, objective = T.intermission:format(math.max(0, d.nextAt - os.time())) }) end
        return
    end
    local changed, driving, remaining = false, false, 0
    local nearest = {}
    for _, s in ipairs(d.suspects) do
        local driver = s.peds[1] and s.peds[1].ped
        if not s.bailed then
            local burst = 0
            if DoesEntityExist(s.veh) then for w = 0, 5 do if IsVehicleTyreBurst(s.veh, w, false) then burst = burst + 1 end end end
            if not DoesEntityExist(s.veh) or GetVehicleEngineHealth(s.veh) < 150 or burst >= 2
                or not driver or not DoesEntityExist(driver) or GetVehiclePedIsIn(driver, false) ~= s.veh then
                s.bailed, changed = true, true
            end
        end
        local far = true
        for _, e in ipairs(s.peds) do
            if e.state == 'free' then
                if not DoesEntityExist(e.ped) or GetEntityHealth(e.ped) <= 0 then
                    e.state, changed = 'down', true
                    local by = DoesEntityExist(e.ped) and nearestPlayer(m, GetEntityCoords(e.ped)) or nil
                    if by then m.players[by].objectives = m.players[by].objectives + 1 FR.notify(by, T.takedown, 'success') end
                else
                    remaining = remaining + 1
                    local c = GetEntityCoords(e.ped)
                    m:each(function(src)
                        local dist = #(FR.coords(src) - c)
                        if not nearest[src] or dist < nearest[src] then nearest[src] = dist end
                        if dist <= D.maxDistance then far = false end
                    end)
                    if not s.bailed then driving = true end
                end
            end
        end
        s.far = (far and remaining > 0) and s.far + 1 or 0
        if s.far >= D.escapeTime then return fail(m, T.failEscape) end
    end
    if remaining == 0 then return cleared(m) end
    if changed then broadcast(m) end

    local mult = math.min(R.maxMultiplier, 1 + d.streak * R.streakStep)
    local allOut = true
    m:each(function(src, p)
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        p.outT = (driving and (veh == 0 or GetVehicleEngineHealth(veh) <= 0)) and (p.outT or 0) + 1 or 0
        if p.outT < D.outGrace then allOut = false end
    end)
    if allOut then return fail(m, T.failVehicle) end
    m:each(function(src, p)
        local out = p.outT > 0
        m:hud({
            title = D.name,
            scores = { { label = T.level, value = d.level }, { label = T.streak, value = ('x%.1f'):format(mult) } },
            bars = nearest[src] and { { label = T.distance, value = D.maxDistance - math.min(D.maxDistance, nearest[src]), max = D.maxDistance,
                text = T.meters:format(math.floor(nearest[src])), color = nearest[src] > D.maxDistance * 0.7 and '#ff5d6c' or '#3ddc97' } } or nil,
            objective = out and T.backInCar:format(D.outGrace - p.outT) or T.tools,
        }, src)
    end)
end

function D.onTimeout(m) fail(m, T.failTime) end

function D.onPlayerLeave(m, src)
    for _, s in ipairs(m.data.suspects or {}) do
        if s.target == src then s.target = next(m.players) end
    end
    if m.count > 0 then broadcast(m) end
end

function D.onEnd(m, results)
    results.banner = T.reached:format(m.data.level)
    results.columns = { { 'level', T.levelCol }, { 'arrests', T.arrestsCol }, { 'cash', T.cashCol } }
end

function D.cleanup(m) clearSuspects(m) end

GM.registerMode(D)
