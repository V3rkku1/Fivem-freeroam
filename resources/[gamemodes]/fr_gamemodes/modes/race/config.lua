Modes.race = {
    id = 'race', order = 3, name = 'Racing', icon = '🏁', hue = 190,
    description = 'Grid start, checkpoints and laps. Bring your own car or take the house car.',
    minPlayers = 1, maxPlayers = 12, duration = 600, lateJoin = false, countdown = 10,
    startFreeze = 5, ghostStart = 10, finishWindow = 30, radius = 12.0,
    options = { { key = 'vehicle', label = 'Vehicle', type = 'vehicle' } },
    text = { lap = 'Lap', pos = 'Position', cp = 'Checkpoint %s/%s', finished = '%s finished %s', respawn = 'Press E to respawn at the last checkpoint', time = 'Time (s)', checkpoints = 'Checkpoints' },
    rules = { 'Ghosted for the first 10 seconds', 'Press E to respawn at your last checkpoint', 'Race ends 30 seconds after the winner finishes' },
    rewards = { win = { xp = 700, money = 7000 }, objective = { xp = 25, money = 100 } },
    maps = {
        { name = 'Sandy Airfield Sprint', laps = 2, vehicle = 'sultan', start = vector4(1720.0, 3270.0, 41.1, 105.0), checkpoints = {
            vector3(1500.0, 3200.0, 41.0), vector3(1250.0, 3130.0, 40.5), vector3(1070.0, 3080.0, 40.5),
            vector3(1250.0, 3190.0, 40.5), vector3(1500.0, 3260.0, 41.0), vector3(1720.0, 3300.0, 41.0) } },
        { name = 'LSIA Loop', laps = 3, vehicle = 'elegy2', start = vector4(-1336.0, -3044.0, 13.9, 240.0), checkpoints = {
            vector3(-1150.0, -2950.0, 13.9), vector3(-1000.0, -3150.0, 13.9), vector3(-1200.0, -3300.0, 13.9),
            vector3(-1500.0, -3150.0, 13.9), vector3(-1600.0, -2900.0, 13.9), vector3(-1380.0, -2990.0, 13.9) } },
    },
}
