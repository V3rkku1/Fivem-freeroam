-- Dealer website: stat bars from model data, local (non-networked) preview car under a scripted camera.
local D = Config.Dealer
local cam, preview, heading = nil, nil, D.preview.w
local MODELS = {}
for _, v in ipairs(D.vehicles) do MODELS[v.model] = true end

local function cleanup()
    if preview then DeleteEntity(preview) preview = nil end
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
        local st = {
            speed = GetVehicleModelEstimatedMaxSpeed(h), accel = GetVehicleModelAcceleration(h),
            braking = GetVehicleModelMaxBraking(h), handling = GetVehicleModelEstimatedAgility(h),
        }
        for k, x in pairs(st) do max[k] = math.max(max[k], x) end
        list[#list + 1] = { model = v.model, label = v.label, category = v.category, price = v.price, stats = st }
    end
    for _, v in ipairs(list) do for k in pairs(v.stats) do v.stats[k] = v.stats[k] / max[k] end end

    local p, c = D.preview, D.camera
    SetFocusPosAndVel(p.x, p.y, p.z, 0.0, 0.0, 0.0)
    cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', c.x, c.y, c.z, 0.0, 0.0, 0.0, 50.0, false, 0)
    PointCamAtCoord(cam, p.x, p.y, p.z + 0.4)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 400, true, false)
    TriggerEvent('fr_ui:open', 'dealer', { categories = D.categories, vehicles = list, colors = D.colors })
    cb(true)
end)

AddEventHandler('fr_ui:nui:dealer:preview', function(d, cb)
    if not cam or not MODELS[d.model] then return cb(false) end
    local hash = FR.loadModel(d.model)
    if preview then DeleteEntity(preview) end
    local p = D.preview
    preview = CreateVehicle(hash, p.x, p.y, p.z, heading, false, false)
    SetModelAsNoLongerNeeded(hash)
    FreezeEntityPosition(preview, true)
    SetVehicleDirtLevel(preview, 0.0)
    SetVehicleColours(preview, FR.int(d.color, 0, 160) or 0, FR.int(d.color, 0, 160) or 0)
    cb(true)
end)

AddEventHandler('fr_ui:nui:dealer:rotate', function(d, cb)
    heading = (heading + (tonumber(d.dx) or 0) * 0.4) % 360
    if preview then SetEntityHeading(preview, heading) end
    cb(true)
end)

AddEventHandler('fr_ui:closed', function(layer) if layer == 'dealer' then cleanup() end end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then cleanup() end end)
