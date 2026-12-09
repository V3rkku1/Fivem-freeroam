-- Racing: grid start, ordered checkpoints per lap, owned cars allowed, server-validated hits.
local D = Modes.race

local function total(m) return #m.map.checkpoints * m.map.laps end
local function cpAt(m, n) local cps = m.map.checkpoints return cps[(n - 1) % #cps + 1] end

local function send(m, src)
    local p = m.players[src]
    local n = p.extra.cp + 1
    if n > total(m) then return m:world({ checkpoint = false, blips = {} }, src) end
    local c, nx = cpAt(m, n), n < total(m) and cpAt(m, n + 1) or nil
    m:world({ checkpoint = { idx = n, x = c.x, y = c.y, z = c.z, radius = D.radius, next = nx, type = n == total(m) and 4 or 2 },
        blips = { { x = c.x, y = c.y, z = c.z, sprite = 1, color = 5, route = true } } }, src)
end

local function vehicleFor(m, src)
    local own = m.players[src].opts.vehicle and exports.fr_garage:raceVehicle(src, m.players[src].opts.vehicle)
    return own or { model = m.map.vehicle }
end

local function place(m, src, c, freeze, ghost)
    m:spawn(src, c, { vehicle = vehicleFor(m, src), freeze = freeze, ghost = ghost, weapons = {} })
end

function D.onStart(m)
    local grid = GMU.grid(m.map.start, m.count)
    local i = 0
    m:each(function(src, p)
        i = i + 1
        p.extra.cp, p.extra.time = 0, nil
        place(m, src, grid[i], D.startFreeze, D.ghostStart)
        send(m, src)
    end)
    m.data.goAt = os.time() + D.startFreeze
end

function D.onCheckpoint(m, src, idx)
    local p = m.players[src]
    if p.extra.time or idx ~= p.extra.cp + 1 or os.time() < m.data.goAt or not FR.near(src, cpAt(m, idx), D.radius * 2.5, true) then return end
    p.extra.cp = idx
    p.objectives = p.objectives + 1
    if idx >= total(m) then
        p.extra.time = os.time() - m.data.goAt
        m.data.finishers = (m.data.finishers or 0) + 1
        p.score = 1000 - m.data.finishers
        m:notify(D.text.finished:format(p.name, m.data.finishers), 'info')
        if m.data.finishers == 1 then
            m.data.winner = src
            m.endsAt = math.min(m.endsAt, os.time() + D.finishWindow)
        end
        if m.data.finishers >= m.count then return m:finish(m.data.winner) end
    end
    send(m, src)
end

function D.onAction(m, src, action)
    local p = m.players[src]
    if action ~= 'primary' or p.extra.time or os.time() < m.data.goAt then return end
    if p.vehicle then FR.deleteEntity(p.vehicle) end
    local c = p.extra.cp > 0 and cpAt(m, p.extra.cp) or m.map.start
    local n = cpAt(m, p.extra.cp + 1)
    local h = math.deg(math.atan(-(n.x - c.x), n.y - c.y))
    place(m, src, vector4(c.x, c.y, c.z, h), nil, 3)
end

function D.onPlayerDeath(m, src) D.onAction(m, src, 'primary') end

function D.onTimeout(m) m:finish(m.data.winner) end

function D.onEnd(_, results) results.columns = { { 'time', D.text.time }, { 'cp', D.text.checkpoints } } end

function D.onTick(m)
    local order = {}
    m:each(function(src, p)
        local nxt = cpAt(m, math.min(p.extra.cp + 1, total(m)))
        order[#order + 1] = { src = src, cp = p.extra.cp, done = p.extra.time, dist = #(FR.coords(src) - FR.vec(nxt)) }
    end)
    table.sort(order, function(a, b)
        if (a.done ~= nil) ~= (b.done ~= nil) then return a.done ~= nil end
        if a.done then return a.done < b.done end
        if a.cp ~= b.cp then return a.cp > b.cp end
        return a.dist < b.dist
    end)
    local elapsed = os.time() - m.data.goAt
    for pos, o in ipairs(order) do
        local p = m.players[o.src]
        local lap = math.min(m.map.laps, p.extra.cp // #m.map.checkpoints + 1)
        m:hud({
            scores = { { label = D.text.pos, value = pos .. '/' .. #order }, { label = D.text.lap, value = lap .. '/' .. m.map.laps } },
            stopwatch = not p.extra.time and elapsed > 0 and elapsed * 1000 or nil,
            time = (p.extra.time or elapsed <= 0) and m:timeLeft() or nil,
            objective = D.text.cp:format(p.extra.cp, total(m)),
        }, o.src)
    end
end

GM.registerMode(D)
