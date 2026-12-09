-- Gamemode manager: registration, matchmaking queues, lobbies -> matches in their own routing bucket,
-- teams, spawns, scoring, rewards, results, return to freeroam.
--
-- Mode API (see template/): GM.registerMode(def) where def = Modes.<id> plus hooks:
--   onStart(m), onPlayerJoin(m, src), onPlayerLeave(m, src, p), onPlayerDeath(m, src, killer, weapon),
--   onTick(m, dt), onTimeout(m), onAction(m, src, action, data), onCheckpoint(m, src, idx),
--   onEnd(m, results), preferTeam(m, src) -> teamId, cleanup(m)
GM = GM or {}   -- server/bots.lua may load first and add functions
GM.modes = {}
local C, Str = Config, Config.Strings
local Lobbies, InLobby, Pending, rotation = {}, {}, {}, {}
local nextId = 0
local M = {}
M.__index = M
GM.M = M

function GM.registerMode(def)
    assert(type(def) == 'table' and def.id and def.name, 'registerMode: id and name are required')
    def.teams, def.maps, def.options, def.rules = def.teams or {}, def.maps or {}, def.options or {}, def.rules or {}
    def.minPlayers, def.maxPlayers = def.minPlayers or 1, def.maxPlayers or 16
    GM.modes[def.id] = def
end
exports('registerMode', GM.registerMode)

local function rewardsOf(def)
    local r = {}
    for k, v in pairs(C.Rewards) do r[k] = (def.rewards or {})[k] or v end
    return r
end

-- Lobby / match object -----------------------------------------------------------------------------
function GM.createLobby(modeId, party)
    nextId = nextId + 1
    local m = setmetatable({ id = nextId, def = GM.modes[modeId], state = 'waiting', players = {}, count = 0,
        scores = {}, data = {}, entities = {}, party = party }, M)
    Lobbies[m.id] = m
    return m
end

function M:each(fn, team)
    for src, p in pairs(self.players) do
        if not team or p.team == team then fn(src, p) end
    end
end

function M:team(id) for _, t in ipairs(self.def.teams) do if t.id == id then return t end end end
function M:teamLabel(id) local t = id and self:team(id) return t and t.name end
function M:list(team) local l = {} self:each(function(src) l[#l + 1] = src end, team) return l end
function M:notify(text, kind, team) self:each(function(src) FR.notify(src, text, kind) end, team) end
function M:addScore(team, n) self.scores[team] = (self.scores[team] or 0) + n end
function M:timeLeft() return self.endsAt and math.max(0, self.endsAt - os.time()) end

function M:hud(data, target)
    data.title = data.title or self.def.name
    if data.time == nil and self.endsAt then data.time = self.endsAt - os.time() end
    if target then FR.push(target, 'hud', data) else self:each(function(src) FR.push(src, 'hud', data) end) end
end

function M:teamScores()
    local out = {}
    for _, t in ipairs(self.def.teams) do out[#out + 1] = { label = t.name, value = self.scores[t.id] or 0, color = t.color } end
    return out
end

function M:world(data, target)
    if target then FR.world(target, 'gm', data) else self:each(function(src) FR.world(src, 'gm', data) end) end
end

function M:pushQueue()
    local now = os.time()
    self:each(function(src, p)
        FR.push(src, 'queue', { name = self.def.name, state = self.state, count = self.count, min = self.def.minPlayers,
            max = self.def.maxPlayers, countdown = self.startAt and self.startAt - now, waited = now - p.joinedAt })
    end)
end

-- Highest team score or player score; nil on a tie.
function M:leader()
    local best, bestScore, tie = nil, -math.huge, false
    if #self.def.teams > 0 then
        for _, t in ipairs(self.def.teams) do
            local s = self.scores[t.id] or 0
            if s > bestScore then best, bestScore, tie = t.id, s, false elseif s == bestScore then tie = true end
        end
    else
        for src, p in pairs(self.players) do
            if p.score > bestScore then best, bestScore, tie = src, p.score, false elseif p.score == bestScore then tie = true end
        end
    end
    return not tie and best or nil
end

-- Spawning ------------------------------------------------------------------------------------------
function M:spawnPoint(src)
    local p, spawns = self.players[src], self.map.spawns
    local list = (p.team and spawns[p.team]) or spawns
    self.spawnIdx = (self.spawnIdx or 0) % #list + 1
    return list[self.spawnIdx]
end

-- opts: weapons, armor, vehicle = { model, props }, freeze (s), ghost (s), ground, onSpawned(veh)
function M:spawn(src, c, opts)
    opts = opts or {}
    local p = self.players[src]
    p.alive = true
    Pending[src] = { m = self, c = c, opts = opts }
    TriggerClientEvent('fr_gm:spawn', src, { x = c.x, y = c.y, z = c.z, w = c.w or 0.0 },
        { freeze = opts.freeze, ghost = opts.ghost, ground = opts.ground })
end

-- Client confirms it respawned: now weapons and vehicle can be given.
RegisterNetEvent('fr_gm:spawned', function()
    local src = source
    local pend = Pending[src]
    Pending[src] = nil
    if not pend or not FR.rateLimit(src, 'gm:spawned', 2) then return end
    local m, o = pend.m, pend.opts
    if m.state ~= 'running' or not m.players[src] then return end
    FR.giveWeapons(src, o.weapons or m.def.weapons or {}, true)
    local armor = o.armor or m.def.armor
    if armor then SetPedArmour(GetPlayerPed(src), armor) end
    if o.vehicle then
        local veh, net = FR.spawnVehicle(src, o.vehicle.model, pend.c, pend.c.w, m.bucket, o.vehicle.props)
        if veh then
            m.entities[#m.entities + 1] = veh
            m.players[src].vehicle = veh
            TriggerClientEvent('fr:warp', src, net)
            if o.onSpawned then o.onSpawned(veh) end
        end
    end
end)

function M:respawn(src, delay)
    SetTimeout(delay or self.def.respawnDelay or C.RespawnDelay, function()
        if self.state ~= 'running' or not self.players[src] then return end
        local c = self.def.spawnPoint and self.def.spawnPoint(self, src) or self:spawnPoint(src)
        self:spawn(src, c, self.def.spawnOpts and self.def.spawnOpts(self, src) or {})
    end)
end

function M:spectate(src, target) TriggerClientEvent('fr_gm:spectate', src, target) end

function M:entity(ent) self.entities[#self.entities + 1] = ent return ent end

-- Teams: parties stay together; ratio weights (e.g. 1 cop : 2 robbers); preferTeam honoured when it fits.
function M:lightestTeam(counts)
    local best, bestLoad
    for _, t in ipairs(self.def.teams) do
        local load = (counts[t.id] + 1) / (t.ratio or 1)
        if not best or load < bestLoad then best, bestLoad = t.id, load end
    end
    return best
end

function M:assignTeams()
    local teams = self.def.teams
    if #teams == 0 then return end
    local counts, ratioSum, total = {}, 0, self.count
    for _, t in ipairs(teams) do counts[t.id] = 0; ratioSum = ratioSum + (t.ratio or 1) end
    local function fits(team) return counts[team] + 1 <= math.ceil(total * (self:team(team).ratio or 1) / ratioSum) end

    local groups, byParty = {}, {}
    for src, p in pairs(self.players) do
        if p.party then
            local g = byParty[p.party]
            if not g then g = {}; byParty[p.party] = g; groups[#groups + 1] = g end
            g[#g + 1] = src
        else
            groups[#groups + 1] = { src }
        end
    end
    table.sort(groups, function(a, b) return #a > #b end)
    for _, g in ipairs(groups) do
        local pref = self.def.preferTeam and self.def.preferTeam(self, g[1])
        local team = (pref and fits(pref)) and pref or self:lightestTeam(counts)
        for _, src in ipairs(g) do
            if not fits(team) then team = self:lightestTeam(counts) end
            self.players[src].team = team
            counts[team] = counts[team] + 1
        end
    end
end

-- Enter / leave ----------------------------------------------------------------------------------------
function M:enterPlayer(src)
    local p, ped = self.players[src], GetPlayerPed(src)
    p.prev, p.prevH = GetEntityCoords(ped), GetEntityHeading(ped)
    TriggerEvent('fr:bus:matchJoin', src)
    local st = Player(src).state
    st:set('passive', false, true)
    exports.fr_core:setBucket(src, self.bucket)
    st:set('activity', self.def.name, true)
    st:set('match', { id = self.id, mode = self.def.id }, true)
    local t = p.team and self:team(p.team)
    st:set('team', t and t.name or nil, true)
    st:set('teamBlip', t and t.blip or nil, true)
    if t then FR.notify(src, Str.youAre:format(t.name), 'info') end
end

function M:restore(src, p)
    Pending[src] = nil
    if not GetPlayerName(src) then return end
    exports.fr_core:setBucket(src, 0)
    local st = Player(src).state
    for _, k in ipairs({ 'match', 'team', 'teamBlip', 'loot', 'role' }) do st:set(k, nil, true) end
    st:set('activity', 'Freeroam', true)
    RemoveAllPedWeapons(GetPlayerPed(src), true)
    TriggerClientEvent('fr:world:clear', src, 'gm')
    FR.push(src, 'hud', false)
    TriggerClientEvent('fr_gm:leave', src, p.prev and { x = p.prev.x, y = p.prev.y, z = p.prev.z, w = p.prevH })
end

function M:add(src, opts, party)
    local now = os.time()
    self.players[src] = { src = src, name = exports.fr_core:getName(src), opts = opts or {}, party = party, joinedAt = now,
        kills = 0, deaths = 0, score = 0, objectives = 0, bonusXP = 0, bonusMoney = 0, extra = {} }
    self.count = self.count + 1
    InLobby[src] = self
    if self.state == 'running' then
        local counts = {}
        for _, t in ipairs(self.def.teams) do counts[t.id] = #self:list(t.id) end
        if #self.def.teams > 0 then self.players[src].team = self:lightestTeam(counts) end
        self:enterPlayer(src)
        if self.def.onPlayerJoin then self.def.onPlayerJoin(self, src) else self:respawn(src, 0) end
    end
end

function M:checkAbandon()
    if self.state ~= 'running' then return end
    if self.count == 0 then return self:finish(nil, true) end
    if self.practice then return end
    if #self.def.teams > 1 then
        local present, n, last = {}, 0, nil
        for _, p in pairs(self.players) do
            if not present[p.team] then present[p.team] = true; n = n + 1; last = p.team end
        end
        if n == 1 then return self:finish(last) end
    elseif self.def.minPlayers > 1 and self.count < 2 then
        return self:finish(next(self.players))
    end
end

function GM.leaveLobby(src, dropped)
    local m = InLobby[src]
    if not m then return end
    local p = m.players[src]
    InLobby[src], m.players[src] = nil, nil
    m.count = m.count - 1
    if m.state == 'running' then
        if m.def.onPlayerLeave then m.def.onPlayerLeave(m, src, p) end
        if not dropped then m:restore(src, p) end
        m:checkAbandon()
    elseif m.count == 0 then
        Lobbies[m.id] = nil
    end
    if not dropped then FR.push(src, 'queue', false) end
    if m.state ~= 'ended' then m:pushQueue() end
end

-- Start / finish -----------------------------------------------------------------------------------
function GM.startMatch(m)
    local def = m.def
    m.state, m.bucket, m.startedAt, m.startAt = 'running', exports.fr_core:allocBucket(), os.time(), nil
    rotation[def.id] = (rotation[def.id] or 0) % #def.maps + 1
    m.map = def.maps[rotation[def.id]]
    m.endsAt = def.duration and os.time() + def.duration
    m:assignTeams()
    for src in pairs(m.players) do m:enterPlayer(src) end
    m:notify(Str.matchStarting:format(def.name, m.map.name), 'info')
    if def.onStart then def.onStart(m) else for src in pairs(m.players) do m:respawn(src, 0) end end
    m:pushQueue()
    if m.practice and def.bots then GM.startBots(m) end
end

function M:finish(winner, silent)
    if self.state ~= 'running' then return end
    self.state = 'ended'
    local def, R = self.def, rewardsOf(self.def)
    local results = { modeId = def.id, mode = def.name, map = self.map and self.map.name or '', winner = winner, players = {} }
    if type(winner) == 'string' then results.winnerLabel = Str.teamWin:format(self:teamLabel(winner))
    elseif winner and self.players[winner] then results.winnerLabel = Str.playerWin:format(self.players[winner].name) end

    if self.practice then R = { participation = { xp = 0, money = 0 }, kill = { xp = 0, money = 0 }, objective = { xp = 0, money = 0 }, win = { xp = 0, money = 0 } } end
    for src, p in pairs(self.players) do
        local won = winner ~= nil and (winner == src or (type(winner) == 'string' and p.team == winner))
        local row = { id = src, name = p.name, team = p.team, teamLabel = self:teamLabel(p.team), kills = p.kills, deaths = p.deaths,
            score = p.score, objectives = p.objectives, won = won,
            xp = R.participation.xp + p.kills * R.kill.xp + p.objectives * R.objective.xp + (won and R.win.xp or 0) + p.bonusXP,
            money = R.participation.money + p.kills * R.kill.money + p.objectives * R.objective.money + (won and R.win.money or 0) + p.bonusMoney }
        for k, v in pairs(p.extra) do row[k] = v end
        results.players[#results.players + 1] = row
    end
    table.sort(results.players, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.kills > b.kills
    end)
    results.mvp = results.players[1] and results.players[1].score > 0 and results.players[1].name or nil
    if def.onEnd then def.onEnd(self, results) end

    for _, r in ipairs(results.players) do
        if not silent and not self.practice then
            exports.fr_core:addXP(r.id, r.xp)
            exports.fr_core:addMoney(r.id, r.money)
            exports.fr_core:addStat(r.id, 'matches', 1)
            if r.won then exports.fr_core:addStat(r.id, 'wins', 1) end
        end
    end
    for src, p in pairs(self.players) do
        InLobby[src] = nil
        self:restore(src, p)
        FR.push(src, 'queue', false)
        if not silent then FR.push(src, 'results', results) end
    end
    for _, e in ipairs(self.entities) do FR.deleteEntity(e) end
    if def.cleanup then def.cleanup(self) end
    exports.fr_core:freeBucket(self.bucket)
    Lobbies[self.id] = nil
    if not silent and not self.practice then
        MySQL.insert('INSERT INTO match_history (mode, map, winner, players, started_at, ended_at) VALUES (?, ?, ?, ?, FROM_UNIXTIME(?), NOW())',
            { def.id, results.map, results.winnerLabel, json.encode(results.players), self.startedAt })
    end
end
GM.endMatch = function(m, winner) m:finish(winner) end

-- Loop: lobby countdowns and match ticks --------------------------------------------------------------
local function lobbyTick(m, now)
    local def = m.def
    -- Alone in a mode with bots: after fillAfter seconds turn the lobby into a bot match (practice, no rewards).
    if not m.practice and def.bots and m.count == 1 and not m.party then
        m.aloneSince = m.aloneSince or now
        if now - m.aloneSince >= C.Practice.fillAfter then m.practice = true m:notify(Str.fillBots, 'info') end
    else
        m.aloneSince = nil
    end
    if m.count >= (m.practice and 1 or def.minPlayers) then
        if m.state == 'waiting' then m.state, m.startAt = 'countdown', now + (m.practice and C.Practice.countdown or def.countdown or C.Countdown); m:pushQueue() end
        if m.count >= def.maxPlayers and m.startAt - now > C.FullCountdown then m.startAt = now + C.FullCountdown; m:pushQueue() end
        if now >= m.startAt then GM.startMatch(m) end
    elseif m.state == 'countdown' then
        m.state, m.startAt = 'waiting', nil
        m:pushQueue()
    end
end

CreateThread(function()
    while true do
        Wait(1000)
        local now = os.time()
        for _, m in pairs(Lobbies) do
            local ok, err = pcall(function()
                if m.state == 'waiting' or m.state == 'countdown' then
                    lobbyTick(m, now)
                elseif m.state == 'running' then
                    if m.def.onTick then m.def.onTick(m, 1) end
                    if m.state == 'running' and m.endsAt and now >= m.endsAt then
                        if m.def.onTimeout then m.def.onTimeout(m) else m:finish(m:leader()) end
                    end
                end
            end)
            if not ok then
                print(('^1[fr_gamemodes] %s #%d: %s^0'):format(m.def.id, m.id, err))
                if m.state == 'running' then m:finish(nil, true) else Lobbies[m.id] = nil end
            end
        end
    end
end)

-- Events from the world ------------------------------------------------------------------------------
AddEventHandler('fr:bus:playerDied', function(src, killer, weapon)
    local m = InLobby[src]
    if not m or m.state ~= 'running' then return end
    local p = m.players[src]
    p.deaths, p.alive = p.deaths + 1, false
    local kp = killer and m.players[killer]
    if kp and (not p.team or kp.team ~= p.team) then kp.kills = kp.kills + 1 else killer = nil end
    local vt, kt = p.team and m:team(p.team), kp and kp.team and m:team(kp.team)
    local feed = { killer = kp and kp.name, victim = p.name, kc = kt and kt.color, vc = vt and vt.color }
    m:each(function(id) FR.push(id, 'kill', feed) end)
    if m.def.onPlayerDeath then m.def.onPlayerDeath(m, src, killer, weapon)
    elseif m.def.respawn ~= false then m:respawn(src) end
end)

-- No friendly fire between teammates of the same match (unless the mode allows it).
AddEventHandler('weaponDamageEvent', function(sender, ev)
    local m = InLobby[sender]
    if not m or m.state ~= 'running' or m.def.friendlyFire then return end
    local sp = m.players[sender]
    for _, id in ipairs(ev.hitGlobalIds or { ev.hitGlobalId }) do
        local ent = NetworkGetEntityFromNetworkId(id)
        if ent ~= 0 and GetEntityType(ent) == 1 and IsPedAPlayer(ent) then
            local tp = m.players[NetworkGetEntityOwner(ent)]
            if tp and tp ~= sp and sp.team and tp.team == sp.team then return CancelEvent() end
        end
    end
end)

RegisterNetEvent('fr_gm:action', function(action, data)
    local src = source
    local m = InLobby[src]
    if not m or m.state ~= 'running' or type(action) ~= 'string' or not m.def.onAction or not FR.rateLimit(src, 'gm:action', 5) then return end
    m.def.onAction(m, src, action, type(data) == 'table' and data or {})
end)

RegisterNetEvent('fr:world:hit', function(ns, idx)
    local src = source
    local m = InLobby[src]
    if ns ~= 'gm' or not m or m.state ~= 'running' or not m.def.onCheckpoint or not FR.rateLimit(src, 'gm:hit', 5) then return end
    idx = FR.int(idx, 1, 1000)
    if idx then m.def.onCheckpoint(m, src, idx) end
end)

AddEventHandler('playerDropped', function() GM.leaveLobby(source, true) Pending[source] = nil end)

-- Queue API -------------------------------------------------------------------------------------------
local function canQueue(src)
    return FR.bucket(src) == 0 and not Player(src).state.garage and not InLobby[src] and exports.fr_core:isLoaded(src)
end

local function parseOpts(def, raw)
    raw = type(raw) == 'table' and raw or {}
    local out = {}
    for _, o in ipairs(def.options) do
        if o.type == 'vehicle' then
            out[o.key] = FR.int(raw[o.key], 1)
        else
            local i = FR.int(raw[o.key], 0, #o.choices - 1) or o.default or 0
            out[o.key] = o.choices[i + 1].value
        end
    end
    return out
end

local function findLobby(def, n, party)
    for _, m in pairs(Lobbies) do
        if m.def == def and not m.practice and m.count + n <= def.maxPlayers and (not def.partyOnly or m.party == party)
            and (m.state == 'waiting' or m.state == 'countdown' or (m.state == 'running' and def.lateJoin)) then
            return m
        end
    end
end

function GM.joinLobby(src, modeId, rawOpts, practice)
    local def = GM.modes[modeId]
    if not def then return false end
    if InLobby[src] then FR.notify(src, Str.alreadyQueued, 'error') return false end
    if not canQueue(src) then FR.notify(src, Str.notFreeroam, 'error') return false end
    local party = GM.partyOf(src)
    if party and party.leader ~= src then FR.notify(src, Str.notLeader, 'error') return false end
    local group = { src }
    if party then
        for _, id in ipairs(party.members) do if id ~= src and canQueue(id) then group[#group + 1] = id end end
    end
    if #group > def.maxPlayers then group = { src } end
    local partyId = party and #group > 1 and party.id or nil
    local m
    if practice then
        m = GM.createLobby(def.id, partyId or -src)
        m.practice = true
    else
        m = findLobby(def, #group, partyId or (def.partyOnly and -src)) or GM.createLobby(def.id, partyId or (def.partyOnly and -src))
    end
    for i, id in ipairs(group) do
        m:add(id, parseOpts(def, i == 1 and rawOpts or nil), partyId)
        FR.notify(id, Str.queued:format(def.name), 'info')
    end
    m:pushQueue()
    return true
end

FR.callback('gm:queue', function(src, d)
    return { ok = type(d) == 'table' and type(d.mode) == 'string' and GM.joinLobby(src, d.mode, d.opts) }
end, 1)

FR.callback('gm:practice', function(src, d)
    return { ok = type(d) == 'table' and type(d.mode) == 'string' and GM.joinLobby(src, d.mode, d.opts, true) }
end, 1)

FR.callback('gm:leave', function(src)
    local m = InLobby[src]
    if not m then return false end
    FR.notify(src, Str.left:format(m.def.name), 'info')
    GM.leaveLobby(src)
    return true
end, 1)

FR.callback('gm:list', function(src)
    local counts = {}
    for _, m in pairs(Lobbies) do
        local c = counts[m.def.id] or { playing = 0, queued = 0 }
        counts[m.def.id] = c
        if m.state == 'running' then c.playing = c.playing + m.count else c.queued = c.queued + m.count end
    end
    local modes = {}
    for _, def in pairs(GM.modes) do
        local R, maps, options = rewardsOf(def), {}, {}
        for i, map in ipairs(def.maps) do maps[i] = map.name end
        for _, o in ipairs(def.options) do
            local choices = {}
            for i, ch in ipairs(o.choices or {}) do choices[i] = { label = ch.label } end
            options[#options + 1] = { key = o.key, label = o.label, type = o.type, choices = choices, default = o.default }
        end
        local c = counts[def.id] or { playing = 0, queued = 0 }
        modes[#modes + 1] = { id = def.id, order = def.order or 99, name = def.name, description = def.description, icon = def.icon,
            cover = def.cover, hue = def.hue, minPlayers = def.minPlayers, maxPlayers = def.maxPlayers, duration = def.duration,
            lateJoin = def.lateJoin == true, rules = def.rules, bots = def.bots ~= nil, maps = maps, options = options, rewards = R,
            playing = c.playing, queued = c.queued }
    end
    table.sort(modes, function(a, b) return a.order < b.order end)
    return { modes = modes, party = GM.partyView(src), vehicles = exports.fr_garage:raceVehicles(src) }
end, 2)

function GM.matchOf(src) local m = InLobby[src] return m and m.state == 'running' and m or nil end

exports('getMatch', function(src) local m = InLobby[src] return m and m.state == 'running' and m.id or nil end)

-- Admin ----------------------------------------------------------------------------------------------
FR.callback('admin:matches', function(src)
    if not FR.isAdmin(src) then return nil end
    local list = {}
    for _, m in pairs(Lobbies) do list[#list + 1] = { id = m.id, mode = m.def.name, state = m.state, players = m.count } end
    return list
end, 2)

FR.callback('admin:endMatch', function(src, d)
    local m = FR.isAdmin(src) and type(d) == 'table' and Lobbies[FR.int(d.id, 1) or 0]
    if not m then return false end
    if m.state == 'running' then m:finish(m:leader()) else for id in pairs(m.players) do GM.leaveLobby(id) end end
    return true
end, 2)
