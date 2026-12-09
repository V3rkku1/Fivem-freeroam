Config = {}

-- Snacks heal (health points, a full bar is 100), armor sets the armor bar. max = how many you can carry.
Config.Items = {
    { id = 'pqs',       label = "P's & Q's",     kind = 'snack', heal = 15, price = 30,   max = 10 },
    { id = 'egochaser', label = 'EgoChaser',      kind = 'snack', heal = 30, price = 60,   max = 10 },
    { id = 'meteorite', label = 'Meteorite',      kind = 'snack', heal = 50, price = 120,  max = 5 },
    { id = 'ecola',     label = 'eCola',          kind = 'snack', heal = 10, price = 20,   max = 10 },
    { id = 'armor1',    label = 'Super Light Armor', kind = 'armor', armor = 20,  price = 500,  max = 10 },
    { id = 'armor2',    label = 'Light Armor',       kind = 'armor', armor = 40,  price = 1000, max = 10 },
    { id = 'armor3',    label = 'Standard Armor',    kind = 'armor', armor = 60,  price = 1500, max = 10 },
    { id = 'armor4',    label = 'Heavy Armor',       kind = 'armor', armor = 80,  price = 2500, max = 10 },
    { id = 'armor5',    label = 'Super Heavy Armor', kind = 'armor', armor = 100, price = 3500, max = 10 },
}

-- Store types. points = walk-up spots (calibrate with /frpos). creator = tabs of the appearance editor to open.
Config.Stores = {
    shop = {
        label = '24/7 Supermarket', blip = 52, color = 2, items = { 'pqs', 'egochaser', 'meteorite', 'ecola' }, holdup = true,
        points = {
            vector3(25.7, -1347.3, 29.5), vector3(-48.5, -1757.5, 29.4), vector3(1135.8, -982.2, 46.4), vector3(1163.3, -323.8, 69.2),
            vector3(373.8, 325.8, 103.6), vector3(-707.5, -914.2, 19.2), vector3(-1222.9, -906.9, 12.3), vector3(-1487.5, -379.1, 40.2),
            vector3(-2968.2, 390.9, 15.0), vector3(-3038.9, 585.9, 7.9), vector3(-3241.9, 1001.4, 12.8), vector3(547.4, 2671.7, 42.2),
            vector3(1166.0, 2708.9, 38.2), vector3(2678.9, 3280.6, 55.2), vector3(1961.4, 3740.6, 32.3), vector3(1392.5, 3604.6, 35.0),
            vector3(1729.2, 6414.1, 35.0), vector3(1698.3, 4924.4, 42.1), vector3(-1820.5, 794.1, 138.1), vector3(2557.4, 382.2, 108.6),
        },
    },
    ammu = {
        label = 'Ammu-Nation', blip = 110, color = 1, items = { 'armor1', 'armor2', 'armor3', 'armor4', 'armor5' }, weapons = true,
        ammoPrice = 750,
        points = {
            vector3(21.7, -1107.4, 29.8), vector3(252.7, -48.3, 69.9), vector3(844.4, -1033.4, 28.2), vector3(-664.2, -935.1, 21.8),
            vector3(-1305.3, -393.3, 36.7), vector3(810.2, -2159.0, 29.6), vector3(2569.6, 296.4, 108.7), vector3(-3172.7, 1087.1, 20.8),
            vector3(-1119.1, 2697.0, 18.6), vector3(1692.4, 3758.2, 34.7), vector3(-331.6, 6082.5, 31.5),
        },
    },
    clothes = {
        label = 'Clothing Store', blip = 73, color = 47, creator = { 'apparel' },
        points = {
            vector3(72.3, -1399.1, 29.4), vector3(-703.8, -152.3, 37.4), vector3(-167.9, -299.0, 39.7), vector3(428.7, -800.1, 29.5),
            vector3(-829.4, -1073.7, 11.3), vector3(-1447.8, -242.5, 49.8), vector3(11.6, 6514.2, 31.9), vector3(123.6, -219.4, 54.6),
            vector3(1696.3, 4829.3, 42.1), vector3(618.1, 2759.6, 42.1), vector3(1190.6, 2713.4, 38.2), vector3(-1193.4, -772.3, 17.3),
            vector3(-3172.5, 1048.1, 20.9), vector3(-1108.4, 2708.9, 19.1),
        },
    },
    barber = {
        label = 'Barber Shop', blip = 71, color = 51, creator = { 'hair' },
        points = {
            vector3(-814.3, -183.8, 37.6), vector3(136.8, -1708.4, 29.3), vector3(-1282.6, -1116.8, 7.0), vector3(1931.5, 3729.7, 32.8),
            vector3(1212.8, -472.9, 66.2), vector3(-32.9, -152.3, 57.1), vector3(-278.1, 6228.5, 31.7),
        },
    },
}

-- Store holdup: stay in the store for `time` seconds with a weapon drawn. Cooldown is per store, for everyone.
Config.Holdup = { time = 20, min = 2000, max = 6000, cooldown = 900, radius = 12.0, wanted = 3 }

Config.Bounty = { amounts = { 2000, 5000, 9000 }, duration = 900, cooldown = 300 }
Config.Mugger = { fee = 1000, max = 10000, cooldown = 300, timeout = 120 }

-- Wanted levels: crimes (holdups) give stars and the game's police chase you. Lester (phone) clears them.
Config.Cops = { enabled = true, lesterFee = 2500 }
Config.Merryweather = { ammoFee = 1500 }

-- Crate drops: a crate lands at a random point; first player to grab it gets the reward.
Config.Crates = {
    first = 600, every = 1500, timeout = 900, cash = { 5000, 15000 }, xp = 1000,
    points = {
        vector3(1720.0, 3260.0, 41.1), vector3(2340.0, 3140.0, 48.2), vector3(1200.0, -1290.0, 35.2), vector3(-470.0, -1720.0, 18.7),
        vector3(2950.0, 4620.0, 48.5), vector3(-1600.0, 5200.0, 4.0), vector3(-2200.0, 4250.0, 46.0), vector3(150.0, 6550.0, 31.7),
        vector3(-1100.0, -1600.0, 4.4), vector3(1010.0, -2350.0, 30.5), vector3(2500.0, -400.0, 92.9), vector3(-1300.0, 2550.0, 18.0),
    },
}

-- Simeon car exports: deliver the requested model (a street car, not a spawned or personal one) to the docks.
Config.Simeon = {
    dropoff = vector3(1204.0, -3116.0, 5.5), every = 1800,
    cars = {
        { model = 'tailgater', label = 'Obey Tailgater', reward = 6000 }, { model = 'oracle', label = 'Ubermacht Oracle', reward = 7000 },
        { model = 'felon', label = 'Lampadati Felon', reward = 7500 }, { model = 'jackal', label = 'Ocelot Jackal', reward = 7000 },
        { model = 'dominator', label = 'Vapid Dominator', reward = 8000 }, { model = 'baller', label = 'Gallivanter Baller', reward = 8500 },
        { model = 'cavalcade', label = 'Albany Cavalcade', reward = 6500 }, { model = 'buffalo', label = 'Bravado Buffalo', reward = 7500 },
        { model = 'sentinel', label = 'Ubermacht Sentinel', reward = 6500 }, { model = 'schafter2', label = 'Benefactor Schafter', reward = 8000 },
    },
}

-- Gang attacks: walk into a hideout and armed gang members spawn; clear them all for the reward.
Config.GangAttacks = {
    cooldown = 1200, peds = 8, radius = 45.0, timeout = 300, cash = 8000, xp = 1500,
    models = { 'g_m_y_ballaorig_01', 'g_m_y_famca_01', 'g_m_y_mexgoon_02', 'g_m_y_lost_01' },
    weapons = { 'WEAPON_PISTOL', 'WEAPON_MICROSMG', 'WEAPON_PUMPSHOTGUN' },
    points = {
        { label = 'Grove Street', c = vector3(105.0, -1940.0, 20.8) }, { label = 'Rancho', c = vector3(470.0, -1580.0, 29.3) },
        { label = 'Stab City', c = vector3(70.0, 3700.0, 39.8) }, { label = 'El Burro Heights', c = vector3(1380.0, -1530.0, 56.4) },
        { label = 'Paleto Forest', c = vector3(-575.0, 5330.0, 70.2) },
    },
}

Config.Strings = {
    open = 'Press ~INPUT_CONTEXT~ to shop at %s', atm = 'Press ~INPUT_CONTEXT~ to use the ATM',
    atmTitle = 'Maze Bank ATM', balance = 'Balance', cash = 'Cash', bank = 'Bank',
    deposit = 'Deposit', withdraw = 'Withdraw', depositAll = 'Deposit all cash', withdrawAll = 'Withdraw all',
    amount = 'amount',
    weapons = 'Weapons', ammo = 'Refill ammo', ammoDesc = 'Full ammo for your loadout.', armor = 'Body armor', snacks = 'Snacks',
    owned = 'Owned', rank = 'Rank %s', bought = 'Bought %s', full = 'You cannot carry more %s.', noMoney = 'Not enough money.',
    tooFar = 'You are too far from the store.',
    inventory = 'Inventory', empty = 'Nothing in your inventory. Buy snacks at 24/7 and armor at Ammu-Nation.', ate = 'Used %s',
    rob = 'Rob the register', robDesc = 'Have a weapon drawn and stay in the store.', robbing = 'Holdup', robStay = 'Stay in the store',
    robDone = 'You got $%s from the register.', robFailed = 'Holdup failed: you left the store.', robCooldown = 'This store was robbed recently.',
    needWeapon = 'Draw a weapon first.',
    services = 'Services', bounty = 'Place bounty', bountyDesc = 'Put a price on a player. Whoever kills them gets it.',
    mugger = 'Hire mugger', muggerDesc = 'A mugger steals the target\'s cash ($%s).', noPlayers = 'No players in freeroam',
    bountyOn = 'A $%s bounty has been placed on %s!', bountyYou = 'A $%s bounty is on your head. Survive for %s minutes.',
    bountyClaimed = '%s claimed the $%s bounty on %s.', bountySurvived = 'You survived the bounty and keep $%s.', bountyActive = 'That player already has a bounty.',
    muggerSent = 'The mugger is on the way to %s.', muggerComing = 'Someone sent a mugger after you!', mugged = 'You were mugged and lost $%s.',
    muggerDone = 'The mugger took $%s from %s.', muggerFailed = 'The mugger failed.', cooldown = 'Available again in %ss.',
    bountyBlip = 'Bounty target', muggerBlip = 'Mugger',
    phone = 'iFruit', contacts = 'Contacts', mechanic = 'Mechanic', lester = 'Lester', lesterDesc = 'Lose your wanted level ($%s).',
    merry = 'Merryweather', merryDesc = 'Ammo drop: refill your loadout ($%s).', mors = 'Mors Mutual Insurance', simeon = 'Simeon',
    mazeBank = 'Maze Bank', jobs = 'Quick job', daily = 'Daily objectives', settings = 'Settings',
    lesterDone = 'Lester: "Done. The cops lost interest."', notWanted = 'You are not wanted.', ammoDropped = 'Merryweather dropped ammo.',
    crate = 'Crate drop', crateLanded = 'A crate drop has landed! First one there gets it.', cratePick = 'Press ~INPUT_CONTEXT~ to open the crate',
    crateTaken = '%s grabbed the crate.', crateGot = 'Crate: $%s cash',
    simeonWants = 'Simeon wants a %s. Bring one to the docks ($%s).', simeonNone = 'Simeon has no request right now.',
    simeonDeliver = 'Press ~INPUT_CONTEXT~ to deliver the car to Simeon', simeonWrong = 'Simeon: "That is not what I asked for."',
    simeonDone = 'Simeon paid $%s for the %s.', simeonBlip = 'Simeon export',
    gang = 'Gang attack', gangStart = 'Gang attack at %s! Clear the area.', gangDone = 'Gang attack cleared: $%s', gangBlip = 'Gang hideout',
}
