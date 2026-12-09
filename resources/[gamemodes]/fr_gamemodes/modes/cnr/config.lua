local W = function(name, ammo) return { name = name, ammo = ammo or 250 } end

Modes.cnr = {
    id = 'cnr', order = 8, name = 'Cops & Robbers', icon = '🚔', hue = 225,
    description = 'Robbers hit stores, ATMs, armored trucks and vaults. Cops get dispatched, chase and arrest.',
    minPlayers = 3, maxPlayers = 24, duration = 900, lateJoin = true, respawnDelay = 6000,
    teams = {
        { id = 'cops', name = 'Cops', color = '#5b8cff', blip = 3, ratio = 1 },
        { id = 'robbers', name = 'Robbers', color = '#ff5d6c', blip = 1, ratio = 2 },
    },
    roles = {
        patrol = { team = 'cops', label = 'Patrol', vehicle = 'police', armor = 50,
            weapons = { W('WEAPON_STUNGUN'), W('WEAPON_COMBATPISTOL'), W('WEAPON_PUMPSHOTGUN', 60) } },
        interceptor = { team = 'cops', label = 'Interceptor', vehicle = 'police3', armor = 25,
            weapons = { W('WEAPON_STUNGUN'), W('WEAPON_COMBATPISTOL') } },
        air = { team = 'cops', label = 'Air Unit', vehicle = 'polmav', max = 1,
            weapons = { W('WEAPON_STUNGUN'), W('WEAPON_CARBINERIFLE', 300) } },
        swat = { team = 'cops', label = 'SWAT', vehicle = 'riot', armor = 100,
            weapons = { W('WEAPON_STUNGUN'), W('WEAPON_CARBINERIFLE', 400), W('WEAPON_SMOKEGRENADE', 3) } },
        driver = { team = 'robbers', label = 'Driver', vehicle = 'kuruma', weapons = { W('WEAPON_MICROSMG', 300) } },
        gunman = { team = 'robbers', label = 'Gunman', vehicle = 'sultan', armor = 50,
            weapons = { W('WEAPON_ASSAULTRIFLE', 400), W('WEAPON_PISTOL') } },
        hacker = { team = 'robbers', label = 'Hacker', vehicle = 'blista', weapons = { W('WEAPON_PISTOL') }, objectiveMul = 0.6 },
    },
    defaultRole = { cops = 'patrol', robbers = 'gunman' },
    options = {
        { key = 'role', label = 'Preferred role', default = 4, choices = {
            { label = 'Cop · Patrol', value = 'patrol' }, { label = 'Cop · Interceptor', value = 'interceptor' },
            { label = 'Cop · Air Unit', value = 'air' }, { label = 'Cop · SWAT', value = 'swat' },
            { label = 'Robber · Gunman', value = 'gunman' }, { label = 'Robber · Driver', value = 'driver' },
            { label = 'Robber · Hacker', value = 'hacker' } } },
    },
    copFreeze = 30,              -- cops cannot move for the first 30 s
    lootTarget = 150000,         -- robbers win by delivering this much
    recoverTarget = 75000,       -- cops win by recovering this much
    jailTime = 60, breakoutTime = 8, breakoutRadius = 4.0,
    blipEvery = 15,              -- s between "last known position" pings of loot carriers
    losFade = 10, losRange = 500.0,
    dispatchTime = 30, objectiveCooldown = 120,
    spikes = 2, spikeLife = 45, roadblocks = 1, roadblockLife = 120,
    carrySpeed = 0.85, arrestRadius = 2.5, arrestSpeed = 1.4,   -- 1.4 m/s = 5 km/h
    stunTime = 6,
    lethalRules = true,          -- rules of engagement: lethal force only on armed / firing / robbing robbers
    points = { arrest = 150, kill = 50, unjustified = -100, recover = 50, pit = 40, escape = 200, lootPer1000 = 1, breakout = 75, objective = 50 },
    text = {
        loot = 'Loot delivered', recovered = 'Recovered', carrying = 'Carrying $%s', jailed = 'Jailed — release in %ss',
        dispatch = 'Dispatch: %s in progress!', alarm = 'ALARM: %s', robbing = 'Robbing %s… %s%%',
        complete = '%s complete: $%s', escaped = '%s escaped with $%s', arrested = '%s was arrested by %s',
        recoveredBag = '%s recovered $%s', pickedUp = 'You picked up $%s', breakout = 'Jailbreak! Robbers freed.',
        unjustified = 'Unjustified kill: -%s points', pit = 'Clean PIT! +%s', frozen = 'Hold position — release in %ss',
        lastKnown = 'Last known position', bag = 'Cash bag', escape = 'Escape: %s', jail = 'Jail',
        objective = '%s ($%s)', spikes = 'Spike strip deployed (%s left)', roadblock = 'Roadblock deployed',
        copsTools = 'E cuff · G spikes · H roadblock', role = 'Role', inPlay = 'Loot in play',
        mvpCol = 'Loot', arrestsCol = 'Arrests', killsCol = 'Kills', scoreCol = 'Score',
    },
    rules = {
        'Teams auto-balance at 1 cop per 2 robbers; pick a preferred role',
        'Cops are frozen for the first 30 seconds',
        'Robbers win by delivering $150k to an escape point, or by holding loot at time-out',
        'Cops win by jailing every robber or recovering $75k',
        'Cuff robbers on foot, nearly stopped or tased (E) · spikes (G) · roadblock (H)',
        'Lethal force only on robbers who are armed, have fired, or are robbing — arrests score more',
    },
    rewards = { win = { xp = 800, money = 9000 }, objective = { xp = 150, money = 1500 } },
    maps = {
        {
            name = 'Los Santos City',
            precinct = vector4(452.0, -1020.0, 28.4, 90.0),
            hideout = vector4(360.0, -2040.0, 21.8, 50.0),
            jail = { cell = vector4(460.0, -994.0, 24.9, 270.0), breakout = vector3(441.0, -981.0, 30.7) },
            objectives = {
                { type = 'store', label = '24/7 Innocence Blvd', coords = vector3(25.7, -1347.3, 29.5), radius = 6.0, time = 30, loot = 8000 },
                { type = 'store', label = 'LTD Grove St', coords = vector3(-48.5, -1757.5, 29.4), radius = 6.0, time = 30, loot = 8000 },
                { type = 'atm', label = 'ATM Legion Square', coords = vector3(147.4, -1035.8, 29.3), radius = 4.0, time = 40, loot = 15000 },
                { type = 'truck', label = 'Armored truck', coords = vector3(-1210.0, -1490.0, 4.4), radius = 8.0, time = 45, loot = 30000, vehicle = 'stockade' },
                { type = 'vault', label = 'Fleeca Vault', coords = vector3(147.0, -1044.9, 29.4), radius = 5.0, time = 90, loot = 60000, alarm = true },
                { type = 'vault', label = 'Pacific Standard Vault', coords = vector3(255.0, 225.0, 101.9), radius = 6.0, time = 120, loot = 100000, alarm = true },
            },
            escapes = {
                { label = 'Vespucci Helipad', coords = vector3(-724.0, -1444.0, 5.0), radius = 12.0 },
                { label = 'Marina Boat', coords = vector3(-797.0, -1497.0, 1.6), radius = 14.0 },
                { label = 'Map edge (Great Ocean Hwy)', coords = vector3(-2200.0, -350.0, 13.0), radius = 60.0 },
            },
        },
        {
            name = 'Blaine County',
            precinct = vector4(1855.0, 3680.0, 34.3, 210.0),
            hideout = vector4(85.0, 3720.0, 40.0, 0.0),
            jail = { cell = vector4(1848.0, 3690.0, 34.3, 30.0), breakout = vector3(1853.0, 3686.0, 34.3) },
            objectives = {
                { type = 'store', label = '24/7 Sandy Shores', coords = vector3(1961.0, 3740.0, 32.3), radius = 6.0, time = 30, loot = 8000 },
                { type = 'store', label = 'LTD Grapeseed', coords = vector3(1698.0, 4924.0, 42.0), radius = 6.0, time = 30, loot = 8000 },
                { type = 'atm', label = 'ATM Paleto', coords = vector3(-386.0, 6045.0, 31.5), radius = 4.0, time = 40, loot = 15000 },
                { type = 'truck', label = 'Armored truck', coords = vector3(1400.0, 3600.0, 34.9), radius = 8.0, time = 45, loot = 30000, vehicle = 'stockade' },
                { type = 'vault', label = 'Fleeca Harmony', coords = vector3(1176.0, 2706.0, 38.1), radius = 5.0, time = 90, loot = 60000, alarm = true },
                { type = 'vault', label = 'Blaine County Savings', coords = vector3(-104.0, 6476.0, 31.6), radius = 6.0, time = 120, loot = 100000, alarm = true },
            },
            escapes = {
                { label = 'Sandy Airfield Helipad', coords = vector3(1770.0, 3240.0, 42.0), radius = 12.0 },
                { label = 'Alamo Sea Boat', coords = vector3(1300.0, 4220.0, 33.0), radius = 14.0 },
                { label = 'Map edge (north coast)', coords = vector3(-400.0, 7000.0, 5.0), radius = 80.0 },
            },
        },
        {
            name = 'Full Map',
            precinct = vector4(452.0, -1020.0, 28.4, 90.0),
            hideout = vector4(85.0, 3720.0, 40.0, 0.0),
            jail = { cell = vector4(460.0, -994.0, 24.9, 270.0), breakout = vector3(441.0, -981.0, 30.7) },
            objectives = {
                { type = 'store', label = '24/7 Sandy Shores', coords = vector3(1961.0, 3740.0, 32.3), radius = 6.0, time = 30, loot = 8000 },
                { type = 'atm', label = 'ATM Legion Square', coords = vector3(147.4, -1035.8, 29.3), radius = 4.0, time = 40, loot = 15000 },
                { type = 'truck', label = 'Armored truck', coords = vector3(1400.0, 3600.0, 34.9), radius = 8.0, time = 45, loot = 30000, vehicle = 'stockade' },
                { type = 'vault', label = 'Fleeca Harmony', coords = vector3(1176.0, 2706.0, 38.1), radius = 5.0, time = 90, loot = 60000, alarm = true },
                { type = 'vault', label = 'Pacific Standard Vault', coords = vector3(255.0, 225.0, 101.9), radius = 6.0, time = 120, loot = 100000, alarm = true },
            },
            escapes = {
                { label = 'Vespucci Helipad', coords = vector3(-724.0, -1444.0, 5.0), radius = 12.0 },
                { label = 'Alamo Sea Boat', coords = vector3(1300.0, 4220.0, 33.0), radius = 14.0 },
                { label = 'Map edge (north coast)', coords = vector3(-400.0, 7000.0, 5.0), radius = 80.0 },
            },
        },
    },
}
