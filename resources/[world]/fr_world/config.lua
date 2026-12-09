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
}
