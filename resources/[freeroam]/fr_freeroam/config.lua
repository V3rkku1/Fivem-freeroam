Config = {}

-- Spawn picker points (x, y, z, heading). Spawns snap to the ground.
Config.Spawns = {
    { name = 'Legion Square',   desc = 'Downtown',       coords = vector4(195.2, -933.8, 30.7, 144.0) },
    { name = 'Del Perro Pier',  desc = 'Beach',          coords = vector4(-1640.5, -998.0, 13.0, 50.0) },
    { name = 'Vinewood Blvd',   desc = 'Vinewood',       coords = vector4(310.0, 185.0, 104.0, 160.0) },
    { name = 'Mirror Park',     desc = 'East LS',        coords = vector4(1080.0, -690.0, 57.6, 0.0) },
    { name = 'LSIA',            desc = 'Airport',        coords = vector4(-1037.0, -2737.0, 20.2, 330.0) },
    { name = 'Sandy Shores',    desc = 'Blaine County',  coords = vector4(1932.0, 3725.0, 32.8, 210.0) },
    { name = 'Grapeseed',       desc = 'Blaine County',  coords = vector4(1700.0, 4800.0, 41.9, 90.0) },
    { name = 'Paleto Bay',      desc = 'North',          coords = vector4(-275.0, 6225.0, 31.5, 45.0) },
    { name = 'Mount Chiliad',   desc = 'Summit',         coords = vector4(501.0, 5604.0, 797.9, 180.0) },
}
Config.RespawnDelay = 3000     -- ms of the WASTED screen before respawning
-- GTA Online style: respawn on a street near where you died. Space on the WASTED screen opens the spawn picker instead.
-- mode = 'near' or 'picker'. protect = ms of spawn protection (ends early when you shoot).
Config.Respawn = { mode = 'near', minDist = 60.0, maxDist = 180.0, protect = 3000 }
Config.TeleportCooldown = 60   -- s between voluntary spawn changes while alive

-- Weapons players can put in their saved loadout. price = bought once at Ammu-Nation (fr_world); no price = free. rank = level needed to unlock it.
Config.Weapons = {
    { name = 'WEAPON_PISTOL', label = 'Pistol', ammo = 250, rank = 1 },
    { name = 'WEAPON_COMBATPISTOL', label = 'Combat Pistol', ammo = 250, rank = 3, price = 3200 },
    { name = 'WEAPON_MICROSMG', label = 'Micro SMG', ammo = 400, rank = 5, price = 7500 },
    { name = 'WEAPON_SMG', label = 'SMG', ammo = 400, rank = 8, price = 9800 },
    { name = 'WEAPON_ASSAULTRIFLE', label = 'Assault Rifle', ammo = 400, rank = 12, price = 12000 },
    { name = 'WEAPON_CARBINERIFLE', label = 'Carbine Rifle', ammo = 400, rank = 15, price = 13000 },
    { name = 'WEAPON_PUMPSHOTGUN', label = 'Pump Shotgun', ammo = 120, rank = 6, price = 3500 },
    { name = 'WEAPON_SNIPERRIFLE', label = 'Sniper Rifle', ammo = 60, rank = 20, price = 20000 },
    { name = 'WEAPON_KNIFE', label = 'Knife', ammo = 1, rank = 1 },
    { name = 'WEAPON_BAT', label = 'Bat', ammo = 1, rank = 1 },
    { name = 'WEAPON_GRENADE', label = 'Grenade', ammo = 5, rank = 10, price = 5000 },
    { name = 'WEAPON_RPG', label = 'RPG', ammo = 5, rank = 25, price = 26000 },
}
Config.DefaultLoadout = { 'WEAPON_PISTOL', 'WEAPON_KNIFE' }
Config.MaxLoadout = 6

Config.Passive = { cooldown = 60, alpha = 160 }

-- Free freeroam vehicles (one per player, deleted when replaced or on disconnect).
Config.Vehicles = {
    { model = 'sultan', label = 'Sultan' },
    { model = 'elegy2', label = 'Elegy RH8' },
    { model = 'kuruma', label = 'Kuruma' },
    { model = 'bati', label = 'Bati 801' },
    { model = 'sanchez', label = 'Sanchez' },
    { model = 'buzzard2', label = 'Buzzard' },
    { model = 'seashark', label = 'Seashark' },
}
Config.VehicleCooldown = 20

-- M menu features. true = everyone, a string = players with that ace (e.g. 'fr.admin'), false = off.
-- Freeroam is PvP: teleport, noclip and god mode default to admins.
Config.MenuPerms = {
    spawner = true,          -- spawn any vehicle by class or model name (otherwise only Config.Vehicles)
    vehicle = true,          -- repair, clean, flip, delete
    teleport = 'fr.admin',   -- to waypoint, player, location
    noclip = 'fr.admin',
    player = 'fr.admin',     -- god mode, invisible, heal
}
Config.Spawner = {
    cooldown = 5,
    -- Never spawnable from the menu (weaponized). Lowercase model names.
    blacklist = { 'lazer', 'hydra', 'strikeforce', 'oppressor', 'oppressor2', 'khanjali', 'rhino', 'apc', 'savage', 'hunter',
        'akula', 'annihilator2', 'valkyrie', 'valkyrie2', 'deluxo', 'scramjet', 'vigilante', 'ruiner2', 'toreador', 'stromberg',
        'chernobog', 'thruster', 'mule4', 'pounder2', 'menacer', 'insurgent', 'insurgent3', 'technical', 'technical3', 'halftrack',
        'barrage', 'nightshark', 'trailerlarge', 'avenger', 'avenger2', 'bombushka', 'volatol', 'molotok', 'nokota', 'pyro',
        'rogue', 'starling', 'seabreeze', 'tula', 'mogul', 'cerberus', 'cerberus2', 'cerberus3', 'bruiser', 'bruiser2', 'bruiser3',
        'scarab', 'scarab2', 'scarab3', 'zr380', 'zr3802', 'zr3803', 'imperator', 'imperator2', 'imperator3', 'dominator4',
        'dominator5', 'dominator6', 'issi4', 'issi5', 'issi6', 'slamvan4', 'slamvan5', 'slamvan6', 'deathbike', 'deathbike2',
        'deathbike3', 'monster3', 'monster4', 'monster5', 'brutus', 'brutus2', 'brutus3', 'impaler2', 'impaler3', 'impaler4',
        'tampa3', 'dune3', 'boxville5', 'blazer5', 'phantom2', 'kosatka', 'patrolboat', 'dinghy5', 'annihilator', 'buzzard',
        'raiju', 'conada2', 'jb7002', 'minitank', 'champion', 'buffalo4' },
}

Config.Emotes = {
    { label = 'Wave', dict = 'friends@frj@ig_1', anim = 'wave_a', flag = 48 },
    { label = 'Salute', dict = 'mp_player_int_uppersalute', anim = 'mp_player_int_salute', flag = 48 },
    { label = 'Hands up', dict = 'missminuteman_1ig_2', anim = 'handsup_base', flag = 49 },
    { label = 'Dance', dict = 'anim@amb@nightclub@dancers@crowddance_facedj@hi_intensity', anim = 'hi_dance_facedj_09_v1_male^1', flag = 1 },
    { label = 'Smoke', scenario = 'WORLD_HUMAN_SMOKING' },
    { label = 'Lean', scenario = 'WORLD_HUMAN_LEANING' },
    { label = 'Sit', scenario = 'WORLD_HUMAN_PICNIC' },
}

-- Time and weather. One game minute lasts `secondsPerMinute` real seconds.
Config.Time = { start = 12, secondsPerMinute = 2 }
Config.Weather = {
    start = 'CLEAR',
    cycleMinutes = 20,
    cycle = { 'CLEAR', 'EXTRASUNNY', 'CLOUDS', 'OVERCAST', 'SMOG', 'CLEARING', 'RAIN', 'FOGGY' },
    types = { 'CLEAR', 'EXTRASUNNY', 'CLOUDS', 'OVERCAST', 'SMOG', 'CLEARING', 'RAIN', 'THUNDER', 'FOGGY', 'SNOW', 'XMAS', 'HALLOWEEN', 'NEUTRAL' },
}

-- Freeroam events: random opt-in challenges announced to everyone in freeroam.
Config.Events = {
    firstDelay = 300,     -- s after resource start
    interval = 900,       -- s between events
    joinWindow = 60,      -- s to opt in before it starts
    rewards = {
        win = { xp = 750, money = 7500 },
        participation = { xp = 150, money = 1000 },
    },
    list = {
        race = {
            label = 'Checkpoint Race', description = 'First through every checkpoint wins. Any vehicle.',
            duration = 300, minPlayers = 1, radius = 12.0,
            routes = {
                { name = 'Sandy Airfield', checkpoints = {
                    vector3(1720.0, 3260.0, 41.1), vector3(1500.0, 3200.0, 41.0), vector3(1250.0, 3130.0, 40.5),
                    vector3(1070.0, 3080.0, 40.5), vector3(1250.0, 3190.0, 40.5), vector3(1500.0, 3260.0, 41.0),
                    vector3(1700.0, 3320.0, 41.0) } },
                { name = 'LSIA Tarmac', checkpoints = {
                    vector3(-1336.0, -3044.0, 13.9), vector3(-1150.0, -2950.0, 13.9), vector3(-1000.0, -3150.0, 13.9),
                    vector3(-1200.0, -3300.0, 13.9), vector3(-1500.0, -3150.0, 13.9), vector3(-1600.0, -2900.0, 13.9),
                    vector3(-1336.0, -3044.0, 13.9) } },
            },
        },
        koth = {
            label = 'King of the Hill', description = 'Spend the most time inside the zone.',
            duration = 300, minPlayers = 1, lateJoin = true,
            zones = {
                { x = 195.0, y = -935.0, z = 30.7, radius = 30.0, name = 'Legion Square' },
                { x = 686.0, y = 577.0, z = 130.5, radius = 35.0, name = 'Vinewood Bowl' },
                { x = 1700.0, y = 3600.0, z = 35.4, radius = 40.0, name = 'Sandy Shores' },
            },
        },
        hotzone = {
            label = 'Hot Zone', description = 'The zone moves every minute. Points for every second inside.',
            duration = 300, minPlayers = 1, lateJoin = true, moveEvery = 60,
            zones = {
                { x = 195.0, y = -935.0, z = 30.7, radius = 30.0 },
                { x = 430.0, y = -980.0, z = 30.7, radius = 30.0 },
                { x = 300.0, y = -590.0, z = 43.3, radius = 30.0 },
                { x = -50.0, y = -1450.0, z = 32.0, radius = 30.0 },
                { x = -1180.0, y = -1500.0, z = 4.4, radius = 35.0 },
            },
        },
        beast = {
            label = 'Hunt the Beast', description = 'One player is the Beast and must reach every beacon. Everyone else hunts.',
            duration = 300, minPlayers = 2, beacons = 6, radius = 6.0, pingEvery = 20, armor = 100,
            points = {
                vector3(195.0, -935.0, 30.7), vector3(430.0, -980.0, 30.7), vector3(300.0, -590.0, 43.3),
                vector3(-50.0, -1450.0, 32.0), vector3(-560.0, -210.0, 38.2), vector3(-1180.0, -1500.0, 4.4),
                vector3(1080.0, -690.0, 57.6), vector3(-1640.5, -998.0, 13.0), vector3(686.0, 577.0, 130.5),
            },
        },
    },
}

Config.Strings = {
    passiveOn = 'Passive mode enabled', passiveOff = 'Passive mode disabled',
    passiveCooldown = 'Passive mode cooldown: %ss', passiveEvent = 'Leave the event before going passive.',
    teleportCooldown = 'Spawn change available in %ss',
    vehicleCooldown = 'Vehicle spawn available in %ss',
    loadoutSaved = 'Loadout saved',
    eventStarting = '%s starts in %ss — open the hub (F1) or menu (M) to join.',
    eventCancelled = '%s cancelled: not enough players.',
    eventJoined = 'Joined %s', eventWon = '%s won %s!', eventNoWinner = '%s ended with no winner.',
    eventBeast = 'You are the Beast! Reach every beacon.', eventHunt = 'Hunt the Beast: %s',
    beacon = 'Beacon', beast = 'Beast', zone = 'Zone', checkpoint = 'Checkpoint %s/%s', yourScore = 'You',
    menuTitle = 'Interaction', catVehicle = 'Vehicle', catPlayer = 'Player', catTravel = 'Travel', catJobs = 'Jobs & business',
    catVehicleDesc = 'Personal vehicle, spawner, repair and more.', catPlayerDesc = 'Appearance, emotes, inventory, passive mode.',
    catTravelDesc = 'Teleport, noclip, spawn points.', catJobsDesc = 'SecuroServ, services, events, daily objectives.', menuVehicle = 'Personal vehicle', menuPassive = 'Passive mode', menuEmotes = 'Emotes',
    menuStopEmote = 'Stop emote', menuTools = 'Vehicle tools', menuRepair = 'Repair vehicle', menuFlip = 'Flip vehicle',
    menuEvent = 'Join freeroam event', menuSettings = 'Settings', menuSpawn = 'Change spawn point',
    menuSpawnVeh = 'Spawn vehicle', menuPlayEmote = 'Play emote',
    menuVehicleDesc = 'Remote controls, mechanic delivery and insurance claims.',
    menuPassiveDesc = 'Ghosted: you cannot deal or take player damage.',
    menuEventDesc = 'Opt in to the running freeroam event.',
    menuToolsDesc = 'Free vehicles, repair and flip.',
    menuSpawnVehDesc = 'Use Left/Right to pick, Enter to spawn. Replaces your last free vehicle.',
    menuSpawnDesc = 'Teleport to a spawn point (cooldown).',
    menuEmotesDesc = 'Use Left/Right to pick an emote.',
    menuOrg = 'SecuroServ', menuOrgDesc = 'CEO organization: associates, VIP work, special cargo.', menuAppearance = 'Edit appearance', menuHouse = 'Apartment', menuWardrobe = 'Wardrobe', menuLeaveHouse = 'Leave apartment',
    myApartment = 'My apartment', lastLocation = 'Last location', lastLocationDesc = 'Where you left off', menuWalk = 'Walk style',
    menuSpawner = 'Vehicle spawner', menuSpawnerDesc = 'Spawn any vehicle by class or model name.',
    menuSpawnName = 'Spawn by model name', menuSpawnNameDesc = 'Type a model name (e.g. adder) and press Enter.',
    menuQuick = 'Quick spawn', menuVehOptions = 'Vehicle options', menuVehOptionsDesc = 'Repair, clean, flip or delete your current vehicle.',
    menuClean = 'Clean vehicle', menuDelete = 'Delete vehicle',
    menuTeleport = 'Teleport', menuTeleportDesc = 'Waypoint, players and locations.',
    menuTpWaypoint = 'Teleport to waypoint', menuTpPlayer = 'Teleport to player', menuTpLocation = 'Locations',
    menuNoclip = 'Noclip', menuNoclipDesc = 'WASD move, Space/Ctrl up/down, Shift faster. Key: F2.',
    menuPlayer = 'Player options', menuGod = 'God mode', menuInvisible = 'Invisible', menuHeal = 'Heal and armor',
    noWaypoint = 'Set a waypoint first.', badModel = 'Unknown vehicle model.', blockedModel = 'That vehicle is not allowed.',
    noPlayers = 'No other players',
    wasted = 'WASTED', killedBy = 'Killed by %s', pickHint = 'Press ~INPUT_JUMP~ to choose a spawn point',
    noPerm = 'You are not allowed to use that.', usage = 'Usage: %s', notFound = 'Player not found.', notInVehicle = 'You are not in a vehicle.',
    menuInventory = 'Inventory', menuInventoryDesc = 'Snacks and body armor.',
    menuServices = 'Services', menuServicesDesc = 'Place a bounty or hire a mugger.',
    menuDaily = 'Daily objectives', menuDailyDesc = 'Three objectives a day, plus a login streak bonus.',
    on = 'On', off = 'Off',
}
