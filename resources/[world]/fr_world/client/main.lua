-- Store blips and prompts, ATMs, using snacks/armor, the mugger chasing you, bounty target blips.
local S = Config.Strings
local function inFreeroam() return LocalPlayer.state.bucket == 0 and not LocalPlayer.state.garage and not LocalPlayer.state.house end
local function onFoot() return inFreeroam() and not IsPedInAnyVehicle(PlayerPedId(), false) end

-- Stores ----------------------------------------------------------------------------------------
CreateThread(function()
    for kind, st in pairs(Config.Stores) do
        for i, c in ipairs(st.points) do
            local b = AddBlipForCoord(c.x, c.y, c.z)
            SetBlipSprite(b, st.blip)
            SetBlipColour(b, st.color or 0)
            SetBlipScale(b, 0.7)
            SetBlipAsShortRange(b, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(st.label)
            EndTextCommandSetBlipName(b)
            FR.point({ coords = c, radius = 1.5, label = S.open:format(st.label), cond = onFoot, onPress = function()
                if st.creator then return TriggerEvent('fr_ui:nui:creator:open', { tabs = st.creator }, function() end) end
                local m = FR.await('world:store', { kind = kind, index = i })
                if m then TriggerEvent('fr_ui:open', 'menu', m) end
            end })
        end
    end
end)

-- ATMs: one prompt that follows the nearest ATM prop.
local FAR = vector3(0.0, 0.0, -1000.0)
local ATM_HASHES = {}
for _, m in ipairs({ 'prop_atm_01', 'prop_atm_02', 'prop_atm_03', 'prop_fleeca_atm' }) do ATM_HASHES[#ATM_HASHES + 1] = joaat(m) end

local function money(n) return '$' .. tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '') end

local function openAtm()
    local b = FR.await('bank:balance') or { cash = 0, bank = 0 }
    TriggerEvent('fr_ui:open', 'menu', { title = S.atmTitle, items = {
        { label = S.cash, right = money(b.cash) },
        { label = S.bank, right = money(b.bank) },
        { label = S.deposit, input = S.amount, call = 'bank:move', data = { dir = 'deposit' }, close = true },
        { label = S.withdraw, input = S.amount, call = 'bank:move', data = { dir = 'withdraw' }, close = true },
        { label = S.depositAll, call = 'bank:move', data = { dir = 'deposit', all = true }, close = true },
        { label = S.withdrawAll, call = 'bank:move', data = { dir = 'withdraw', all = true }, close = true },
        { icon = '💻', label = S.atmHack, desc = S.atmHackDesc, ['local'] = 'world:atmHack', close = true },
    } })
    PlaySoundFrontend(-1, 'ATM_WINDOW', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
end

local atm = { coords = FAR, radius = 1.3, label = S.atm, marker = false, cond = onFoot, onPress = openAtm }
FR.point(atm)
CreateThread(function()
    while true do
        local pos, found = GetEntityCoords(PlayerPedId()), nil
        for _, h in ipairs(ATM_HASHES) do
            local obj = GetClosestObjectOfType(pos.x, pos.y, pos.z, 3.0, h, false, false, false)
            if obj ~= 0 then found = GetOffsetFromEntityInWorldCoords(obj, 0.0, -0.7, 1.0) break end
        end
        atm.coords = found or FAR
        Wait(found and 250 or 1000)
    end
end)

-- Inventory: the server takes the item, then the effect is applied here.
function ApplyItem(it)   -- global: also used by the quick-use keys in client/extras.lua
    local ped = PlayerPedId()
    if it.kind == 'snack' then
        if not IsPedInAnyVehicle(ped, false) then
            local dict = 'mp_player_inteat@burger'
            RequestAnimDict(dict)
            FR.waitFor(function() return HasAnimDictLoaded(dict) end, 1000)
            TaskPlayAnim(ped, dict, 'mp_player_int_eat_burger', 8.0, -8.0, 2500, 49, 0, false, false, false)
            RemoveAnimDict(dict)
        end
        SetEntityHealth(ped, math.min(GetEntityMaxHealth(ped), GetEntityHealth(ped) + it.heal))
    else
        SetPedArmour(ped, math.max(GetPedArmour(ped), it.armor))
    end
    FR.notify(S.ate:format(it.label), 'success')
end

AddEventHandler('fr_ui:nui:world:use', function(d, cb)
    local it = FR.await('world:use', d)
    if not it then return cb(false) end
    cb(true)
    ApplyItem(it)
end)

-- Mugger: a hostile NPC (only on the target's screen) runs to you; if it reaches you it takes your cash.
RegisterNetEvent('fr_world:mugger', function()
    CreateThread(function()
        FR.notify(S.muggerComing, 'warn')
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local ok, node = GetClosestVehicleNode(pos.x - 60.0, pos.y - 60.0, pos.z, 1, 3.0, 0)
        local at = ok and node or pos + vector3(-40.0, -40.0, 0.0)
        local hash = FR.loadModel('g_m_y_mexgoon_01')
        local mug = CreatePed(4, hash, at.x, at.y, at.z + 1.0, 0.0, false, true)
        SetModelAsNoLongerNeeded(hash)
        SetBlockingOfNonTemporaryEvents(mug, true)
        SetPedKeepTask(mug, true)
        local blip = AddBlipForEntity(mug)
        SetBlipColour(blip, 1)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(S.muggerBlip)
        EndTextCommandSetBlipName(blip)
        local deadline, result = GetGameTimer() + Config.Mugger.timeout * 1000, 'failed'
        while GetGameTimer() < deadline and inFreeroam() do
            ped = PlayerPedId()
            if IsEntityDead(mug) then break end
            if IsEntityDead(ped) then break end
            if #(GetEntityCoords(mug) - GetEntityCoords(ped)) < 1.8 then result = 'mugged' break end
            TaskGoToEntity(mug, ped, -1, 1.0, 3.0, 1073741824, 0)
            Wait(1000)
        end
        FR.await('world:mugged', { failed = result ~= 'mugged' })
        RemoveBlip(blip)
        if not IsEntityDead(mug) then TaskSmartFleePed(mug, PlayerPedId(), 200.0, -1, false, false) end
        SetTimeout(15000, function() if DoesEntityExist(mug) then DeleteEntity(mug) end end)
    end)
end)
