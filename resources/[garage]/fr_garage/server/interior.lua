-- Garage interiors: one routing bucket per owned garage, cars spawned in bays per floor,
-- walk-in / drive-in, drive-out to the property exit, visitors by access setting.
local S = Config.Strings
local Inst = {}   -- ppid -> { bucket, ppid, owner (player id), prop, floor, cars = { [slot] = veh }, occ = { [src] = true } }

local function interior(inst) return Config.Interiors[Config.Tiers[inst.prop.tier].interior] end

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
        local veh = FR.spawnVehicle(src, r.model, bay, bay.w, inst.bucket, json.decode(r.props))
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
        interior = tier.interior, owner = G.pid(src) == inst.owner,
    } or nil, true)
end

local function enter(src, pp, drive)
    local prop = G.PROPS[pp.property_id]
    local isOwner = pp.player_id == G.pid(src)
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
    local bays = Config.Interiors[Config.Tiers[prop.tier].interior].bays
    if not inst then
        inst = { bucket = exports.fr_core:allocBucket(), ppid = pp.id, owner = pp.player_id, prop = prop,
            floor = slot and math.ceil(slot / #bays) or 1, cars = {}, occ = {} }
        Inst[pp.id] = inst
        spawnFloor(inst, src)
    elseif drive then
        spawnFloor(inst, src)
    end
    inst.occ[src] = true
    exports.fr_core:setBucket(src, inst.bucket)
    setState(src, inst)

    local veh = slot and inst.cars[slot]
    local c = interior(inst).entry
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
    if #items == 0 then FR.notify(src, S.notOwner, 'error') return false end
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
        if inst.occ[src] and floor and floor <= Config.Tiers[inst.prop.tier].floors and FR.near(src, interior(inst).elevator or interior(inst).entry, 4.0) then
            inst.floor = floor
            spawnFloor(inst, src)
            for occ in pairs(inst.occ) do setState(occ, inst) end
            return true
        end
    end
    return false
end, 1)

AddEventHandler('playerDropped', function() leave(source) end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, inst in pairs(Inst) do clearCars(inst) end
end)
