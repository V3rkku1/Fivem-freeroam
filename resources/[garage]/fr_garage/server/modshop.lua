-- Mod shop: the client previews, the server prices, validates and merges each change into stored props.
local S = Config.Strings
local MS = Config.ModShop
local CATS = {}
for _, c in ipairs(MS.categories) do CATS[c.id] = c end
local PALETTE = {}
for _, p in ipairs(MS.palette) do PALETTE[p.id] = true end

-- The player must be driving their active personal vehicle inside a shop zone.
local function shopVehicle(src)
    local a, ped = G.Active[src], GetPlayerPed(src)
    if not a or not G.inFreeroam(src) or GetVehiclePedIsIn(ped, false) ~= a.veh or GetPedInVehicleSeat(a.veh, -1) ~= ped then return nil end
    for _, z in ipairs(MS.zones) do
        if #(GetEntityCoords(a.veh) - z) <= MS.radius * 2 then return a end
    end
end

-- Returns price and a function that applies the change to props, or nil when invalid.
local function change(c, value, props)
    if c.kind == 'mod' then
        local v = FR.int(value, -1, 60)
        if not v then return end
        return v < 0 and 0 or c.base + c.step * v, function() props.mods = props.mods or {}; props.mods[tostring(c.mod)] = v end
    elseif c.kind == 'toggle' then
        if type(value) ~= 'boolean' then return end
        return value and c.price or 0, function() props[c.key] = value end
    elseif c.kind == 'color' then
        if not PALETTE[value] then return end
        return c.price, function()
            props.colors = props.colors or { 0, 0, 0, 0 }
            props.colors[c.slot] = value
        end
    elseif c.kind == 'wheelType' then
        local v = FR.int(value, 0, #c.labels - 1)
        if not v then return end
        return c.price, function()
            props.wheelType = v
            props.mods = props.mods or {}
            props.mods['23'] = -1
        end
    elseif c.kind == 'tint' or c.kind == 'plate' then
        local v = FR.int(value, 0, #c.labels - 1)
        if not v then return end
        return c.price, function() props[c.kind == 'tint' and 'tint' or 'plateIndex'] = v end
    elseif c.kind == 'livery' then
        local v = FR.int(value, 0, 40)
        if not v then return end
        return c.price, function() props.livery = v end
    elseif c.kind == 'extra' then
        local v = FR.int(value, -14, 14)
        if not v or v == 0 then return end
        return c.price, function() props.extras = props.extras or {}; props.extras[tostring(math.abs(v))] = v > 0 end
    elseif c.kind == 'repair' then
        return c.price, function() end
    elseif c.kind == 'paintType' then
        local v = FR.int(value, 0, #c.labels - 1)
        if not v then return end
        return c.price, function() props.paintType = v end
    elseif c.kind == 'xenonColor' then
        local v = FR.int(value, -1, #c.labels - 1)
        if not v then return end
        return v < 0 and 0 or c.price, function() props.xenonColor = v < 0 and 255 or v; if v >= 0 then props.xenon = true end end
    elseif c.kind == 'neon' then
        local v = FR.int(value, 0, #MS.neon - 1)
        if not v then return end
        return v == 0 and 0 or c.price, function()
            props.neon = MS.neon[v + 1]
            if v > 0 and not props.neonColor then props.neonColor = MS.rgb[1].rgb end
        end
    elseif c.kind == 'rgb' then
        local v = FR.int(value, c.key == 'smoke' and -1 or 0, #MS.rgb - 1)
        if not v then return end
        local col = MS.rgb[v + 1]
        return col and c.price or 0, function()
            if c.key == 'smoke' then props.smoke = col and col.rgb or false
            else props.neonColor = col.rgb end
        end
    elseif c.kind == 'icolor' then
        if not PALETTE[value] then return end
        return c.price, function() props[c.key] = value end
    end
end

FR.callback('garage:modshop:open', function(src)
    local a = shopVehicle(src)
    if not a then return nil end
    local row = MySQL.single.await('SELECT props FROM owned_vehicles WHERE id = ?', { a.id })
    return { props = json.decode(row.props) }
end, 1)

FR.callback('garage:modshop:buy', function(src, d)
    local a = shopVehicle(src)
    local c = a and type(d) == 'table' and CATS[d.cat]
    if not c then return false end
    local row = MySQL.single.await('SELECT props FROM owned_vehicles WHERE id = ?', { a.id })
    local props = json.decode(row.props)
    local price, apply = change(c, d.value, props)
    if not price then return false end
    if not exports.fr_core:removeMoney(src, price) then FR.notify(src, S.noMoney, 'error') return false end
    if price > 0 then exports.fr_core:dailyProgress(src, 'modshop', 1) end
    apply()
    if c.kind == 'repair' then
        TriggerClientEvent('fr_garage:repair', src)
    else
        MySQL.update.await('UPDATE owned_vehicles SET props = ? WHERE id = ?', { json.encode(props), a.id })
        Entity(a.veh).state:set('fr:props', props, true)
    end
    return { ok = true, props = props }
end, 4)
