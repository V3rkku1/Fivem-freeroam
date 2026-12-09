-- Free-For-All: first to the kill limit.
local D = Modes.ffa

function D.spawnOpts() return { ground = true } end

function D.onPlayerDeath(m, src, killer)
    if killer then
        local kp = m.players[killer]
        kp.score = kp.kills
        if kp.kills >= D.killLimit then return m:finish(killer) end
    end
    m:respawn(src)
end

function D.onBotKill(m, src)
    local p = m.players[src]
    p.score = p.kills
    if p.kills >= D.killLimit then m:finish(src) end
end

function D.onTick(m)
    local best = 0
    m:each(function(_, p) best = math.max(best, p.kills) end)
    m:each(function(src, p)
        m:hud({ scores = { { label = D.text.you, value = p.kills }, { label = D.text.leader, value = best } }, objective = D.text.goal:format(D.killLimit) }, src)
    end)
end

GM.registerMode(D)
