-- Freeroam events: random, timed, opt-in challenges in bucket 0 (race, king of the hill, hot zone, hunt the beast).
FE = {}
local E = Config.Events
local S = Config.Strings
local cur, nextAt = nil, os.time() + E.firstDelay
local NS = 'fre'

local function each(fn) for src, p in pairs(cur.players) do fn(src, p) end end
local function name(src) return exports.fr_core:getName(src) or ('#' .. src) end

local function top3()
    local list = {}
    for src, p in pairs(cur.players) do list[#list + 1] = { src = src, score = p.score } end
    table.sort(list, function(a, b) return a.score > b.score end)
    return list
end

local function pushHud()
    local list = top3()
    for src, p in pairs(cur.players) do
        local info = {}
        for i = 1, math.min(3, #list) do info[#info + 1] = { label = i .. '. ' .. name(list[i].src), value = list[i].score } end
        info[#info + 1] = { label = S.yourScore, value = p.score }
        FR.push(src, 'hud', { title = cur.cfg.label, time = cur.endsAt - os.time(), objective = cur.objective and cur.objective(src, p), info = info })
    end
end

local function leave(src)
    if not cur or not cur.players[src] then return end
    cur.players[src] = nil
    TriggerClientEvent('fr:world:clear', src, NS)
    FR.push(src, 'hud', false)
end

local function finish(winner)
    local ev = cur
    cur, nextAt = nil, os.time() + E.interval
    for src in pairs(ev.players) do
        local r = src == winner and E.rewards.win or E.rewards.participation
        exports.fr_core:addXP(src, r.xp)
        exports.fr_core:addMoney(src, r.money)
        TriggerClientEvent('fr:world:clear', src, NS)
        FR.push(src, 'hud', false)
    end
    if ev.cleanup then ev.cleanup() end
    local msg = winner and S.eventWon:format(name(winner), ev.cfg.label) or S.eventNoWinner:format(ev.cfg.label)
    for _, id in ipairs(GetPlayers()) do FR.notify(tonumber(id), msg, 'info') end
end

-- Kinds: start(ev), tick(ev), hit(ev, src, idx), death(ev, src, killer), timeout(ev) -> winner
local function zoneTick(ev)
    each(function(src, p)
        if GetEntityHealth(GetPlayerPed(src)) > 100 and FR.near(src, ev.zone, ev.zone.radius, true) then p.score = p.score + 1 end
    end)
end
local function zoneWorld(ev, src)
    local z = ev.zone
    FR.world(src, NS, { zones = { z }, blips = { { x = z.x, y = z.y, z = z.z, radius = z.radius, color = 5 },
        { x = z.x, y = z.y, z = z.z, sprite = 437, color = 5, label = S.zone, route = true } } })
end
local function topWinner() local l = top3() return l[1] and l[1].score > 0 and l[1].src or nil end

local Kinds = {}

Kinds.race = {
    start = function(ev)
        ev.route = ev.cfg.routes[math.random(#ev.cfg.routes)]
        ev.objective = function(_, p) return S.checkpoint:format(p.score, #ev.route.checkpoints) end
        each(function(src) Kinds.race.send(ev, src) end)
    end,
    send = function(ev, src)
        local cps, p = ev.route.checkpoints, ev.players[src]
        local c, n = cps[p.score + 1], cps[p.score + 2]
        FR.world(src, NS, { checkpoint = { idx = p.score + 1, x = c.x, y = c.y, z = c.z, radius = ev.cfg.radius, next = n },
            blips = { { x = c.x, y = c.y, z = c.z, sprite = 1, color = 5, route = true, label = S.checkpoint:format(p.score + 1, #cps) } } })
    end,
    hit = function(ev, src, idx)
        local p, cps = ev.players[src], ev.route.checkpoints
        if idx ~= p.score + 1 or not FR.near(src, cps[idx], ev.cfg.radius * 2.5, true) then return end
        p.score = idx
        if idx >= #cps then return finish(src) end
        Kinds.race.send(ev, src)
    end,
    timeout = topWinner,
}

Kinds.koth = {
    start = function(ev)
        ev.zone = ev.cfg.zones[math.random(#ev.cfg.zones)]
        each(function(src) zoneWorld(ev, src) end)
    end,
    join = zoneWorld,
    tick = zoneTick,
    timeout = topWinner,
}

Kinds.hotzone = {
    start = function(ev)
        ev.zi, ev.movedAt = 1, os.time()
        ev.zone = ev.cfg.zones[1]
        each(function(src) zoneWorld(ev, src) end)
    end,
    join = zoneWorld,
    tick = function(ev)
        if os.time() - ev.movedAt >= ev.cfg.moveEvery then
            ev.zi, ev.movedAt = ev.zi % #ev.cfg.zones + 1, os.time()
            ev.zone = ev.cfg.zones[ev.zi]
            each(function(src) zoneWorld(ev, src) end)
        end
        zoneTick(ev)
    end,
    timeout = topWinner,
}

Kinds.beast = {
    start = function(ev)
        local ids = {}
        for src in pairs(ev.players) do ids[#ids + 1] = src end
        ev.beast = ids[math.random(#ids)]
        local pool = { table.unpack(ev.cfg.points) }
        ev.beacons = {}
        for _ = 1, math.min(ev.cfg.beacons, #pool) do ev.beacons[#ev.beacons + 1] = table.remove(pool, math.random(#pool)) end
        ev.pingAt = 0
        SetPedArmour(GetPlayerPed(ev.beast), ev.cfg.armor)
        FR.notify(ev.beast, S.eventBeast, 'warn')
        ev.objective = function(src) return src == ev.beast and S.eventBeast or S.eventHunt:format(name(ev.beast)) end
        Kinds.beast.send(ev)
    end,
    send = function(ev)
        local p = ev.players[ev.beast]
        local c = ev.beacons[p.score + 1]
        FR.world(ev.beast, NS, { checkpoint = { idx = p.score + 1, x = c.x, y = c.y, z = c.z, radius = ev.cfg.radius },
            blips = { { x = c.x, y = c.y, z = c.z, sprite = 1, color = 1, route = true, label = S.beacon } } })
    end,
    tick = function(ev)
        if not ev.players[ev.beast] then return finish(nil) end
        if os.time() - ev.pingAt < ev.cfg.pingEvery then return end
        ev.pingAt = os.time()
        local c = FR.coords(ev.beast)
        each(function(src)
            if src ~= ev.beast then
                FR.world(src, NS, { blips = { { x = c.x, y = c.y, z = c.z, sprite = 463, color = 1, label = S.beast, flash = true } } })
            end
        end)
    end,
    hit = function(ev, src, idx)
        local p = ev.players[src]
        if src ~= ev.beast or idx ~= p.score + 1 or not FR.near(src, ev.beacons[idx], ev.cfg.radius * 2.5, true) then return end
        p.score = idx
        if idx >= #ev.beacons then return finish(src) end
        Kinds.beast.send(ev)
    end,
    death = function(ev, src, killer)
        if src == ev.beast and killer and ev.players[killer] then finish(killer) end
    end,
    timeout = function(ev) return ev.beast end,
}

-- Lifecycle ---------------------------------------------------------------------------------------
local function start()
    local ids = {}
    for id in pairs(E.list) do ids[#ids + 1] = id end
    table.sort(ids)
    local kind = ids[math.random(#ids)]
    cur = { kind = kind, cfg = E.list[kind], k = Kinds[kind], state = 'join', startsAt = os.time() + E.joinWindow, players = {} }
    local msg = S.eventStarting:format(cur.cfg.label, E.joinWindow)
    for _, id in ipairs(GetPlayers()) do
        if GetPlayerRoutingBucket(id) == 0 then FR.notify(tonumber(id), msg, 'warn') end
    end
end

local function run()
    local n = 0
    for _ in pairs(cur.players) do n = n + 1 end
    if n < cur.cfg.minPlayers then
        each(function(src) FR.notify(src, S.eventCancelled:format(cur.cfg.label), 'error') end)
        cur, nextAt = nil, os.time() + E.interval
        return
    end
    cur.state, cur.endsAt = 'run', os.time() + cur.cfg.duration
    cur.k.start(cur)
end

CreateThread(function()
    while true do
        Wait(1000)
        local now = os.time()
        if not cur then
            if now >= nextAt and #GetPlayers() > 0 then start() end
        elseif cur.state == 'join' then
            if now >= cur.startsAt then run() end
        else
            for src in pairs(cur.players) do
                if not GetPlayerName(src) or FR.bucket(src) ~= 0 then leave(src) end
            end
            if cur.k.tick then cur.k.tick(cur) end
            if cur and cur.state == 'run' then
                if now >= cur.endsAt then finish(cur.k.timeout(cur)) else pushHud() end
            end
        end
    end
end)

FR.callback('freeroam:event:join', function(src)
    if not cur or cur.players[src] or FR.bucket(src) ~= 0 or Player(src).state.passive then return false end
    if cur.state == 'run' and not cur.cfg.lateJoin then return false end
    cur.players[src] = { score = 0 }
    FR.notify(src, S.eventJoined:format(cur.cfg.label), 'success')
    exports.fr_core:dailyProgress(src, 'event', 1)
    if cur.state == 'run' and cur.k.join then cur.k.join(cur, src) end
    return true
end, 1)

RegisterNetEvent('fr:world:hit', function(ns, idx)
    local src = source
    if ns ~= NS or not cur or cur.state ~= 'run' or not cur.players[src] or not cur.k.hit or not FR.rateLimit(src, 'fre:hit', 4) then return end
    idx = FR.int(idx, 1, 100)
    if idx then cur.k.hit(cur, src, idx) end
end)

AddEventHandler('playerDropped', function() leave(source) end)
AddEventHandler('fr:bus:matchJoin', leave)

function FE.isIn(src) return cur ~= nil and cur.players[src] ~= nil end
function FE.leave(src) leave(src) end
function FE.onDeath(src, killer)
    if cur and cur.state == 'run' and cur.players[src] and cur.k.death then cur.k.death(cur, src, killer) end
end
function FE.view(src)
    if not cur then return nil end
    return { id = cur.kind, label = cur.cfg.label, description = cur.cfg.description, state = cur.state,
        joined = cur.players[src] ~= nil, canJoin = cur.state == 'join' or cur.cfg.lateJoin == true }
end
