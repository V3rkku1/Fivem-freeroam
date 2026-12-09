-- Apartments: ownership (player_houses), buy/sell via the hub, one private routing bucket per owner+house.
local S = Config.Strings
local HOUSES = {}
for _, h in ipairs(Config.Houses) do HOUSES[h.id] = h end
local Owned = {}   -- src -> { [houseId] = true }
local Inst = {}    -- "pid:house" -> { bucket, occ = { [src] = true } }

local function pid(src) return exports.fr_core:getPlayerId(src) end
local function level(src) return (exports.fr_core:getProfile(src) or {}).level or 1 end
local function plain(c) return { x = c.x, y = c.y, z = c.z, w = c.w } end

local function loadOwned(src)
    local id = pid(src)
    if not id then return {} end
    local mine = {}
    for _, r in ipairs(MySQL.query.await('SELECT house_id FROM player_houses WHERE player_id = ?', { id }) or {}) do
        if HOUSES[r.house_id] then mine[r.house_id] = true end
    end
    Owned[src] = mine
    -- Backfill: owners from before garages were bundled get theirs now (no-op when already granted).
    for hid in pairs(mine) do if HOUSES[hid].garage then exports.fr_garage:grantProperty(src, HOUSES[hid].garage) end end
    return mine
end

local function kind(h) return h.office and 'office' or h.biz and 'biz' or 'apt' end
local function countKind(mine, k)
    local n = 0
    for hid in pairs(mine or {}) do if kind(HOUSES[hid]) == k then n = n + 1 end end
    return n
end

local function pushOwned(src)
    local list = {}
    for id in pairs(Owned[src] or {}) do list[#list + 1] = id end
    TriggerClientEvent('fr_housing:owned', src, list)
end

AddEventHandler('fr:bus:playerReady', function(src) loadOwned(src) pushOwned(src) end)
AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    while GlobalState.frDb ~= true do Wait(500) end
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        if exports.fr_core:isLoaded(src) then loadOwned(src) pushOwned(src) end
    end
end)

-- Hub: Dynasty 8 apartment listing.
FR.callback('house:list', function(src)
    local mine = Owned[src] or loadOwned(src)
    local list = {}
    for _, h in ipairs(Config.Houses) do
        list[#list + 1] = { id = h.id, label = h.label, area = h.area, tierLabel = Config.Interiors[h.interior].label,
            price = h.price, sell = math.floor(h.price * Config.SellBack), rank = h.rank or 1, hue = h.hue, owned = mine[h.id] == true,
            kind = kind(h), garage = h.garage ~= nil, heist = Config.Interiors[h.interior].heist == true,
            income = (h.biz or h.office and Config.Office or {}).income, interval = (h.biz or h.office and Config.Office or {}).interval,
            office = h.office == true, full = h.biz == nil and countKind(mine, kind(h)) >= (h.office and Config.MaxOffices or Config.MaxHouses) }
    end
    return { list = list, count = countKind(mine, 'apt'), max = Config.MaxHouses }
end, 2)

FR.callback('house:buy', function(src, d)
    local h = type(d) == 'table' and HOUSES[d.id]
    local id = pid(src)
    if not h or not id then return false end
    local mine = Owned[src] or loadOwned(src)
    if mine[h.id] then FR.notify(src, S.alreadyOwn, 'error') return false end
    if h.office and countKind(mine, 'office') >= Config.MaxOffices then FR.notify(src, S.maxOffices, 'error') return false end
    if kind(h) == 'apt' and countKind(mine, 'apt') >= Config.MaxHouses then FR.notify(src, S.maxHouses, 'error') return false end
    if level(src) < (h.rank or 1) then FR.notify(src, S.needRank:format(h.rank), 'error') return false end
    if not exports.fr_core:removeMoney(src, h.price) then FR.notify(src, S.noMoney, 'error') return false end
    MySQL.insert.await('INSERT INTO player_houses (player_id, house_id) VALUES (?, ?)', { id, h.id })
    mine[h.id] = true
    if h.garage then exports.fr_garage:grantProperty(src, h.garage) end
    pushOwned(src)
    FR.notify(src, S.bought:format(h.label), 'success')
    return true
end, 1)

FR.callback('house:sell', function(src, d)
    local h = type(d) == 'table' and HOUSES[d.id]
    local mine = Owned[src]
    if not h or not mine or not mine[h.id] then return false end
    if Player(src).state.house then return false end
    if h.garage and not exports.fr_garage:revokeProperty(src, h.garage) then FR.notify(src, S.insideGarage, 'error') return false end
    local refund = math.floor(h.price * Config.SellBack)
    MySQL.update.await('DELETE FROM player_houses WHERE player_id = ? AND house_id = ?', { pid(src), h.id })
    mine[h.id] = nil
    exports.fr_core:addMoney(src, refund)
    pushOwned(src)
    FR.notify(src, S.sold:format(h.label, refund), 'success')
    return true
end, 1)

-- Owned apartments as spawn points (outside the door).
FR.callback('house:mine', function(src)
    local list = {}
    for _, h in ipairs(Config.Houses) do
        if (Owned[src] or {})[h.id] then
            list[#list + 1] = { id = h.id, label = h.label, x = h.entrance.x, y = h.entrance.y, z = h.entrance.z }
        end
    end
    return list
end, 2)

-- Owned properties for other resources (fr_world: CEO needs an office). Plain data only.
exports('owned', function(src)
    local list = {}
    for hid in pairs(Owned[src] or {}) do local h = HOUSES[hid] list[#list + 1] = { id = h.id, office = h.office == true, entrance = plain(h.entrance) } end
    return list
end)

exports('entrance', function(src, id)
    local h = HOUSES[id]
    return h and (Owned[src] or {})[id] and plain(h.entrance) or nil
end)

-- Entering / leaving --------------------------------------------------------------------------------
local function leave(src)
    for key, inst in pairs(Inst) do
        if inst.occ[src] then
            inst.occ[src] = nil
            if GetPlayerName(src) then
                exports.fr_core:setBucket(src, 0)
                Player(src).state:set('house', nil, true)
                local e = inst.house.entrance
                SetEntityCoords(GetPlayerPed(src), e.x, e.y, e.z, false, false, false, false)
                SetEntityHeading(GetPlayerPed(src), e.w)
            end
            if not next(inst.occ) then
                exports.fr_core:freeBucket(inst.bucket)
                Inst[key] = nil
            end
            return true
        end
    end
    return false
end

FR.callback('house:enter', function(src, d)
    local h = type(d) == 'table' and HOUSES[d.id]
    if not h or FR.bucket(src) ~= 0 or Player(src).state.garage or Player(src).state.match then return false end
    if not FR.near(src, h.entrance, 6.0) then return false end
    if not (Owned[src] or {})[h.id] then FR.notify(src, S.notOwner, 'error') return false end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= 0 then return false end
    local key = pid(src) .. ':' .. h.id
    local inst = Inst[key]
    if not inst then
        inst = { bucket = exports.fr_core:allocBucket(), occ = {}, house = h }
        Inst[key] = inst
    end
    inst.occ[src] = true
    exports.fr_core:setBucket(src, inst.bucket)
    Player(src).state:set('house', { id = h.id, interior = h.interior, heist = Config.Interiors[h.interior].heist == true }, true)
    return { spot = plain(Config.Interiors[h.interior].spot) }
end, 1)

FR.callback('house:leave', function(src) return leave(src) end, 1)
exports('leave', leave)

local function current(src) local st = Player(src).state.house return st and HOUSES[st.id] end

-- Elevator from the apartment/office down to its garage.
FR.callback('house:toGarage', function(src)
    local h = current(src)
    if not h or not h.garage or not leave(src) then return false end
    return exports.fr_garage:enterOwned(src, h.garage)
end, 1)

-- Office/business safe: income accrues per interval since it was last emptied (or since purchase).
local function safeAmount(src, h)
    local secs = MySQL.scalar.await('SELECT TIMESTAMPDIFF(SECOND, COALESCE(safe_at, purchased_at), NOW()) FROM player_houses WHERE player_id = ? AND house_id = ?', { pid(src), h.id }) or 0
    local o = h.biz or Config.Office
    return math.min(o.cap, (secs // o.interval) * o.income)
end

FR.callback('house:safe', function(src, d)
    local h = current(src)
    if not h or not (h.office or h.biz) then return false end
    local amount = safeAmount(src, h)
    if type(d) ~= 'table' or not d.collect then return amount end
    if amount <= 0 then FR.notify(src, S.safeEmpty, 'error') return false end
    MySQL.update.await('UPDATE player_houses SET safe_at = NOW() WHERE player_id = ? AND house_id = ?', { pid(src), h.id })
    exports.fr_core:addMoney(src, amount)
    FR.notify(src, S.collected:format(amount), 'success')
    return true
end, 1)

AddEventHandler('playerDropped', function()
    local src = source
    leave(src)
    Owned[src] = nil
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, inst in pairs(Inst) do
        for src in pairs(inst.occ) do leave(src) end
    end
end)
