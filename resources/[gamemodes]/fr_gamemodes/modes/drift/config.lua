Modes.drift = {
    id = 'drift', order = 11, name = 'Drift', icon = '🌀', hue = 300,
    description = 'Slide for points. Chain drifts to grow the multiplier, bank before you crash. Top score wins.',
    minPlayers = 1, maxPlayers = 12, duration = 300, lateJoin = true, countdown = 10,
    startFreeze = 5, ghost = true,                 -- ghosted the whole match: no wrecking other drifters
    driftTyres = true,                             -- reduced grip so every car slides (SetVehicleReduceGrip)
    vehicles = { 'futo', 'elegy2', 'banshee', 'sentinel', 'blista2' },
    options = { { key = 'vehicle', label = 'Vehicle', type = 'vehicle' } },
    -- Scoring (client): points/s = angle(deg) * speed(m/s) * rate while angle >= minAngle and speed >= minSpeed.
    -- Each second in a chain adds multStep to the multiplier (max multMax). A chain banks after chainGap s without
    -- drifting; a crash (body damage) or leaving the zone loses it. Banked = chain points * multiplier.
    score = { rate = 0.5, minAngle = 12, maxAngle = 100, minSpeed = 8.0, multStep = 0.2, multMax = 5.0, chainGap = 1.8, crashDamage = 5.0 },
    maxRate = 15000,                               -- server cap: banked points per second of chain
    grades = { { 0, 'DRIFT' }, { 5000, 'GREAT DRIFT' }, { 15000, 'AWESOME DRIFT' }, { 35000, 'INSANE DRIFT' }, { 75000, 'LEGENDARY DRIFT' } },
    shout = 75000,                                 -- chains this big are announced to the lobby
    text = { pos = 'Position', score = 'Score', best = 'Best chain', goal = 'Highest score wins · E resets the car', banked = 'BANKED',
        lost = 'CHAIN LOST', outOfZone = 'Back in the zone!', bigChain = '%s banked a %s drift!' },
    rules = { 'Slide sideways to build a chain; keep sliding to grow the multiplier', 'Hit anything and the chain is lost',
        'Stop drifting for 2 seconds to bank it', 'Press E to reset your car' },
    rewards = { win = { xp = 700, money = 7000 }, objective = { xp = 20, money = 100 } },
    maps = {
        { name = 'LSIA Tarmac', start = vector4(-1336.0, -3044.0, 13.9, 240.0), center = vector3(-1300.0, -3000.0, 13.9), radius = 320.0 },
        { name = 'Port Yard', start = vector4(1010.0, -3150.0, 5.9, 90.0), center = vector3(1010.0, -3100.0, 5.9), radius = 180.0 },
        { name = 'Sandy Airfield', start = vector4(1720.0, 3270.0, 41.1, 105.0), center = vector3(1500.0, 3200.0, 40.5), radius = 300.0 },
    },
}
