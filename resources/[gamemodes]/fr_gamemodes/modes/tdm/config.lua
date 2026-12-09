Modes.tdm = {
    id = 'tdm', order = 1, name = 'Team Deathmatch', icon = '⚔', hue = 0,
    description = 'Two teams, one score limit. Respawn in waves.',
    minPlayers = 2, maxPlayers = 16, duration = 600, lateJoin = true,
    teams = {
        { id = 'red', name = 'Red', color = '#ff5d6c', blip = 1 },
        { id = 'blue', name = 'Blue', color = '#5b8cff', blip = 3 },
    },
    scoreLimit = 50, waveInterval = 8,
    weapons = { { name = 'WEAPON_CARBINERIFLE', ammo = 600 }, { name = 'WEAPON_PISTOL', ammo = 200 }, { name = 'WEAPON_GRENADE', ammo = 2 } },
    armor = 50,
    bots = { count = 7 },   -- practice opponents
    rules = { 'First team to 50 kills wins', 'Dead players respawn together every 8 seconds', 'No friendly fire' },
    rewards = { win = { xp = 600, money = 6000 } },
    text = { wave = 'Next wave in %ss · first to %s' },
    maps = {
        { name = 'Port of Los Santos', spawns = {
            red = GMU.ring(vector3(960.0, -3060.0, 5.9), 8.0, 8), blue = GMU.ring(vector3(1100.0, -3250.0, 5.9), 8.0, 8) } },
        { name = 'LSIA Hangars', spawns = {
            red = GMU.ring(vector3(-1150.0, -2860.0, 13.9), 8.0, 8), blue = GMU.ring(vector3(-1380.0, -3040.0, 13.9), 8.0, 8) } },
        { name = 'Sandy Airfield', spawns = {
            red = GMU.ring(vector3(1700.0, 3260.0, 41.1), 8.0, 8), blue = GMU.ring(vector3(1380.0, 3160.0, 40.9), 8.0, 8) } },
    },
}
