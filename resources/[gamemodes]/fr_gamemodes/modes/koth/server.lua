-- King of the Hill: uncontested team presence in the zone runs that team's clock.
local D = Modes.koth

function D.onStart(m)
    local z = m.map.zone
    m:world({ zones = { z }, blips = { { x = z.x, y = z.y, z = z.z, radius = z.radius, color = 5 }, { x = z.x, y = z.y, z = z.z, sprite = 437, color = 5, label = D.text.hill } } })
    m:each(function(src) m:respawn(src, 0) end)
end

function D.onPlayerJoin(m, src)
    local z = m.map.zone
    m:world({ zones = { z }, blips = { { x = z.x, y = z.y, z = z.z, radius = z.radius, color = 5 } } }, src)
    m:respawn(src, 0)
end

function D.onTick(m)
    local z, present, n, holder = m.map.zone, {}, 0, nil
    m:each(function(src, p)
        if p.alive and FR.near(src, z, z.radius, true) then
            if not present[p.team] then present[p.team] = true; n = n + 1; holder = p.team end
            p.score = p.score + 1
        end
    end)
    if m.botTeam and GM.botsIn(m, z) > 0 and not present[m.botTeam] then
        present[m.botTeam] = true; n = n + 1; holder = m.botTeam
    end
    local status = n == 0 and D.text.empty or n > 1 and D.text.contested or D.text.holds:format(m:teamLabel(holder))
    if n == 1 then
        m:addScore(holder, 1)
        if m.scores[holder] >= D.target then return m:finish(holder) end
    end
    m:hud({ scores = m:teamScores(), objective = status })
end

GM.registerMode(D)
