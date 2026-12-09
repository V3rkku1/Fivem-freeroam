-- Garage data: properties (Dynasty 8), owned vehicle listing, bay management, dealer purchases, test drives.
G = { Active = {} }        -- shared across this resource's server files; Active: src -> { id, veh, net, label }
local S = Config.Strings
local PROPS, DEALER, CATEGORY = {}, {}, {}
for _, p in ipairs(Config.Properties) do PROPS[p.id] = p end
for _, c in ipairs(Config.Dealer.categories) do CATEGORY[c.id] = c.label end
for _, v in ipairs(Config.Dealer.vehicles) do DEALER[v.model] = v end
G.PROPS, G.DEALER = PROPS, DEALER

function G.pid(src) return exports.fr_core:getPlayerId(src) end
function G.price(p) return math.floor(Config.Tiers[p.tier].basePrice * p.mult) end
function G.tier(propertyId) return Config.Tiers[PROPS[propertyId].tier] end
function G.inFreeroam(src) return FR.bucket(src) == 0 and not Player(src).state.garage end
function G.label(row) return row.label or (DEALER[row.model] and DEALER[row.model].label) or row.model end

function G.vehicle(src, id)
    id = FR.int(id, 1)
    local pid = G.pid(src)
    return id and pid and MySQL.single.await('SELECT * FROM owned_vehicles WHERE id = ? AND owner = ?', { id, pid })
end

function G.garages(pid)
    return MySQL.query.await('SELECT id, property_id, is_default, access FROM player_properties WHERE player_id = ? ORDER BY is_default DESC, id', { pid }) or {}
end

-- Client blips: which garages are mine (green) vs for sale.
function G.pushOwned(src)
    local pid, ids = G.pid(src), {}
    for _, g in ipairs(pid and G.garages(pid) or {}) do ids[#ids + 1] = g.property_id end
    TriggerClientEvent('fr_garage:owned', src, ids)
end
AddEventHandler('fr:bus:playerReady', function(src) G.pushOwned(src) end)

function G.ownedGarage(src, ppid)
    ppid = FR.int(ppid, 1)
    return ppid and MySQL.single.await('SELECT * FROM player_properties WHERE id = ? AND player_id = ?', { ppid, G.pid(src) })
end

-- Garages bought from Dynasty 8 (apartment/office garages do not count toward MaxGarages).
function G.boughtCount(list)
    local n = 0
    for _, g in ipairs(list) do if PROPS[g.property_id] and not PROPS[g.property_id].bundled then n = n + 1 end end
    return n
end

function G.freeSlot(ppid, propertyId)
    local used = {}
    for _, r in ipairs(MySQL.query.await('SELECT slot FROM owned_vehicles WHERE garage_id = ?', { ppid }) or {}) do used[r.slot] = true end
    for i = 1, G.tier(propertyId).slots do if not used[i] then return i end end
end

-- First free bay, default garage first.
function G.findSpace(pid)
    for _, g in ipairs(G.garages(pid)) do
        local slot = G.freeSlot(g.id, g.property_id)
        if slot then return g.id, slot end
    end
end

-- Lazily complete insurance claims whose wait is over.
function G.settleClaims(pid)
    MySQL.update.await([[UPDATE owned_vehicles SET status = 'stored', claim_ready_at = NULL, claim_paid = 0, destroyed_by = NULL
        WHERE owner = ? AND status = 'claiming' AND claim_ready_at <= NOW()]], { pid })
end

local PLATE_CHARS = 'ABCDEFGHJKLMNPRSTUVWXYZ0123456789'
function G.newPlate()
    while true do
        local t = {}
        for i = 1, 8 do local n = math.random(#PLATE_CHARS) t[i] = PLATE_CHARS:sub(n, n) end
        local plate = table.concat(t)
        if not MySQL.scalar.await('SELECT 1 FROM owned_vehicles WHERE plate = ?', { plate }) then return plate end
    end
end

function G.insertVehicle(pid, model, ppid, slot, color)
    local props = { plate = G.newPlate(), colors = color and { color, color, 0, 0 } or nil }
    return MySQL.insert.await('INSERT INTO owned_vehicles (owner, model, plate, props, garage_id, slot) VALUES (?, ?, ?, ?, ?, ?)',
        { pid, model, props.plate, json.encode(props), ppid, slot })
end

-- Keep the properties table in step with config.
CreateThread(function()
    while GlobalState.frDb ~= true do Wait(500) end
    for _, p in ipairs(Config.Properties) do
        MySQL.insert.await('INSERT INTO properties (id, label, tier, price) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE label = VALUES(label), tier = VALUES(tier), price = VALUES(price)',
            { p.id, p.label, p.tier, G.price(p) })
    end
    for _, id in ipairs(GetPlayers()) do G.pushOwned(tonumber(id)) end   -- resource restart
end)

-- Listing ---------------------------------------------------------------------------------------
FR.callback('garage:list', function(src)
    local pid = G.pid(src)
    if not pid then return nil end
    G.settleClaims(pid)
    local garages, byId = {}, {}
    for _, g in ipairs(G.garages(pid)) do
        local p = PROPS[g.property_id]
        if p then
            byId[g.id] = p.label
            garages[#garages + 1] = { id = g.id, label = p.label, slots = Config.Tiers[p.tier].slots, isDefault = g.is_default == 1 }
        end
    end
    local vehicles = {}
    for _, r in ipairs(MySQL.query.await('SELECT id, model, label, plate, garage_id, slot, status, favorite, claim_paid FROM owned_vehicles WHERE owner = ?', { pid }) or {}) do
        local d = DEALER[r.model]
        vehicles[#vehicles + 1] = {
            id = r.id, model = r.model, label = G.label(r), plate = r.plate, garage = r.garage_id, garageLabel = byId[r.garage_id],
            slot = r.slot, status = r.status, favorite = r.favorite == 1, claimPaid = r.claim_paid == 1,
            class = d and CATEGORY[d.category] or S.other,
        }
    end
    return { vehicles = vehicles, garages = garages,
        fees = { claim = Config.Insurance.fee, instant = Config.Insurance.instantFee, impound = Config.Impound.fee, mechanic = Config.Mechanic.fee } }
end, 2)

FR.callback('garage:favorite', function(src, d)
    local v = type(d) == 'table' and G.vehicle(src, d.id)
    if not v then return false end
    MySQL.update.await('UPDATE owned_vehicles SET favorite = ? WHERE id = ?', { d.on == true and 1 or 0, v.id })
    return true
end, 4)

FR.callback('garage:rename', function(src, d)
    local v = type(d) == 'table' and G.vehicle(src, d.id)
    local label = v and FR.str(d.label, 64)
    if not label then return false end
    label = label:gsub('[<>"\'%c]', ''):match('^%s*(.-)%s*$'):sub(1, 24)
    MySQL.update.await('UPDATE owned_vehicles SET label = ? WHERE id = ?', { label ~= '' and label or nil, v.id })
    return true
end, 2)

-- Move a car to a bay; swaps with whatever is there.
FR.callback('garage:move', function(src, d)
    local v = type(d) == 'table' and G.vehicle(src, d.id)
    local g = v and G.ownedGarage(src, d.garage)
    local slot = g and FR.int(d.slot, 1, G.tier(g.property_id).slots)
    if not slot or (v.garage_id == g.id and v.slot == slot) then return false end
    local other = MySQL.single.await('SELECT id FROM owned_vehicles WHERE garage_id = ? AND slot = ?', { g.id, slot })
    if other and not v.slot then return false end
    local q = { { query = 'UPDATE owned_vehicles SET garage_id = NULL, slot = NULL WHERE id = ?', values = { v.id } } }
    if other then q[#q + 1] = { query = 'UPDATE owned_vehicles SET garage_id = ?, slot = ? WHERE id = ?', values = { v.garage_id, v.slot, other.id } } end
    q[#q + 1] = { query = 'UPDATE owned_vehicles SET garage_id = ?, slot = ? WHERE id = ?', values = { g.id, slot, v.id } }
    if not MySQL.transaction.await(q) then return false end
    G.refreshInstance(g.id)
    if v.garage_id and v.garage_id ~= g.id then G.refreshInstance(v.garage_id) end
    return true
end, 2)

-- Dynasty 8 -------------------------------------------------------------------------------------
FR.callback('garage:properties', function(src)
    local pid = G.pid(src)
    if not pid then return nil end
    local owned = {}
    local mine = G.garages(pid)
    for _, g in ipairs(mine) do owned[g.property_id] = { ppid = g.id, isDefault = g.is_default == 1, access = g.access } end
    local list = {}
    for _, p in ipairs(Config.Properties) do
        local t = Config.Tiers[p.tier]
        if not p.bundled or owned[p.id] then
            list[#list + 1] = { id = p.id, label = p.label, area = p.area, tierLabel = t.label, slots = t.slots, price = G.price(p), owned = owned[p.id], bundled = p.bundled == true }
        end
    end
    table.sort(list, function(a, b) return (a.owned and 1 or 0) > (b.owned and 1 or 0) end)
    return { list = list, count = G.boughtCount(mine), max = Config.MaxGarages }
end, 2)

FR.callback('garage:buyProperty', function(src, d)
    local p = type(d) == 'table' and PROPS[d.id]
    local pid = G.pid(src)
    if not p or not pid or p.bundled then return false end
    local mine = G.garages(pid)
    if G.boughtCount(mine) >= Config.MaxGarages then FR.notify(src, S.maxGarages, 'error') return false end
    for _, g in ipairs(mine) do if g.property_id == p.id then FR.notify(src, S.owned, 'error') return false end end
    if not exports.fr_core:removeMoney(src, G.price(p)) then FR.notify(src, S.noMoney, 'error') return false end
    MySQL.insert.await('INSERT INTO player_properties (player_id, property_id, is_default) VALUES (?, ?, ?)', { pid, p.id, #mine == 0 and 1 or 0 })
    FR.notify(src, S.bought:format(p.label), 'success')
    G.pushOwned(src)
    return true
end, 1)

FR.callback('garage:setDefault', function(src, d)
    local g = type(d) == 'table' and G.ownedGarage(src, d.ppid)
    if not g then return false end
    MySQL.transaction.await({
        { query = 'UPDATE player_properties SET is_default = 0 WHERE player_id = ?', values = { g.player_id } },
        { query = 'UPDATE player_properties SET is_default = 1 WHERE id = ?', values = { g.id } },
    })
    return true
end, 2)

local ACCESS = { owner = true, party = true, all = true }
FR.callback('garage:setAccess', function(src, d)
    local g = type(d) == 'table' and G.ownedGarage(src, d.ppid)
    if not g or not ACCESS[d.access] then return false end
    MySQL.update.await('UPDATE player_properties SET access = ? WHERE id = ?', { d.access, g.id })
    return true
end, 2)

-- Dealer ----------------------------------------------------------------------------------------
local COLORS = {}
for _, c in ipairs(Config.Dealer.colors) do COLORS[c.id] = true end

FR.callback('garage:buy', function(src, d)
    local item = type(d) == 'table' and DEALER[d.model]
    local pid = G.pid(src)
    if not item or not pid then return false end
    local color = COLORS[d.color] and d.color or nil
    if #G.garages(pid) == 0 then FR.notify(src, S.noGarage, 'error') return false end
    if exports.fr_core:getMoney(src) < item.price then FR.notify(src, S.noMoney, 'error') return false end

    local ppid, slot = G.findSpace(pid)
    local replaced
    if not ppid then
        local old = d.replace and G.vehicle(src, d.replace)
        if not old or old.status ~= 'stored' or not old.slot then
            local list = {}
            for _, r in ipairs(MySQL.query.await("SELECT v.id, v.model, v.label, p.property_id FROM owned_vehicles v JOIN player_properties p ON p.id = v.garage_id WHERE v.owner = ? AND v.status = 'stored'", { pid }) or {}) do
                list[#list + 1] = { id = r.id, label = G.label(r), garage = PROPS[r.property_id] and PROPS[r.property_id].label or '' }
            end
            return { replace = list }
        end
        ppid, slot, replaced = old.garage_id, old.slot, old.id
    end
    if not exports.fr_core:removeMoney(src, item.price) then return false end
    if replaced then MySQL.update.await('DELETE FROM owned_vehicles WHERE id = ?', { replaced }) end
    G.insertVehicle(pid, item.model, ppid, slot, color)
    G.refreshInstance(ppid)
    local g = MySQL.single.await('SELECT property_id FROM player_properties WHERE id = ?', { ppid })
    FR.notify(src, S.vehicleBought:format(item.label, PROPS[g.property_id].label), 'success')
    return { ok = true }
end, 1)

-- Test drive in a private bucket, then back to where the player stood.
local Testing, TestAt = {}, {}
local function endTest(src)
    local t = Testing[src]
    if not t then return end
    Testing[src] = nil
    FR.deleteEntity(t.veh)
    exports.fr_core:freeBucket(t.bucket)
    if not GetPlayerName(src) then return end
    exports.fr_core:setBucket(src, 0)
    SetEntityCoords(GetPlayerPed(src), t.prev.x, t.prev.y, t.prev.z, false, false, false, false)
    FR.push(src, 'hud', false)
    FR.notify(src, S.testOver, 'info')
end

FR.callback('garage:testdrive', function(src, d)
    local item = type(d) == 'table' and DEALER[d.model]
    local cfg = Config.Dealer.testDrive
    if not item or Testing[src] or not G.inFreeroam(src) or os.time() - (TestAt[src] or 0) < cfg.cooldown then return false end
    TestAt[src] = os.time()
    local bucket = exports.fr_core:allocBucket()
    local t = { bucket = bucket, prev = FR.coords(src) }
    Testing[src] = t
    exports.fr_core:setBucket(src, bucket)
    SetEntityCoords(GetPlayerPed(src), cfg.start.x, cfg.start.y, cfg.start.z, false, false, false, false)
    local veh, net = FR.spawnVehicle(src, item.model, cfg.start, cfg.start.w, bucket)
    if not veh then endTest(src) return false end
    t.veh = veh
    TriggerClientEvent('fr:warp', src, net)
    FR.push(src, 'hud', { title = S.testDrive, time = cfg.time, objective = item.label })
    SetTimeout(cfg.time * 1000, function() if Testing[src] == t then endTest(src) end end)
    return true
end, 1)

AddEventHandler('playerDropped', function() endTest(source) end)

-- Admin -----------------------------------------------------------------------------------------
FR.callback('admin:vehicle', function(src, d)
    if not FR.isAdmin(src) or type(d) ~= 'table' then return false end
    local model = FR.str(d.model, 32)
    if not model or not model:match('^[%w_]+$') then return false end
    if d.action == 'spawn' then
        local ped = GetPlayerPed(src)
        local veh, net = FR.spawnVehicle(src, model, GetEntityCoords(ped), GetEntityHeading(ped), FR.bucket(src))
        if veh then TriggerClientEvent('fr:warp', src, net) end
        return veh ~= nil
    elseif d.action == 'give' then
        local target = FR.int(d.target, 1)
        local pid = target and G.pid(target)
        local ppid, slot = pid and G.findSpace(pid)
        if not ppid then FR.notify(src, S.garageFull, 'error') return false end
        G.insertVehicle(pid, model, ppid, slot)
        G.refreshInstance(ppid)
        FR.notify(target, S.vehicleBought:format(model, ''), 'success')
        return true
    end
    return false
end, 2)

-- For gamemodes (racing with owned cars).
exports('raceVehicles', function(src)
    local pid, list = G.pid(src), {}
    for _, r in ipairs(pid and MySQL.query.await("SELECT id, model, label FROM owned_vehicles WHERE owner = ? AND status IN ('stored', 'out')", { pid }) or {}) do
        list[#list + 1] = { id = r.id, label = G.label(r) }
    end
    return list
end)

exports('raceVehicle', function(src, id)
    local v = G.vehicle(src, id)
    if not v or (v.status ~= 'stored' and v.status ~= 'out') then return nil end
    return { model = v.model, props = json.decode(v.props) }
end)
