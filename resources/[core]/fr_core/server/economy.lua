-- GTA Online economy bits: ATMs (cash <-> bank), cash dropped on death, daily objectives with login streak, bad sport.
local P, S = CORE.Players, Config.Strings

-- ATM / bank app --------------------------------------------------------------------------------
FR.callback('bank:move', function(src, d)
    local dir = type(d) == 'table' and d.dir
    local p = P[src]
    if not p or (dir ~= 'deposit' and dir ~= 'withdraw') then return false end
    local n = d.all and (dir == 'deposit' and p.money or p.bank) or math.tointeger(tonumber(d.amount or d.text))
    if not n or n <= 0 or not exports.fr_core:transfer(src, dir, n) then FR.notify(src, S.notEnough, 'error') return false end
    FR.notify(src, (dir == 'deposit' and S.deposited or S.withdrew):format(n), 'success')
    if dir == 'deposit' then exports.fr_core:dailyProgress(src, 'deposit', 1) end
    return true
end, 2)

FR.callback('bank:balance', function(src) local p = P[src] return p and { cash = p.money, bank = p.bank } end, 4)

-- Cash dropped when killed in freeroam; the killer picks it up.
AddEventHandler('fr:bus:playerDied', function(src, killer)
    local p = P[src]
    if not p or GetPlayerRoutingBucket(src) ~= 0 then return end
    local lost = exports.fr_core:takeCash(src, math.floor(p.money * Config.Bank.deathLoss))
    if lost <= 0 then return end
    FR.notify(src, S.cashLost:format(lost), 'error')
    if killer and P[killer] then
        exports.fr_core:addMoney(killer, lost, 'cash')
        FR.notify(killer, S.cashPicked:format(lost, p.name), 'success')
    end
end)

-- Daily objectives --------------------------------------------------------------------------------
local D = Config.Daily
local BY_ID = {}
for _, o in ipairs(D.pool) do BY_ID[o.id] = o end
local function today(offset) return os.date('%Y-%m-%d', os.time() + (offset or 0) * 86400) end

local function daily(src)
    local p = P[src]
    if not p then return end
    local d = p.extra.daily
    if d and d.day == today() then return d end
    -- New day: login streak, fresh picks, stat snapshot.
    local streak = d and d.day == today(-1) and math.min((d.streak or 0) + 1, D.streak.max) or 1
    local pool = {}
    for _, o in ipairs(D.pool) do pool[#pool + 1] = o.id end
    local picks = {}
    for _ = 1, 3 do picks[#picks + 1] = table.remove(pool, math.random(#pool)) end
    local snap = {}
    for k, v in pairs(p.stats) do snap[k] = v end
    d = { day = today(), streak = streak, picks = picks, snap = snap, custom = {}, done = {} }
    p.extra.daily = d
    local bonus = D.streak.money * streak
    exports.fr_core:addMoney(src, bonus)
    FR.notify(src, S.streak:format(streak, bonus), 'success')
    return d
end

local function progress(p, d, o)
    if o.stat then return (p.stats[o.stat] or 0) - (d.snap[o.stat] or 0) end
    return d.custom[o.custom] or 0
end

local function check(src)
    local p, d = P[src], daily(src)
    if not d then return end
    local all = true
    for _, id in ipairs(d.picks) do
        local o = BY_ID[id]
        if o and not d.done[id] then
            if progress(p, d, o) >= o.n then
                d.done[id] = true
                exports.fr_core:addXP(src, D.reward.xp)
                exports.fr_core:addMoney(src, D.reward.money)
                FR.push(src, 'shard', { title = S.dailyDone, big = o.label, sub = ('+$%s  +%s RP'):format(D.reward.money, D.reward.xp) })
            else
                all = false
            end
        end
    end
    if all and not d.allPaid then
        d.allPaid = true
        exports.fr_core:addXP(src, D.allBonus.xp)
        exports.fr_core:addMoney(src, D.allBonus.money)
        FR.notify(src, S.dailyAll, 'success')
    end
end

exports('dailyProgress', function(src, key, n)
    local d = daily(src)
    if not d then return end
    d.custom[key] = (d.custom[key] or 0) + (n or 1)
    check(src)
end)

AddEventHandler('fr:bus:playerReady', function(src) daily(src) end)
CreateThread(function()
    while true do
        Wait(30000)
        for src in pairs(P) do check(src) end
    end
end)

-- M menu: Daily objectives.
FR.callback('daily:list', function(src)
    local p, d = P[src], daily(src)
    if not d then return nil end
    local items = {}
    for _, id in ipairs(d.picks) do
        local o = BY_ID[id]
        if o then
            local cur = math.min(o.n, progress(p, d, o))
            local right = d.done[id] and '✔' or o.time and ('%s/%s min'):format(cur // 60, o.n // 60) or ('%s/%s'):format(cur, o.n)
            items[#items + 1] = { label = o.label, right = right, desc = ('+$%s, +%s RP'):format(D.reward.money, D.reward.xp) }
        end
    end
    items[#items + 1] = { label = ('Login streak: day %s'):format(d.streak), desc = ('$%s per day, up to %s days'):format(D.streak.money, D.streak.max) }
    return { title = S.dailyTitle, items = items }
end, 2)

-- Bad sport ---------------------------------------------------------------------------------------
local B = Config.BadSport
local function badPoints(p)
    local b = p.extra.bad or { pts = 0, at = os.time() }
    b.pts = math.max(0, b.pts - (os.time() - b.at) / 3600 * B.decayPerHour)
    b.at = os.time()
    p.extra.bad = b
    return b
end

local function applyBad(src)
    local p = P[src]
    if not p then return end
    local bad = badPoints(p).pts >= B.threshold
    if (Player(src).state.badsport == true) ~= bad then
        Player(src).state:set('badsport', bad, true)
        FR.notify(src, bad and S.badSport or S.badSportOff, bad and 'error' or 'success')
    end
end

-- Fired by fr_garage when a player destroys someone else's personal vehicle.
AddEventHandler('fr:bus:pvDestroyed', function(attacker, owner)
    local p = P[attacker]
    if not p or attacker == owner then return end
    badPoints(p).pts = p.extra.bad.pts + B.perVehicle
    applyBad(attacker)
end)

AddEventHandler('fr:bus:playerReady', function(src) applyBad(src) end)
CreateThread(function()
    while true do
        Wait(600000)
        for src in pairs(P) do applyBad(src) end
    end
end)
