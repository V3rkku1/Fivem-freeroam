-- Capture the Flag: flags are home, carried (by src) or dropped (coords, droppedAt). Server distance checks.
local D = Modes.ctf

local function other(m, team) for _, t in ipairs(D.teams) do if t.id ~= team then return t.id end end end

local function drop(m, team, c)
    local f = m.data.flags[team]
    f.carrier, f.at, f.droppedAt = nil, c, os.time()
    m:notify(D.text.dropped:format(m:teamLabel(team)), 'warn')
end

local function home(m, team)
    local f = m.data.flags[team]
    f.carrier, f.at, f.droppedAt = nil, m.map.bases[team], nil
end

local function sync(m)
    local blips, zones = {}, {}
    for _, t in ipairs(D.teams) do
        local b, f = m.map.bases[t.id], m.data.flags[t.id]
        zones[#zones + 1] = { x = b.x, y = b.y, z = b.z, radius = D.baseRadius, color = { 255, 255, 255, 50 } }
        blips[#blips + 1] = { x = b.x, y = b.y, z = b.z, sprite = 164, color = t.blip, label = D.text.base:format(t.name), short = true }
        if f.carrier then blips[#blips + 1] = { player = f.carrier, sprite = 309, color = t.blip, label = D.text.flag:format(t.name), flash = true }
        else blips[#blips + 1] = { x = f.at.x, y = f.at.y, z = f.at.z, sprite = 309, color = t.blip, label = D.text.flag:format(t.name) } end
    end
    m:world({ blips = blips, zones = zones })
end

function D.onStart(m)
    m.data.flags = {}
    for _, t in ipairs(D.teams) do m.data.flags[t.id] = {} home(m, t.id) end
    sync(m)
    m:each(function(src) m:respawn(src, 0) end)
end

function D.onPlayerJoin(m, src) sync(m) m:respawn(src, 0) end

local function dropCarried(m, src)
    for team, f in pairs(m.data.flags) do
        if f.carrier == src then drop(m, team, FR.coords(src)) end
    end
end

function D.onPlayerDeath(m, src) dropCarried(m, src) sync(m) m:respawn(src) end
function D.onPlayerLeave(m, src) dropCarried(m, src) end
function D.onAction(m, src, action) if action == 'secondary' then dropCarried(m, src) sync(m) end end

function D.onTick(m)
    local changed = false
    for team, f in pairs(m.data.flags) do
        if f.droppedAt and os.time() - f.droppedAt >= D.autoReturn then
            home(m, team); changed = true
            m:notify(D.text.returned:format(m:teamLabel(team)), 'info')
        end
        m:each(function(src, p)
            if not p.alive or f.carrier then return end
            if FR.near(src, f.at, D.pickupRadius) then
                if p.team ~= team then
                    f.carrier, f.droppedAt = src, nil; changed = true
                    m:notify(D.text.taken:format(p.name, m:teamLabel(team)), 'warn')
                    FR.notify(src, D.text.carrying, 'success')
                elseif f.droppedAt then
                    home(m, team); changed = true; p.score = p.score + 1
                    m:notify(D.text.returned:format(m:teamLabel(team)), 'info')
                end
            end
        end)
        if f.carrier then
            local p = m.players[f.carrier]
            local own = m.data.flags[p.team]
            if not own.carrier and not own.droppedAt and FR.near(f.carrier, m.map.bases[p.team], D.baseRadius) then
                m:addScore(p.team, 1)
                p.objectives, p.score = p.objectives + 1, p.score + 5
                m:notify(D.text.captured:format(p.name, m:teamLabel(team)), 'success')
                home(m, team); changed = true
                if m.scores[p.team] >= D.captureLimit then return m:finish(p.team) end
            end
        end
    end
    if changed then sync(m) end
    m:each(function(src)
        local carrying
        for _, f in pairs(m.data.flags) do if f.carrier == src then carrying = true end end
        m:hud({ scores = m:teamScores(), objective = carrying and D.text.drop or nil }, src)
    end)
end

GM.registerMode(D)
