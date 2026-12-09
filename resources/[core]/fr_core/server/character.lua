-- Character name and appearance. The client builds the look; the server clamps every value and stores it.
-- First-time creation runs in a private routing bucket so nobody sees the half-made character.
local Creating = {}   -- src -> bucket

local function num(v, min, max, int)
    v = tonumber(v)
    if not v or v ~= v then return min end
    if int then v = math.floor(v) end
    return math.max(min, math.min(max, v))
end

local COMPS = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local PROPS = { 0, 1, 2, 6, 7 }

-- Rebuild the appearance from known keys only. Keys of maps are strings so JSON round-trips cleanly.
local function sanitize(a)
    if type(a) ~= 'table' then return nil end
    local o = {
        sex = a.sex == 'f' and 'f' or 'm',
        mother = num(a.mother, 0, 45, true), father = num(a.father, 0, 45, true),
        shape = num(a.shape, 0, 1), skin = num(a.skin, 0, 1), eyes = num(a.eyes, 0, 31, true),
        face = {}, overlays = {}, clothes = {}, props = {},
    }
    local face = type(a.face) == 'table' and a.face or {}
    for i = 1, 20 do o.face[i] = num(face[i] or 0, -1, 1) end
    local h = type(a.hair) == 'table' and a.hair or {}
    o.hair = { style = num(h.style, 0, 500, true), color = num(h.color, 0, 63, true), hl = num(h.hl, 0, 63, true) }
    local ov = type(a.overlays) == 'table' and a.overlays or {}
    for i = 0, 12 do
        local x = ov[tostring(i)]
        if type(x) == 'table' then o.overlays[tostring(i)] = { v = num(x.v, 0, 255, true), o = num(x.o, 0, 1), c = num(x.c, 0, 63, true) } end
    end
    local cl = type(a.clothes) == 'table' and a.clothes or {}
    for _, c in ipairs(COMPS) do
        local x = cl[tostring(c)]
        if type(x) == 'table' then o.clothes[tostring(c)] = { d = num(x.d, 0, 1000, true), t = num(x.t, 0, 100, true) } end
    end
    local pr = type(a.props) == 'table' and a.props or {}
    for _, p in ipairs(PROPS) do
        local x = pr[tostring(p)]
        if type(x) == 'table' then o.props[tostring(p)] = { d = num(x.d, -1, 1000, true), t = num(x.t, 0, 100, true) } end
    end
    return o
end

local function namePart(s)
    s = type(s) == 'string' and s:match('^%s*(.-)%s*$') or ''
    if #s < 2 or #s > 14 or not s:match("^%a[%a'%-]*$") then return nil end
    return s:sub(1, 1):upper() .. s:sub(2)
end

local function endCreating(src)
    local b = Creating[src]
    if not b then return end
    Creating[src] = nil
    if GetPlayerName(src) then exports.fr_core:setBucket(src, 0) end
    exports.fr_core:freeBucket(b)
end

-- Start the creator. First time: private bucket + the creator room. Later: edit in place (not during a match).
FR.callback('core:creator:begin', function(src)
    local p = CORE.Players[src]
    if not p then return nil end
    if p.charName and p.appearance then
        if Player(src).state.match then return nil end
        return { first = false, appearance = p.appearance }
    end
    if not Creating[src] then
        Creating[src] = exports.fr_core:allocBucket()
        exports.fr_core:setBucket(src, Creating[src])
    end
    local r = Config.Creator.room
    return { first = true, room = { x = r.x, y = r.y, z = r.z, w = r.w }, appearance = p.appearance }
end, 1)

FR.callback('core:character:save', function(src, d)
    local p = CORE.Players[src]
    if not p or type(d) ~= 'table' then return false end
    local a = sanitize(d.appearance)
    if not a then return false end
    local first = p.charName == nil
    if first then
        local f, l = namePart(d.first), namePart(d.last)
        if not f or not l then FR.notify(src, Config.Strings.badName, 'error') return false end
        p.charName = f .. ' ' .. l
        p.name = p.charName
        Player(src).state:set('name', p.name, true)
    end
    p.appearance = a
    MySQL.update.await('UPDATE players SET char_name = ?, name = ?, appearance = ? WHERE id = ?', { p.charName, p.name, json.encode(a), p.id })
    endCreating(src)
    CORE.push(p)
    if first then TriggerEvent('fr:bus:characterDone', src, p.id) else FR.notify(src, Config.Strings.charSaved, 'success') end
    return { ok = true, appearance = a, name = p.name }
end, 2)

AddEventHandler('playerDropped', function()
    local b = Creating[source]
    Creating[source] = nil
    if b then exports.fr_core:freeBucket(b) end
end)

exports('needsCharacter', function(src)
    local p = CORE.Players[src]
    return p ~= nil and (p.charName == nil or p.appearance == nil)
end)
