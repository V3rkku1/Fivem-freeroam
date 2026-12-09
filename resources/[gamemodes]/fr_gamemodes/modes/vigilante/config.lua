local CARS = {
    { label = 'Police Cruiser', value = 'police' }, { label = 'Police Interceptor', value = 'police3' },
    { label = 'Police Buffalo', value = 'police2' }, { label = 'Sheriff SUV', value = 'sheriff2' },
}

Modes.vigilante = {
    id = 'vigilante', order = 9, name = 'Vigilante', icon = '🚨', hue = 260,
    description = 'Get in a police car and chase down fleeing suspects. Every level gets harder. Solo or co-op with your party.',
    minPlayers = 1, maxPlayers = 4, lateJoin = false, partyOnly = true, countdown = 5,
    vehicles = CARS,
    options = {
        { key = 'vehicle', label = 'Police vehicle', choices = CARS },
        { key = 'startLevel', label = 'Start level', choices = { { label = 'Level 1', value = 1 }, { label = 'Level 4', value = 4 }, { label = 'Level 8', value = 8 } } },
        { key = 'difficulty', label = 'Difficulty', default = 1, choices = {
            { label = 'Easy', value = 0.8 }, { label = 'Normal', value = 1.0 }, { label = 'Hard', value = 1.25 } } },
    },
    weapons = { { name = 'WEAPON_STUNGUN', ammo = 1 }, { name = 'WEAPON_COMBATPISTOL', ammo = 250 }, { name = 'WEAPON_PUMPSHOTGUN', ammo = 60 } },
    armor = 50,
    -- Level tiers. style = GTA driving-style flags; offroad tiers allow cutting through alleys and dirt.
    tiers = {
        { from = 1, cars = 1, passengers = 0, shoot = false, time = 180, style = 786468, vehicles = { 'blista', 'fugitive', 'premier', 'asea' } },
        { from = 4, cars = 2, passengers = 1, shoot = true, time = 240, style = 1074528293, vehicles = { 'sultan', 'buffalo', 'baller', 'mesa' } },
        { from = 8, cars = 3, extraEvery = 3, maxCars = 6, passengers = 2, shoot = true, armored = true, time = 300, style = 1074528293,
          vehicles = { 'kuruma2', 'dubsta', 'stockade', 'granger' } },
    },
    spawnDistance = 120.0, maxDistance = 600.0, escapeTime = 20, outGrace = 15, intermission = 6, arrestRadius = 3.0,
    newCarCooldown = 30,
    suspectPeds = { 'g_m_y_lost_01', 'g_m_y_mexgoon_01', 'g_m_y_ballaorig_01', 'a_m_y_hipster_01' },
    suspectWeapon = 'WEAPON_MICROSMG',
    reward = { base = 2000, perLevel = 750, xpPerLevel = 120, timeBonus = 1500, arrest = 500, noDamage = 1000, streakStep = 0.1, maxMultiplier = 2.0 },
    text = {
        level = 'Level', timer = 'Time', distance = 'Suspect', streak = 'Streak', meters = '%dm',
        start = 'Level %s: %s suspect vehicle(s) fleeing!', cleared = 'Level %s cleared! +$%s · +%s XP (x%.1f)',
        failTime = 'Time is up — the suspects got away.', failEscape = 'A suspect escaped.', failVehicle = 'You lost your vehicle.',
        reached = 'Reached level %s', arrest = 'Suspect arrested', takedown = 'Suspect taken down',
        getIn = 'Get in a police vehicle (driver seat) to start Vigilante.', intermission = 'Next level in %ss',
        tools = 'E arrest on foot · G new police car', backInCar = 'Get back in a vehicle! %ss',
        levelCol = 'Level', arrestsCol = 'Arrests', cashCol = 'Cash earned',
    },
    rules = {
        'Disable the getaway car: shoot tyres or engine, PIT or ram it',
        'Arrest suspects on foot (E) for more points, or take them down',
        'Lose if the timer runs out, a suspect gets 600m away for 20s, or you stay out of a vehicle',
        'Rewards grow with each level streak',
    },
    rewards = { participation = { xp = 100, money = 500 }, objective = { xp = 60, money = 300 } },
    maps = { { name = 'Your location' } },
}
