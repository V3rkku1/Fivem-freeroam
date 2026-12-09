-- Hunted (Vigilante PvP): rotating suspect rounds, police head-start freeze, periodic pings, escape zone.
local D = Modes.hunted
local T, P = D.text, D.points

local function suspect(m) return m.data.suspect end
local function isSuspect(m, src) return m.data.suspect == src end

local function spawnFor(m, src)
    if isSuspect(m, src) then
        return m.map.suspect, { weapons = D.suspectWeapons, vehicle = { model = D.suspectCar } }
    end
    m.data.pIdx = m.data.pIdx % #m.map.police + 1
    return m.map.police[m.data.pIdx], { weapons = D.policeWeapons, vehicle = { model = D.policeCar } }
end

local function startRound(m)
    if m.state ~= 'running' then return end
    local d = m.data
    d.round = d.round + 1
    if d.round > d.total or not next(m.players) then return m:finish(m:leader()) end
    -- Rotate through the order; skip players who left.
    repeat d.turn = d.turn % #d.order + 1 until m.players[d.order[d.turn]]
    d.suspect, d.active, d.pIdx = d.order[d.turn], true, 0
    d.escape = m.map.escapes[math.random(#m.map.escapes)]
    d.releaseAt, d.pingAt = os.time() + D.headStart, os.time() + D.headStart
    m.endsAt = os.time() + D.roundTime
    local sp = m.players[d.suspect]
    sp.extra.turns = sp.extra.turns + 1
    m:each(function(src)
        local c, opts = spawnFor(m, src)
        local sus = isSuspect(m, src)
        if not sus then opts.freeze = D.headStart end
        m:spawn(src, c, opts)
        Player(src).state:set('role', sus and 'suspect' or 'police', true)
        FR.notify(src, sus and T.suspect or T.police:format(sp.name), sus and 'warn' or 'info')
        local e, r = d.escape, m.map.escapeRadius
        m:world({
            zones = sus and { { x = e.x, y = e.y, z = e.z, radius = r, color = { 61, 220, 151, 70 } } } or {},
            blips = sus and { { x = e.x, y = e.y, z = e.z, sprite = 358, color = 2, label = T.escape, route = true } } or {},
        }, src)
    end)
end

local function endRound(m, text, kind)
    local d = m.data
    if not d.active then return end
    d.active, m.endsAt = false, nil
    m:notify(text, kind)
    d.nextAt = os.time() + D.intermission
    m:each(function(src) m:world({ zones = {}, blips = {} }, src) end)
    SetTimeout(D.intermission * 1000, function() startRound(m) end)
end

function D.spawnPoint(m, src) return (spawnFor(m, src)) end
function D.spawnOpts(m, src) return select(2, spawnFor(m, src)) end

function D.onStart(m)
    local order = m:list()
    for i = #order, 2, -1 do local j = math.random(i) order[i], order[j] = order[j], order[i] end
    local host = m.players[order[1]]
    local rounds = host.opts.rounds or 0
    m.data = { order = order, turn = 0, round = 0, total = rounds > 0 and rounds or #order, pIdx = 0 }
    m:each(function(_, p) p.extra.turns, p.extra.escapes, p.extra.arrests = 0, 0, 0 end)
    startRound(m)
end

function D.onPlayerDeath(m, src, killer)
    if not isSuspect(m, src) then return m:respawn(src) end
    if not m.data.active then return end
    if killer then m.players[killer].score = m.players[killer].score + P.kill end
    endRound(m, T.killed:format(m.players[src].name), 'success')
end

function D.onAction(m, src, action)
    local d = m.data
    if action ~= 'primary' or not d.active or isSuspect(m, src) or os.time() < d.releaseAt then return end
    local sped, cped = GetPlayerPed(suspect(m)), GetPlayerPed(src)
    if GetVehiclePedIsIn(sped, false) ~= 0 or GetVehiclePedIsIn(cped, false) ~= 0 then return end
    if #(GetEntityCoords(sped) - GetEntityCoords(cped)) > D.arrestRadius or #GetEntityVelocity(sped) > 1.5 then return end
    local p = m.players[src]
    p.score, p.objectives, p.extra.arrests = p.score + P.arrest, p.objectives + 1, p.extra.arrests + 1
    exports.fr_core:addStat(src, 'arrests', 1)
    endRound(m, T.arrested:format(p.name, m.players[suspect(m)].name), 'success')
end

function D.onTimeout(m)
    local sp = m.players[suspect(m)]
    sp.score = sp.score + P.survive
    endRound(m, T.survived:format(sp.name), 'warn')
end

function D.onPlayerLeave(m, src)
    if isSuspect(m, src) and m.count >= 2 then endRound(m, T.left, 'info') end
end

function D.onTick(m)
    local d, now = m.data, os.time()
    if not d.active then
        if d.nextAt then m:hud({ objective = T.next:format(math.max(0, d.nextAt - now)) }) end
        return
    end
    local sus = suspect(m)
    local sp, pos = m.players[sus], FR.coords(sus)
    if FR.near(sus, d.escape, m.map.escapeRadius, true) then
        sp.score, sp.objectives, sp.extra.escapes = sp.score + P.escape, sp.objectives + 1, sp.extra.escapes + 1
        return endRound(m, T.escaped:format(sp.name), 'warn')
    end
    if now >= d.pingAt then
        d.pingAt = now + D.pingEvery
        m:each(function(src)
            if src ~= sus then
                m:world({ blips = { { x = pos.x, y = pos.y, z = pos.z, sprite = 161, color = 1, label = T.lastSeen, flash = true } } }, src)
                FR.notify(src, T.ping, 'info')
            end
        end)
    end
    local scores = {}
    for _, src in ipairs(d.order) do
        local p = m.players[src]
        if p then scores[#scores + 1] = { label = p.name, value = p.score } end
    end
    local release = d.releaseAt - now
    m:each(function(src)
        local mine = src == sus
        m:hud({
            info = { { label = T.round:format(d.round, d.total), value = sp.name } }, scores = scores,
            objective = release > 0 and T.headStart:format(release) or (mine and T.objSuspect or T.objPolice),
        }, src)
    end)
end

function D.onEnd(m, results)
    results.columns = { { 'turns', T.roleCol }, { 'escapes', T.escapesCol }, { 'arrests', T.arrestsCol } }
end

GM.registerMode(D)
