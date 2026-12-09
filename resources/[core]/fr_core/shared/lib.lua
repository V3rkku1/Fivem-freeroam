-- Shared helpers loaded into every fr_* resource via '@fr_core/shared/lib.lua':
-- validation, rate limits, request/response callbacks, notifications, interaction prompts.
-- Skipped: OOP/class libraries and third-party promise libs; native `promise` + net events are enough.
FR = {}
local SERVER = IsDuplicityVersion()
local RES = GetCurrentResourceName()

-- Validation for anything that came from a client ----------------------------------------
function FR.int(v, min, max)
    v = type(v) == 'number' and math.tointeger(v)
    if not v or (min and v < min) or (max and v > max) then return nil end
    return v
end

function FR.str(v, max)
    if type(v) ~= 'string' or v == '' or #v > (max or 64) then return nil end
    return v
end

function FR.vec(c) return vector3(c.x, c.y, c.z) end

if SERVER then
    FR.ADMIN_ACE = GetConvar('fr_admin_ace', 'fr.admin')

    -- Token bucket per player and key. burst defaults to max(1, perSec).
    local limits = {}
    function FR.rateLimit(src, key, perSec, burst)
        local cap, now = math.max(1, burst or perSec), GetGameTimer()
        local mine = limits[src] or {}
        limits[src] = mine
        local b = mine[key] or { t = cap, at = now }
        mine[key] = b
        b.t = math.min(cap, b.t + (now - b.at) * perSec / 1000)
        b.at = now
        if b.t < 1 then return false end
        b.t = b.t - 1
        return true
    end
    AddEventHandler('playerDropped', function() limits[source] = nil end)

    function FR.isAdmin(src) return IsPlayerAceAllowed(src, FR.ADMIN_ACE) end

    -- Client -> server request/response. Handler gets (src, ...) and returns one value.
    function FR.callback(name, fn, perSec)
        RegisterNetEvent('fr:cb:' .. name, function(res, id, ...)
            local src = source
            if type(res) ~= 'string' or #res > 48 or type(id) ~= 'number' then return end
            local result
            if FR.rateLimit(src, 'cb:' .. name, perSec or 4) then
                local ok, r = pcall(fn, src, ...)
                if ok then result = r else print(('^1[%s] callback %s: %s^0'):format(RES, name, r)) end
            end
            TriggerClientEvent('fr:cb:res:' .. res, src, id, result)
        end)
    end

    -- Server -> client request/response (client registers with FR.clientCallback).
    local waiting, seq = {}, 0
    function FR.awaitClient(src, name, ...)
        seq = seq + 1
        local id, p = seq, promise.new()
        waiting[id] = { p = p, src = src }
        TriggerClientEvent('fr:ccb:' .. name, src, RES, id, ...)
        SetTimeout(5000, function()
            if waiting[id] then waiting[id] = nil; p:resolve(nil) end
        end)
        return Citizen.Await(p)
    end
    RegisterNetEvent('fr:ccb:res:' .. RES, function(id, result)
        local w = waiting[id]
        if w and w.src == source then waiting[id] = nil; w.p:resolve(result) end
    end)

    function FR.notify(src, text, kind) TriggerClientEvent('fr_ui:notify', src, text, kind) end
    function FR.push(src, kind, data) TriggerClientEvent('fr_ui:push', src, kind, data) end
    function FR.world(src, ns, data) TriggerClientEvent('fr:world:set', src, ns, data) end
    function FR.coords(src) return GetEntityCoords(GetPlayerPed(src)) end
    function FR.near(src, c, r, flat)
        local pos = FR.coords(src)
        if flat then return #(pos.xy - vector2(c.x, c.y)) <= r end
        return #(pos - FR.vec(c)) <= r
    end
    function FR.bucket(src) return GetPlayerRoutingBucket(src) end

    function FR.playerFromPed(ped)
        if ped == 0 then return nil end
        for _, id in ipairs(GetPlayers()) do
            if GetPlayerPed(id) == ped then return tonumber(id) end
        end
    end

    function FR.giveWeapons(src, list, clear)
        local ped = GetPlayerPed(src)
        if clear then RemoveAllPedWeapons(ped, true) end
        for i, w in ipairs(list or {}) do
            local name, ammo = w, 250
            if type(w) == 'table' then name, ammo = w.name, w.ammo or 250 end
            GiveWeaponToPed(ped, joaat(name), ammo, false, i == 1)
        end
    end

    -- Server-side vehicle spawn. The vehicle type comes from a client once per model, then is cached.
    local vtypes = {}
    function FR.spawnVehicle(src, model, c, heading, bucket, props)
        local hash = type(model) == 'string' and joaat(model) or model
        vtypes[hash] = vtypes[hash] or FR.awaitClient(src, 'vtype', hash) or 'automobile'
        local veh = CreateVehicleServerSetter(hash, vtypes[hash], c.x, c.y, c.z, heading or c.w or 0.0)
        local deadline = GetGameTimer() + 3000
        while not DoesEntityExist(veh) and GetGameTimer() < deadline do Wait(0) end
        if not DoesEntityExist(veh) then return nil end
        SetEntityRoutingBucket(veh, bucket or 0)
        SetEntityOrphanMode(veh, 2)
        if props then Entity(veh).state:set('fr:props', props, true) end
        return veh, NetworkGetNetworkIdFromEntity(veh)
    end

    function FR.deleteEntity(ent)
        if ent and ent ~= 0 and DoesEntityExist(ent) then DeleteEntity(ent) end
    end
else
    local pending, seq = {}, 0
    function FR.await(name, ...)
        seq = seq + 1
        local id, p = seq, promise.new()
        pending[id] = p
        TriggerServerEvent('fr:cb:' .. name, RES, id, ...)
        SetTimeout(15000, function()
            if pending[id] then pending[id] = nil; p:resolve(nil) end
        end)
        return Citizen.Await(p)
    end
    RegisterNetEvent('fr:cb:res:' .. RES, function(id, result)
        local p = pending[id]
        if p then pending[id] = nil; p:resolve(result) end
    end)

    function FR.clientCallback(name, fn)
        RegisterNetEvent('fr:ccb:' .. name, function(res, id, ...)
            TriggerServerEvent('fr:ccb:res:' .. res, id, fn(...))
        end)
    end

    function FR.notify(text, kind) TriggerEvent('fr_ui:notify', text, kind) end
    function FR.myId() return GetPlayerServerId(PlayerId()) end

    function FR.help(text)
        BeginTextCommandDisplayHelp('STRING')
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayHelp(0, false, false, -1)
    end

    function FR.waitFor(fn, ms)
        local deadline = GetGameTimer() + (ms or 5000)
        while not fn() and GetGameTimer() < deadline do Wait(50) end
        return fn()
    end

    function FR.loadModel(model)
        local hash = type(model) == 'string' and joaat(model) or model
        if not IsModelInCdimage(hash) then return nil end
        RequestModel(hash)
        FR.waitFor(function() return HasModelLoaded(hash) end)
        return hash
    end

    -- Interaction prompts: {coords, radius, label, onPress, cond?, marker?}. One loop per resource,
    -- sleeping in proportion to distance so idle cost stays near zero.
    local points, pid, running = {}, 0, false
    local function loop()
        while next(points) do
            local pos, best, bd = GetEntityCoords(PlayerPedId()), nil, 1e9
            for _, p in pairs(points) do
                local d = #(pos - p.coords)
                if d < bd and (not p.cond or p.cond()) then best, bd = p, d end
            end
            if best and bd < 30.0 then
                if best.marker ~= false then
                    local c = best.coords
                    DrawMarker(1, c.x, c.y, c.z - 0.98, 0, 0, 0, 0, 0, 0, best.radius * 1.6, best.radius * 1.6, 0.5,
                        120, 170, 255, 90, false, false, 2, false, nil, nil, false)
                end
                if bd <= best.radius then
                    FR.help(best.label)
                    if IsControlJustReleased(0, 38) then best.onPress() end
                end
                Wait(0)
            else
                Wait(math.min(2000, math.floor(bd * 8)))
            end
        end
        running = false
    end

    function FR.point(p)
        pid = pid + 1
        p.radius = p.radius or 2.0
        points[pid] = p
        if not running then running = true; CreateThread(loop) end
        return pid
    end

    function FR.removePoint(id) if id then points[id] = nil end end
end
