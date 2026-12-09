-- Last Team Standing: one life, shrinking zone, damage outside it.
local D = Modes.lts

local function radius(m)
    local s, t = D.shrink, os.time() - m.startedAt - D.shrink.delay
    if t <= 0 then return s.startRadius end
    return s.startRadius - (s.startRadius - s.endRadius) * math.min(1, t / s.time)
end

local function zone(m)
    local c = m.map.center
    return { x = c.x, y = c.y, z = c.z, radius = radius(m), color = { 255, 93, 108, 60 } }
end

local function aliveTeams(m)
    local teams, n, last = {}, 0, nil
    m:each(function(_, p)
        if p.alive and not teams[p.team] then teams[p.team] = true; n = n + 1; last = p.team end
    end)
    return n, last
end

function D.onStart(m)
    m:each(function(src) m:respawn(src, 0) end)
end

function D.onPlayerDeath(m, src)
    local mate
    m:each(function(id, p) if p.alive and p.team == m.players[src].team then mate = id end end)
    m:spectate(src, mate)
    local n, last = aliveTeams(m)
    if n <= 1 then m:finish(last) end
end

function D.onPlayerLeave(m)
    local n, last = aliveTeams(m)
    if n <= 1 and m.count > 0 then m:finish(last) end
end

function D.onTick(m)
    local z = zone(m)
    m:world({ zones = { z }, blips = { { x = z.x, y = z.y, z = z.z, radius = z.radius, color = 1 } } })
    local alive = {}
    m:each(function(src, p)
        if p.alive then
            alive[p.team] = (alive[p.team] or 0) + 1
            p.score = p.score + 1
            if not FR.near(src, z, z.radius, true) then
                local ped = GetPlayerPed(src)
                SetEntityHealth(ped, math.max(0, GetEntityHealth(ped) - D.outsideDamage))
            end
        end
    end)
    local scores = {}
    for _, t in ipairs(D.teams) do scores[#scores + 1] = { label = t.name, value = alive[t.id] or 0, color = t.color } end
    m:hud({ scores = scores, objective = D.text.radius:format(math.floor(z.radius)) })
end

function D.onTimeout(m)
    local best, bestN, tie = nil, -1, false
    local alive = {}
    m:each(function(_, p) if p.alive then alive[p.team] = (alive[p.team] or 0) + 1 end end)
    for team, n in pairs(alive) do
        if n > bestN then best, bestN, tie = team, n, false elseif n == bestN then tie = true end
    end
    m:finish(not tie and best or nil)
end

GM.registerMode(D)
