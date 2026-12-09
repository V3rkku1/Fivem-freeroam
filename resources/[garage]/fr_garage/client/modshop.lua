-- Los Santos Customs client: builds option lists from the car's real mod counts, previews locally with a
-- camera angle per part, buys through the server (which prices and saves). Leaving restores saved props.
local MS, S = Config.ModShop, Config.Strings
local CATS = {}
for _, c in ipairs(MS.categories) do CATS[c.id] = c end
local PALETTE_HEX = {}
for _, p in ipairs(MS.palette) do PALETTE_HEX[p.id] = p.hex end
local shop = nil   -- { veh, cam, props, angle }

local CAMS = {   -- camera offset from the car, and the point (offset) it looks at
    default = { -3.6, 4.6, 1.4, 0.0, 0.0, 0.2 },
    front = { 0.4, 5.2, 1.1, 0.0, 1.0, 0.2 },
    rear = { -0.4, -5.4, 1.3, 0.0, -1.0, 0.3 },
    side = { -4.8, 0.4, 0.9, 0.0, 0.0, 0.2 },
    wheel = { -2.6, 2.6, 0.35, -0.9, 1.3, 0.0 },
    interior = { 0.25, -0.3, 1.05, 0.0, 2.0, 0.5 },
    top = { -4.2, 4.2, 3.8, 0.0, 0.0, -0.2 },
}

local function myPv(veh) return veh ~= 0 and Entity(veh).state['fr:owner'] == GetPlayerServerId(PlayerId()) end
local function driverVeh()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    return veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and veh or nil
end

local function sameRgb(a, b) return type(a) == 'table' and type(b) == 'table' and a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
local function rgbIndex(v)
    for i, c in ipairs(MS.rgb) do if sameRgb(c.rgb, v) then return i - 1 end end
    return -1
end
local function neonIndex(v)
    for i, n in ipairs(MS.neon) do
        local same = true
        for k = 1, 4 do if (v and v[k] == true) ~= n[k] then same = false end end
        if same then return i - 1 end
    end
    return 0
end

-- Saved props with every shop category made explicit, so a reset also undoes previews of stock parts.
local function fullProps(p)
    local out = json.decode(json.encode(p))
    out.mods = out.mods or {}
    for _, c in ipairs(MS.categories) do
        if c.kind == 'mod' and out.mods[tostring(c.mod)] == nil then out.mods[tostring(c.mod)] = -1 end
        if c.kind == 'toggle' and out[c.key] == nil then out[c.key] = false end
    end
    if out.neon == nil then out.neon = { false, false, false, false } end
    if out.smoke == nil then out.smoke = false end
    return out
end

local function current(p)
    local cur = {}
    for _, c in ipairs(MS.categories) do
        local k = c.kind
        if k == 'mod' then cur[c.id] = (p.mods or {})[tostring(c.mod)] or -1
        elseif k == 'toggle' then cur[c.id] = p[c.key] == true
        elseif k == 'color' then cur[c.id] = (p.colors or {})[c.slot]
        elseif k == 'wheelType' then cur[c.id] = p.wheelType
        elseif k == 'tint' then cur[c.id] = p.tint
        elseif k == 'plate' then cur[c.id] = p.plateIndex
        elseif k == 'livery' then cur[c.id] = p.livery
        elseif k == 'paintType' then cur[c.id] = p.paintType or 0
        elseif k == 'xenonColor' then cur[c.id] = p.xenonColor or -1
        elseif k == 'neon' then cur[c.id] = neonIndex(p.neon)
        elseif k == 'rgb' then cur[c.id] = rgbIndex(p[c.key])
        elseif k == 'icolor' then cur[c.id] = p[c.key] end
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
        local o, k = {}, c.kind
        if k == 'mod' then
            local n = GetNumVehicleMods(veh, c.mod)
            if n > 0 then
                o[1] = { label = S.stock, value = -1, price = 0 }
                for i = 0, n - 1 do
                    local text = GetLabelText(GetModTextLabel(veh, c.mod, i) or '')
                    o[#o + 1] = { label = (text ~= 'NULL' and text ~= '') and text or S.level:format(i + 1), value = i, price = c.base + c.step * i }
                end
            end
        elseif k == 'toggle' then
            o = { { label = S.off, value = false, price = 0 }, { label = S.on, value = true, price = c.price } }
        elseif k == 'color' or k == 'icolor' then
            for _, p in ipairs(MS.palette) do o[#o + 1] = { label = p.label, value = p.id, price = c.price, hex = p.hex } end
        elseif k == 'wheelType' or k == 'tint' or k == 'plate' or k == 'paintType' or k == 'neon' then
            o = labelled(c.labels, c.price)
            if k == 'neon' then o[1].price = 0 end
        elseif k == 'xenonColor' then
            o = { { label = S.stock, value = -1, price = 0 } }
            for i, l in ipairs(c.labels) do o[#o + 1] = { label = l, value = i - 1, price = c.price } end
        elseif k == 'rgb' then
            if c.key == 'smoke' then o[1] = { label = S.off, value = -1, price = 0 } end
            for i, p in ipairs(MS.rgb) do o[#o + 1] = { label = p.label, value = i - 1, price = c.price, hex = p.hex } end
        elseif k == 'livery' then
            for i = 0, GetVehicleLiveryCount(veh) - 1 do o[#o + 1] = { label = S.livery:format(i + 1), value = i, price = c.price } end
        elseif k == 'extra' then
            for id = 1, 14 do
                if DoesExtraExist(veh, id) then
                    o[#o + 1] = { label = S.extraOn:format(id), value = id, price = c.price }
                    o[#o + 1] = { label = S.extraOff:format(id), value = -id, price = c.price }
                end
            end
        elseif k == 'repair' then
            o = { { label = c.label, value = 1, price = c.price } }
        end
        if #o > 0 then
            local hex = (k == 'color' and PALETTE_HEX[(shop.props.colors or {})[c.slot]]) or nil
            list[#list + 1] = { id = c.id, label = c.label, group = c.group, options = o, hex = hex }
        end
    end
    return list
end

local function camAngle(name)
    if not shop or shop.angle == name then return end
    local o = CAMS[name] or CAMS.default
    local veh = shop.veh
    local pos = GetOffsetFromEntityInWorldCoords(veh, o[1], o[2], o[3])
    local look = GetOffsetFromEntityInWorldCoords(veh, o[4], o[5], o[6])
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, name == 'interior' and 65.0 or 50.0, false, 0)
    PointCamAtCoord(cam, look.x, look.y, look.z)
    local old = shop.cam
    SetCamActiveWithInterp(cam, old, 700, 1, 1)
    SetTimeout(800, function() DestroyCam(old, false) end)
    shop.cam, shop.angle = cam, name
    -- Open the hood for engine work, close it otherwise.
    if name == 'front' then SetVehicleDoorOpen(veh, 4, false, false) else SetVehicleDoorShut(veh, 4, false) end
end

local function close()
    if not shop then return end
    local s = shop
    shop = nil
    if DoesEntityExist(s.veh) then
        exports.fr_core:setProps(s.veh, fullProps(s.props))
        SetVehicleDoorsShut(s.veh, false)
        FreezeEntityPosition(s.veh, false)
    end
    RenderScriptCams(false, true, 300, true, false)
    DestroyCam(s.cam, false)
end

local function open()
    local veh = driverVeh()
    if not veh or shop then return end
    if not myPv(veh) then FR.notify(S.notPersonal, 'error') return end
    local r = FR.await('garage:modshop:open')
    if not r then return end
    FreezeEntityPosition(veh, true)
    SetVehicleEngineOn(veh, true, true, false)
    local o = CAMS.default
    local pos = GetOffsetFromEntityInWorldCoords(veh, o[1], o[2], o[3])
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, 50.0, false, 0)
    PointCamAtEntity(cam, veh, 0.0, 0.0, 0.2, true)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 500, true, false)
    shop = { veh = veh, cam = cam, props = r.props, angle = 'default' }
    PlaySoundFrontend(-1, 'Garage_Door_Open', 'GTAO_Script_Doors_Faded_Screen_Sounds', true)
    TriggerEvent('fr_ui:open', 'modshop', { categories = categories(veh), current = current(r.props) })
end

-- Blips + drive-in prompt (shown in any car; non-personal cars get an explanation instead).
CreateThread(function()
    for _, z in ipairs(MS.zones) do
        local b = AddBlipForCoord(z.x, z.y, z.z)
        SetBlipSprite(b, 72)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(S.lscBlip)
        EndTextCommandSetBlipName(b)
        FR.point({ coords = z, radius = MS.radius, label = S.modshop, onPress = open,
            cond = function() return LocalPlayer.state.bucket == 0 and driverVeh() ~= nil end })
    end
end)

AddEventHandler('fr_ui:nui:modshop:preview', function(d, cb)
    if not shop then return cb(false) end
    local base = fullProps(shop.props)
    local c = CATS[d.cat]
    if d.reset or not c then
        camAngle('default')
        exports.fr_core:setProps(shop.veh, base)
        return cb(true)
    end
    camAngle(c.cam or 'default')
    local p, k, v = {}, c.kind, d.value
    if k == 'mod' then p.mods = { [tostring(c.mod)] = v }
    elseif k == 'toggle' then p[c.key] = v
    elseif k == 'color' then p.colors = base.colors or { 0, 0, 0, 0 }; p.colors[c.slot] = v; p.paintType = base.paintType
    elseif k == 'wheelType' then p.wheelType = v; p.mods = { ['23'] = 0 }
    elseif k == 'tint' then p.tint = v
    elseif k == 'plate' then p.plateIndex = v
    elseif k == 'livery' then p.livery = v
    elseif k == 'paintType' then p.paintType = v; p.colors = base.colors or { 0, 0, 0, 0 }
    elseif k == 'xenonColor' then p.xenon = true; p.xenonColor = v < 0 and 255 or v
    elseif k == 'neon' then p.neon = MS.neon[(FR.int(v, 0, #MS.neon - 1) or 0) + 1]; p.neonColor = base.neonColor or MS.rgb[1].rgb
    elseif k == 'rgb' then
        local col = MS.rgb[(FR.int(v, -1, #MS.rgb - 1) or -1) + 1]
        if c.key == 'smoke' then p.smoke = col and col.rgb or false
        else p.neonColor = col and col.rgb; p.neon = (base.neon and neonIndex(base.neon) > 0) and base.neon or MS.neon[#MS.neon] end
    elseif k == 'icolor' then p[c.key] = v
    elseif k == 'extra' then p.extras = { [tostring(math.abs(v))] = v > 0 } end
    exports.fr_core:setProps(shop.veh, base)
    exports.fr_core:setProps(shop.veh, p)
    -- Show the smoke colour with a short burnout-free rev.
    if k == 'rgb' and c.key == 'smoke' then SetVehicleCurrentRpm(shop.veh, 0.9) end
    cb(true)
end)

AddEventHandler('fr_ui:nui:modshop:buy', function(d, cb)
    if not shop then return cb(false) end
    local r = FR.await('garage:modshop:buy', d)
    if not r or not r.ok then return cb(false) end
    shop.props = r.props
    PlaySoundFrontend(-1, 'PURCHASE', 'HUD_LIQUOR_STORE_SOUNDSET', true)
    cb({ ok = true, current = current(r.props) })
end)

AddEventHandler('fr_ui:closed', function(layer) if layer == 'modshop' then close() end end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then close() end end)
