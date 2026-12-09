-- Character appearance: apply a saved look to the player ped, and run the creator (NUI layer 'creator').
-- Appearance = { sex, mother, father, shape, skin, eyes, face[20], hair{style,color,hl},
--   overlays{["i"]={v,o,c}}, clothes{["comp"]={d,t}}, props{["prop"]={d,t}} }   (map keys are strings)
local MODELS = { m = `mp_m_freemode_01`, f = `mp_f_freemode_01` }
local COMPS = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local PROPS = { 0, 1, 2, 6, 7 }
local OVERLAY_COLOR = { [1] = 1, [2] = 1, [10] = 1, [5] = 2, [8] = 2 }   -- overlay index -> colour type

Appearance = nil   -- the saved look, read by main.lua's spawn()

local function defaultAppearance(sex)
    local f = sex == 'f'
    local face = {}
    for i = 1, 20 do face[i] = 0.0 end
    return {
        sex = sex, mother = 21, father = 0, shape = f and 0.15 or 0.85, skin = 0.5, eyes = 0, face = face,
        hair = { style = f and 4 or 2, color = 2, hl = 2 },
        overlays = { ['2'] = { v = 0, o = 0.9, c = 2 } },
        clothes = f and {
            ['3'] = { d = 15, t = 0 }, ['4'] = { d = 0, t = 0 }, ['6'] = { d = 3, t = 0 }, ['8'] = { d = 2, t = 0 }, ['11'] = { d = 15, t = 0 },
        } or {
            ['3'] = { d = 0, t = 0 }, ['4'] = { d = 0, t = 0 }, ['6'] = { d = 1, t = 0 }, ['8'] = { d = 15, t = 0 }, ['11'] = { d = 0, t = 0 },
        },
        props = {},
    }
end

local function setModel(sex)
    local hash = MODELS[sex] or MODELS.m
    if GetEntityModel(PlayerPedId()) ~= hash then
        FR.loadModel(hash)
        SetPlayerModel(PlayerId(), hash)
        SetModelAsNoLongerNeeded(hash)
        SetPedDefaultComponentVariation(PlayerPedId())
    end
    return PlayerPedId()
end

function ApplyAppearance(a)
    local ped = setModel(a.sex)
    SetPedHeadBlendData(ped, a.mother, a.father, 0, a.mother, a.father, 0, a.shape + 0.0, a.skin + 0.0, 0.0, false)
    for i = 1, 20 do SetPedFaceFeature(ped, i - 1, (a.face[i] or 0.0) + 0.0) end
    SetPedComponentVariation(ped, 2, a.hair.style, 0, 0)
    SetPedHairColor(ped, a.hair.color, a.hair.hl)
    SetPedEyeColor(ped, a.eyes)
    for i = 0, 12 do
        local o = a.overlays[tostring(i)]
        if o and o.v ~= 255 then
            SetPedHeadOverlay(ped, i, o.v, o.o + 0.0)
            if OVERLAY_COLOR[i] then SetPedHeadOverlayColor(ped, i, OVERLAY_COLOR[i], o.c, o.c) end
        else
            SetPedHeadOverlay(ped, i, 255, 0.0)
        end
    end
    for c, x in pairs(a.clothes) do SetPedComponentVariation(ped, tonumber(c), x.d, x.t, 0) end
    for _, p in ipairs(PROPS) do
        local x = a.props[tostring(p)]
        if x and x.d >= 0 then SetPedPropIndex(ped, p, x.d, x.t, true) else ClearPedProp(ped, p) end
    end
    return ped
end
exports('applyAppearance', function(a) Appearance = a or Appearance; if Appearance then ApplyAppearance(Appearance) end end)

-- Limits the NUI needs for its sliders (they change with sex and with the chosen drawables).
local function limits(ped, a)
    local L = { hair = GetNumberOfPedDrawableVariations(ped, 2), overlays = {}, clothes = {}, props = {} }
    for i = 0, 12 do L.overlays[tostring(i)] = GetPedHeadOverlayNum(i) end
    for _, c in ipairs(COMPS) do
        local d = (a.clothes[tostring(c)] or {}).d or 0
        L.clothes[tostring(c)] = { d = GetNumberOfPedDrawableVariations(ped, c), t = GetNumberOfPedTextureVariations(ped, c, d) }
    end
    for _, p in ipairs(PROPS) do
        local d = (a.props[tostring(p)] or {}).d or -1
        L.props[tostring(p)] = { d = GetNumberOfPedPropDrawableVariations(ped, p), t = d >= 0 and GetNumberOfPedPropTextureVariations(ped, p, d) or 0 }
    end
    return L
end

local function hex(r, g, b) return ('#%02x%02x%02x'):format(r, g, b) end
local function palettes()
    local hair, makeup = {}, {}
    for i = 0, GetNumHairColors() - 1 do hair[#hair + 1] = hex(GetPedHairRgbColor(i)) end
    for i = 0, GetNumMakeupColors() - 1 do makeup[#makeup + 1] = hex(GetPedMakeupRgbColor(i)) end
    return { hair = hair, makeup = makeup }
end

-- Creator -----------------------------------------------------------------------------------------
local C = nil   -- { first, saved, cam, mode, heading }

local function camTo(mode)
    local ped = PlayerPedId()
    local spots = {
        face = { 0.0, 0.85, 0.65, 0.0, 0.0, 0.62, 35.0 },
        body = { 0.0, 2.6, 0.25, 0.0, 0.0, 0.0, 40.0 },
        legs = { 0.0, 1.7, -0.35, 0.0, 0.0, -0.5, 40.0 },
    }
    local s = spots[mode] or spots.body
    local pos = GetOffsetFromEntityInWorldCoords(ped, s[1], s[2], s[3])
    local look = GetOffsetFromEntityInWorldCoords(ped, s[4], s[5], s[6])
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, s[7], false, 0)
    PointCamAtCoord(cam, look.x, look.y, look.z)
    if C.cam then
        local old = C.cam
        SetCamActiveWithInterp(cam, old, 500, 1, 1)
        SetTimeout(600, function() DestroyCam(old, false) end)
    else
        SetCamActive(cam, true)
        RenderScriptCams(true, false, 0, true, true)
    end
    C.cam, C.mode = cam, mode
end

local function freezePed(ped)
    SetEntityVisible(ped, true, false)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    ClearPedTasksImmediately(ped)
    SetEntityHeading(ped, C.heading)
end

local function closeCreator()
    if not C then return end
    local first = C.first
    if C.cam then
        local cam = C.cam
        if first then
            -- The spawn picker's aerial camera takes over rendering; only drop ours.
            DestroyCam(cam, false)
        else
            RenderScriptCams(false, true, 500, true, true)
            SetTimeout(600, function() DestroyCam(cam, false) end)
        end
    end
    C = nil
    local ped = PlayerPedId()
    SetEntityInvincible(ped, false)
    DisplayRadar(true)
    if first then
        SetEntityVisible(ped, false, false)   -- stays parked until the spawn picker places the player
    else
        FreezeEntityPosition(ped, false)
    end
end

local function openCreator(opts)
    if C then return end
    opts = opts or {}
    local r = FR.await('core:creator:begin')
    if not r then return end
    local ped = PlayerPedId()
    C = { first = r.first, saved = r.appearance, heading = GetEntityHeading(ped) }
    local a = r.appearance or defaultAppearance('m')
    DoScreenFadeOut(300)
    FR.waitFor(IsScreenFadedOut, 1000)
    if r.first then
        local c = r.room
        RequestCollisionAtCoord(c.x, c.y, c.z)
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, c.w, true, false)
        SetEntityCoordsNoOffset(PlayerPedId(), c.x, c.y, c.z, false, false, false)
        C.heading = c.w
        FR.waitFor(function() return HasCollisionLoadedAroundEntity(PlayerPedId()) end, 3000)
    end
    ped = ApplyAppearance(a)
    freezePed(ped)
    DisplayRadar(false)
    camTo('body')
    Wait(300)
    DoScreenFadeIn(400)
    TriggerEvent('fr_ui:open', 'creator', {
        first = r.first, appearance = a, limits = limits(ped, a), palettes = palettes(), tabs = opts.tabs,
    })
end
exports('openCreator', openCreator)
RegisterNetEvent('fr:core:openCreator', openCreator)
AddEventHandler('fr_ui:nui:creator:open', function(d, cb) cb(true); openCreator(d) end)

AddEventHandler('fr_ui:nui:creator:set', function(d, cb)
    if not C or type(d.appearance) ~= 'table' then return cb(false) end
    local a = d.appearance
    local swap = GetEntityModel(PlayerPedId()) ~= (MODELS[a.sex] or MODELS.m)
    local ped = ApplyAppearance(a)
    if swap then freezePed(ped) end
    cb({ limits = limits(ped, a) })
end)

AddEventHandler('fr_ui:nui:creator:default', function(d, cb)
    cb(defaultAppearance(d.sex == 'f' and 'f' or 'm'))
end)

AddEventHandler('fr_ui:nui:creator:rotate', function(d, cb)
    if C then
        C.heading = (C.heading + (tonumber(d.dx) or 0) * 0.5) % 360
        SetEntityHeading(PlayerPedId(), C.heading)
    end
    cb(true)
end)

AddEventHandler('fr_ui:nui:creator:cam', function(d, cb)
    if C and d.mode ~= C.mode then camTo(d.mode) end
    cb(true)
end)

AddEventHandler('fr_ui:nui:creator:save', function(d, cb)
    if not C then return cb(false) end
    local r = FR.await('core:character:save', { first = d.first, last = d.last, appearance = d.appearance })
    if not r or not r.ok then return cb(false) end
    Appearance = r.appearance
    local wasFirst = C.first
    cb({ ok = true })
    closeCreator()
    -- Changing the model drops weapons; give the freeroam loadout back.
    if not wasFirst and LocalPlayer.state.bucket == 0 then FR.await('freeroam:spawned') end
end)

AddEventHandler('fr_ui:nui:creator:cancel', function(_, cb)
    if not C or C.first then return cb(false) end
    if C.saved then
        local swap = GetEntityModel(PlayerPedId()) ~= (MODELS[C.saved.sex] or MODELS.m)
        ApplyAppearance(C.saved)
        if swap and LocalPlayer.state.bucket == 0 then SetTimeout(0, function() FR.await('freeroam:spawned') end) end
    end
    closeCreator()
    cb(true)
end)

-- Keep the creator ped still and the HUD hidden while it is open.
CreateThread(function()
    while true do
        if C then
            HideHudAndRadarThisFrame()
            DisableAllControlActions(0)
            Wait(0)
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and C then closeCreator() end
end)
