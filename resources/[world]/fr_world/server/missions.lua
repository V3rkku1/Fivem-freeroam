-- Mission engine (server): contact missions, CEO organization + VIP work, special cargo, heist lite.
-- The server picks the steps and pays out; the client (client/missions.lua) runs them.
-- shortcut: the client reports "done"; the server only checks the minimum time and the final position. Move step checks server-side if cheating shows up.
local S = Config.Strings
local function money(n) return '$' .. tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end
local function level(src) return (exports.fr_core:getProfile(src) or {}).level or 1 end
local Active = {}   -- src -> { steps, at, min, pay }

local function reward(src, cash, xp)
    cash = math.floor(cash * W.mult())   -- weekly bonus (server/extras.lua)
    exports.fr_core:setExtra(src, 'missionsDone', (exports.fr_core:getExtra(src, 'missionsDone') or 0) + 1)
    exports.fr_core:addMoney(src, cash)
    exports.fr_core:addXP(src, xp or 0)
    exports.fr_core:dailyProgress(src, 'mission', 1)
    FR.notify(src, S.mPassed:format(money(cash):sub(2)), 'success')
end

local function start(src, title, steps, pay)
    if Active[src] then FR.notify(src, S.mBusy, 'error') return false end
    if Player(src).state.house then exports.fr_housing:leave(src) end
    if not W.inFreeroam(src) then return false end
    local min = 10
    for _, s in ipairs(steps) do min = min + (s.secs or 0) end
    Active[src] = { steps = steps, at = os.time(), min = min, pay = pay }
    TriggerClientEvent('fr_world:mission', src, { title = title, steps = steps, time = Config.MissionTime })
    return true
end

FR.callback('mission:done', function(src)
    local m = Active[src]
    if not m or os.time() - m.at < m.min then return false end
    local last = m.steps[#m.steps]
    if last.c and not FR.near(src, last.c, 40.0, true) then return false end
    Active[src] = nil
    m.pay(src)
    return true
end, 1)

FR.callback('mission:fail', function(src) Active[src] = nil return true end, 1)

-- Contact missions (phone > Contacts) -----------------------------------------------------------------
FR.callback('mission:list', function(src, d)
    local ct = type(d) == 'table' and Config.Contacts[d.contact]
    if not ct then return nil end
    local items, lvl = {}, level(src)
    for i, m in ipairs(ct.missions) do
        items[#items + 1] = { label = m.label, desc = m.desc, right = m.rank > lvl and S.mRank:format(m.rank) or money(m.cash),
            call = 'mission:contact', data = { contact = d.contact, i = i }, close = true }
    end
    return { title = ct.label, items = items }
end, 2)

FR.callback('mission:contact', function(src, d)
    local ct = type(d) == 'table' and Config.Contacts[d.contact]
    local m = ct and ct.missions[FR.int(d.i, 1, #ct.missions) or 0]
    if not m then return false end
    if level(src) < m.rank then FR.notify(src, S.mRank:format(m.rank), 'error') return false end
    return start(src, m.label, m.steps, function(id) reward(id, m.cash, m.xp) end)
end, 1)

-- CEO organization ----------------------------------------------------------------------------------
local Orgs, Invites, MemberOf = {}, {}, {}   -- boss -> { name, members = { [src] = true }, vipAt }; target -> boss; src -> boss

local function office(src)
    local ok, list = pcall(function() return exports.fr_housing:owned(src) end)
    for _, h in ipairs(ok and list or {}) do if h.office then return h end end
end
local function orgOf(src) return MemberOf[src] end

-- Associate wage: the server pays members (not the CEO) every wageEvery seconds.
CreateThread(function()
    while true do
        Wait(Config.Org.wageEvery * 1000)
        for boss, o in pairs(Orgs) do
            for id in pairs(o.members) do
                if id ~= boss and GetPlayerName(id) then
                    exports.fr_core:addMoney(id, Config.Org.wage)
                    FR.notify(id, S.orgWage:format(money(Config.Org.wage):sub(2)), 'success')
                end
            end
        end
    end
end)
local function setOrg(src, boss)
    MemberOf[src] = boss
    if not GetPlayerName(src) then return end
    Player(src).state:set('org', boss and { boss = boss, name = Orgs[boss].name, ceo = boss == src } or nil, true)
end
local function disband(boss)
    local o = Orgs[boss]
    if not o then return end
    for id in pairs(o.members) do setOrg(id, nil) if GetPlayerName(id) then FR.notify(id, S.orgGone:format(o.name), 'info') end end
    Orgs[boss] = nil
end
local function leaveOrg(src)
    local boss = orgOf(src)
    if not boss then return end
    if boss == src then return disband(src) end
    Orgs[boss].members[src] = nil
    setOrg(src, nil)
end

-- Associates get a share of every job the organization finishes.
local function payOrg(boss, cash, xp)
    reward(boss, cash, xp)
    local o = Orgs[boss]
    for id in pairs(o and o.members or {}) do
        if id ~= boss and GetPlayerName(id) then
            local cut = math.floor(cash * Config.Org.share)
            exports.fr_core:addMoney(id, cut)
            exports.fr_core:addXP(id, xp // 2)
            FR.notify(id, S.orgPay:format(money(cut):sub(2)), 'success')
        end
    end
end

local function shuffled(list, n)
    local pool, out = { table.unpack(list) }, {}
    for _ = 1, math.min(n, #pool) do out[#out + 1] = table.remove(pool, math.random(#pool)) end
    return out
end

FR.callback('org:menu', function(src)
    local boss = orgOf(src)
    if not boss then
        return { title = S.org, items = { { label = S.orgRegister, desc = S.orgRegisterDesc, input = S.orgName, call = 'org:register', close = true } } }
    end
    local o, members = Orgs[boss], {}
    for id in pairs(o.members) do members[#members + 1] = { label = exports.fr_core:getName(id) or ('#' .. id), right = id == boss and 'CEO' or '' } end
    local items = { { label = S.orgMembers, right = ('%s/%s'):format(#members, Config.Org.maxMembers + 1), items = members } }
    if boss == src then
        local hire = {}
        for _, id in ipairs(GetPlayers()) do
            id = tonumber(id)
            if id ~= src and not orgOf(id) and W.inFreeroam(id) then hire[#hire + 1] = { label = exports.fr_core:getName(id) or ('#' .. id), call = 'org:invite', data = { target = id } } end
        end
        if #hire == 0 then hire[1] = { label = S.noPlayers } end
        items[#items + 1] = { label = S.orgInvite, items = hire }
        local vip = {}
        for id, v in pairs(Config.VIP) do
            if v.label then vip[#vip + 1] = { label = v.label, desc = v.desc, right = money(v.cash), call = 'org:vip', data = { id = id }, close = true } end
        end
        items[#items + 1] = { label = S.orgVip, items = vip }
        local stock, C = exports.fr_core:getExtra(src, 'cargo') or 0, Config.Cargo
        items[#items + 1] = { label = S.orgCargo, right = ('%s/%s'):format(stock, C.cap), items = {
            { label = S.cargoStock:format(stock, C.cap) },
            { label = S.cargoSource, call = 'org:cargo', data = {}, close = true },
            { label = S.cargoSell, desc = S.cargoSellDesc:format(money(C.price):sub(2)), right = money(stock * C.price), call = 'org:cargo', data = { sell = true }, close = true },
        } }
        items[#items + 1] = { label = S.orgDisband, call = 'org:leave', close = true }
    else
        items[#items + 1] = { label = S.orgLeave, call = 'org:leave', close = true }
    end
    return { title = o.name, items = items }
end, 2)

FR.callback('org:register', function(src, d)
    if orgOf(src) then return false end
    if not office(src) then FR.notify(src, S.orgNeedOffice, 'error') return false end
    local name = FR.str(type(d) == 'table' and d.text, 24)
    if not name or name == '' then name = (exports.fr_core:getName(src) or 'CEO') .. ' Org' end
    Orgs[src] = { name = name, members = { [src] = true }, vipAt = 0 }
    setOrg(src, src)
    FR.notify(src, S.orgCreated:format(name), 'success')
    return true
end, 1)

FR.callback('org:invite', function(src, d)
    local o, target = Orgs[src], type(d) == 'table' and tonumber(d.target)
    if not o or not target or not GetPlayerName(target) or orgOf(target) then return false end
    local n = 0
    for _ in pairs(o.members) do n = n + 1 end
    if n > Config.Org.maxMembers then FR.notify(src, S.orgFull, 'error') return false end
    Invites[target] = src
    TriggerClientEvent('fr_ui:open', target, 'menu', { title = S.org, items = {
        { label = S.orgJoin:format(o.name), desc = S.orgInvite2:format(exports.fr_core:getName(src) or '', o.name), call = 'org:accept', data = { boss = src }, close = true } } })
    FR.notify(src, S.orgInvited:format(exports.fr_core:getName(target) or ''), 'info')
    return true
end, 2)

FR.callback('org:accept', function(src, d)
    local boss = type(d) == 'table' and tonumber(d.boss)
    local o = boss and Orgs[boss]
    if not o or Invites[src] ~= boss or orgOf(src) then return false end
    Invites[src] = nil
    o.members[src] = true
    setOrg(src, boss)
    for id in pairs(o.members) do FR.notify(id, S.orgJoined:format(exports.fr_core:getName(src) or '', o.name), 'success') end
    return true
end, 1)

FR.callback('org:leave', function(src) leaveOrg(src) return true end, 1)

FR.callback('org:vip', function(src, d)
    local o, v = Orgs[src], type(d) == 'table' and Config.VIP[d.id]
    if not o or not v or not v.label then FR.notify(src, S.orgNotBoss, 'error') return false end
    local wait = o.vipAt + Config.Org.vipCooldown - os.time()
    if wait > 0 then FR.notify(src, S.vipCooldown:format(wait), 'error') return false end
    local steps = {}
    for i, c in ipairs(shuffled(Config.VIP.points, v.targets)) do
        steps[#steps + 1] = v.n and { t = 'kill', c = c, n = v.n, label = ('%s %s/%s'):format(S.mTarget, i, v.targets) }
            or { t = 'collect', c = c, label = ('%s %s/%s'):format(S.mPackage, i, v.targets) }
    end
    if not start(src, v.label, steps, function(id) payOrg(id, v.cash, v.xp) end) then return false end
    o.vipAt = os.time()
    return true
end, 1)

FR.callback('org:cargo', function(src, d)
    local C, h = Config.Cargo, Orgs[src] and office(src)
    if not h then FR.notify(src, Orgs[src] and S.orgNeedOffice or S.orgNotBoss, 'error') return false end
    local stock = exports.fr_core:getExtra(src, 'cargo') or 0
    if type(d) == 'table' and d.sell then
        if stock <= 0 then FR.notify(src, S.cargoEmpty, 'error') return false end
        local e = h.entrance
        return start(src, S.cargoSell, {
            { t = 'car', c = e, model = C.van, label = S.cargoVan },
            { t = 'go', c = C.buyers[math.random(#C.buyers)], veh = true, label = S.cargoDrop },
        }, function(id)
            local n = exports.fr_core:getExtra(id, 'cargo') or 0
            exports.fr_core:setExtra(id, 'cargo', 0)
            payOrg(id, n * C.price, C.xp * n)
        end)
    end
    if stock >= C.cap then FR.notify(src, S.cargoFull, 'error') return false end
    return start(src, S.cargoSource, {
        { t = 'collect', c = C.pickups[math.random(#C.pickups)], label = S.cargoPickup },
        { t = 'go', c = vector3(h.entrance.x, h.entrance.y, h.entrance.z), label = S.cargoBack },
    }, function(id)
        local n = math.min(C.cap, (exports.fr_core:getExtra(id, 'cargo') or 0) + 1)
        exports.fr_core:setExtra(id, 'cargo', n)
        exports.fr_core:addXP(id, C.xp)
        FR.notify(id, S.cargoStock:format(n, C.cap), 'success')
    end)
end, 1)

-- Heist lite: the planning board lives in heist apartments (state.house.heist). Progress: extra.heist.
FR.callback('heist:menu', function(src)
    local st, H = Player(src).state.house, Config.Heist
    if not st or not st.heist then return nil end
    local done, items = exports.fr_core:getExtra(src, 'heist') or 0, {}
    for i, s in ipairs(H.setups) do
        items[#items + 1] = { label = s.label, right = i <= done and '✓' or i == done + 1 and money(H.setupCash) or '🔒',
            call = i == done + 1 and 'heist:start' or nil, close = i == done + 1 }
    end
    local ready = done >= #H.setups
    items[#items + 1] = { label = S.heistFinale, right = ready and money(H.cash) or '🔒', call = ready and 'heist:start' or nil, close = ready }
    return { title = H.label, items = items }
end, 2)

FR.callback('heist:start', function(src)
    local st, H = Player(src).state.house, Config.Heist
    if not st or not st.heist then return false end
    local done = exports.fr_core:getExtra(src, 'heist') or 0
    local setup = H.setups[done + 1]
    if setup then
        return start(src, setup.label, setup.steps, function(id)
            local n = (exports.fr_core:getExtra(id, 'heist') or 0) + 1
            exports.fr_core:setExtra(id, 'heist', n)
            exports.fr_core:addMoney(id, H.setupCash)
            FR.notify(id, S.heistDone:format(n, #H.setups), 'success')
        end)
    end
    return start(src, H.label, H.finale.steps, function(id)
        exports.fr_core:setExtra(id, 'heist', 0)
        reward(id, H.cash, H.xp)
        TriggerClientEvent('fr_ui:push', id, 'shard', { title = S.heistPaid:format(money(H.cash):sub(2)) })
    end)
end, 1)

AddEventHandler('playerDropped', function()
    local src = source
    Active[src], Invites[src] = nil, nil
    leaveOrg(src)
end)
