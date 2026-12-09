-- Drift: the client scores chains (modes/drift/client.lua) and sends banked ones; the server caps them and keeps score.
local D = Modes.drift

local function money(n) return tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end

local function vehicleFor(m, src)
    local own = m.players[src].opts.vehicle and exports.fr_garage:raceVehicle(src, m.players[src].opts.vehicle)
    return own or { model = D.vehicles[math.random(#D.vehicles)] }
end

local function place(m, src, freeze)
    local p = m.players[src]
    if p.vehicle then FR.deleteEntity(p.vehicle) p.vehicle = nil end
    p.extra.veh = p.extra.veh or vehicleFor(m, src)            -- same car on every reset
    p.extra.bankAt = os.time()
    m:spawn(src, m.data.grid[p.extra.slot], { vehicle = p.extra.veh, freeze = freeze, weapons = {} })
end

local function join(m, src, freeze)
    local p = m.players[src]
    m.data.slots = m.data.slots + 1
    p.extra.slot, p.extra.best = (m.data.slots - 1) % #m.data.grid + 1, 0
    place(m, src, freeze)
    local c = m.map.center
    m:world({ zones = { { x = c.x, y = c.y, z = c.z, radius = m.map.radius, color = { 255, 80, 200, 40 } } },
        blips = { { x = c.x, y = c.y, z = c.z, radius = m.map.radius, color = 27 } } }, src)
    TriggerClientEvent('fr_drift:zone', src, { x = c.x, y = c.y, r = m.map.radius })
end

function D.onStart(m)
    m.data.grid, m.data.slots = GMU.grid(m.map.start, D.maxPlayers), 0
    m:each(function(src) join(m, src, D.startFreeze) end)
end
function D.onPlayerJoin(m, src) join(m, src, 3) end
function D.onPlayerDeath(m, src) place(m, src, 2) end

function D.onAction(m, src, action, data)
    local p = m.players[src]
    if action == 'primary' then return place(m, src, 1) end
    if action ~= 'drift' then return end
    local pts, secs = FR.int(data.points, 1), tonumber(data.secs)
    local since = os.time() - (p.extra.bankAt or 0)
    if not pts or not secs or secs <= 0 or secs > since + 2 or pts > secs * D.maxRate then return end
    if not p.vehicle or GetVehiclePedIsIn(GetPlayerPed(src), false) ~= p.vehicle or not FR.near(src, m.map.center, m.map.radius + 30.0, true) then return end
    p.extra.bankAt = os.time()
    p.score = p.score + pts
    p.objectives = p.objectives + 1
    if pts > p.extra.best then p.extra.best = pts end
    if pts >= D.shout then m:notify(D.text.bigChain:format(p.name, money(pts)), 'info') end
end

function D.onTick(m)
    local order = m:list()
    table.sort(order, function(a, b) return m.players[a].score > m.players[b].score end)
    for pos, src in ipairs(order) do
        local p = m.players[src]
        m:hud({ scores = { { label = D.text.pos, value = pos .. '/' .. #order }, { label = D.text.score, value = money(p.score) },
            { label = D.text.best, value = money(p.extra.best or 0) } }, time = m:timeLeft(), objective = D.text.goal }, src)
    end
end

function D.onEnd(_, results) results.columns = { { 'best', D.text.best } } end

GM.registerMode(D)
