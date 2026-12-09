-- Team Deathmatch: team kills score, dead players respawn together in waves.
local D = Modes.tdm

function D.onStart(m)
    m.data.dead, m.data.waveAt = {}, os.time() + D.waveInterval
    m:each(function(src) m:respawn(src, 0) end)
end

function D.onPlayerDeath(m, src, killer)
    m.data.dead[src] = true
    local team = killer and m.players[killer].team or (not killer and m.botTeam)
    if team then
        m:addScore(team, 1)
        if m.scores[team] >= D.scoreLimit then m:finish(team) end
    end
end

-- Practice: the player killed an AI bot.
function D.onBotKill(m, src)
    local team = m.players[src].team
    m:addScore(team, 1)
    if m.scores[team] >= D.scoreLimit then m:finish(team) end
end

function D.onPlayerLeave(m, src) m.data.dead[src] = nil end

function D.onTick(m)
    local now = os.time()
    if now >= m.data.waveAt then
        m.data.waveAt = now + D.waveInterval
        for src in pairs(m.data.dead) do m:respawn(src, 0) end
        m.data.dead = {}
    end
    m:hud({ scores = m:teamScores(), objective = D.text.wave:format(m.data.waveAt - now, D.scoreLimit) })
end

GM.registerMode(D)
