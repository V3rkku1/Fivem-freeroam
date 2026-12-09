-- Copy this folder to modes/<id>/ and rename `template` everywhere. Loaded on server AND client.
-- Every string, number, spawn and reward lives here; server.lua only holds logic.
Modes.template = {
    id = 'template', order = 99, name = 'My Mode', icon = '★', hue = 200,
    description = 'One-line pitch shown on the hub card.',
    minPlayers = 2, maxPlayers = 16,
    duration = 600,            -- s; omit for no timer. Timer end calls onTimeout (default: leader wins)
    lateJoin = true,           -- join while running (onPlayerJoin or a plain respawn)
    -- partyOnly = true,       -- private lobby per party (co-op)
    -- countdown = 10, respawnDelay = 4000, friendlyFire = false, respawn = false (one life)
    teams = {                  -- {} or omit for no teams. ratio weights team sizes (1 cop : 2 robbers)
        { id = 'red', name = 'Red', color = '#ff5d6c', blip = 1 },
        { id = 'blue', name = 'Blue', color = '#5aa9ff', blip = 3 },
    },
    weapons = { { name = 'WEAPON_CARBINERIFLE', ammo = 400 } },
    armor = 50,
    -- Lobby options picked by the party leader: choices -> value; type = 'vehicle' -> index into fr_garage race list.
    options = { { key = 'limit', label = 'Score limit', choices = { { label = '10', value = 10 }, { label = '25', value = 25 } } } },
    -- Overrides Config.Rewards per key: win, kill, objective, participation = { xp, money }.
    rewards = { win = { xp = 600, money = 6000 } },
    text = { goal = 'First team to %s' },
    rules = { 'Shown in the detail panel' },
    maps = {                   -- rotated per match; spawns[team] or a flat list
        { name = 'Legion Square', spawns = {
            red = GMU.ring(vector3(110.0, -1000.0, 29.4), 6.0, 8), blue = GMU.ring(vector3(280.0, -870.0, 29.2), 6.0, 8) } },
    },
}
