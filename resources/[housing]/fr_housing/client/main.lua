-- Apartments client: map blips (owned = green house, for sale = white), door prompts, entering, exit marker.
local S = Config.Strings
local owned, blips = {}, {}

local function refreshBlips()
    for _, b in pairs(blips) do RemoveBlip(b) end
    blips = {}
    for _, h in ipairs(Config.Houses) do
        local mine = owned[h.id]
        local b = AddBlipForCoord(h.entrance.x, h.entrance.y, h.entrance.z)
        SetBlipSprite(b, h.blip or h.office and 475 or mine and 40 or 374)
        SetBlipColour(b, mine and 2 or 0)
        SetBlipScale(b, mine and 0.9 or 0.7)
        SetBlipAsShortRange(b, not mine)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(h.biz and h.label or h.office and (mine and S.officeBlip or S.officeForSale) or mine and S.home or S.forSale)
        EndTextCommandSetBlipName(b)
        blips[h.id] = b
    end
end

RegisterNetEvent('fr_housing:owned', function(list)
    owned = {}
    for _, id in ipairs(list or {}) do owned[id] = true end
    refreshBlips()
end)

local function money(n) return tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end

local function enter(h)
    local r = FR.await('house:enter', { id = h.id })
    if not r then return end
    DoScreenFadeOut(400)
    FR.waitFor(IsScreenFadedOut, 1000)
    local c, ped = r.spot, PlayerPedId()
    RequestCollisionAtCoord(c.x, c.y, c.z)
    SetEntityCoordsNoOffset(ped, c.x, c.y, c.z, false, false, false)
    SetEntityHeading(ped, c.w)
    FreezeEntityPosition(ped, true)
    FR.waitFor(function() return HasCollisionLoadedAroundEntity(ped) end, 4000)
    FreezeEntityPosition(ped, false)
    PlaySoundFrontend(-1, 'DOOR_BUZZ', 'MP_PLAYER_APARTMENT', true)
    DoScreenFadeIn(500)
end

local function leave()
    DoScreenFadeOut(400)
    FR.waitFor(IsScreenFadedOut, 1000)
    FR.await('house:leave')
    Wait(300)
    DoScreenFadeIn(500)
end

-- Door prompts outside: one for owners (enter), one for everyone else (listing + buy).
local function outside() return LocalPlayer.state.bucket == 0 and not IsPedInAnyVehicle(PlayerPedId(), false) end
for _, h in ipairs(Config.Houses) do
    local door = vector3(h.entrance.x, h.entrance.y, h.entrance.z)
    FR.point({ coords = door, radius = 1.5, label = h.office and S.enterOffice or h.biz and S.enterBiz or S.enter,
        cond = function() return owned[h.id] and outside() end,
        onPress = function() enter(h) end })
    FR.point({ coords = door, radius = 1.5, label = S.view,
        cond = function() return not owned[h.id] and outside() end,
        onPress = function()
            TriggerEvent('fr_ui:open', 'menu', { title = h.label, items = {
                { label = S.listing:format(Config.Interiors[h.interior].label, h.area), desc = S.openHub },
                { label = S.buyFor:format(money(h.price)), right = (h.rank or 1) > 1 and S.needRank:format(h.rank) or '',
                  call = 'house:buy', data = { id = h.id }, close = true },
            } })
        end })
end

-- Office/yacht interiors are IPLs, businesses need entity sets; load them for everyone.
CreateThread(function()
    for _, i in pairs(Config.Interiors) do
        for _, ipl in ipairs(type(i.ipl) == 'table' and i.ipl or { i.ipl }) do RequestIpl(ipl) end
        if i.sets then
            local id = GetInteriorAtCoords(i.spot.x, i.spot.y, i.spot.z)
            for _, set in ipairs(i.sets) do ActivateInteriorEntitySet(id, set) end
            RefreshInterior(id)
        end
    end
end)

-- In-property section of the M menu: wardrobe, garage elevator, office safe, leave.
AddEventHandler('fr_ui:nui:house:menu', function(_, cb)
    local st = LocalPlayer.state.house
    local h
    for _, x in ipairs(Config.Houses) do if st and x.id == st.id then h = x end end
    if not h then return cb(false) end
    local items = { { label = S.wardrobe, ['local'] = 'creator:open', data = { tabs = { 'apparel', 'hair' } }, close = true } }
    if h.garage then items[#items + 1] = { label = S.toGarage, desc = S.toGarageDesc, call = 'house:toGarage', close = true } end
    if st.heist and GetResourceState('fr_world') == 'started' then
        items[#items + 1] = { label = S.heist, desc = S.heistDesc, call = 'heist:menu' }
    end
    if h.office or h.biz then
        local o, amount = h.biz or Config.Office, FR.await('house:safe') or 0
        items[#items + 1] = { label = S.safe, right = '$' .. money(amount), desc = S.safeDesc:format(o.interval // 60, money(o.cap)),
            call = 'house:safe', data = { collect = true }, close = true }
    end
    items[#items + 1] = { label = S.leaveMenu, call = 'house:leave', close = true }
    cb({ title = h.office and S.menuOffice or h.biz and S.menuBiz or S.menuApartment, items = items })
end)

-- Exit marker inside (at the arrival spot) + wardrobe hint via the interaction menu (M).
for name, i in pairs(Config.Interiors) do
    FR.point({
        coords = vector3(i.spot.x, i.spot.y, i.spot.z), radius = 1.2, label = S.leave,
        cond = function() local st = LocalPlayer.state.house return st and st.interior == name end,
        onPress = leave,
    })
end

AddEventHandler('fr_ui:nui:house:gps', function(d, cb)
    for _, h in ipairs(Config.Houses) do
        if h.id == d.id then SetNewWaypoint(h.entrance.x, h.entrance.y) end
    end
    cb(true)
end)

-- Dying inside (rare) sends you back outside so the freeroam respawn flow takes over.
CreateThread(function()
    while true do
        Wait(1000)
        if LocalPlayer.state.house and IsEntityDead(PlayerPedId()) then FR.await('house:leave') end
    end
end)
