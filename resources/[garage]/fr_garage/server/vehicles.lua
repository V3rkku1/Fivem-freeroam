-- Personal vehicles in the world: one active per player, remote lock, mechanic delivery,
-- insurance (destroyed / claims), impound (abandoned / seized). Spawns are server-side only.
local S = Config.Strings
local Active = G.Active
local LastHit, MechanicAt = {}, {}

local function setStatus(id, status) MySQL.update.await('UPDATE owned_vehicles SET status = ? WHERE id = ?', { status, id }) end

-- Store the active vehicle back in its garage (deletes the entity).
function G.storeActive(src)
    local a = Active[src]
    if not a then return end
    Active[src] = nil
    FR.deleteEntity(a.veh)
    MySQL.update.await("UPDATE owned_vehicles SET status = 'stored' WHERE id = ? AND status = 'out'", { a.id })
    TriggerClientEvent('fr_garage:active', src, nil)
end

-- Spawn an owned vehicle row in bucket 0 and make it the player's active personal vehicle.
function G.spawnOwned(src, row, c)
    G.storeActive(src)
    local veh, net = FR.spawnVehicle(src, row.model, c, c.w, 0, json.decode(row.props))
    if not veh then return nil end
    local st = Entity(veh).state
    st:set('fr:owner', src, true)
    st:set('fr:vid', row.id, true)
    Active[src] = { id = row.id, veh = veh, net = net, label = G.label(row), farSince = nil }
    setStatus(row.id, 'out')
    TriggerClientEvent('fr_garage:active', src, net, row.id, G.label(row))
    return veh, net
end

local function impound(src, a, reason)
    Active[src] = nil
    FR.deleteEntity(a.veh)
    setStatus(a.id, 'impounded')
    MySQL.insert('INSERT INTO impound (vehicle_id, reason, fee) VALUES (?, ?, ?)', { a.id, reason, Config.Impound.fee })
    TriggerClientEvent('fr_garage:active', src, nil)
    FR.notify(src, S.impounded:format(a.label, S['reason_' .. reason] or reason), 'warn')
end

local function destroyed(src, a)
    Active[src] = nil
    local hit, payer = LastHit[a.veh], nil
    if hit and hit.src ~= src and os.time() - hit.at <= 15 then TriggerEvent('fr:bus:pvDestroyed', hit.src, src) end
    if hit and hit.src ~= src and os.time() - hit.at <= 15 and GetPlayerName(hit.src)
        and exports.fr_core:removeMoney(hit.src, Config.Insurance.fee) then
        payer = hit.src
    end
    MySQL.update.await("UPDATE owned_vehicles SET status = 'destroyed', destroyed_by = ?, claim_paid = ? WHERE id = ?",
        { payer and G.pid(payer), payer and 1 or 0, a.id })
    TriggerClientEvent('fr_garage:active', src, nil)
    if payer then
        local victimName, payerName = exports.fr_core:getName(src), exports.fr_core:getName(payer)
        FR.notify(src, S.destroyedBy:format(a.label, payerName), 'warn')
        FR.notify(payer, S.youPaid:format(Config.Insurance.fee, victimName), 'warn')
    else
        FR.notify(src, S.destroyed:format(a.label), 'warn')
    end
    local veh = a.veh
    SetTimeout(15000, function() FR.deleteEntity(veh) LastHit[veh] = nil end)
end

-- Who last damaged a personal vehicle (for the insurance payer).
AddEventHandler('weaponDamageEvent', function(sender, ev)
    for _, id in ipairs(ev.hitGlobalIds or { ev.hitGlobalId }) do
        local ent = NetworkGetEntityFromNetworkId(id)
        if ent ~= 0 and Entity(ent).state['fr:vid'] then LastHit[ent] = { src = sender, at = os.time() } end
    end
end)
AddEventHandler('explosionEvent', function(sender, ev)
    local pos = vector3(ev.posX, ev.posY, ev.posZ)
    for _, a in pairs(Active) do
        if DoesEntityExist(a.veh) and #(GetEntityCoords(a.veh) - pos) < 12.0 then LastHit[a.veh] = { src = sender, at = os.time() } end
    end
end)

-- Watcher: destroyed, despawned, abandoned; also feeds the owner's map blip.
CreateThread(function()
    while true do
        Wait(2000)
        for src, a in pairs(Active) do
            if not DoesEntityExist(a.veh) then
                impound(src, a, 'abandoned')
            elseif GetVehicleEngineHealth(a.veh) <= -3999.0 or GetEntityHealth(a.veh) <= 0 then
                destroyed(src, a)
            elseif FR.bucket(src) == 0 then
                local pos = GetEntityCoords(a.veh)
                if #(FR.coords(src) - pos) > Config.AbandonDistance then
                    a.farSince = a.farSince or os.time()
                    if os.time() - a.farSince > Config.AbandonTime then impound(src, a, 'abandoned') end
                else
                    a.farSince = nil
                end
                if Active[src] then TriggerClientEvent('fr_garage:pvpos', src, pos) end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    G.storeActive(src)
    MechanicAt[src] = nil
end)

-- Remote actions: lock is server-authoritative; the rest are client effects on the owner's car.
FR.callback('garage:remote', function(src, d)
    local a = Active[src]
    if not a or type(d) ~= 'table' or d.action ~= 'lock' or not DoesEntityExist(a.veh) then return false end
    local locked = GetVehicleDoorLockStatus(a.veh) == 2
    SetVehicleDoorsLocked(a.veh, locked and 1 or 2)
    FR.notify(src, locked and S.unlocked or S.locked, 'info')
    return true
end, 2)

FR.callback('garage:return', function(src)
    if not Active[src] then return false end
    G.storeActive(src)
    FR.notify(src, S.returned, 'success')
    return true
end, 1)

-- Mechanic: NPC drives the car to a road node near the player.
FR.callback('garage:mechanic', function(src, d)
    local v = type(d) == 'table' and G.vehicle(src, d.id)
    if not v or not G.inFreeroam(src) then return false end
    G.settleClaims(v.owner)
    v = G.vehicle(src, v.id)
    if v.status ~= 'stored' then FR.notify(src, S.notStored, 'error') return false end
    local left = Config.Mechanic.cooldown - (os.time() - (MechanicAt[src] or 0))
    if left > 0 then FR.notify(src, S.mechanicCooldown:format(left), 'error') return false end
    local node = FR.awaitClient(src, 'roadNode', Config.Mechanic.distance)
    if type(node) ~= 'table' or type(node.x) ~= 'number' or type(node.y) ~= 'number' or type(node.z) ~= 'number'
        or not FR.near(src, node, 400.0) then return false end
    if not exports.fr_core:removeMoney(src, Config.Mechanic.fee) then FR.notify(src, S.noMoney, 'error') return false end
    MechanicAt[src] = os.time()
    setStatus(v.id, 'out')
    FR.notify(src, S.mechanicOnWay:format(G.label(v)), 'info')
    SetTimeout(Config.Mechanic.delay * 1000, function()
        if not GetPlayerName(src) then return setStatus(v.id, 'stored') end
        local veh, net = G.spawnOwned(src, v, vector4(node.x, node.y, node.z, node.w or 0.0))
        if not veh then return setStatus(v.id, 'stored') end
        local ped = CreatePedInsideVehicle(veh, 26, joaat(Config.Mechanic.ped), -1, true, false)
        TriggerClientEvent('fr_garage:delivery', src, net, NetworkGetNetworkIdFromEntity(ped))
        SetTimeout(Config.Mechanic.timeout * 1000, function() FR.deleteEntity(ped) end)
    end)
    return true
end, 1)

-- Insurance claims (Mors Mutual style)
FR.callback('garage:claim', function(src, d)
    local v = type(d) == 'table' and G.vehicle(src, d.id)
    if not v or v.status ~= 'destroyed' then return false end
    local instant = d.instant == true
    local cost = (v.claim_paid == 1 and 0 or Config.Insurance.fee) + (instant and Config.Insurance.instantFee or 0)
    if not exports.fr_core:removeMoney(src, cost) then FR.notify(src, S.noMoney, 'error') return false end
    if instant then
        MySQL.update.await("UPDATE owned_vehicles SET status = 'stored', destroyed_by = NULL, claim_paid = 0, claim_ready_at = NULL WHERE id = ?", { v.id })
        FR.notify(src, S.claimReady, 'success')
    else
        MySQL.update.await("UPDATE owned_vehicles SET status = 'claiming', claim_ready_at = DATE_ADD(NOW(), INTERVAL ? SECOND) WHERE id = ?", { Config.Insurance.wait, v.id })
        FR.notify(src, S.claimed:format(Config.Insurance.wait), 'info')
    end
    return true
end, 2)

-- Impound: pay and the car is released at the lot exit.
FR.callback('garage:impound', function(src, d)
    local v = type(d) == 'table' and G.vehicle(src, d.id)
    if not v or v.status ~= 'impounded' or not G.inFreeroam(src) then return false end
    if not exports.fr_core:removeMoney(src, Config.Impound.fee) then FR.notify(src, S.noMoney, 'error') return false end
    MySQL.update.await('UPDATE impound SET released_at = NOW() WHERE vehicle_id = ? AND released_at IS NULL', { v.id })
    local c = Config.Impound.exit
    SetEntityCoords(GetPlayerPed(src), c.x, c.y, c.z, false, false, false, false)
    local veh, net = G.spawnOwned(src, v, c)
    if not veh then setStatus(v.id, 'impounded') return false end
    TriggerClientEvent('fr:warp', src, net)
    FR.notify(src, S.retrieved, 'success')
    return true
end, 1)

-- Police seize: ace-guarded, target must be someone's personal vehicle near the officer.
RegisterNetEvent('fr_garage:seize', function(net)
    local src = source
    if not FR.rateLimit(src, 'seize', 0.5) or not (IsPlayerAceAllowed(src, Config.Impound.seizeAce) or FR.isAdmin(src)) then return end
    local veh = FR.int(net) and NetworkGetEntityFromNetworkId(net) or 0
    local owner = veh ~= 0 and Entity(veh).state['fr:owner']
    if not owner or not Active[owner] or Active[owner].veh ~= veh or #(GetEntityCoords(veh) - FR.coords(src)) > 10.0 then return end
    impound(owner, Active[owner], 'seized')
    FR.notify(src, S.seized, 'success')
end)

FR.callback('garage:active', function(src)
    local a = Active[src]
    return a and { net = a.net, id = a.id, label = a.label }
end, 1)
