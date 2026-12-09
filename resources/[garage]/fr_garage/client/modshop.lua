-- Mod shop client: builds the option lists from the car's real mod counts, previews locally,
-- buys through the server (which prices and saves). Leaving restores the saved props.
local MS, S = Config.ModShop, Config.Strings
local CATS = {}
for _, c in ipairs(MS.categories) do CATS[c.id] = c end
local shop = nil   -- { veh, cam, props }

local function myPv(veh) return veh ~= 0 and Entity(veh).state['fr:owner'] == GetPlayerServerId(PlayerId()) end
local function driving()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    return veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and myPv(veh) and veh
end

-- Saved props with every shop category made explicit, so a reset also undoes previews of stock parts.
local function fullProps(p)
    local out = json.decode(json.encode(p))
    out.mods = out.mods or {}
    for _, c in ipairs(MS.categories) do
        if c.kind == 'mod' and out.mods[tostring(c.mod)] == nil then out.mods[tostring(c.mod)] = -1 end
        if c.kind == 'toggle' and out[c.key] == nil then out[c.key] = false end
    end
    return out
end

local function current(p)
    local cur = {}
    for _, c in ipairs(MS.categories) do
        if c.kind == 'mod' then cur[c.id] = (p.mods or {})[tostring(c.mod)] or -1
        elseif c.kind == 'toggle' then cur[c.id] = p[c.key] == true
        elseif c.kind == 'color' then cur[c.id] = (p.colors or {})[c.slot]
        elseif c.kind == 'wheelType' then cur[c.id] = p.wheelType
        elseif c.kind == 'tint' then cur[c.id] = p.tint
        elseif c.kind == 'plate' then cur[c.id] = p.plateIndex
        elseif c.kind == 'livery' then cur[c.id] = p.livery end
    end
    return cur
end

local function labelled(labels, price)
    local o = {}
    for i, l in ipairs(labels) do o[i] = { label = l, value = i - 1, price = price } end
    return o
end

local function categories(veh)
    SetVehicleModKit(veh, 0)
    local list = {}
    for _, c in ipairs(MS.categories) do
        local o = {}
        if c.kind == 'mod' then
            local n = GetNumVehicleMods(veh, c.mod)
            if n > 0 then
                o[1] = { label = S.stock, value = -1, price = 0 }
                for i = 0, n - 1 do
                    local text = GetLabelText(GetModTextLabel(veh, c.mod, i) or '')
                    o[#o + 1] = { label = (text ~= 'NULL' and text ~= '') and text or S.level:format(i + 1), value = i, price = c.base + c.step * i }
                end
            end
        elseif c.kind == 'toggle' then
            o = { { label = S.off, value = false, price = 0 }, { label = S.on, value = true, price = c.price } }
        elseif c.kind == 'color' then
            for _, p in ipairs(MS.palette) do o[#o + 1] = { label = p.label, value = p.id, price = c.price } end
        elseif c.kind == 'wheelType' or c.kind == 'tint' or c.kind == 'plate' then
            o = labelled(c.labels, c.price)
        elseif c.kind == 'livery' then
            for i = 0, GetVehicleLiveryCount(veh) - 1 do o[#o + 1] = { label = S.livery:format(i + 1), value = i, price = c.price } end
        elseif c.kind == 'extra' then
            for id = 1, 14 do
                if DoesExtraExist(veh, id) then
                    o[#o + 1] = { label = S.extraOn:format(id), value = id, price = c.price }
                    o[#o + 1] = { label = S.extraOff:format(id), value = -id, price = c.price }
                end
            end
        elseif c.kind == 'repair' then
            o = { { label = c.label, value = 1, price = c.price } }
        end
        if #o > 0 then list[#list + 1] = { id = c.id, label = c.label, options = o } end
    end
    return list
end

local function close()
    if not shop then return end
    local s = shop
    shop = nil
    if DoesEntityExist(s.veh) then
        exports.fr_core:setProps(s.veh, fullProps(s.props))
        FreezeEntityPosition(s.veh, false)
    end
    RenderScriptCams(false, true, 300, true, false)
    DestroyCam(s.cam, false)
end

local function open()
    local veh = driving()
    if not veh or shop then return end
    local r = FR.await('garage:modshop:open')
    if not r then return end
    FreezeEntityPosition(veh, true)
    local camPos = GetOffsetFromEntityInWorldCoords(veh, -3.5, 4.5, 1.4)
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camPos.x, camPos.y, camPos.z, 0.0, 0.0, 0.0, 55.0, false, 0)
    PointCamAtEntity(cam, veh, 0.0, 0.0, 0.0, true)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 400, true, false)
    shop = { veh = veh, cam = cam, props = r.props }
    TriggerEvent('fr_ui:open', 'modshop', { categories = categories(veh), current = current(r.props) })
end

for _, z in ipairs(MS.zones) do
    FR.point({ coords = z, radius = MS.radius, label = S.modshop, onPress = open,
        cond = function() return LocalPlayer.state.bucket == 0 and driving() ~= false end })
end

AddEventHandler('fr_ui:nui:modshop:preview', function(d, cb)
    if not shop then return cb(false) end
    local base = fullProps(shop.props)
    local c = CATS[d.cat]
    if d.reset or not c then
        exports.fr_core:setProps(shop.veh, base)
        return cb(true)
    end
    local p = {}
    if c.kind == 'mod' then p.mods = { [tostring(c.mod)] = d.value }
    elseif c.kind == 'toggle' then p[c.key] = d.value
    elseif c.kind == 'color' then p.colors = base.colors or { 0, 0, 0, 0 }; p.colors[c.slot] = d.value
    elseif c.kind == 'wheelType' then p.wheelType = d.value; p.mods = { ['23'] = 0 }
    elseif c.kind == 'tint' then p.tint = d.value
    elseif c.kind == 'plate' then p.plateIndex = d.value
    elseif c.kind == 'livery' then p.livery = d.value
    elseif c.kind == 'extra' then p.extras = { [tostring(math.abs(d.value))] = d.value > 0 } end
    exports.fr_core:setProps(shop.veh, base)
    exports.fr_core:setProps(shop.veh, p)
    cb(true)
end)

AddEventHandler('fr_ui:nui:modshop:buy', function(d, cb)
    if not shop then return cb(false) end
    local r = FR.await('garage:modshop:buy', d)
    if not r or not r.ok then return cb(false) end
    shop.props = r.props
    cb({ ok = true, current = current(r.props) })
end)

AddEventHandler('fr_ui:closed', function(layer) if layer == 'modshop' then close() end end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then close() end end)
