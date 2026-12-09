-- Hooks are all optional. `m` is the match: m.players[src] = { name, team, score, kills, deaths, objectives,
-- alive, opts, extra, vehicle }, m.map, m.bucket, m.data (yours), m.endsAt.
-- Helpers: m:each(fn(src,p), team), m:list(team), m:notify(text, kind, team), m:addScore(team, n), m:teamScores(),
-- m:hud(data, src), m:world({ blips, zones, checkpoint }, src), m:spawn(src, c, opts), m:respawn(src, delay),
-- m:spectate(src, target), m:entity(ent) (auto-deleted), m:leader(), m:finish(winner) (team id, src or nil = draw).
local D = Modes.template

function D.onStart(m)
    m.data = { limit = m.players[m:list()[1]].opts.limit or 10 }
    m:each(function(src) m:respawn(src, 0) end)
end

-- function D.spawnPoint(m, src) return vector4(...) end   -- default: next point of map.spawns[team]
-- function D.spawnOpts(m, src) return { vehicle = { model = 'sultan' }, freeze = 3, ghost = 5 } end
-- function D.preferTeam(m, src) return 'red' end
-- function D.onPlayerJoin(m, src) m:respawn(src, 0) end
-- function D.onPlayerLeave(m, src, p) end
-- function D.onAction(m, src, action, data) end       -- action = 'primary' (E) | 'secondary' (G) | 'tertiary' (H)
-- function D.onCheckpoint(m, src, idx) end              -- from m:world({ checkpoint = { idx, x, y, z, radius } })
-- function D.onTimeout(m) m:finish(m:leader()) end
-- function D.cleanup(m) end                            -- after rewards; entities from m:entity are already gone

function D.onPlayerDeath(m, src, killer)
    local kp = killer and m.players[killer]
    if kp then
        m:addScore(kp.team, 1)
        if (m.scores[kp.team] or 0) >= m.data.limit then return m:finish(kp.team) end
    end
    m:respawn(src)
end

function D.onTick(m)                                     -- every second while running
    m:hud({ scores = m:teamScores(), objective = D.text.goal:format(m.data.limit) })
end

function D.onEnd(m, results)                             -- add columns from p.extra: { key, label }
    -- results.columns = { { 'captures', 'Captures' } }
end

GM.registerMode(D)
