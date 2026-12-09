Modes.derby = {
    id = 'derby', order = 7, name = 'Derby', icon = '💥', hue = 20,
    description = 'Vehicles only. Smash everyone else. The last car running wins.',
    minPlayers = 2, maxPlayers = 16, duration = 360, lateJoin = false,
    startFreeze = 5, outTime = 5, zoneTime = 8,
    vehicles = { 'dominator', 'sabregt', 'granger', 'sandking', 'gauntlet' },
    text = { alive = 'Alive', eliminated = '%s was eliminated', outOfZone = 'Back in the arena!' },
    rules = { 'Stay in your vehicle — 5 seconds outside and you are out', 'Leaving the arena for 8 seconds eliminates you', 'Last car running wins' },
    rewards = { win = { xp = 650, money = 6500 } },
    maps = {
        { name = 'Port Yard', center = vector3(1010.0, -3150.0, 5.9), radius = 90.0 },
        { name = 'Sandy Airfield', center = vector3(1500.0, 3200.0, 40.4), radius = 110.0 },
    },
}
