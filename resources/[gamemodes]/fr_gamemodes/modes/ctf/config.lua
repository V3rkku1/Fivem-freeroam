Modes.ctf = {
    id = 'ctf', order = 4, name = 'Capture the Flag', icon = '⚐', hue = 330,
    description = "Steal the enemy flag and bring it home while yours is safe.",
    minPlayers = 2, maxPlayers = 16, duration = 720, lateJoin = true,
    teams = {
        { id = 'red', name = 'Red', color = '#ff5d6c', blip = 1 },
        { id = 'blue', name = 'Blue', color = '#5b8cff', blip = 3 },
    },
    captureLimit = 3, pickupRadius = 2.5, baseRadius = 4.0, autoReturn = 30, respawnDelay = 5000,
    weapons = { { name = 'WEAPON_SMG', ammo = 600 }, { name = 'WEAPON_PISTOL', ammo = 200 } },
    armor = 25,
    text = { flag = '%s flag', base = '%s base', taken = '%s took the %s flag!', dropped = '%s flag dropped', returned = '%s flag returned',
        captured = '%s captured the %s flag!', carrying = 'You have the flag — bring it to your base!', drop = 'Press G to drop the flag' },
    rules = { 'Touch the enemy flag to pick it up', 'Bring it to your base while your own flag is home', 'Touch your dropped flag to return it', 'First to 3 captures wins' },
    rewards = { objective = { xp = 200, money = 1500 } },
    maps = {
        { name = 'Port of Los Santos',
          bases = { red = vector3(930.0, -3030.0, 5.9), blue = vector3(1120.0, -3270.0, 5.9) },
          spawns = { red = GMU.ring(vector3(930.0, -3030.0, 5.9), 8.0, 8), blue = GMU.ring(vector3(1120.0, -3270.0, 5.9), 8.0, 8) } },
        { name = 'LSIA', bases = { red = vector3(-1150.0, -2860.0, 13.9), blue = vector3(-1400.0, -3050.0, 13.9) },
          spawns = { red = GMU.ring(vector3(-1150.0, -2860.0, 13.9), 8.0, 8), blue = GMU.ring(vector3(-1400.0, -3050.0, 13.9), 8.0, 8) } },
    },
}
