-- Player sessions and profiles: loading, money/XP/stats, batched saves, routing buckets, deaths.
local Players, ByPid = {}, {}    -- src -> profile, players.id -> src
local STATS = { 'kills', 'deaths', 'wins', 'matches', 'arrests', 'playtime', 'vigilante_level', 'vigilante_best_ms' }
local STAT_SET = {}
for _, k in ipairs(STATS) do STAT_SET[k] = true end

local function xpFor(level) return math.floor(Config.Level.base * (level - 1) ^ Config.Level.exponent) end
local function levelFor(xp)
    local l = 1
    while l < Config.Level.max and xp >= xpFor(l + 1) do l = l + 1 end
    return l
end

local function view(p)
    return {
        id = p.src, name = p.name, level = p.level, xp = p.xp, money = p.money + p.bank, cash = p.money, bank = p.bank, settings = p.settings,
        xpCur = xpFor(p.level), xpNext = xpFor(p.level + 1), admin = FR.isAdmin(p.src), stats = p.stats,
        needsCharacter = p.charName == nil or p.appearance == nil,
    }
end

local function pushProfile(p) FR.push(p.src, 'profile', view(p)) end

local function dbReady() return GlobalState.frDb == true end

-- Shared with the other server files of this resource (character.lua).
CORE = { Players = Players, view = view, push = pushProfile }

-- Loading ---------------------------------------------------------------------------------
AddEventHandler('playerConnecting', function(_, _, d)
    local src = source
    d.defer()
    Wait(0)
    if not dbReady() then return d.done(Config.Strings.starting) end
    local lic = GetPlayerIdentifierByType(src, 'license')
    if not lic then return d.done(Config.Strings.noLicense) end
    local ban = MySQL.single.await(
        'SELECT reason, expires FROM bans WHERE license = ? AND (expires IS NULL OR expires > NOW()) LIMIT 1', { lic })
    if ban then
        return d.done(Config.Strings.banned:format(ban.reason, ban.expires and os.date('%Y-%m-%d %H:%M', ban.expires // 1000) or Config.Strings.never))
    end
    d.done()
end)

local function load(src)
    while not dbReady() do Wait(500) end
    local lic = GetPlayerIdentifierByType(src, 'license')
    if not lic then return DropPlayer(src, Config.Strings.noLicense) end
    local name = (GetPlayerName(src) or 'Player'):sub(1, 64)
    local row = MySQL.single.await('SELECT id, xp, level, money, bank, extra, settings, char_name, appearance FROM players WHERE license = ?', { lic })
    if not row then
        local id = MySQL.insert.await('INSERT INTO players (license, name, money, bank, settings) VALUES (?, ?, 0, ?, ?)',
            { lic, name, Config.StartMoney, json.encode(Config.DefaultSettings) })
        row = { id = id, xp = 0, level = 1, money = 0, bank = Config.StartMoney }
    end
    MySQL.insert.await('INSERT IGNORE INTO player_stats (player_id) VALUES (?)', { row.id })
    local stats = MySQL.single.await('SELECT * FROM player_stats WHERE player_id = ?', { row.id }) or {}
    if not GetPlayerName(src) then return end -- dropped while loading

    local settings = row.settings and json.decode(row.settings) or {}
    for k, v in pairs(Config.DefaultSettings) do
        if type(settings[k]) ~= type(v) then settings[k] = v end
    end
    local okA, appearance = pcall(json.decode, row.appearance or 'null')
    local okE, extra = pcall(json.decode, row.extra or '{}')
    if row.char_name then name = row.char_name end
    local p = { id = row.id, src = src, license = lic, name = name, xp = row.xp, level = row.level,
        money = row.money, bank = row.bank or 0, extra = okE and type(extra) == 'table' and extra or {},
        settings = settings, stats = {}, ptAt = os.time(), rpAt = os.time(),
        charName = row.char_name, appearance = okA and type(appearance) == 'table' and appearance or nil }
    for _, k in ipairs(STATS) do p.stats[k] = stats[k] or 0 end
    Players[src], ByPid[p.id] = p, src

    local st = Player(src).state
    st:set('name', name, true)
    st:set('level', p.level, true)
    st:set('bucket', GetPlayerRoutingBucket(src), true)
    st:set('activity', 'Freeroam', true)
    TriggerEvent('fr:bus:playerLoaded', src, p.id)
end

AddEventHandler('playerJoining', function() local src = source; CreateThread(function() load(src) end) end)
AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, id in ipairs(GetPlayers()) do CreateThread(function() load(tonumber(id)) end) end
end)

-- Saving (batched) --------------------------------------------------------------------------
local function saveQueries(p, q)
    local now = os.time()
    p.stats.playtime = p.stats.playtime + (now - p.ptAt)
    p.ptAt = now
    q[#q + 1] = { query = 'UPDATE players SET name = ?, xp = ?, level = ?, money = ?, bank = ?, extra = ?, settings = ?, last_seen = NOW() WHERE id = ?',
        values = { p.name, p.xp, p.level, p.money, p.bank, json.encode(p.extra), json.encode(p.settings), p.id } }
    local sets, values = {}, {}
    for _, k in ipairs(STATS) do sets[#sets + 1] = k .. ' = ?'; values[#values + 1] = p.stats[k] end
    values[#values + 1] = p.id
    q[#q + 1] = { query = 'UPDATE player_stats SET ' .. table.concat(sets, ', ') .. ' WHERE player_id = ?', values = values }
end

local function saveAll()
    local q = {}
    for _, p in pairs(Players) do saveQueries(p, q) end
    if #q > 0 then MySQL.transaction.await(q) end
end

CreateThread(function()
    while true do
        Wait(Config.SaveInterval * 1000)
        saveAll()
    end
end)

-- Playtime RP: a small reward for every few minutes online (GTA Online-style passive RP).
CreateThread(function()
    local L = Config.Level
    while true do
        Wait(30000)
        local now = os.time()
        for src, p in pairs(Players) do
            if now - p.rpAt >= L.playtimeEvery then
                p.rpAt = now
                exports[GetCurrentResourceName()]:addXP(src, L.playtimeXP)
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local p = Players[src]
    if not p then return end
    TriggerEvent('fr:bus:playerDropped', src, p.id)
    local q = {}
    saveQueries(p, q)
    MySQL.transaction(q)
    Players[src], ByPid[p.id] = nil, nil
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then saveAll() end
end)

-- Client handshake: client scripts are running and the profile is loaded.
FR.callback('core:ready', function(src)
    local deadline = GetGameTimer() + 15000
    while not Players[src] and GetGameTimer() < deadline do Wait(100) end
    local p = Players[src]
    if not p then return nil end
    TriggerEvent('fr:bus:playerReady', src, p.id)
    local v = view(p)
    v.appearance = p.appearance
    return v
end, 1)

FR.callback('core:profile', function(src) return Players[src] and view(Players[src]) end, 2)

FR.callback('core:setting', function(src, data)
    local p = Players[src]
    local key = type(data) == 'table' and FR.str(data.key, 32)
    if not p or not key or Config.DefaultSettings[key] == nil or type(data.value) ~= type(Config.DefaultSettings[key]) then
        return false
    end
    p.settings[key] = data.value
    pushProfile(p)
    return true
end, 4)

FR.callback('core:scoreboard', function()
    local list = {}
    for src, p in pairs(Players) do
        local st = Player(src).state
        list[#list + 1] = { id = src, name = p.name, level = p.level, ping = GetPlayerPing(src), activity = st.activity, team = st.team }
    end
    table.sort(list, function(a, b) return a.level > b.level end)
    return { players = list, max = GetConvarInt('sv_maxclients', 64) }
end, 2)

-- Deaths: the server derives killer and cause from its own entity state; the client only reports "I died".
RegisterNetEvent('fr:core:died', function()
    local src = source
    if not FR.rateLimit(src, 'died', 0.5) or not Players[src] then return end
    local ped = GetPlayerPed(src)
    local deadline = GetGameTimer() + 1500
    while GetEntityHealth(ped) > 100 and GetGameTimer() < deadline do Wait(100) end
    if GetEntityHealth(ped) > 100 then return end

    local culprit, killer = GetPedSourceOfDeath(ped), nil
    if culprit ~= 0 then
        if GetEntityType(culprit) == 2 then culprit = GetPedInVehicleSeat(culprit, -1) end
        killer = FR.playerFromPed(culprit)
    end
    if killer == src then killer = nil end
    Players[src].stats.deaths = Players[src].stats.deaths + 1
    if killer and Players[killer] then Players[killer].stats.kills = Players[killer].stats.kills + 1 end
    TriggerEvent('fr:bus:playerDied', src, killer, GetPedCauseOfDeath(ped))
end)

-- Routing buckets -----------------------------------------------------------------------------
local freeBuckets, nextBucket = {}, Config.FirstBucket

local function allocBucket()
    local b = table.remove(freeBuckets)
    if not b then b = nextBucket; nextBucket = nextBucket + 1 end
    SetRoutingBucketPopulationEnabled(b, false)
    SetRoutingBucketEntityLockdownMode(b, 'relaxed')
    return b
end

local function setBucket(src, b)
    SetPlayerRoutingBucket(src, b)
    Player(src).state:set('bucket', b, true)
end

-- Exports -------------------------------------------------------------------------------------
-- Money: p.money is cash on hand, p.bank the bank account. Earnings go to the bank unless `to` is 'cash';
-- spending takes cash first, then bank (GTA Online). Cash is what you lose on death and to muggers.
local function addMoney(src, n, to)
    local p = Players[src]
    n = math.tointeger(n)
    if not p or not n or n <= 0 then return false end
    if to == 'cash' then p.money = p.money + n else p.bank = p.bank + n end
    pushProfile(p)
    return true
end

local function removeMoney(src, n)
    local p = Players[src]
    n = math.tointeger(n)
    if not p or not n or n < 0 or p.money + p.bank < n then return false end
    local fromCash = math.min(p.money, n)
    p.money, p.bank = p.money - fromCash, p.bank - (n - fromCash)
    pushProfile(p)
    return true
end

-- Takes up to n from cash only; returns what was taken.
local function takeCash(src, n)
    local p = Players[src]
    n = math.tointeger(n)
    if not p or not n or n <= 0 then return 0 end
    local t = math.min(p.money, n)
    p.money = p.money - t
    if t > 0 then pushProfile(p) end
    return t
end

-- Moves money between cash and bank (ATM / bank app). dir = 'deposit' or 'withdraw'.
local function transfer(src, dir, n)
    local p = Players[src]
    n = math.tointeger(n)
    if not p or not n or n <= 0 then return false end
    if dir == 'deposit' and p.money >= n then p.money, p.bank = p.money - n, p.bank + n
    elseif dir == 'withdraw' and p.bank >= n then p.money, p.bank = p.money + n, p.bank - n
    else return false end
    pushProfile(p)
    return true
end

local function addXP(src, n)
    local p = Players[src]
    n = math.tointeger(n)
    if not p or not n or n <= 0 then return false end
    p.xp = p.xp + n
    local lvl = levelFor(p.xp)
    if lvl > p.level then
        p.level = lvl
        Player(src).state:set('level', lvl, true)
        FR.push(src, 'levelup', { level = lvl })
        TriggerEvent('fr:bus:levelUp', src, lvl)
    end
    pushProfile(p)
    return true
end

local function addStat(src, key, n)
    local p = Players[src]
    if p and STAT_SET[key] and math.tointeger(n) then p.stats[key] = p.stats[key] + n end
end

local function setStat(src, key, v)
    local p = Players[src]
    if p and STAT_SET[key] and math.tointeger(v) and v >= 0 then p.stats[key] = v end
end

exports('getProfile', function(src) return Players[src] and view(Players[src]) end)
exports('getPlayerId', function(src) return Players[src] and Players[src].id end)
exports('getSource', function(pid) return ByPid[pid] end)
exports('getName', function(src) return Players[src] and Players[src].name end)
exports('getMoney', function(src) return Players[src] and Players[src].money + Players[src].bank or 0 end)
exports('getCash', function(src) return Players[src] and Players[src].money or 0 end)
exports('takeCash', takeCash)
exports('transfer', transfer)
-- Per-player JSON data owned by other resources (inventory, weapons, daily...). Saved with the profile.
exports('getExtra', function(src, key) return Players[src] and Players[src].extra[key] end)
exports('setExtra', function(src, key, v) if Players[src] then Players[src].extra[key] = v end end)
exports('getStats', function(src) return Players[src] and Players[src].stats end)
exports('addMoney', addMoney)
exports('removeMoney', removeMoney)
exports('addXP', addXP)
exports('addStat', addStat)
exports('setStat', setStat)
exports('allocBucket', allocBucket)
exports('freeBucket', function(b) freeBuckets[#freeBuckets + 1] = b end)
exports('setBucket', setBucket)
exports('isLoaded', function(src) return Players[src] ~= nil end)
