Modes.koth = {
    id = 'koth', order = 5, name = 'King of the Hill', icon = '♛', hue = 45,
    description = 'Hold the zone with your team to run your clock.',
    minPlayers = 2, maxPlayers = 16, duration = 600, lateJoin = true,
    teams = {
        { id = 'gold', name = 'Gold', color = '#ffb547', blip = 5 },
        { id = 'teal', name = 'Teal', color = '#3ddc97', blip = 2 },
    },
    target = 180,
    text = { hill = 'Hill', empty = 'Zone empty', contested = 'Contested!', holds = '%s holds the hill' },   -- seconds of uncontested control to win
    weapons = { { name = 'WEAPON_SMG', ammo = 600 }, { name = 'WEAPON_PISTOL', ammo = 200 } },
    armor = 50,
    bots = { count = 6 },   -- practice opponents
    rules = { 'A team scores 1 point per second while it alone holds the zone', 'Contested zones score nothing', 'First to 180 wins' },
    maps = {
        { name = 'Legion Square', zone = { x = 195.0, y = -935.0, z = 30.7, radius = 18.0 }, spawns = {
            gold = GMU.ring(vector3(110.0, -1000.0, 29.4), 6.0, 8), teal = GMU.ring(vector3(280.0, -870.0, 29.2), 6.0, 8) } },
        { name = 'Port Crane', zone = { x = 1010.0, y = -3150.0, z = 5.9, radius = 20.0 }, spawns = {
            gold = GMU.ring(vector3(920.0, -3050.0, 5.9), 6.0, 8), teal = GMU.ring(vector3(1100.0, -3250.0, 5.9), 6.0, 8) } },
    },
}
