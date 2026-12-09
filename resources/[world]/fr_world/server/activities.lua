-- Wanted levels, phone contacts (Lester, Merryweather, bank), crate drops, Simeon exports, gang attacks.
local S = Config.Strings
local function money(n) return tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end
local function freeroamAll(fn) for _, id in ipairs(GetPlayers()) do id = tonumber(id) if W.inFreeroam(id) then fn(id) end end end

-- Crimes from any resource: TriggerEvent('fr:bus:crime', src, stars).
AddEventHandler('fr:bus:crime', function(src, stars)
    if Config.Cops.enabled and FR.bucket(src) == 0 then TriggerClientEvent('fr_world:wanted', src, stars) end
end)

FR.callback('world:lester', function(src, d)
    if type(d) ~= 'table' or not d.wanted then FR.notify(src, S.notWanted, 'error') return false end
    if not exports.fr_core:removeMoney(src, Config.Cops.lesterFee) then FR.notify(src, S.noMoney, 'error') return false end
    TriggerClientEvent('fr_world:clearWanted', src)
    FR.notify(src, S.lesterDone, 'success')
    return true
end, 1)

FR.callback('world:ammoDrop', function(src)
    if not W.inFreeroam(src) then return false end
    if not exports.fr_core:removeMoney(src, Config.Merryweather.ammoFee) then FR.notify(src, S.noMoney, 'error') return false end
    exports.fr_freeroam:refreshLoadout(src)
    FR.notify(src, S.ammoDropped, 'success')
    return true
end, 1)

FR.callback('world:bankApp', function(src)
    local b = exports.fr_core:getProfile(src)
    if not b then return nil end
    return { title = S.mazeBank, items = { { label = S.cash, right = '$' .. money(b.cash) }, { label = S.bank, right = '$' .. money(b.bank) } } }
end, 2)

-- Crate drops ---------------------------------------------------------------------------------------
CreateThread(function()
    local C = Config.Crates
    Wait(C.first * 1000)
    while true do
        local c = C.points[math.random(#C.points)]
        local drop = { x = c.x, y = c.y, z = c.z, id = os.time() }
        GlobalState.frCrate = drop
        freeroamAll(function(id) FR.notify(id, S.crateLanded, 'warn') end)
        local untilAt = os.time() + C.timeout
        while GlobalState.frCrate and GlobalState.frCrate.id == drop.id and os.time() < untilAt do Wait(5000) end
        if GlobalState.frCrate and GlobalState.frCrate.id == drop.id then GlobalState.frCrate = nil end
        Wait(C.every * 1000)
    end
end)

FR.callback('world:crate', function(src)
    local c = GlobalState.frCrate
    if not c or not W.inFreeroam(src) or not FR.near(src, c, 4.0, true) then return false end
    GlobalState.frCrate = nil
    local cash = math.random(Config.Crates.cash[1], Config.Crates.cash[2])
    exports.fr_core:addMoney(src, cash, 'cash')
    exports.fr_core:addXP(src, Config.Crates.xp)
    FR.notify(src, S.crateGot:format(money(cash)), 'success')
    local name = exports.fr_core:getName(src)
    freeroamAll(function(id) if id ~= src then FR.notify(id, S.crateTaken:format(name), 'info') end end)
    return true
end, 1)

-- Simeon exports -------------------------------------------------------------------------------------
CreateThread(function()
    while true do
        local car = Config.Simeon.cars[math.random(#Config.Simeon.cars)]
        GlobalState.frSimeon = { model = car.model, label = car.label, reward = car.reward }
        Wait(Config.Simeon.every * 1000)
    end
end)

FR.callback('world:simeonInfo', function()
    local r = GlobalState.frSimeon
    return { title = S.simeon, items = { { label = r and S.simeonWants:format(r.label, money(r.reward)) or S.simeonNone, ['local'] = 'world:simeonGps', close = true } } }
end, 2)

FR.callback('world:simeon', function(src)
    local r, ped = GlobalState.frSimeon, GetPlayerPed(src)
    local veh = GetVehiclePedIsIn(ped, false)
    if not r or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped or not W.inFreeroam(src) then return false end
    if not FR.near(src, Config.Simeon.dropoff, 10.0) then return false end
    local st = Entity(veh).state
    if GetEntityModel(veh) ~= joaat(r.model) or st['fr:spawned'] or st['fr:vid'] then FR.notify(src, S.simeonWrong, 'error') return false end
    TaskLeaveVehicle(ped, veh, 0)
    SetTimeout(2500, function() FR.deleteEntity(veh) end)
    exports.fr_core:addMoney(src, r.reward)
    exports.fr_core:addXP(src, 750)
    FR.notify(src, S.simeonDone:format(money(r.reward), r.label), 'success')
    -- Next request right away so the same car cannot be delivered twice.
    local car = Config.Simeon.cars[math.random(#Config.Simeon.cars)]
    GlobalState.frSimeon = { model = car.model, label = car.label, reward = car.reward }
    return true
end, 1)

-- Gang attacks: the first player in starts it and their client runs the gang (network-owned peds).
local Gang = {}   -- index -> { host, at, done }
FR.callback('world:gangStart', function(src, i)
    local g = Config.GangAttacks.points[FR.int(i, 1, #Config.GangAttacks.points) or 0]
    local cur = g and Gang[i]
    if not g or not W.inFreeroam(src) or not FR.near(src, g.c, Config.GangAttacks.radius) then return false end
    if cur and (not cur.done and os.time() - cur.at < Config.GangAttacks.timeout or os.time() - cur.at < Config.GangAttacks.cooldown) then return false end
    Gang[i] = { host = src, at = os.time() }
    freeroamAll(function(id) if FR.near(id, g.c, 400.0) then FR.notify(id, S.gangStart:format(g.label), 'warn') end end)
    return true
end, 1)

FR.callback('world:gangDone', function(src, i)
    local g, cur = Config.GangAttacks.points[FR.int(i, 1, #Config.GangAttacks.points) or 0], Gang[i]
    if not g or not cur or cur.host ~= src or cur.done or os.time() - cur.at < 20 then return false end
    cur.done = true
    local G = Config.GangAttacks
    freeroamAll(function(id)
        if FR.near(id, g.c, G.radius * 2) then
            exports.fr_core:addMoney(id, G.cash)
            exports.fr_core:addXP(id, G.xp)
            FR.notify(id, S.gangDone:format(money(G.cash)), 'success')
        end
    end)
    return true
end, 1)
