-- Cops & Robbers: objectives -> loot bags -> escape; dispatch, LOS blips, arrests, jail, cop tools, ROE scoring.
local D = Modes.cnr
local T = D.text
local UNARMED, STUNGUN = joaat('WEAPON_UNARMED'), joaat('WEAPON_STUNGUN')

local function role(p) return D.roles[p.role] end
local function isCop(p) return p.team == 'cops' end
local function free(p) return p.alive and not p.jailedUntil end

-- Roles: preferred role if it belongs to the assigned team and is not capped.
function D.preferTeam(m, src)
    local r = D.roles[m.players[src].opts.role]
    return r and r.team
end

local function pickRoles(m)
    local used = {}
    m:each(function(src, p)
        local want = D.roles[p.opts.role]
        local id = (want and want.team == p.team and (not want.max or (used[p.opts.role] or 0) < want.max)) and p.opts.role or D.defaultRole[p.team]
        used[id] = (used[id] or 0) + 1
        p.role = id
        p.tools = { spikes = D.spikes, roadblocks = D.roadblocks }
        Player(src).state:set('role', id, true)
    end)
end

local function spawnAt(m, src, c)
    local r = role(m.players[src])
    m:spawn(src, c, { vehicle = { model = r.vehicle }, weapons = r.weapons, armor = r.armor,
        freeze = isCop(m.players[src]) and math.max(0, m.data.copsFreeUntil - os.time()) or nil })
end

local function baseSpawn(m, src)
    local p = m.players[src]
    local list = GMU.grid(isCop(p) and m.map.precinct or m.map.hideout, 12)
    m.data.gridIdx = (m.data.gridIdx or 0) % #list + 1
    spawnAt(m, src, list[m.data.gridIdx])
end

local function setLoot(m, src, value)
    local p = m.players[src]
    p.extra.carry = value
    Player(src).state:set('loot', value > 0, true)
end

local function dropBag(m, src, c)
    local p = m.players[src]
    if (p.extra.carry or 0) <= 0 then return end
    table.insert(m.data.bags, { x = c.x, y = c.y, z = c.z, value = p.extra.carry })
    setLoot(m, src, 0)
end

local function recover(m, cop, value)
    local p = m.players[cop]
    m.data.recovered = m.data.recovered + value
    p.score = p.score + D.points.recover
    p.objectives = p.objectives + 1
    m:notify(T.recoveredBag:format(p.name, value), 'info')
end

local function jail(m, src)
    local p = m.players[src]
    p.jailedUntil = os.time() + D.jailTime
    m:spawn(src, m.map.jail.cell, { weapons = {}, freeze = D.jailTime })
end

local function release(m, src)
    m.players[src].jailedUntil = nil
    baseSpawn(m, src)
end

local function dispatch(m, text)
    m.data.alert = { text = text, untilT = os.time() + 8 }
    m:each(function(id) FR.notify(id, text, 'warn') end, 'cops')
end

-- Lifecycle ------------------------------------------------------------------------------------------
function D.onStart(m)
    m.data = { bags = {}, delivered = 0, recovered = 0, objectives = {}, lastKnown = {}, seenUntil = {}, stunned = {}, fired = {},
        copsFreeUntil = os.time() + D.copFreeze, pingAt = 0, sig = {}, spikes = {}, armedAt = {} }
    for i, o in ipairs(m.map.objectives) do
        m.data.objectives[i] = { state = 'idle', progress = 0 }
        if o.vehicle then
            local veh = FR.spawnVehicle(next(m.players), o.vehicle, o.coords, 0.0, m.bucket)
            if veh then FreezeEntityPosition(veh, true) m:entity(veh) end
        end
    end
    pickRoles(m)
    m:each(function(src) baseSpawn(m, src) end)
end

function D.onPlayerJoin(m, src)
    local p = m.players[src]
    p.role = D.defaultRole[p.team]
    p.tools = { spikes = D.spikes, roadblocks = D.roadblocks }
    Player(src).state:set('role', p.role, true)
    m.data.sig[src] = nil
    baseSpawn(m, src)
end

function D.onPlayerLeave(m, src, p)
    if (p.extra.carry or 0) > 0 then
        local c = FR.coords(src)
        table.insert(m.data.bags, { x = c.x, y = c.y, z = c.z, value = p.extra.carry })
    end
end

-- Rules of engagement: armed, fired recently, or inside an active objective.
local function justified(m, src)
    if os.time() - (m.data.armedAt[src] or 0) <= 3 or os.time() - (m.data.fired[src] or 0) <= 20 then return true end
    for i, o in ipairs(m.map.objectives) do
        if m.data.objectives[i].state == 'active' and FR.near(src, o.coords, o.radius * 1.5) then return true end
    end
    return false
end

function D.onPlayerDeath(m, src, killer)
    local p = m.players[src]
    if isCop(p) then return m:respawn(src) end
    local kp = killer and m.players[killer]
    if kp and isCop(kp) then
        if D.lethalRules and not justified(m, src) then
            kp.score = kp.score + D.points.unjustified
            FR.notify(killer, T.unjustified:format(-D.points.unjustified), 'error')
        else
            kp.score = kp.score + D.points.kill
        end
    end
    dropBag(m, src, FR.coords(src))
    SetTimeout(3000, function() if m.state == 'running' and m.players[src] then jail(m, src) end end)
end

-- Actions: E cuff, G spikes, H roadblock; client reports for PIT and heli line of sight.
local function placeProp(m, model, c, h, life)
    local obj = CreateObjectNoOffset(joaat(model), c.x, c.y, c.z, true, true, false)
    local deadline = GetGameTimer() + 2000
    while not DoesEntityExist(obj) and GetGameTimer() < deadline do Wait(0) end
    if not DoesEntityExist(obj) then return end
    SetEntityRoutingBucket(obj, m.bucket)
    SetEntityHeading(obj, h)
    FreezeEntityPosition(obj, true)
    m:entity(obj)
    SetTimeout(life * 1000, function() FR.deleteEntity(obj) end)
    return obj
end

local function ahead(src, dist)
    local ped = GetPlayerPed(src)
    local veh = GetVehiclePedIsIn(ped, false)
    local ent = veh ~= 0 and veh or ped
    local c, h = GetEntityCoords(ent), GetEntityHeading(ent)
    local r = math.rad(h)
    return vector3(c.x - math.sin(r) * dist, c.y + math.cos(r) * dist, c.z - 0.95), h
end

function D.onAction(m, src, action, data)
    local p = m.players[src]
    if not free(p) then return end
    local now = os.time()

    if action == 'primary' and isCop(p) then
        local best, bd
        m:each(function(id, r)
            if isCop(r) or not free(r) then return end
            local d = #(FR.coords(id) - FR.coords(src))
            if d <= D.arrestRadius and (not bd or d < bd) then best, bd = id, d end
        end)
        if not best then return end
        local rped = GetPlayerPed(best)
        local veh = GetVehiclePedIsIn(rped, false)
        local slow = veh == 0 or GetEntitySpeed(veh) <= D.arrestSpeed
        if not slow and (m.data.stunned[best] or 0) < now then return end
        local r = m.players[best]
        if (r.extra.carry or 0) > 0 then recover(m, src, r.extra.carry) setLoot(m, best, 0) end
        p.score = p.score + D.points.arrest
        p.objectives = p.objectives + 1
        p.extra.arrests = (p.extra.arrests or 0) + 1
        exports.fr_core:addStat(src, 'arrests', 1)
        m:notify(T.arrested:format(r.name, p.name), 'info')
        jail(m, best)

    elseif action == 'secondary' and isCop(p) and p.tools.spikes > 0 then
        local c, h = ahead(src, -5.0)
        local obj = placeProp(m, 'p_ld_stinger_s', c, h, D.spikeLife)
        if not obj then return end
        p.tools.spikes = p.tools.spikes - 1
        table.insert(m.data.spikes, { x = c.x, y = c.y, z = c.z, untilT = now + D.spikeLife })
        FR.notify(src, T.spikes:format(p.tools.spikes), 'info')

    elseif action == 'tertiary' and isCop(p) and p.tools.roadblocks > 0 then
        p.tools.roadblocks = p.tools.roadblocks - 1
        local c, h = ahead(src, 8.0)
        local r = math.rad(h + 90.0)
        for _, side in ipairs({ -2.2, 2.2 }) do
            placeProp(m, 'prop_barrier_work05', vector3(c.x + math.sin(r) * side, c.y - math.cos(r) * side, c.z), h + 90.0, D.roadblockLife)
        end
        FR.notify(src, T.roadblock, 'info')

    elseif action == 'pit' and isCop(p) then
        local target = FR.int(data.target, 1)
        local r = target and m.players[target]
        if not r or isCop(r) or now - (p.extra.pitAt or 0) < 10 then return end
        local cv, rv = GetVehiclePedIsIn(GetPlayerPed(src), false), GetVehiclePedIsIn(GetPlayerPed(target), false)
        if cv == 0 or rv == 0 or #(GetEntityCoords(cv) - GetEntityCoords(rv)) > 15.0 then return end
        p.extra.pitAt = now
        p.score = p.score + D.points.pit
        FR.notify(src, T.pit:format(D.points.pit), 'success')

    elseif action == 'los' and isCop(p) and p.role == 'air' and type(data.list) == 'table' then
        for i = 1, math.min(#data.list, 32) do
            local id = FR.int(data.list[i], 1)
            local r = id and m.players[id]
            if r and not isCop(r) and #(FR.coords(id) - FR.coords(src)) <= D.losRange + 100.0 then
                m.data.seenUntil[id] = now + D.losFade
            end
        end
    end
end

-- Stun and "has fired" tracking for arrests and rules of engagement.
AddEventHandler('weaponDamageEvent', function(sender, ev)
    local m = GM.matchOf(sender)
    if not m or m.def ~= D then return end
    local now = os.time()
    if not isCop(m.players[sender]) then m.data.fired[sender] = now end
    if ev.weaponType ~= STUNGUN then return end
    for _, id in ipairs(ev.hitGlobalIds or { ev.hitGlobalId }) do
        local ent = NetworkGetEntityFromNetworkId(id)
        if ent ~= 0 and GetEntityType(ent) == 1 and IsPedAPlayer(ent) then
            m.data.stunned[NetworkGetEntityOwner(ent)] = now + D.stunTime
        end
    end
end)

-- Tick -------------------------------------------------------------------------------------------------
local function tickObjectives(m, now)
    for i, o in ipairs(m.map.objectives) do
        local s = m.data.objectives[i]
        if s.state == 'cooldown' and now >= s.untilT then s.state, s.progress = 'idle', 0 end
        if s.state == 'idle' or s.state == 'active' then
            local inside, mul = {}, 1.0
            m:each(function(id, r)
                if not isCop(r) and free(r) and GetVehiclePedIsIn(GetPlayerPed(id), false) == 0 and FR.near(id, o.coords, o.radius) then
                    inside[#inside + 1] = id
                    mul = math.min(mul, role(r).objectiveMul or 1.0)
                end
            end)
            if #inside > 0 then
                if s.state == 'idle' then
                    s.state, s.startedAt = 'active', now
                    dispatch(m, (o.alarm and T.alarm or T.dispatch):format(o.label))
                end
                s.progress = s.progress + 1 / mul
                for _, id in ipairs(inside) do
                    FR.notify(id, T.robbing:format(o.label, math.min(100, math.floor(s.progress / o.time * 100))), 'info')
                end
                if s.progress >= o.time then
                    local carrier = m.players[inside[1]]
                    setLoot(m, inside[1], (carrier.extra.carry or 0) + o.loot)
                    for _, id in ipairs(inside) do
                        local r = m.players[id]
                        r.objectives, r.score = r.objectives + 1, r.score + D.points.objective
                    end
                    m:notify(T.complete:format(o.label, o.loot), 'warn')
                    s.state, s.untilT = 'cooldown', now + D.objectiveCooldown
                end
            end
        end
    end
end

local function tickBags(m)
    for i = #m.data.bags, 1, -1 do
        local b = m.data.bags[i]
        m:each(function(id, p)
            if not b.taken and free(p) and FR.near(id, b, 2.5) then
                b.taken = true
                if isCop(p) then recover(m, id, b.value)
                else setLoot(m, id, (p.extra.carry or 0) + b.value) FR.notify(id, T.pickedUp:format(b.value), 'success') end
            end
        end)
        if b.taken then table.remove(m.data.bags, i) end
    end
end

local function tickEscapes(m)
    m:each(function(id, p)
        if isCop(p) or not free(p) or (p.extra.carry or 0) <= 0 then return end
        for _, e in ipairs(m.map.escapes) do
            if FR.near(id, e.coords, e.radius) then
                local v = p.extra.carry
                m.data.delivered = m.data.delivered + v
                p.extra.loot = (p.extra.loot or 0) + v
                p.score = p.score + D.points.escape + math.floor(v / 1000) * D.points.lootPer1000
                p.objectives = p.objectives + 1
                setLoot(m, id, 0)
                m:notify(T.escaped:format(p.name, v), 'warn')
                return
            end
        end
    end)
end

local function tickJail(m, now)
    local b = m.map.jail.breakout
    local breaking = false
    m:each(function(id, p)
        if p.jailedUntil and now >= p.jailedUntil then release(m, id) end
        if not isCop(p) and free(p) and FR.near(id, b, D.breakoutRadius) then breaking = true; m.data.breaker = id end
    end)
    m.data.breakSecs = breaking and (m.data.breakSecs or 0) + 1 or 0
    if m.data.breakSecs >= D.breakoutTime then
        m.data.breakSecs = 0
        local any = false
        m:each(function(id, p) if p.jailedUntil then any = true release(m, id) end end)
        if any then
            local br = m.players[m.data.breaker]
            if br then br.score = br.score + D.points.breakout end
            m:notify(T.breakout, 'warn')
        end
    end
end

local function blipsFor(m, team, now)
    local list = {}
    for _, b in ipairs(m.data.bags) do list[#list + 1] = { x = b.x, y = b.y, z = b.z, sprite = 500, color = 2, label = T.bag } end
    if team == 'cops' then
        for i, o in ipairs(m.map.objectives) do
            local s = m.data.objectives[i]
            if s.state == 'active' and now - s.startedAt <= D.dispatchTime then
                list[#list + 1] = { x = o.coords.x, y = o.coords.y, z = o.coords.z, sprite = 161, color = 1, flash = true, label = o.label }
            end
        end
        for id, c in pairs(m.data.lastKnown) do
            if (m.data.seenUntil[id] or 0) > now then
                list[#list + 1] = { player = id, color = 1, label = T.lastKnown }
            else
                list[#list + 1] = { x = c.x, y = c.y, z = c.z, sprite = 161, color = 1, label = T.lastKnown }
            end
        end
    else
        for i, o in ipairs(m.map.objectives) do
            if m.data.objectives[i].state ~= 'cooldown' then
                list[#list + 1] = { x = o.coords.x, y = o.coords.y, z = o.coords.z, sprite = 431, color = 2, label = T.objective:format(o.label, o.loot), short = true }
            end
        end
        for _, e in ipairs(m.map.escapes) do
            list[#list + 1] = { x = e.coords.x, y = e.coords.y, z = e.coords.z, sprite = 38, color = 5, label = T.escape:format(e.label) }
        end
        local j = m.map.jail.breakout
        list[#list + 1] = { x = j.x, y = j.y, z = j.z, sprite = 188, color = 1, label = T.jail, short = true }
    end
    return list
end

function D.onTick(m)
    local now = os.time()
    tickObjectives(m, now)
    tickBags(m)
    tickEscapes(m)
    tickJail(m, now)

    -- Dispatch pings: loot carriers every blipEvery seconds; live while the air unit sees them.
    if now - m.data.pingAt >= D.blipEvery then
        m.data.pingAt = now
        m.data.lastKnown = {}
        m:each(function(id, p)
            if not isCop(p) and free(p) and (p.extra.carry or 0) > 0 then m.data.lastKnown[id] = FR.coords(id) end
        end)
    end
    for id in pairs(m.data.seenUntil) do
        if m.data.seenUntil[id] > now and m.players[id] and not m.data.lastKnown[id] then m.data.lastKnown[id] = FR.coords(id) end
    end

    -- Who is visibly armed (rules of engagement), and live spike strips for everyone's tyre checks.
    m:each(function(id, p)
        if not isCop(p) and free(p) and GetSelectedPedWeapon(GetPlayerPed(id)) ~= UNARMED then m.data.armedAt[id] = now end
    end)
    local spikes = {}
    for _, s in ipairs(m.data.spikes) do if s.untilT > now then spikes[#spikes + 1] = s end end
    m.data.spikes = spikes
    local spikeSig = json.encode(spikes)
    if spikeSig ~= m.data.spikeSig then
        m.data.spikeSig = spikeSig
        m:each(function(id) TriggerClientEvent('fr_cnr:spikes', id, spikes) end)
    end

    -- Win conditions
    if m.data.delivered >= D.lootTarget then return m:finish('robbers') end
    if m.data.recovered >= D.recoverTarget then return m:finish('cops') end
    local robbers, freeRobbers = 0, 0
    m:each(function(_, p) if not isCop(p) then robbers = robbers + 1; if not p.jailedUntil then freeRobbers = freeRobbers + 1 end end end)
    if robbers > 0 and freeRobbers == 0 then return m:finish('cops') end

    -- World + HUD per player (world only re-sent when it changed).
    local copBlips, robberBlips = blipsFor(m, 'cops', now), blipsFor(m, 'robbers', now)
    local carried = 0
    m:each(function(_, p) carried = carried + (p.extra.carry or 0) end)
    local alert = m.data.alert and m.data.alert.untilT > now and m.data.alert.text or nil
    m.scores.robbers, m.scores.cops = m.data.delivered // 1000, m.data.recovered // 1000
    m:each(function(id, p)
        local blips = isCop(p) and copBlips or robberBlips
        local sig = json.encode(blips)
        if m.data.sig[id] ~= sig then m.data.sig[id] = sig m:world({ blips = blips }, id) end
        local objective
        if p.jailedUntil then objective = T.jailed:format(p.jailedUntil - now)
        elseif isCop(p) and now < m.data.copsFreeUntil then objective = T.frozen:format(m.data.copsFreeUntil - now)
        elseif isCop(p) then objective = T.copsTools
        elseif (p.extra.carry or 0) > 0 then objective = T.carrying:format(p.extra.carry) end
        m:hud({
            scores = m:teamScores(),
            objective = objective,
            bars = { { label = T.loot, value = m.data.delivered, max = D.lootTarget, color = '#ff5d6c', text = ('$%d / $%d'):format(m.data.delivered, D.lootTarget) },
                     { label = T.recovered, value = m.data.recovered, max = D.recoverTarget, color = '#5b8cff', text = ('$%d / $%d'):format(m.data.recovered, D.recoverTarget) } },
            info = { { label = T.role, value = role(p).label }, { label = T.inPlay, value = '$' .. carried } },
            alert = isCop(p) and alert or nil,
        }, id)
    end)
end

-- Time-out: robbers win while anyone holds or has delivered loot.
function D.onTimeout(m)
    local held = m.data.delivered
    m:each(function(_, p) held = held + (p.extra.carry or 0) end)
    m:finish(held > 0 and 'robbers' or 'cops')
end

function D.onEnd(_, results)
    results.columns = { { 'kills', T.killsCol }, { 'arrests', T.arrestsCol }, { 'loot', T.mvpCol }, { 'score', T.scoreCol } }
end

GM.registerMode(D)
