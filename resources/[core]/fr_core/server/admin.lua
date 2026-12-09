-- Ace-guarded admin actions owned by core (players, bans, money, announcements) and leaderboards.
-- World, match and vehicle admin actions live in fr_freeroam, fr_gamemodes and fr_garage.

FR.callback('admin:players', function(src)
    if not FR.isAdmin(src) then return nil end
    local list = {}
    for _, id in ipairs(GetPlayers()) do
        local p = exports.fr_core:getProfile(tonumber(id))
        if p then
            list[#list + 1] = { id = p.id, name = p.name, level = p.level, money = p.money, activity = Player(p.id).state.activity }
        end
    end
    return list
end, 2)

FR.callback('admin:player', function(src, data)
    if not FR.isAdmin(src) or type(data) ~= 'table' then return false end
    local target = FR.int(data.target, 1)
    if data.action == 'announce' then
        local text = FR.str(data.text, 200)
        if not text then return false end
        FR.push(-1, 'announce', { title = Config.Strings.announce, text = text })
        return true
    end
    if not target or not GetPlayerName(target) then return false end
    local reason = FR.str(data.reason, 200) or 'No reason'

    if data.action == 'kick' then
        DropPlayer(target, Config.Strings.kicked:format(reason))
    elseif data.action == 'ban' then
        local hours = FR.int(data.hours, 0, 24 * 365) or 0
        MySQL.insert.await(
            'INSERT INTO bans (license, reason, banned_by, expires) VALUES (?, ?, ?, IF(? > 0, DATE_ADD(NOW(), INTERVAL ? HOUR), NULL))',
            { GetPlayerIdentifierByType(target, 'license'), reason, GetPlayerName(src), hours, hours })
        DropPlayer(target, Config.Strings.banned:format(reason, hours > 0 and (hours .. 'h') or Config.Strings.never))
    elseif data.action == 'money' then
        local amount = FR.int(data.amount, 1, 100000000)
        if not amount or not exports.fr_core:addMoney(target, amount) then return false end
        FR.notify(target, Config.Strings.moneyGiven:format(amount), 'success')
    elseif data.action == 'xp' then
        local amount = FR.int(data.amount, 1, 10000000)
        if not amount or not exports.fr_core:addXP(target, amount) then return false end
        FR.notify(target, Config.Strings.xpGiven:format(amount), 'success')
    else
        return false
    end
    return true
end, 2)

-- Leaderboards: rebuilt into a cached table, served from memory.
local cache = {}

local function refresh()
    local L = Config.Leaderboards
    for _, b in ipairs(L.boards) do
        local order = b.asc and 'ASC' or 'DESC'
        MySQL.query.await('DELETE FROM leaderboards WHERE board = ?', { b.id })
        MySQL.query.await(([[INSERT INTO leaderboards (board, rank_pos, player_id, name, value)
            SELECT ?, ROW_NUMBER() OVER (ORDER BY %s %s), p.id, p.name, %s
            FROM players p JOIN player_stats s ON s.player_id = p.id %s
            ORDER BY %s %s LIMIT %d]]):format(b.column, order, b.column, b.where and ('WHERE ' .. b.where) or '',
            b.column, order, L.size), { b.id })
    end
    local rows = MySQL.query.await('SELECT board, rank_pos, name, value FROM leaderboards ORDER BY board, rank_pos') or {}
    local fresh = {}
    for _, b in ipairs(L.boards) do fresh[b.id] = { id = b.id, label = b.label, rows = {} } end
    for _, r in ipairs(rows) do
        if fresh[r.board] then table.insert(fresh[r.board].rows, { rank = r.rank_pos, name = r.name, value = r.value }) end
    end
    cache = fresh
end

CreateThread(function()
    while GlobalState.frDb ~= true do Wait(1000) end
    while true do
        local ok, err = pcall(refresh)
        if not ok then print('^1[fr_core] leaderboard refresh failed: ' .. tostring(err) .. '^0') end
        Wait(Config.Leaderboards.refresh * 1000)
    end
end)

FR.callback('core:leaderboards', function()
    local out = {}
    for _, b in ipairs(Config.Leaderboards.boards) do out[#out + 1] = cache[b.id] end
    return out
end, 1)

-- Admin chat/console commands: /money <amount> [id], /xp <amount> [id]. Without id: yourself.
local function giveCmd(name, give, msg)
    RegisterCommand(name, function(src, args)
        if src ~= 0 and not FR.isAdmin(src) then return end
        local amount = math.tointeger(tonumber(args[1] or ''))
        local target = math.tointeger(tonumber(args[2] or '')) or src
        if not amount or amount <= 0 or amount > 100000000 or target == 0 or not GetPlayerName(target) then
            if src ~= 0 then FR.notify(src, ('/%s <amount> [id]'):format(name), 'error') else print(('usage: %s <amount> <id>'):format(name)) end
            return
        end
        if give(target, amount) then FR.notify(target, msg:format(amount), 'success') end
    end, false)
end
giveCmd('money', function(t, n) return exports.fr_core:addMoney(t, n) end, Config.Strings.moneyGiven)
giveCmd('xp', function(t, n) return exports.fr_core:addXP(t, n) end, Config.Strings.xpGiven)
