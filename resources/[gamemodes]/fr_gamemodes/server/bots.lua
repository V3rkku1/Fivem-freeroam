-- AI bots for practice matches. The (only) player's client spawns and drives them as networked peds in the
-- match bucket; the server keeps their net ids, scores bot kills and deletes them when the match ends.
GM = GM or {}
local C, Str = Config, Config.Strings

local function plain(c) return { x = c.x, y = c.y, z = c.z, w = c.w or 0.0 } end

function GM.startBots(m)
    local def, B = m.def, m.def.bots
    local host = next(m.players)
    if not host then return end
    local myTeam = m.players[host].team
    local botTeam
    for _, t in ipairs(def.teams) do if t.id ~= myTeam then botTeam = t.id break end end
    m.botTeam, m.botHost, m.bots = botTeam, host, {}

    local src = botTeam and m.map.spawns[botTeam] or m.map.spawns
    local spawns = {}
    for i, c in ipairs(src or {}) do spawns[i] = plain(c) end
    if #spawns == 0 then return end
    local z = m.map.zone
    local team = botTeam and m:team(botTeam)
    m:notify(Str.practice:format(def.name), 'info')
    SetTimeout(2500, function()
        if m.state ~= 'running' or not m.players[host] then return end
        TriggerClientEvent('fr_gm:bots', host, {
            count = B.count or 6, spawns = spawns, ffa = botTeam == nil,
            goal = z and { x = z.x, y = z.y, z = z.z, r = z.radius } or nil,
            weapons = B.weapons or def.weapons or { 'WEAPON_PISTOL' }, armor = B.armor or def.armor or 0,
            accuracy = B.accuracy or C.Practice.accuracy, models = C.Practice.models, respawn = C.Practice.respawn,
            color = team and team.blip or 1, name = team and (team.name .. ' ' .. Str.bot) or Str.bot,
        })
    end)
end

RegisterNetEvent('fr_gm:bot', function(net)
    local src = source
    local m = GM.matchOf(src)
    if not m or not m.practice or m.botHost ~= src or type(net) ~= 'number' or not FR.rateLimit(src, 'gm:bot', 4, 12) then return end
    -- The entity can reach the server a moment after the event: retry briefly.
    CreateThread(function()
        local ent = 0
        for _ = 1, 20 do
            ent = NetworkGetEntityFromNetworkId(net)
            if ent ~= 0 then break end
            Wait(100)
        end
        if ent == 0 or GetEntityType(ent) ~= 1 or IsPedAPlayer(ent) or not m.bots then return end
        m.bots[net] = ent
        m.entities[#m.entities + 1] = ent
    end)
end)

RegisterNetEvent('fr_gm:botKilled', function(net)
    local src = source
    local m = GM.matchOf(src)
    if not m or not m.practice or not m.bots or not m.bots[net] or not FR.rateLimit(src, 'gm:botk', 3, 6) then return end
    local p = m.players[src]
    if not p then return end
    m.bots[net] = nil   -- one kill per bot entity
    p.kills = p.kills + 1
    local mt, bt = p.team and m:team(p.team), m.botTeam and m:team(m.botTeam)
    FR.push(src, 'kill', { killer = p.name, victim = Str.bot, kc = mt and mt.color, vc = bt and bt.color })
    if m.def.onBotKill then m.def.onBotKill(m, src) end
end)

-- Living bots inside a zone (used by King of the Hill).
function GM.botsIn(m, z)
    local n = 0
    for _, ent in pairs(m.bots or {}) do
        if DoesEntityExist(ent) and GetEntityHealth(ent) > 0 and #(GetEntityCoords(ent).xy - vector2(z.x, z.y)) <= z.radius then n = n + 1 end
    end
    return n
end
