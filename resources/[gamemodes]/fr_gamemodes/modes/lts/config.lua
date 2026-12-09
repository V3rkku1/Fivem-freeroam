Modes.lts = {
    id = 'lts', order = 6, name = 'Last Team Standing', icon = '🛡', hue = 150,
    description = 'No respawns. The zone shrinks. Last team alive wins.',
    minPlayers = 2, maxPlayers = 16, duration = 480, lateJoin = false,
    teams = {
        { id = 'alpha', name = 'Alpha', color = '#ff5d6c', blip = 1 },
        { id = 'bravo', name = 'Bravo', color = '#5b8cff', blip = 3 },
    },
    shrink = { startRadius = 220.0, endRadius = 25.0, delay = 30, time = 300 },
    outsideDamage = 8,
    text = { radius = 'Zone radius %dm' },   -- health per second outside the zone
    weapons = { { name = 'WEAPON_SPECIALCARBINE', ammo = 400 }, { name = 'WEAPON_HEAVYPISTOL', ammo = 120 }, { name = 'WEAPON_STICKYBOMB', ammo = 1 } },
    armor = 100,
    rules = { 'One life each — eliminated players spectate', 'The zone shrinks after 30 seconds', 'Outside the zone you take damage' },
    maps = {
        { name = 'Port of Los Santos', center = vector3(1010.0, -3150.0, 5.9), spawns = {
            alpha = GMU.ring(vector3(900.0, -3050.0, 5.9), 6.0, 8), bravo = GMU.ring(vector3(1120.0, -3250.0, 5.9), 6.0, 8) } },
        { name = 'Sandy Shores', center = vector3(1700.0, 3650.0, 35.0), spawns = {
            alpha = GMU.ring(vector3(1620.0, 3560.0, 35.4), 6.0, 8), bravo = GMU.ring(vector3(1790.0, 3740.0, 34.0), 6.0, 8) } },
    },
}
