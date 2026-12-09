Modes.ffa = {
    id = 'ffa', order = 2, name = 'Free-For-All', icon = '☠', hue = 280,
    description = 'Everyone for themselves. First to the kill limit wins.',
    minPlayers = 2, maxPlayers = 16, duration = 600, lateJoin = true,
    killLimit = 25, respawnDelay = 3000,
    weapons = { { name = 'WEAPON_ASSAULTRIFLE', ammo = 600 }, { name = 'WEAPON_PUMPSHOTGUN', ammo = 60 }, { name = 'WEAPON_PISTOL', ammo = 200 } },
    armor = 25,
    bots = { count = 7 },   -- practice opponents
    text = { you = 'You', leader = 'Leader', goal = 'First to %s kills' },
    rules = { 'First to 25 kills wins', 'Respawn after 3 seconds at a random point' },
    maps = {
        { name = 'Legion Square', spawns = GMU.ring(vector3(195.0, -935.0, 30.7), 35.0, 12) },
        { name = 'Port Container Yard', spawns = GMU.ring(vector3(1010.0, -3150.0, 5.9), 60.0, 12) },
        { name = 'Vinewood Bowl', spawns = GMU.ring(vector3(686.0, 577.0, 130.5), 30.0, 12) },
    },
}
