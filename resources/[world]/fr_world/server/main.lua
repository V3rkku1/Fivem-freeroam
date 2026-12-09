-- Stores (24/7, Ammu-Nation, clothing, barber), inventory (snacks, armor), store holdups, bounties, mugger.
-- Menus are built here and opened on the client; every purchase re-checks distance and money.
local S = Config.Strings
local ITEMS = {}
for _, it in ipairs(Config.Items) do ITEMS[it.id] = it end
W = {}   -- shared with the other server files of this resource

local function inFreeroam(src) return FR.bucket(src) == 0 and not Player(src).state.garage and not Player(src).state.house end
W.inFreeroam = inFreeroam
local function money(n) return '$' .. tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end

local function storeAt(src, kind, index)
    local st = Config.Stores[kind]
    local c = st and st.points[FR.int(index, 1, #st.points) or 0]
    if not c or not inFreeroam(src) or not FR.near(src, c, 6.0) then return nil end
    return st, c
end

-- Inventory ---------------------------------------------------------------------------------------
local function inv(src)
    local t = exports.fr_core:getExtra(src, 'inv') or {}
    exports.fr_core:setExtra(src, 'inv', t)
    return t
end

local function itemRow(it, count, data)
    return { label = it.label, right = ('%s · %s/%s'):format(money(it.price), count or 0, it.max), call = 'world:buy', data = data }
end

FR.callback('world:store', function(src, d)
    if type(d) ~= 'table' then return nil end
    local st = storeAt(src, d.kind, d.index)
    if not st then FR.notify(src, S.tooFar, 'error') return nil end
    local mine, items = inv(src), {}
    local base = { kind = d.kind, index = d.index }
    if st.weapons then
        local list, lvl = {}, (exports.fr_core:getProfile(src) or {}).level or 1
        for _, w in ipairs(exports.fr_freeroam:weaponShop(src)) do
            list[#list + 1] = w.owned and { label = w.label, right = S.owned }
                or w.rank > lvl and { label = w.label, right = S.rank:format(w.rank) }
                or { label = w.label, right = money(w.price), call = 'world:weapon', data = { kind = d.kind, index = d.index, name = w.name } }
        end
        items[#items + 1] = { label = S.weapons, items = list }
        items[#items + 1] = { label = S.ammo, desc = S.ammoDesc, right = money(st.ammoPrice), call = 'world:ammo', data = base }
    end
    if st.items then
        local list = {}
        for _, id in ipairs(st.items) do list[#list + 1] = itemRow(ITEMS[id], mine[id], { kind = d.kind, index = d.index, id = id }) end
        if st.weapons then items[#items + 1] = { label = S.armor, items = list } else for _, x in ipairs(list) do items[#items + 1] = x end end
    end
    if st.holdup then items[#items + 1] = { label = S.rob, desc = S.robDesc, call = 'world:holdup', data = base, close = true } end
    return { title = st.label, items = items }
end, 2)

FR.callback('world:buy', function(src, d)
    local it = type(d) == 'table' and ITEMS[d.id]
    local st = it and storeAt(src, d.kind, d.index)
    if not st then return false end
    local ok = false
    for _, id in ipairs(st.items or {}) do if id == it.id then ok = true end end
    local mine = inv(src)
    if not ok then return false end
    if (mine[it.id] or 0) >= it.max then FR.notify(src, S.full:format(it.label), 'error') return false end
    if not exports.fr_core:removeMoney(src, it.price) then FR.notify(src, S.noMoney, 'error') return false end
    mine[it.id] = (mine[it.id] or 0) + 1
    FR.notify(src, S.bought:format(it.label), 'success')
    return true
end, 4)

FR.callback('world:weapon', function(src, d)
    local st = type(d) == 'table' and storeAt(src, d.kind, d.index)
    if not st or not st.weapons then return false end
    local lvl = (exports.fr_core:getProfile(src) or {}).level or 1
    for _, w in ipairs(exports.fr_freeroam:weaponShop(src)) do
        if w.name == d.name and not w.owned and w.rank <= lvl then
            if not exports.fr_core:removeMoney(src, w.price) then FR.notify(src, S.noMoney, 'error') return false end
            local owned = exports.fr_core:getExtra(src, 'weapons') or {}
            owned[#owned + 1] = w.name
            exports.fr_core:setExtra(src, 'weapons', owned)
            FR.giveWeapons(src, { { name = w.name, ammo = w.ammo } }, false)
            FR.notify(src, S.bought:format(w.label), 'success')
            return true
        end
    end
    return false
end, 2)

FR.callback('world:ammo', function(src, d)
    local st = type(d) == 'table' and storeAt(src, d.kind, d.index)
    if not st or not st.ammoPrice then return false end
    if not exports.fr_core:removeMoney(src, st.ammoPrice) then FR.notify(src, S.noMoney, 'error') return false end
    exports.fr_freeroam:refreshLoadout(src)
    return true
end, 1)

FR.callback('world:inventory', function(src)
    local mine, items = inv(src), {}
    for _, it in ipairs(Config.Items) do
        local n = mine[it.id] or 0
        if n > 0 then items[#items + 1] = { label = it.label, right = 'x' .. n, ['local'] = 'world:use', data = { id = it.id } } end
    end
    if #items == 0 then items[1] = { label = S.empty } end
    return { title = S.inventory, items = items }
end, 2)

FR.callback('world:use', function(src, d)
    local it = type(d) == 'table' and ITEMS[d.id]
    local mine = inv(src)
    if not it or (mine[it.id] or 0) <= 0 or FR.bucket(src) ~= 0 then return false end
    mine[it.id] = mine[it.id] - 1
    if it.kind == 'snack' then exports.fr_core:dailyProgress(src, 'snack', 1) end
    return { kind = it.kind, heal = it.heal, armor = it.armor, label = it.label }
end, 2)

-- Store holdups -----------------------------------------------------------------------------------
local Robbed, Robbing = {}, {}   -- "kind:index" -> os.time(); src -> true
local UNARMED = joaat('WEAPON_UNARMED')
FR.callback('world:holdup', function(src, d)
    local st, c = storeAt(src, type(d) == 'table' and d.kind, type(d) == 'table' and d.index)
    if not st or not st.holdup or Robbing[src] then return false end
    if GetSelectedPedWeapon(GetPlayerPed(src)) == UNARMED then FR.notify(src, S.needWeapon, 'error') return false end
    local key, H = d.kind .. ':' .. d.index, Config.Holdup
    if os.time() - (Robbed[key] or 0) < H.cooldown then FR.notify(src, S.robCooldown, 'error') return false end
    Robbed[key], Robbing[src] = os.time(), true
    TriggerEvent('fr:bus:crime', src, H.wanted)
    FR.push(src, 'hud', { title = S.robbing, time = H.time, objective = S.robStay })
    CreateThread(function()
        local untilAt = os.time() + H.time
        local ok = true
        while os.time() < untilAt do
            Wait(500)
            if not GetPlayerName(src) or GetEntityHealth(GetPlayerPed(src)) <= 100 or not FR.near(src, c, H.radius) then ok = false break end
        end
        Robbing[src] = nil
        if not GetPlayerName(src) then return end
        FR.push(src, 'hud', false)
        if not ok then FR.notify(src, S.robFailed, 'error') return end
        local amount = math.random(H.min, H.max)
        exports.fr_core:addMoney(src, amount, 'cash')
        exports.fr_core:addXP(src, 250)
        exports.fr_core:dailyProgress(src, 'holdup', 1)
        FR.notify(src, S.robDone:format(amount), 'success')
    end)
    return true
end, 1)

-- Services: bounties and the mugger ----------------------------------------------------------------
local Bounty, Mug, BountyAt, MugAt = {}, {}, {}, {}   -- target -> {amount, by}; target -> hirer; cooldowns by hirer

local function freeroamPlayers(src, fn)
    local items = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if id ~= src and inFreeroam(id) and exports.fr_core:isLoaded(id) then items[#items + 1] = fn(id, exports.fr_core:getName(id)) end
    end
    if #items == 0 then items[1] = { label = S.noPlayers } end
    return items
end

FR.callback('world:services', function(src)
    local amounts = {}
    for _, a in ipairs(Config.Bounty.amounts) do amounts[#amounts + 1] = { label = money(a), data = { amount = a } } end
    return { title = S.services, items = {
        { label = S.bounty, desc = S.bountyDesc, items = freeroamPlayers(src, function(id, name)
            local list = {}
            for _, a in ipairs(amounts) do list[#list + 1] = { label = a.label, data = { target = id, amount = a.data.amount } } end
            return { label = name, list = list, call = 'world:bounty', close = true }
        end) },
        { label = S.mugger, desc = S.muggerDesc:format(Config.Mugger.fee), right = money(Config.Mugger.fee), items = freeroamPlayers(src, function(id, name)
            return { label = name, call = 'world:mugger', data = { target = id }, close = true }
        end) },
    } }
end, 2)

local function cooldown(src, t, secs)
    local left = secs - (os.time() - (t[src] or 0))
    if left > 0 then FR.notify(src, S.cooldown:format(left), 'error') return true end
end

FR.callback('world:bounty', function(src, d)
    local target, amount = type(d) == 'table' and FR.int(d.target, 1), type(d) == 'table' and FR.int(d.amount, 1)
    local valid = false
    for _, a in ipairs(Config.Bounty.amounts) do if a == amount then valid = true end end
    if not valid or not target or target == src or not inFreeroam(src) or not inFreeroam(target) then return false end
    if Bounty[target] then FR.notify(src, S.bountyActive, 'error') return false end
    if cooldown(src, BountyAt, Config.Bounty.cooldown) then return false end
    if not exports.fr_core:removeMoney(src, amount) then FR.notify(src, S.noMoney, 'error') return false end
    BountyAt[src] = os.time()
    local b = { amount = amount, by = src }
    Bounty[target] = b
    Player(target).state:set('bounty', amount, true)
    local name = exports.fr_core:getName(target)
    for _, id in ipairs(GetPlayers()) do
        if FR.bucket(tonumber(id)) == 0 then FR.notify(tonumber(id), S.bountyOn:format(amount, name), 'warn') end
    end
    FR.notify(target, S.bountyYou:format(amount, Config.Bounty.duration // 60), 'warn')
    SetTimeout(Config.Bounty.duration * 1000, function()
        if Bounty[target] ~= b then return end
        Bounty[target] = nil
        if not GetPlayerName(target) then return end
        Player(target).state:set('bounty', nil, true)
        exports.fr_core:addMoney(target, amount)
        FR.notify(target, S.bountySurvived:format(amount), 'success')
    end)
    return true
end, 1)

AddEventHandler('fr:bus:playerDied', function(src, killer)
    local b = Bounty[src]
    if not b or not killer or killer == src then return end
    Bounty[src] = nil
    Player(src).state:set('bounty', nil, true)
    exports.fr_core:addMoney(killer, b.amount)
    exports.fr_core:dailyProgress(killer, 'bounty', 1)
    FR.push(killer, 'shard', { title = 'BOUNTY CLAIMED', big = money(b.amount), sub = exports.fr_core:getName(src) })
    local msg = S.bountyClaimed:format(exports.fr_core:getName(killer), b.amount, exports.fr_core:getName(src))
    for _, id in ipairs(GetPlayers()) do if FR.bucket(tonumber(id)) == 0 then FR.notify(tonumber(id), msg, 'info') end end
end)

FR.callback('world:mugger', function(src, d)
    local target = type(d) == 'table' and FR.int(d.target, 1)
    if not target or target == src or not inFreeroam(src) or not inFreeroam(target) or Mug[target] then return false end
    if cooldown(src, MugAt, Config.Mugger.cooldown) then return false end
    if not exports.fr_core:removeMoney(src, Config.Mugger.fee) then FR.notify(src, S.noMoney, 'error') return false end
    MugAt[src], Mug[target] = os.time(), src
    TriggerClientEvent('fr_world:mugger', target)
    FR.notify(src, S.muggerSent:format(exports.fr_core:getName(target)), 'info')
    SetTimeout((Config.Mugger.timeout + 10) * 1000, function()
        if Mug[target] == src then Mug[target] = nil; if GetPlayerName(src) then FR.notify(src, S.muggerFailed, 'error') end end
    end)
    return true
end, 1)

-- Reported by the target's client when its mugger reaches or loses it. Only matters to the target itself.
FR.callback('world:mugged', function(src, d)
    local hirer = Mug[src]
    if not hirer then return false end
    Mug[src] = nil
    if type(d) == 'table' and d.failed then
        if GetPlayerName(hirer) then FR.notify(hirer, S.muggerFailed, 'error') end
        return true
    end
    local lost = exports.fr_core:takeCash(src, Config.Mugger.max)
    FR.notify(src, S.mugged:format(lost), 'error')
    if GetPlayerName(hirer) then FR.notify(hirer, S.muggerDone:format(lost, exports.fr_core:getName(src)), 'success') end
    return true
end, 1)

AddEventHandler('playerDropped', function()
    local src = source
    Bounty[src], Mug[src], Robbing[src] = nil, nil, nil
end)
