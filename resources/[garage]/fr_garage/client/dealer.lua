-- Dealer website: stat bars from model data, local (non-networked) preview car under a scripted camera.
-- Fixes over v1: rapid clicks no longer leak preview cars, the car sits on the showroom floor once collision
-- has loaded, the first car is previewed on open, mouse wheel zooms, and the HUD is hidden while browsing.
local D = Config.Dealer
local cam, preview, heading, zoom, token = nil, nil, D.preview.w, 1.0, 0
local MODELS = {}
for _, v in ipairs(D.vehicles) do MODELS[v.model] = true end

local function deletePreview()
    if preview and DoesEntityExist(preview) then DeleteEntity(preview) end
    preview = nil
end

local function placeCam()
    local p, c = D.preview, D.camera
    local x, y, z = p.x + (c.x - p.x) * zoom, p.y + (c.y - p.y) * zoom, p.z + (c.z - p.z) * zoom
    if not cam then cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', x, y, z, 0.0, 0.0, 0.0, 50.0, false, 0) end
    SetCamCoord(cam, x, y, z)
    PointCamAtCoord(cam, p.x, p.y, p.z + 0.4)
end

local function cleanup()
    token = token + 1
    deletePreview()
    if cam then
        RenderScriptCams(false, true, 300, true, false)
        DestroyCam(cam, false)
        cam = nil
    end
    ClearFocus()
end

AddEventHandler('fr_ui:nui:garage:dealer', function(_, cb)
    local list, max = {}, { speed = 0.01, accel = 0.01, braking = 0.01, handling = 0.01 }
    for _, v in ipairs(D.vehicles) do
        local h = joaat(v.model)
        if IsModelInCdimage(h) then
            local st = {
                speed = GetVehicleModelEstimatedMaxSpeed(h), accel = GetVehicleModelAcceleration(h),
                braking = GetVehicleModelMaxBraking(h), handling = GetVehicleModelEstimatedAgility(h),
            }
            for k, x in pairs(st) do max[k] = math.max(max[k], x) end
            list[#list + 1] = { model = v.model, label = v.label, category = v.category, price = v.price, stats = st }
        end
    end
    for _, v in ipairs(list) do for k in pairs(v.stats) do v.stats[k] = v.stats[k] / max[k] end end

    local p = D.preview
    zoom, heading = 1.0, p.w
    SetFocusPosAndVel(p.x, p.y, p.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(p.x, p.y, p.z)
    placeCam()
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 400, true, false)
    TriggerEvent('fr_ui:open', 'dealer', { categories = D.categories, vehicles = list, colors = D.colors })
    cb(true)
end)

AddEventHandler('fr_ui:nui:dealer:preview', function(d, cb)
    if not cam or not MODELS[d.model] then return cb(false) end
    token = token + 1
    local my = token
    cb(true)
    local hash = FR.loadModel(d.model)
    if my ~= token or not hash then return end    -- a newer click won; drop this one
    deletePreview()
    local p = D.preview
    RequestCollisionAtCoord(p.x, p.y, p.z)
    local veh = CreateVehicle(hash, p.x, p.y, p.z, heading, false, false)
    SetModelAsNoLongerNeeded(hash)
    preview = veh
    SetEntityCollision(veh, true, true)
    FR.waitFor(function() return HasCollisionLoadedAroundEntity(veh) end, 1500)
    if my ~= token then if DoesEntityExist(veh) then DeleteEntity(veh) end return end
    SetVehicleOnGroundProperly(veh)
    FreezeEntityPosition(veh, true)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleDoorsLocked(veh, 2)
    SetVehicleLights(veh, 2)
    SetVehicleEngineOn(veh, true, true, false)
    local col = FR.int(d.color, 0, 160) or 0
    SetVehicleColours(veh, col, col)
end)

AddEventHandler('fr_ui:nui:dealer:rotate', function(d, cb)
    heading = (heading + (tonumber(d.dx) or 0) * 0.4) % 360
    if preview then SetEntityHeading(preview, heading) end
    cb(true)
end)

AddEventHandler('fr_ui:nui:dealer:zoom', function(d, cb)
    zoom = math.max(0.55, math.min(1.6, zoom + (tonumber(d.d) or 0) * 0.08))
    if cam then placeCam() end
    cb(true)
end)

-- Hide HUD and radar while the showroom camera is up.
CreateThread(function()
    while true do
        if cam then HideHudAndRadarThisFrame() Wait(0) else Wait(500) end
    end
end)

AddEventHandler('fr_ui:closed', function(layer) if layer == 'dealer' then cleanup() end end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then cleanup() end end)

-- Showroom on the map: walk in to browse in person (same dealer as the hub "website").
CreateThread(function()
    local s = D.showroom
    if not s then return end
    local b = AddBlipForCoord(s.x, s.y, s.z)
    SetBlipSprite(b, 326)
    SetBlipColour(b, 3)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(Config.Strings.showroom)
    EndTextCommandSetBlipName(b)
    FR.point({ coords = s, radius = 1.5, label = Config.Strings.openDealer,
        cond = function() return LocalPlayer.state.bucket == 0 and not IsPedInAnyVehicle(PlayerPedId(), false) end,
        onPress = function() TriggerEvent('fr_ui:nui:garage:dealer', {}, function() end) end })
end)
