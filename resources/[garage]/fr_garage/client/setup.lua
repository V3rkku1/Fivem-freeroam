-- Admin garage setup: a freecam to place the entry spot, the elevator (multi-floor garages) and one parking bay per car.
-- Starts by itself the first time an admin enters an interior with no layout; /frgaragesetup redoes it.
-- Skipped: gizmo libraries; a camera raycast plus a see-through car is enough to place spots precisely.
local S = Config.Strings
local active = false

local function camDir(rx, rz)
    rx, rz = math.rad(rx), math.rad(rz)
    return vector3(-math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx))
end

local function aim(cam, ignore)
    local p, r = GetCamCoord(cam), GetCamRot(cam, 2)
    local to = p + camDir(r.x, r.z) * 40.0
    local _, hit, c = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(p.x, p.y, p.z, to.x, to.y, to.z, 1 + 16, ignore, 7))
    return hit == 1 and c or nil
end

local function ghost(hash, c, heading, alpha)
    local v = CreateVehicle(hash, c.x, c.y, c.z, heading, false, false)
    SetEntityCollision(v, false, false)
    FreezeEntityPosition(v, true)
    SetEntityAlpha(v, alpha, false)
    return v
end

local function marker(c, r, g, b)
    DrawMarker(1, c.x, c.y, c.z, 0, 0, 0, 0, 0, 0, 1.2, 1.2, 0.8, r, g, b, 170, false, false, 2, false, nil, nil, false)
end

local function run()
    FR.waitFor(function() return LocalPlayer.state.garage ~= nil end, 3000)   -- state bag may land after the event
    local g = LocalPlayer.state.garage
    if active or not g or not g.need then return end
    active = true
    local steps = { { kind = 'entry', label = S.setupEntry } }
    if g.hasElevator then steps[#steps + 1] = { kind = 'elevator', label = S.setupElevator } end
    for i = 1, g.need do steps[#steps + 1] = { kind = 'bay', label = S.setupBay:format(i, g.need) } end

    local ped = PlayerPedId()
    local hash = FR.loadModel('sultan')
    local start = GetEntityCoords(ped)
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', start.x, start.y, start.z + 1.0, 0.0, 0.0, GetEntityHeading(ped), 60.0, true, 2)
    RenderScriptCams(true, false, 0, true, true)
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, false, false)
    local preview = ghost(hash, start, 0.0, 170)
    local placed, ghosts, heading, cancelled = {}, {}, 0.0, false

    while #placed < #steps and LocalPlayer.state.garage do
        DisableAllControlActions(0)
        local rot = GetCamRot(cam, 2)
        local rx = math.max(-89.0, math.min(89.0, rot.x - GetDisabledControlNormal(0, 2) * 8.0))
        local rz = rot.z - GetDisabledControlNormal(0, 1) * 8.0
        SetCamRot(cam, rx, 0.0, rz, 2)
        local right = vector3(math.cos(math.rad(rz)), math.sin(math.rad(rz)), 0.0)
        local move = camDir(rx, rz) * (GetDisabledControlNormal(0, 32) - GetDisabledControlNormal(0, 33))
            + right * (GetDisabledControlNormal(0, 35) - GetDisabledControlNormal(0, 34))
            + vector3(0.0, 0.0, (IsDisabledControlPressed(0, 22) and 1.0 or 0.0) - (IsDisabledControlPressed(0, 36) and 1.0 or 0.0))
        SetCamCoord(cam, GetCamCoord(cam) + move * (IsDisabledControlPressed(0, 21) and 0.5 or 0.12))
        if IsDisabledControlJustPressed(0, 241) then heading = heading + 5.0 end
        if IsDisabledControlJustPressed(0, 242) then heading = heading - 5.0 end

        local step = steps[#placed + 1]
        FR.help(S.setupStep:format(step.label))
        local hit = aim(cam, preview)
        SetEntityVisible(preview, hit ~= nil and step.kind == 'bay', false)
        if hit and step.kind == 'bay' then
            SetEntityCoordsNoOffset(preview, hit.x, hit.y, hit.z + 0.5, false, false, false)
            SetEntityHeading(preview, heading)
        elseif hit then
            marker(hit, 120, 170, 255)
        end
        for _, p in ipairs(placed) do if p.kind ~= 'bay' then marker(vector3(p.x, p.y, p.z - 1.0), 60, 220, 120) end end

        if hit and IsDisabledControlJustPressed(0, 201) then         -- Enter: place
            local bay = step.kind == 'bay'
            local p = { kind = step.kind, x = hit.x, y = hit.y, z = hit.z + (bay and 0.5 or 1.0), w = bay and heading or rz }
            placed[#placed + 1] = p
            if bay then ghosts[#placed] = ghost(hash, p, heading, 120) end
            PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        elseif IsDisabledControlJustPressed(0, 194) and #placed > 0 then   -- Backspace: undo
            if ghosts[#placed] then DeleteEntity(ghosts[#placed]) ghosts[#placed] = nil end
            placed[#placed] = nil
            PlaySoundFrontend(-1, 'BACK', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        elseif IsDisabledControlJustPressed(0, 200) then              -- Esc: cancel
            cancelled = true
            break
        end
        Wait(0)
    end

    local data = { bays = {} }
    for _, p in ipairs(placed) do
        if p.kind == 'bay' then data.bays[#data.bays + 1] = p else data[p.kind] = p end
    end
    DeleteEntity(preview)
    for _, v in pairs(ghosts) do DeleteEntity(v) end
    SetModelAsNoLongerNeeded(hash)
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(cam, false)
    SetEntityVisible(ped, true, false)
    FreezeEntityPosition(ped, false)

    if not cancelled and #placed == #steps and FR.await('garage:saveLayout', data) then
        SetEntityCoords(ped, data.entry.x, data.entry.y, data.entry.z, false, false, false, false)
        SetEntityHeading(ped, data.entry.w)
    else
        FR.notify(S.setupCancelled, 'error')
        if LocalPlayer.state.garage then FR.await('garage:leave', {}) end
    end
    active = false
end

RegisterNetEvent('fr_garage:setup', function() CreateThread(run) end)
RegisterCommand('frgaragesetup', function() CreateThread(function() FR.await('garage:setup') end) end, false)
