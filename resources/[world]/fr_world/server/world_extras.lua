-- Extras (batch A of FEATURES.md ideas): weekly bonus, Discord log/reports, armored trucks, ATM hacks, hidden packages,
-- time trial, Pegasus rentals, abilities (off radar, bull shark), quick snack/armor keys, awards, rank titles.
-- Skipped: per-feature resources; these share one file because each is a few dozen lines.
local S = Config.Strings
local function money(n) return tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end
local function freeroamAll(fn) for _, id in ipairs(GetPlayers()) do id = tonumber(id) if W.inFreeroam(id) then fn(id) end end end
local function pay(src, cash, xp, to)
    cash = math.floor(cash * W.mult())
    if cash > 0 then exports.fr_core:addMoney(src, cash, to) end
    exports.fr_core:addXP(src, xp or 0)
    return cash
end

-- Weekly bonus --------------------------------------------------------------------------------------
function W.mult() return math.max(1, Config.Bonus.mult or 1) end
GlobalState.frBonus = W.mult() > 1 and Config.Bonus.mult or nil
AddEventHandler('fr:bus:playerReady', function(src)
    if W.mult() > 1 then SetTimeout(8000, function() FR.notify(src, Config.Bonus.label, 'info') end) end
end)

-- Discord webhook (convar fr_webhook) ------------------------------------------------------------------
local function log(text)
    local url = GetConvar(Config.WebhookConvar, '')
    if url == '' then return end
    PerformHttpRequest(url, function() end, 'POST', json.encode({ content = tostring(text):sub(1, 1900) }), { ['Content-Type'] = 'application/json' })
end
W.log = log
exports('log', log)

FR.callback('world:report', function(src, d)
    local target = type(d) == 'table' and tonumber(d.target)
    local reason = FR.str(type(d) == 'table' and d.text, 200)
    if not target or not GetPlayerName(target) or not reason or reason == '' then return false end
    local msg = S.reportAdmin:format(exports.fr_core:getName(src) or src, ('%s (#%s)'):format(exports.fr_core:getName(target) or '', target), reason)
    for _, id in ipairs(GetPlayers()) do if FR.isAdmin(tonumber(id)) then FR.notify(tonumber(id), msg, 'warn') end end
    log(msg)
    FR.notify(src, S.reportSent, 'success')
    return true
end, 0.2)

-- Server-timed "stay here" (truck, ATM). done/fail run once.
local Busy = {}
local function hold(src, c, r, secs, title, objective, done, fail)
    Busy[src] = true
    FR.push(src, 'hud', { title = title, time = secs, objective = objective })
    CreateThread(function()
        local untilAt, ok = os.time() + secs, true
        while os.time() < untilAt do
            Wait(500)
            if not GetPlayerName(src) or GetEntityHealth(GetPlayerPed(src)) <= 100 or not FR.near(src, c, r) then ok = false break end
        end
        Busy[src] = nil
        if not GetPlayerName(src) then return end
        FR.push(src, 'hud', false)
        if ok then done() else fail() end
    end)
end

-- Armored trucks -------------------------------------------------------------------------------------
CreateThread(function()
    local T = Config.Trucks
    Wait(T.first * 1000)
    while true do
        local c = T.points[math.random(#T.points)]
        local id = os.time()
        GlobalState.frTruck = { x = c.x, y = c.y, z = c.z, w = c.w, id = id }
        freeroamAll(function(p) FR.notify(p, S.truckSpotted, 'warn') end)
        local untilAt = os.time() + T.timeout
        while GlobalState.frTruck and GlobalState.frTruck.id == id and os.time() < untilAt do Wait(5000) end
        if GlobalState.frTruck and GlobalState.frTruck.id == id and not GlobalState.frTruck.busy then GlobalState.frTruck = nil end
        Wait(T.every * 1000)
    end
end)

FR.callback('world:truck', function(src)
    local t, T = GlobalState.frTruck, Config.Trucks
    if not t or t.busy or Busy[src] or not W.inFreeroam(src) or not FR.near(src, t, 6.0) then return false end
    GlobalState.frTruck = { x = t.x, y = t.y, z = t.z, w = t.w, id = t.id, busy = src }
    TriggerEvent('fr:bus:crime', src, T.stars)
    hold(src, t, 7.0, T.hold, S.truckCrack, S.truckStay, function()
        GlobalState.frTruck = nil
        local cash = pay(src, math.random(T.cash[1], T.cash[2]), T.xp, 'cash')
        FR.notify(src, S.truckGot:format(money(cash)), 'success')
        local name = exports.fr_core:getName(src)
        freeroamAll(function(p) if p ~= src then FR.notify(p, S.truckTaken:format(name), 'info') end end)
    end, function()
        local cur = GlobalState.frTruck
        if cur and cur.id == t.id then GlobalState.frTruck = { x = t.x, y = t.y, z = t.z, w = t.w, id = t.id } end
        FR.notify(src, S.truckFailed, 'error')
    end)
    return true
end, 1)

-- ATM hacks: the client sends where its ATM is; the server keeps the player there and limits by cooldown.
local AtmAt = {}
FR.callback('world:atmHack', function(src, c)
    local A = Config.AtmHack
    if type(c) ~= 'table' or type(c.x) ~= 'number' or type(c.y) ~= 'number' or type(c.z) ~= 'number' then return false end
    if Busy[src] or not W.inFreeroam(src) or not FR.near(src, c, 3.0) then return false end
    local wait = (AtmAt[src] or 0) + A.cooldown - os.time()
    if wait > 0 then FR.notify(src, S.cooldown:format(wait), 'error') return false end
    AtmAt[src] = os.time()
    TriggerEvent('fr:bus:crime', src, A.stars)
    hold(src, vector3(c.x, c.y, c.z), 3.0, A.secs, S.atmHacking, S.robStay, function()
        local cash = pay(src, math.random(A.cash[1], A.cash[2]), 300, 'cash')
        FR.notify(src, S.atmGot:format(money(cash)), 'success')
    end, function() FR.notify(src, S.atmFailed, 'error') end)
    return true
end, 1)

-- Hidden packages --------------------------------------------------------------------------------------
local function found(src)
    local f = exports.fr_core:getExtra(src, 'packages') or {}
    exports.fr_core:setExtra(src, 'packages', f)
    return f
end
FR.callback('world:packages', function(src)
    local list = {}
    for k in pairs(found(src)) do list[#list + 1] = tonumber(k) end
    return list
end, 1)
FR.callback('world:package', function(src, i)
    local P = Config.Packages
    i = FR.int(i, 1, #P.points)
    local f = i and found(src)
    if not i or f[tostring(i)] or not FR.near(src, P.points[i], 4.0) then return false end
    f[tostring(i)] = true
    local n = 0
    for _ in pairs(f) do n = n + 1 end
    exports.fr_core:setExtra(src, 'packagesFound', n)
    local cash = pay(src, P.cash, P.xp)
    FR.notify(src, S.packageGot:format(n, #P.points, money(cash)), 'success')
    if n == #P.points then
        exports.fr_core:addMoney(src, P.bonus)
        FR.push(src, 'shard', { title = S.packageAll:format(money(P.bonus)) })
    end
    return true
end, 2)

-- Time trial: timed on the server between start and finish.
local Trial = {}
FR.callback('world:trialStart', function(src)
    local T = Config.TimeTrial
    if not W.inFreeroam(src) or GetVehiclePedIsIn(GetPlayerPed(src), false) == 0 or not FR.near(src, T.start, 8.0) then return false end
    Trial[src] = GetGameTimer()
    return true
end, 1)
FR.callback('world:trialEnd', function(src)
    local T, at = Config.TimeTrial, Trial[src]
    if not at or not FR.near(src, T.finish, 12.0) then return false end
    Trial[src] = nil
    local secs = (GetGameTimer() - at) / 1000
    if secs < T.par * 0.3 then return false end   -- impossible time: teleport
    local shown = ('%.1f'):format(secs)
    if secs > T.par then FR.notify(src, S.trialSlow:format(shown, T.par), 'error') return true end
    local cash = pay(src, T.cash, T.xp)
    FR.notify(src, S.trialDone:format(shown, T.par, money(cash)), 'success')
    exports.fr_core:dailyProgress(src, 'mission', 1)
    return true
end, 1)
FR.callback('world:trialCancel', function(src) Trial[src] = nil return true end, 1)

-- Pegasus rentals: one at a time, deleted when you rent the next or leave.
local Rented = {}
FR.callback('world:pegasus', function(src, d)
    local v = Config.Pegasus[FR.int(type(d) == 'table' and d.i, 1, #Config.Pegasus) or 0]
    if not v or not W.inFreeroam(src) then return false end
    if not exports.fr_core:removeMoney(src, v.price) then FR.notify(src, S.noMoney, 'error') return false end
    if Rented[src] then FR.deleteEntity(Rented[src]) end
    local ped = GetPlayerPed(src)
    local pos, h = GetEntityCoords(ped), GetEntityHeading(ped)
    local fwd = vector3(-math.sin(math.rad(h)), math.cos(math.rad(h)), 0.0) * (v.air and 25.0 or 8.0)
    Rented[src] = FR.spawnVehicle(src, v.model, pos + fwd + vector3(0.0, 0.0, 1.0), h, 0)
    FR.notify(src, S.pegasusSent:format(v.label), 'success')
    W.log(('%s rented %s'):format(exports.fr_core:getName(src) or src, v.label))
    return true
end, 1)

-- Abilities: state bags read by every client (blips) and by the owner (damage modifiers).
FR.callback('world:ability', function(src, d)
    local kind = type(d) == 'table' and d.kind
    local a = Config.Abilities[kind]
    if not a or not W.inFreeroam(src) then return false end
    local st = Player(src).state
    if st[kind] then return false end
    if not exports.fr_core:removeMoney(src, a.price) then FR.notify(src, S.noMoney, 'error') return false end
    st:set(kind, true, true)
    FR.notify(src, S.abilityOn:format(kind == 'offRadar' and S.offRadar or S.bullShark, a.secs), 'success')
    SetTimeout(a.secs * 1000, function()
        if not GetPlayerName(src) then return end
        Player(src).state:set(kind, nil, true)
        FR.notify(src, S.abilityOff:format(kind == 'offRadar' and S.offRadar or S.bullShark), 'info')
    end)
    return true
end, 1)

-- Quick use (J = best snack, K = best armor) ---------------------------------------------------------------
FR.callback('world:quickUse', function(src, kind)
    if kind ~= 'snack' and kind ~= 'armor' or FR.bucket(src) ~= 0 then return false end
    local inv = exports.fr_core:getExtra(src, 'inv') or {}
    local best
    for _, it in ipairs(Config.Items) do
        if it.kind == kind and (inv[it.id] or 0) > 0 and (not best or (it.heal or it.armor) > (best.heal or best.armor)) then best = it end
    end
    if not best then FR.notify(src, S.snackNone, 'error') return false end
    inv[best.id] = inv[best.id] - 1
    exports.fr_core:setExtra(src, 'inv', inv)
    if kind == 'snack' then exports.fr_core:dailyProgress(src, 'snack', 1) end
    return { kind = best.kind, heal = best.heal, armor = best.armor, label = best.label }
end, 2)

-- Awards and rank titles (checked every minute) -----------------------------------------------------
local function progress(src, a)
    if a.stat then return (exports.fr_core:getStats(src) or {})[a.stat] or 0 end
    return exports.fr_core:getExtra(src, a.extra) or 0
end
local function titleFor(level)
    local t
    for _, x in ipairs(Config.Titles) do if level >= x.rank then t = x.label end end
    return t
end
CreateThread(function()
    while true do
        Wait(60000)
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            local prof = exports.fr_core:getProfile(src)
            if prof then
                local got = exports.fr_core:getExtra(src, 'awards') or {}
                for _, a in ipairs(Config.Awards) do
                    if not got[a.id] and progress(src, a) >= a.n then
                        got[a.id] = true
                        exports.fr_core:setExtra(src, 'awards', got)
                        if a.cash > 0 then exports.fr_core:addMoney(src, a.cash) end
                        exports.fr_core:addXP(src, a.xp)
                        FR.push(src, 'shard', { title = S.awardGot:format(a.label), sub = a.desc })
                    end
                end
                local title = titleFor(prof.level or 1)
                if Player(src).state.title ~= title then Player(src).state:set('title', title, true) end
            end
        end
    end
end)

FR.callback('world:awards', function(src)
    local got, items = exports.fr_core:getExtra(src, 'awards') or {}, {}
    for _, a in ipairs(Config.Awards) do
        items[#items + 1] = { label = a.label, desc = a.desc, right = got[a.id] and ('✔ ' .. S.awardDone) or ('%s/%s'):format(math.min(progress(src, a), a.n), a.n) }
    end
    return { title = S.awards, items = items }
end, 2)

AddEventHandler('playerDropped', function()
    local src = source
    Trial[src], Busy[src], AtmAt[src] = nil, nil, nil
    if Rented[src] then FR.deleteEntity(Rented[src]) Rented[src] = nil end
end)
