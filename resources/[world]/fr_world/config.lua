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

-- Missions --------------------------------------------------------------------------------------------
-- One engine runs contact missions, VIP work, special cargo and heists. A mission is a list of steps:
--   { t = 'go', c = vector3, label, veh = true (must be in the mission car) }
--   { t = 'car', c = vector4, model, label }     spawn a car, get in
--   { t = 'kill', c = vector3, n, label }        hostile armed peds around c
--   { t = 'collect', c = vector3, label }        walk up to a package
--   { t = 'hold', c = vector3, secs, stars, label }  stay near c for secs (stars = wanted level on start)
--   { t = 'lose', label }                        lose the cops
-- Coordinates are best guesses: calibrate with /frpos.
Config.MissionTime = 900   -- seconds before any mission fails

Config.Contacts = {
    gerald = { label = 'Gerald', missions = {
        { id = 'g_beach', label = 'Beach Party', desc = 'Break up a rival deal on Vespucci Beach.', rank = 1, cash = 15000, xp = 1000, steps = {
            { t = 'kill', c = vector3(-1350.0, -1500.0, 4.4), n = 6, label = 'Take out the dealers' },
            { t = 'go', c = vector3(106.0, -1940.0, 20.8), label = 'Report back to Grove Street' } } },
        { id = 'g_corner', label = 'Corner Clean-up', desc = 'Clear a Davis corner, grab the stash.', rank = 3, cash = 18000, xp = 1200, steps = {
            { t = 'kill', c = vector3(70.0, -1550.0, 29.4), n = 5, label = 'Clear the corner' },
            { t = 'collect', c = vector3(75.0, -1545.0, 29.4), label = 'Grab the stash' },
            { t = 'go', c = vector3(106.0, -1940.0, 20.8), label = 'Bring it to Grove Street' } } },
    } },
    martin = { label = 'Martin', missions = {
        { id = 'm_wheels', label = 'Borrowed Wheels', desc = 'Take a SUV from Mirror Park to the ranch.', rank = 5, cash = 20000, xp = 1500, steps = {
            { t = 'car', c = vector4(1100.0, -640.0, 56.8, 0.0), model = 'baller', label = 'Steal the Baller' },
            { t = 'go', c = vector3(1395.0, 1130.0, 114.3), veh = true, label = 'Deliver it to the ranch' } } },
        { id = 'm_collect', label = 'Collections', desc = 'A debtor in Cypress Flats does not want to pay.', rank = 8, cash = 25000, xp = 1800, steps = {
            { t = 'kill', c = vector3(800.0, -2300.0, 29.4), n = 6, label = 'Deal with the debtor\'s crew' },
            { t = 'collect', c = vector3(805.0, -2295.0, 29.4), label = 'Take the money' },
            { t = 'go', c = vector3(1395.0, 1130.0, 114.3), label = 'Bring it to the ranch' } } },
    } },
    lester = { label = 'Lester', missions = {
        { id = 'l_paper', label = 'Paper Trail', desc = 'Pick up a hard drive at the airport.', rank = 3, cash = 16000, xp = 1200, steps = {
            { t = 'collect', c = vector3(-1034.6, -2733.6, 20.2), label = 'Pick up the hard drive' },
            { t = 'go', c = vector3(1270.0, -1712.0, 54.7), label = 'Bring it to Lester' } } },
        { id = 'l_signal', label = 'Hot Signal', desc = 'Hack a relay at Sandy airfield. The cops will come.', rank = 8, cash = 28000, xp = 2000, steps = {
            { t = 'hold', c = vector3(1735.0, 3295.0, 41.2), secs = 45, stars = 2, label = 'Hack the relay' },
            { t = 'lose', label = 'Lose the cops' } } },
    } },
}

-- CEO organization (SecuroServ). Register in your office; associates get share * the job pay.
Config.Org = { maxMembers = 3, share = 0.3, vipCooldown = 300 }
Config.VIP = {
    headhunter = { label = 'Headhunter', desc = 'Assassinate 3 targets.', cash = 22000, xp = 1500, targets = 3, n = 2 },
    sightseer = { label = 'Sightseer', desc = 'Find and collect 3 packages.', cash = 20000, xp = 1500, targets = 3 },
    -- Random target spots for VIP work.
    points = { vector3(-1350.0, -1500.0, 4.4), vector3(70.0, -1550.0, 29.4), vector3(800.0, -2300.0, 29.4), vector3(1100.0, -640.0, 56.8),
               vector3(-3150.0, 1100.0, 20.8), vector3(1735.0, 3295.0, 41.2), vector3(-110.0, 6463.0, 31.6), vector3(400.0, -1900.0, 25.0),
               vector3(1200.0, -1300.0, 35.2), vector3(-1034.6, -2733.6, 20.2), vector3(165.0, -3080.0, 5.9), vector3(711.0, 1198.0, 348.5) },
}

-- Special cargo (CEO with an office): source crates one at a time, sell them all in one delivery.
Config.Cargo = { cap = 16, price = 22000, xp = 500, van = 'speedo',
    pickups = { vector3(165.0, -3080.0, 5.9), vector3(800.0, -2300.0, 29.4), vector3(1735.0, 3295.0, 41.2), vector3(-110.0, 6463.0, 31.6), vector3(-3150.0, 1100.0, 20.8) },
    buyers = { vector3(1204.0, -3116.0, 5.5), vector3(1735.0, 3295.0, 41.2), vector3(-1034.6, -2733.6, 20.2) } }

-- Heist lite: setups in order, then the finale. Start from the planning board (high-end apartment, M menu).
Config.Heist = { label = 'The Fleeca Job', setupCash = 5000, cash = 150000, xp = 5000,
    setups = {
        { label = 'Scope out', steps = {
            { t = 'go', c = vector3(-2962.6, 482.6, 15.7), label = 'Go to the Fleeca bank on Great Ocean Hwy' },
            { t = 'hold', c = vector3(-2962.6, 482.6, 15.7), secs = 15, label = 'Case the bank' } } },
        { label = 'Kuruma', steps = {
            { t = 'car', c = vector4(400.0, -1900.0, 25.0, 0.0), model = 'kuruma2', label = 'Steal the armored Kuruma' },
            { t = 'go', c = vector3(-2950.0, 470.0, 15.2), veh = true, label = 'Park it near the bank' } } },
    },
    finale = { label = 'Finale', steps = {
        { t = 'go', c = vector3(-2962.6, 482.6, 15.7), label = 'Go to the bank' },
        { t = 'hold', c = vector3(-2957.0, 481.0, 15.7), secs = 60, stars = 3, label = 'Drill the vault' },
        { t = 'lose', label = 'Lose the cops' } } },
}

-- More contacts: Ron (rural jobs), odd jobs (taxi, delivery, tow, bounty hunting, survival).
Config.Contacts.ron = { label = 'Ron', missions = {
    { id = 'r_crop', label = 'Crop Duster Cleanup', desc = 'Clear a rival camp out in Grapeseed.', rank = 5, cash = 22000, xp = 1600, steps = {
        { t = 'kill', c = vector3(2010.0, 4790.0, 41.6), n = 6, label = 'Clear the camp' },
        { t = 'collect', c = vector3(2015.0, 4785.0, 41.6), label = 'Take their stash' },
        { t = 'go', c = vector3(1985.0, 3820.0, 32.4), label = 'Bring it to Ron in Sandy Shores' } } },
    { id = 'r_haul', label = 'Long Haul', desc = 'Drive a loaded Sandking from Paleto to Sandy.', rank = 3, cash = 18000, xp = 1300, steps = {
        { t = 'car', c = vector4(-150.0, 6350.0, 31.5, 45.0), model = 'sandking', label = 'Take the Sandking' },
        { t = 'go', c = vector3(1985.0, 3820.0, 32.4), veh = true, label = 'Deliver it to Ron' } } },
} }
Config.Contacts.jobs = { label = 'Odd jobs', missions = {
    { id = 'j_taxi', label = 'Taxi fare', desc = 'Pick up the cab and drive a fare to Vinewood.', rank = 1, cash = 6000, xp = 500, steps = {
        { t = 'car', c = vector4(900.0, -170.0, 74.1, 240.0), model = 'taxi', label = 'Get in the cab' },
        { t = 'go', c = vector3(220.0, -800.0, 30.7), veh = true, label = 'Pick up the fare at Legion Square' },
        { t = 'go', c = vector3(300.0, 200.0, 104.4), veh = true, label = 'Drop them off in Vinewood' } } },
    { id = 'j_post', label = 'PostOP delivery', desc = 'Deliver parcels across the city.', rank = 1, cash = 7000, xp = 600, steps = {
        { t = 'car', c = vector4(-410.0, -2800.0, 6.0, 315.0), model = 'boxville2', label = 'Get in the PostOP van' },
        { t = 'go', c = vector3(-1180.0, -1500.0, 4.4), veh = true, label = 'Drop at Vespucci' },
        { t = 'go', c = vector3(1100.0, -640.0, 56.8), veh = true, label = 'Drop at Mirror Park' } } },
    { id = 'j_tow', label = 'Tow job', desc = 'Tow truck to a broken-down car, then the impound.', rank = 2, cash = 7000, xp = 600, steps = {
        { t = 'car', c = vector4(400.0, -1630.0, 29.3, 230.0), model = 'towtruck', label = 'Get in the tow truck' },
        { t = 'go', c = vector3(-50.0, -1100.0, 26.4), veh = true, label = 'Drive to the broken-down car' },
        { t = 'hold', c = vector3(-50.0, -1100.0, 26.4), secs = 10, label = 'Hook it up' },
        { t = 'go', c = vector3(400.0, -1630.0, 29.3), veh = true, label = 'Back to the impound' } } },
    { id = 'j_bounty', label = 'Bounty hunt', desc = 'Maude has a skip hiding at the Zancudo river.', rank = 6, cash = 20000, xp = 1500, steps = {
        { t = 'kill', c = vector3(-1500.0, 2100.0, 57.0), n = 4, label = 'Take down the skip and his crew' },
        { t = 'go', c = vector3(2725.0, 4142.0, 44.0), label = 'Report to Maude' } } },
    { id = 'j_survival', label = 'Survival: Construction Site', desc = 'Survive three waves.', rank = 10, cash = 40000, xp = 3000, steps = {
        { t = 'kill', c = vector3(-150.0, -1000.0, 27.3), n = 5, label = 'Wave 1' },
        { t = 'kill', c = vector3(-150.0, -1000.0, 27.3), n = 7, label = 'Wave 2' },
        { t = 'kill', c = vector3(-150.0, -1000.0, 27.3), n = 10, label = 'Wave 3' } } },
} }

-- Extras (FEATURES.md "100 feature ideas", batch A) -------------------------------------------------
-- Weekly bonus: missions, activities and jobs from fr_world pay mult x. Set mult = 1 to turn off.
Config.Bonus = { mult = 2, label = 'Weekly bonus: 2x on contact missions and freeroam activities' }

-- Armored trucks: one parked Gruppe Sechs van at a time. Hold the back doors open (stay close) to crack it.
Config.Trucks = { first = 900, every = 1800, timeout = 900, hold = 25, stars = 3, cash = { 15000, 30000 }, xp = 1000,
    points = { vector4(-1093.0, -820.0, 19.0, 37.0), vector4(232.0, -793.0, 30.6, 160.0), vector4(1173.0, -321.0, 69.2, 100.0),
               vector4(-342.0, -137.0, 39.0, 70.0), vector4(1958.0, 3742.0, 32.3, 300.0), vector4(-142.0, 6354.0, 31.5, 315.0) } }

-- ATM hacking: stand at an ATM, hack for secs (wanted stars on start). Per-player cooldown.
Config.AtmHack = { secs = 20, stars = 2, cash = { 2000, 6000 }, cooldown = 600 }

-- Hidden packages: walk into one to collect it (once per character). All found = bonus.
Config.Packages = { cash = 5000, xp = 250, bonus = 100000,
    points = { vector3(-1606.0, -1074.0, 13.0), vector3(-1185.0, -1522.0, 4.4), vector3(170.0, -1000.0, 29.3), vector3(-46.0, -1750.0, 29.4),
               vector3(1083.0, -695.0, 57.6), vector3(709.0, 1198.0, 348.5), vector3(-427.0, 1115.0, 327.0), vector3(1693.0, 3755.0, 34.7),
               vector3(1968.0, 4645.0, 40.6), vector3(-120.0, 6460.0, 31.4), vector3(-2165.0, 5197.0, 16.9), vector3(-3083.0, 222.0, 14.0),
               vector3(2550.0, -380.0, 93.0), vector3(1145.0, -3250.0, 5.9), vector3(-1037.0, -2737.0, 20.2), vector3(500.0, 5600.0, 797.0) } }

-- Time trial (one at a time, swap weekly): drive from start to finish under par seconds.
Config.TimeTrial = { label = 'Vinewood to Del Perro', par = 95, cash = 25000, xp = 2000,
    start = vector3(712.0, 655.0, 128.9), finish = vector3(-1601.0, -1052.0, 13.0) }

-- Pegasus concierge: rent an aircraft or boat for a fee. Spawns in front of you (air = further away); call boats from the shore.
Config.Pegasus = {
    { model = 'buzzard2', label = 'Buzzard (unarmed)', price = 5000 },
    { model = 'frogger', label = 'Frogger', price = 4000 },
    { model = 'luxor', label = 'Luxor jet', price = 15000, air = true },
    { model = 'jetmax', label = 'Jetmax boat', price = 2500 },
    { model = 'seashark', label = 'Seashark', price = 800 },
}

-- Phone abilities (CEO-style, anyone can buy): off the radar for others, bull shark (more damage, less taken).
Config.Abilities = { offRadar = { price = 3000, secs = 60 }, bullShark = { price = 2500, secs = 180, damage = 1.5, defense = 0.7 } }

-- Associate wage paid to org members every interval seconds.
Config.Org.wage = 5000
Config.Org.wageEvery = 900

-- Walk styles (Player menu).
Config.WalkStyles = {
    { label = 'Default', clip = '' }, { label = 'Gangster', clip = 'move_m@gangster@generic' }, { label = 'Tough', clip = 'move_m@tough_guy@' },
    { label = 'Confident', clip = 'move_m@confident' }, { label = 'Posh', clip = 'move_m@posh@' }, { label = 'Hurry', clip = 'move_m@hurry@a' },
    { label = 'Femme', clip = 'move_f@femme@' }, { label = 'Sassy', clip = 'move_f@sassy' }, { label = 'Drunk', clip = 'move_m@drunk@verydrunk' },
}

-- Achievements: stat (fr_core stats) or extra counter reaching n pays an award once.
Config.Awards = {
    { id = 'kills50', label = 'Hitman', desc = 'Kill 50 players', stat = 'kills', n = 50, cash = 25000, xp = 2500 },
    { id = 'kills500', label = 'Serial Killer', desc = 'Kill 500 players', stat = 'kills', n = 500, cash = 150000, xp = 10000 },
    { id = 'wins10', label = 'Winner', desc = 'Win 10 jobs', stat = 'wins', n = 10, cash = 30000, xp = 3000 },
    { id = 'wins100', label = 'Champion', desc = 'Win 100 jobs', stat = 'wins', n = 100, cash = 250000, xp = 15000 },
    { id = 'matches50', label = 'Regular', desc = 'Play 50 jobs', stat = 'matches', n = 50, cash = 40000, xp = 4000 },
    { id = 'play10h', label = 'Local', desc = 'Play for 10 hours', stat = 'playtime', n = 36000, cash = 50000, xp = 5000 },
    { id = 'packages', label = 'Collector', desc = 'Find all hidden packages', extra = 'packagesFound', n = 16, cash = 0, xp = 5000 },
    { id = 'missions25', label = 'Contractor', desc = 'Finish 25 missions', extra = 'missionsDone', n = 25, cash = 50000, xp = 5000 },
}

-- Titles shown on the player tag by rank (highest reached).
Config.Titles = { { rank = 1, label = 'Newcomer' }, { rank = 10, label = 'Hustler' }, { rank = 25, label = 'Street Boss' },
    { rank = 50, label = 'Kingpin' }, { rank = 100, label = 'Legend' } }

-- Discord webhook for logs and player reports: set the convar in server.cfg, e.g.
--   set fr_webhook "https://discord.com/api/webhooks/..."
Config.WebhookConvar = 'fr_webhook'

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
    mFailed = 'Mission failed.', mPassed = 'Mission passed: $%s', mBusy = 'Finish your current job first.', mRank = 'Requires rank %s',
    mCar = 'Mission vehicle', mTarget = 'Target', mPackage = 'Package', mGoal = 'Objective', mQuit = 'Quit job', mQuitDesc = 'Abandon the current job.',
    gerald = 'Gerald', martin = 'Martin',
    org = 'SecuroServ', orgRegister = 'Register as a CEO', orgRegisterDesc = 'Needs an Executive office. Hire associates and run VIP work.',
    orgNeedOffice = 'Buy an Executive office first (F1 › Garage › Apartments).', orgName = 'Organization name', orgCreated = 'You are now the CEO of %s.',
    orgInvite = 'Hire associate', orgInvited = 'Invite sent to %s.', orgJoin = 'Join %s as an associate', orgJoined = '%s joined %s.',
    orgLeave = 'Leave organization', orgDisband = 'Retire as CEO', orgGone = '%s was disbanded.', orgFull = 'Your organization is full.',
    orgMembers = 'Members', orgVip = 'VIP work', orgCargo = 'Special cargo', orgNotBoss = 'Only the CEO can do that.',
    orgPay = 'Associate pay: $%s', orgInvite2 = '%s invited you to %s', cargoStock = 'Warehouse: %s/%s crates', cargoSource = 'Source a crate',
    cargoSell = 'Sell cargo', cargoSellDesc = 'Deliver all crates for $%s each.', cargoFull = 'The warehouse is full.', cargoEmpty = 'No cargo to sell.',
    cargoPickup = 'Collect the crate', cargoBack = 'Bring the crate to your office', cargoVan = 'Get in the van', cargoDrop = 'Deliver to the buyer',
    vipCooldown = 'VIP work available again in %ss.', heistNext = 'Next: %s', heistDone = 'Setup done (%s/%s).', heistFinale = 'Finale',
    heistPaid = 'Heist complete! $%s',
    bonus = 'BONUS x%s', ron = 'Ron', oddJobs = 'Odd jobs',
    truck = 'Armored truck', truckSpotted = 'A Gruppe Sechs armored truck is parked nearby. Crack it open!', truckPrompt = 'Press ~INPUT_CONTEXT~ to crack the armored truck',
    truckCrack = 'Cracking the truck', truckStay = 'Stay at the back doors', truckGot = 'Armored truck: $%s', truckFailed = 'You left the truck.', truckTaken = '%s robbed the armored truck.',
    atmHack = 'Hack the ATM', atmHackDesc = 'Wanted level on start. Stay at the ATM.', atmHacking = 'Hacking ATM', atmGot = 'ATM hack: $%s', atmFailed = 'Hack failed: you left the ATM.',
    package = 'Hidden package', packageGot = 'Hidden package %s/%s: $%s', packageAll = 'All hidden packages found! Bonus $%s',
    trial = 'Time trial', trialPrompt = 'Press ~INPUT_CONTEXT~ to start the time trial (in a vehicle)', trialPar = 'Par %ss', trialGo = 'Reach the finish',
    trialDone = 'Time trial: %ss (par %ss) $%s', trialSlow = 'Time trial: %ss, par is %ss. Try again.',
    pegasus = 'Pegasus', pegasusDesc = 'Rent an aircraft or boat.', pegasusSent = '%s delivered.',
    abilities = 'Abilities', offRadar = 'Off the radar', offRadarDesc = 'Hidden from other players\' maps for %ss ($%s).',
    bullShark = 'Bull shark', bullSharkDesc = 'More damage dealt, less taken for %ss ($%s).', abilityOn = '%s active for %ss.', abilityOff = '%s wore off.',
    lockVeh = 'Lock / unlock last vehicle', locked = 'Vehicle locked', unlocked = 'Vehicle unlocked', noVeh = 'No vehicle nearby.',
    walkStyle = 'Walk style', notifications = 'Notifications', noNotifications = 'No notifications yet.',
    awards = 'Awards', awardGot = 'Award unlocked: %s', awardDone = 'Done', report = 'Report a player', reportReason = 'Reason', reportSent = 'Report sent to admins.',
    reportAdmin = '[REPORT] %s reported %s: %s', orgWage = 'Associate wage: $%s', snackNone = 'No snacks or armor left.',
    lastLocation = 'Last location', lastLocationDesc = 'Where you logged off',
}