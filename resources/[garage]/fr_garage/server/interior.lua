-- Garage interiors: one routing bucket per owned garage, cars spawned in bays per floor,
-- walk-in / drive-in, drive-out to the property exit, visitors by access setting.
local S = Config.Strings
local Inst = {}   -- ppid -> { bucket, ppid, owner (player id), prop, floor, cars = { [slot] = veh }, occ = { [src] = true } }


-- Layouts (entry, elevator, bays) placed in-game by admins, saved to data/layouts.json and shared via GlobalState.
-- Skipped: a DB table; one small JSON file is enough and survives restarts.
local RES = GetCurrentResourceName()
local Saved = json.decode(LoadResourceFile(RES, 'data/layouts.json') or '{}') or {}
GlobalState.frLayouts = Saved

function G.interiorName(prop) return prop.interior or Config.Tiers[prop.tier].interior end

-- Bays needed per floor for each interior, and whether any tier using it has floors.
local Need, Floors = {}, {}
for _, p in ipairs(Config.Properties) do
    local t, name = Config.Tiers[p.tier], G.interiorName(p)
    Need[name] = math.max(Need[name] or 0, math.ceil(t.slots / t.floors))
    Floors[name] = Floors[name] or t.floors > 1
end

local function v4(t) return t and vector4(t.x, t.y, t.z, t.w or 0.0) end
local function layout(name)
    local c, s = Config.Interiors[name] or {}, Saved[name] or {}
    local bays = {}
    for i, b in ipairs(s.bays or {}) do bays[i] = v4(b) end
    local entry = v4(s.entry) or c.entry
    return { entry = entry, elevator = s.elevator and vector3(s.elevator.x, s.elevator.y, s.elevator.z) or c.elevator,
        bays = bays, anchor = c.anchor }
end
local function ready(name) local l = layout(name) return l.entry ~= nil and #l.bays >= (Need[name] or 0) end

local function interior(inst) return layout(G.interiorName(inst.prop)) end

local function clearCars(inst)
    for slot, veh in pairs(inst.cars) do FR.deleteEntity(veh) inst.cars[slot] = nil end
end

local function spawnFloor(inst, src)
    clearCars(inst)
    local bays = interior(inst).bays
    local first = (inst.floor - 1) * #bays
    local rows = MySQL.query.await("SELECT * FROM owned_vehicles WHERE garage_id = ? AND status = 'stored' AND slot BETWEEN ? AND ?",
        { inst.ppid, first + 1, first + #bays }) or {}
    for _, r in ipairs(rows) do
        local bay = bays[r.slot - first]
        local veh = bay and FR.spawnVehicle(src, r.model, bay, bay.w, inst.bucket, json.decode(r.props))
        if veh then
            Entity(veh).state:set('fr:vid', r.id, true)
            inst.cars[r.slot] = veh
        end
    end
end

local function anyOccupant(inst) for src in pairs(inst.occ) do return src end end

function G.refreshInstance(ppid)
    local inst = Inst[ppid]
    local src = inst and anyOccupant(inst)
    if src then spawnFloor(inst, src) end
end

local function close(inst)
    clearCars(inst)
    exports.fr_core:freeBucket(inst.bucket)
    Inst[inst.ppid] = nil
end

local function canVisit(src, pp)
    local pid = G.pid(src)
    if pp.player_id == pid then return true end
    if pp.access == 'all' then return true end
    local owner = exports.fr_core:getSource(pp.player_id)
    return pp.access == 'party' and owner ~= nil and exports.fr_gamemodes:sameParty(src, owner)
end

local function setState(src, inst)
    local tier = Config.Tiers[inst.prop.tier]
    Player(src).state:set('garage', inst and {
        ppid = inst.ppid, prop = inst.prop.id, floor = inst.floor, floors = tier.floors,
        interior = G.interiorName(inst.prop), owner = G.pid(src) == inst.owner,
        need = Need[G.interiorName(inst.prop)], hasElevator = Floors[G.interiorName(inst.prop)],
    } or nil, true)
end

local function enter(src, pp, drive)
    local prop = G.PROPS[pp.property_id]
    local isOwner = pp.player_id == G.pid(src)
    local setup = not ready(G.interiorName(prop))
    if setup and not FR.isAdmin(src) then FR.notify(src, S.notSetUp, 'error') return false end
    if setup then drive = false end
    local slot
    if drive then
        local a, ped = G.Active[src], GetPlayerPed(src)
        if not isOwner or not a or GetVehiclePedIsIn(ped, false) ~= a.veh or GetPedInVehicleSeat(a.veh, -1) ~= ped then return false end
        local row = MySQL.single.await('SELECT garage_id, slot FROM owned_vehicles WHERE id = ?', { a.id })
        if row.garage_id == pp.id then slot = row.slot else slot = G.freeSlot(pp.id, prop.id) end
        if not slot then FR.notify(src, S.garageFull, 'error') return false end
        MySQL.update.await('UPDATE owned_vehicles SET garage_id = ?, slot = ? WHERE id = ?', { pp.id, slot, a.id })
        G.storeActive(src)
    end

    local inst = Inst[pp.id]
    local bays = layout(G.interiorName(prop)).bays
    if not inst then
        inst = { bucket = exports.fr_core:allocBucket(), ppid = pp.id, owner = pp.player_id, prop = prop,
            floor = slot and #bays > 0 and math.ceil(slot / #bays) or 1, cars = {}, occ = {} }
        Inst[pp.id] = inst
        spawnFloor(inst, src)
    elseif drive then
        spawnFloor(inst, src)
    end
    inst.occ[src] = true
    exports.fr_core:setBucket(src, inst.bucket)
    setState(src, inst)

    local veh = slot and inst.cars[slot]
    local c = interior(inst).entry or vector4(interior(inst).anchor.x, interior(inst).anchor.y, interior(inst).anchor.z, 0.0)
    if setup then TriggerClientEvent('fr_garage:setup', src) end
    if veh then
        local bay = bays[(slot - 1) % #bays + 1]
        SetEntityCoords(GetPlayerPed(src), bay.x, bay.y, bay.z + 1.0, false, false, false, false)
        TriggerClientEvent('fr:warp', src, NetworkGetNetworkIdFromEntity(veh))
    else
        SetEntityCoords(GetPlayerPed(src), c.x, c.y, c.z, false, false, false, false)
        SetEntityHeading(GetPlayerPed(src), c.w)
    end
    return true
end

local function leave(src, outside)
    for _, inst in pairs(Inst) do
        if inst.occ[src] then
            inst.occ[src] = nil
            if GetPlayerName(src) then
                exports.fr_core:setBucket(src, 0)
                Player(src).state:set('garage', nil, true)
                if outside then SetEntityCoords(GetPlayerPed(src), outside.x, outside.y, outside.z, false, false, false, false) end
            end
            if not next(inst.occ) then close(inst) end
            return inst
        end
    end
end

-- Entrance: own garage first, otherwise garages of this property the player may visit.
FR.callback('garage:enter', function(src, d)
    if type(d) ~= 'table' or not G.PROPS[d.property] or FR.bucket(src) ~= 0 or Player(src).state.garage then return false end
    local prop = G.PROPS[d.property]
    if not FR.near(src, prop.entrance, 12.0) then return false end
    local pid = G.pid(src)
    if d.ppid then
        local pp = MySQL.single.await('SELECT * FROM player_properties WHERE id = ? AND property_id = ?', { FR.int(d.ppid, 1) or 0, prop.id })
        return pp ~= nil and canVisit(src, pp) and enter(src, pp, d.drive == true and pp.player_id == pid)
    end
    local all = MySQL.query.await('SELECT * FROM player_properties WHERE property_id = ?', { prop.id }) or {}
    local items = {}
    for _, pp in ipairs(all) do
        if pp.player_id == pid then return enter(src, pp, d.drive == true) end
    end
    for _, pp in ipairs(all) do
        local owner = exports.fr_core:getSource(pp.player_id)
        if owner and canVisit(src, pp) then
            items[#items + 1] = { label = exports.fr_core:getName(owner), call = 'garage:enter', data = { property = prop.id, ppid = pp.id }, close = true }
        end
    end
    if #items == 0 then
        if prop.bundled then FR.notify(src, S.bundledOnly, 'error') return false end
        -- Not mine: offer it right here instead of sending the player to the hub.
        local t = Config.Tiers[prop.tier]
        return { title = prop.label, items = {
            { label = S.forSaleInfo:format(t.label, prop.area), desc = S.forSaleDesc:format(t.slots) },
            { label = S.buyFor:format(tostring(G.price(prop)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')), call = 'garage:buyProperty', data = { id = prop.id }, close = true },
        } }
    end
    return { title = S.pickGarage, items = items }
end, 1)

FR.callback('garage:leave', function(src, d)
    local drive = type(d) == 'table' and d.drive == true
    local inst
    for _, i in pairs(Inst) do if i.occ[src] then inst = i end end
    if not inst then return false end
    if not drive then
        leave(src, inst.prop.entrance)
        return true
    end
    -- Drive out: only the owner, only in one of this garage's cars, as driver.
    local ped = GetPlayerPed(src)
    local veh = GetVehiclePedIsIn(ped, false)
    if G.pid(src) ~= inst.owner or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then return false end
    local slot
    for s, v in pairs(inst.cars) do if v == veh then slot = s end end
    if not slot then return false end
    local row = MySQL.single.await('SELECT * FROM owned_vehicles WHERE id = ?', { Entity(veh).state['fr:vid'] })
    FR.deleteEntity(veh)
    inst.cars[slot] = nil
    local exit = inst.prop.exit
    leave(src, exit)
    local _, net = G.spawnOwned(src, row, exit)
    if net then TriggerClientEvent('fr:warp', src, net) end
    return true
end, 1)

FR.callback('garage:floor', function(src, d)
    local floor = type(d) == 'table' and FR.int(d.floor, 1)
    for _, inst in pairs(Inst) do
        if inst.occ[src] and floor and floor <= Config.Tiers[inst.prop.tier].floors and FR.near(src, interior(inst).elevator or interior(inst).entry, 6.0) then
            inst.floor = floor
            spawnFloor(inst, src)
            for occ in pairs(inst.occ) do setState(occ, inst) end
            return true
        end
    end
    return false
end, 1)

-- Admin layout setup: the client places entry, elevator and bays with a freecam and sends them here.
local function pt(t, w)
    if type(t) ~= 'table' or type(t.x) ~= 'number' or type(t.y) ~= 'number' or type(t.z) ~= 'number' then return nil end
    return { x = t.x, y = t.y, z = t.z, w = w and (tonumber(t.w) or 0.0) or nil }
end

FR.callback('garage:setup', function(src)
    if not FR.isAdmin(src) or not Player(src).state.garage then return false end
    TriggerClientEvent('fr_garage:setup', src)
    return true
end, 1)

FR.callback('garage:saveLayout', function(src, d)
    if not FR.isAdmin(src) or type(d) ~= 'table' or type(d.bays) ~= 'table' then return false end
    local inst
    for _, i in pairs(Inst) do if i.occ[src] then inst = i end end
    if not inst then return false end
    local name = G.interiorName(inst.prop)
    local l = { entry = pt(d.entry, true), elevator = Floors[name] and pt(d.elevator) or nil, bays = {} }
    for i = 1, Need[name] do l.bays[i] = pt(d.bays[i], true) end
    if not l.entry or #l.bays ~= Need[name] or (Floors[name] and not l.elevator) then return false end
    Saved[name] = l
    SaveResourceFile(RES, 'data/layouts.json', json.encode(Saved), -1)
    GlobalState.frLayouts = Saved
    for _, i in pairs(Inst) do
        if G.interiorName(i.prop) == name and anyOccupant(i) then spawnFloor(i, anyOccupant(i)) end
    end
    FR.notify(src, S.setupSaved, 'success')
    return true
end, 1)

-- For fr_housing: give/take the garage that comes with an apartment or office, and enter it from inside.
exports('grantProperty', function(src, propertyId)
    local pid, p = G.pid(src), PROPS[propertyId]
    if not pid or not p then return false end
    local hasAny = #G.garages(pid) > 0
    MySQL.insert.await('INSERT IGNORE INTO player_properties (player_id, property_id, is_default) VALUES (?, ?, ?)', { pid, p.id, hasAny and 0 or 1 })
    G.pushOwned(src)
    return true
end)

exports('revokeProperty', function(src, propertyId)
    local pid = G.pid(src)
    local pp = pid and MySQL.single.await('SELECT * FROM player_properties WHERE player_id = ? AND property_id = ?', { pid, propertyId })
    if not pp then return true end
    if Inst[pp.id] then return false end
    local cars = MySQL.query.await('SELECT id FROM owned_vehicles WHERE garage_id = ?', { pp.id }) or {}
    MySQL.update.await('UPDATE owned_vehicles SET garage_id = NULL, slot = NULL WHERE garage_id = ?', { pp.id })
    MySQL.update.await('DELETE FROM player_properties WHERE id = ?', { pp.id })
    if pp.is_default == 1 then
        MySQL.update.await('UPDATE player_properties SET is_default = 1 WHERE player_id = ? ORDER BY id LIMIT 1', { pid })
    end
    -- Re-park the cars elsewhere when there is room; the rest stay listed in the hub without a bay.
    for _, c in ipairs(cars) do
        local ppid, slot = G.findSpace(pid)
        if not ppid then break end
        MySQL.update.await('UPDATE owned_vehicles SET garage_id = ?, slot = ? WHERE id = ?', { ppid, slot, c.id })
    end
    G.pushOwned(src)
    return true
end)

exports('enterOwned', function(src, propertyId)
    local pid = G.pid(src)
    local pp = pid and MySQL.single.await('SELECT * FROM player_properties WHERE player_id = ? AND property_id = ?', { pid, propertyId })
    return pp ~= nil and FR.bucket(src) == 0 and not Player(src).state.garage and enter(src, pp, false)
end)

AddEventHandler('playerDropped', function() leave(source) end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, inst in pairs(Inst) do clearCars(inst) end
end)
