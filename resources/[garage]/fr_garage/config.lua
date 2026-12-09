Config = {}

Config.MaxGarages = 5

-- Garage tiers. Multi-floor tiers reuse one interior: each floor shows the next block of bays.
Config.Tiers = {
    ['2car']  = { label = '2-Car Garage',  slots = 2,  floors = 1, interior = 'low',  basePrice = 25000 },
    ['6car']  = { label = '6-Car Garage',  slots = 6,  floors = 1, interior = 'mid',  basePrice = 90000 },
    ['10car'] = { label = '10-Car Garage', slots = 10, floors = 1, interior = 'high', basePrice = 180000 },
    ['20car'] = { label = '20-Car Garage', slots = 20, floors = 2, interior = 'high', basePrice = 400000 },
    ['50car'] = { label = '50-Car Garage', slots = 50, floors = 5, interior = 'high', basePrice = 1100000 },
}

-- GTA Online garage interiors (always loaded, no IPL needed; `ipl` is requested when set).
-- Bays are { x, y, z, heading }. Calibrate with /frpos inside the interior if a car clips.
Config.Interiors = {
    low = {
        entry = vector4(179.1, -1000.8, -99.0, 90.0),
        exit = vector3(179.1, -1000.8, -99.0),
        bays = { vector4(175.2, -1004.0, -99.4, 180.0), vector4(171.2, -1004.0, -99.4, 180.0) },
    },
    mid = {
        entry = vector4(207.1, -999.0, -99.0, 90.0),
        exit = vector3(207.1, -999.0, -99.0),
        bays = {
            vector4(192.9, -996.9, -99.4, 180.0), vector4(197.6, -996.9, -99.4, 180.0), vector4(202.3, -996.9, -99.4, 180.0),
            vector4(192.9, -1004.2, -99.4, 0.0), vector4(197.6, -1004.2, -99.4, 0.0), vector4(202.3, -1004.2, -99.4, 0.0),
        },
    },
    high = {
        entry = vector4(240.7, -1004.7, -99.0, 90.0),
        exit = vector3(240.7, -1004.7, -99.0),
        elevator = vector3(238.0, -1004.7, -99.0),
        bays = {
            vector4(223.4, -997.0, -99.4, 225.0), vector4(223.4, -1001.0, -99.4, 225.0), vector4(223.4, -1005.0, -99.4, 225.0),
            vector4(223.4, -1009.0, -99.4, 225.0), vector4(223.4, -1013.0, -99.4, 225.0),
            vector4(232.5, -997.0, -99.4, 135.0), vector4(232.5, -1001.0, -99.4, 135.0), vector4(232.5, -1005.0, -99.4, 135.0),
            vector4(232.5, -1009.0, -99.4, 135.0), vector4(232.5, -1013.0, -99.4, 135.0),
        },
    },
}

-- Properties: price = tier.basePrice * mult. entrance = walk/drive-in marker, exit = where cars come out.
Config.Properties = {
    { id = 'sandy_2',     label = 'Alhambra Dr Garage',     area = 'Sandy Shores',  tier = '2car',  mult = 0.6, entrance = vector3(1700.0, 3600.0, 35.4), exit = vector4(1705.0, 3592.0, 35.4, 210.0) },
    { id = 'davis_2',     label = 'Grove St Garage',        area = 'Davis',         tier = '2car',  mult = 0.8, entrance = vector3(-58.0, -1835.0, 26.6), exit = vector4(-64.0, -1840.0, 26.6, 140.0) },
    { id = 'mirror_6',    label = 'Nikola Ave Garage',      area = 'Mirror Park',   tier = '6car',  mult = 1.1, entrance = vector3(1030.0, -770.0, 58.0), exit = vector4(1022.0, -765.0, 58.0, 315.0) },
    { id = 'vespucci_6',  label = 'Vespucci Canals Garage', area = 'Vespucci',      tier = '6car',  mult = 1.0, entrance = vector3(-1180.0, -1500.0, 4.4), exit = vector4(-1188.0, -1495.0, 4.4, 35.0) },
    { id = 'legion_10',   label = 'Legion Square Garage',   area = 'Downtown',      tier = '10car', mult = 1.3, entrance = vector3(215.8, -810.0, 30.7), exit = vector4(229.0, -800.0, 30.6, 160.0) },
    { id = 'paleto_10',   label = 'Paleto Blvd Garage',     area = 'Paleto Bay',    tier = '10car', mult = 0.7, entrance = vector3(-250.0, 6250.0, 31.4), exit = vector4(-243.0, 6243.0, 31.4, 225.0) },
    { id = 'rockford_20', label = 'Rockford Hills Garage',  area = 'Rockford Hills', tier = '20car', mult = 1.4, entrance = vector3(-650.0, -300.0, 35.0), exit = vector4(-643.0, -306.0, 35.0, 210.0) },
    { id = 'pillbox_50',  label = 'Pillbox Hill Tower',     area = 'Pillbox Hill',  tier = '50car', mult = 1.6, entrance = vector3(-75.0, -818.0, 26.0), exit = vector4(-68.0, -812.0, 26.0, 250.0) },
}

-- Personal vehicles
Config.AbandonDistance = 600.0    -- metres from owner before the abandon timer runs
Config.AbandonTime = 600          -- seconds far away (in freeroam) before it is impounded

Config.Mechanic = { fee = 250, cooldown = 60, delay = 8, distance = 60.0, timeout = 90, ped = 's_m_m_autoshop_01' }
Config.Insurance = { fee = 1500, instantFee = 4000, wait = 120 }  -- wait: seconds until a normal claim is ready
Config.Impound = {
    fee = 2500,
    lot = vector3(409.0, -1623.0, 29.3),
    exit = vector4(401.0, -1648.0, 29.3, 320.0),
    seizeAce = 'fr.police',
}

-- Dealer ("website"). category ids map to labels used for garage filters too.
Config.Dealer = {
    preview = vector4(-44.5, -1097.5, 26.0, 120.0),    -- Premium Deluxe showroom floor
    camera = vector3(-49.5, -1102.0, 27.6),
    testDrive = { time = 60, start = vector4(-1336.0, -3044.0, 13.9, 240.0), cooldown = 120 },
    categories = {
        { id = 'super', label = 'Super' }, { id = 'sports', label = 'Sports' }, { id = 'muscle', label = 'Muscle' },
        { id = 'suv', label = 'SUV' }, { id = 'sedan', label = 'Sedan' }, { id = 'offroad', label = 'Off-road' },
        { id = 'moto', label = 'Motorcycles' },
    },
    vehicles = {
        { model = 'adder', label = 'Truffade Adder', category = 'super', price = 1000000 },
        { model = 'zentorno', label = 'Pegassi Zentorno', category = 'super', price = 725000 },
        { model = 't20', label = 'Progen T20', category = 'super', price = 2200000 },
        { model = 'osiris', label = 'Pegassi Osiris', category = 'super', price = 1950000 },
        { model = 'entityxf', label = 'Overflod Entity XF', category = 'super', price = 795000 },
        { model = 'elegy2', label = 'Annis Elegy RH8', category = 'sports', price = 95000 },
        { model = 'jester', label = 'Dinka Jester', category = 'sports', price = 240000 },
        { model = 'carbonizzare', label = 'Grotti Carbonizzare', category = 'sports', price = 195000 },
        { model = 'massacro', label = 'Dewbauchee Massacro', category = 'sports', price = 275000 },
        { model = 'sultan', label = 'Karin Sultan', category = 'sports', price = 12000 },
        { model = 'kuruma', label = 'Karin Kuruma', category = 'sports', price = 126350 },
        { model = 'dominator', label = 'Vapid Dominator', category = 'muscle', price = 35000 },
        { model = 'gauntlet', label = 'Bravado Gauntlet', category = 'muscle', price = 32000 },
        { model = 'sabregt', label = 'Declasse Sabre Turbo', category = 'muscle', price = 15000 },
        { model = 'baller2', label = 'Gallivanter Baller', category = 'suv', price = 90000 },
        { model = 'granger', label = 'Declasse Granger', category = 'suv', price = 35000 },
        { model = 'huntley', label = 'Enus Huntley S', category = 'suv', price = 195000 },
        { model = 'schafter2', label = 'Benefactor Schafter', category = 'sedan', price = 65000 },
        { model = 'tailgater', label = 'Obey Tailgater', category = 'sedan', price = 55000 },
        { model = 'fugitive', label = 'Cheval Fugitive', category = 'sedan', price = 24000 },
        { model = 'sandking', label = 'Vapid Sandking XL', category = 'offroad', price = 45000 },
        { model = 'mesa3', label = 'Canis Mesa (Merryweather)', category = 'offroad', price = 87000 },
        { model = 'bifta', label = 'BF Bifta', category = 'offroad', price = 75000 },
        { model = 'bati', label = 'Pegassi Bati 801', category = 'moto', price = 15000 },
        { model = 'akuma', label = 'Dinka Akuma', category = 'moto', price = 9000 },
        { model = 'sanchez', label = 'Maibatsu Sanchez', category = 'moto', price = 8000 },
    },
    -- Paint choices at purchase: GTA color index + swatch.
    colors = {
        { id = 0, label = 'Black', hex = '#0d0d0d' }, { id = 111, label = 'White', hex = '#f0f0f0' },
        { id = 4, label = 'Silver', hex = '#b5b9bd' }, { id = 27, label = 'Red', hex = '#c00e1a' },
        { id = 38, label = 'Orange', hex = '#f78616' }, { id = 89, label = 'Yellow', hex = '#f5d80d' },
        { id = 53, label = 'Green', hex = '#155c2d' }, { id = 64, label = 'Blue', hex = '#2354a1' },
        { id = 145, label = 'Purple', hex = '#621276' },
    },
}

-- Mod shop (drive-in zones). price for level i (0-based) = base + step * i. Stock (-1) is free.
Config.ModShop = {
    zones = {
        vector3(-337.4, -136.9, 38.6), vector3(-1155.5, -2007.2, 12.7), vector3(731.8, -1088.8, 21.7),
        vector3(1175.0, 2640.2, 37.3), vector3(111.0, 6626.4, 31.4),
    },
    radius = 6.0,
    categories = {
        { id = 'repair', label = 'Repair', kind = 'repair', price = 500 },
        { id = 'engine', label = 'Engine', kind = 'mod', mod = 11, base = 4000, step = 5000 },
        { id = 'brakes', label = 'Brakes', kind = 'mod', mod = 12, base = 2000, step = 3000 },
        { id = 'transmission', label = 'Transmission', kind = 'mod', mod = 13, base = 3000, step = 4000 },
        { id = 'suspension', label = 'Suspension', kind = 'mod', mod = 15, base = 1000, step = 1500 },
        { id = 'armor', label = 'Armor', kind = 'mod', mod = 16, base = 2500, step = 3000 },
        { id = 'turbo', label = 'Turbo', kind = 'toggle', key = 'turbo', price = 15000 },
        { id = 'xenon', label = 'Xenon lights', kind = 'toggle', key = 'xenon', price = 2500 },
        { id = 'spoiler', label = 'Spoiler', kind = 'mod', mod = 0, base = 1000, step = 500 },
        { id = 'fbumper', label = 'Front bumper', kind = 'mod', mod = 1, base = 800, step = 400 },
        { id = 'rbumper', label = 'Rear bumper', kind = 'mod', mod = 2, base = 800, step = 400 },
        { id = 'skirts', label = 'Side skirts', kind = 'mod', mod = 3, base = 700, step = 300 },
        { id = 'exhaust', label = 'Exhaust', kind = 'mod', mod = 4, base = 600, step = 300 },
        { id = 'frame', label = 'Roll cage', kind = 'mod', mod = 5, base = 900, step = 400 },
        { id = 'grille', label = 'Grille', kind = 'mod', mod = 6, base = 500, step = 250 },
        { id = 'hood', label = 'Hood', kind = 'mod', mod = 7, base = 700, step = 350 },
        { id = 'fender', label = 'Fender', kind = 'mod', mod = 8, base = 600, step = 300 },
        { id = 'roof', label = 'Roof', kind = 'mod', mod = 10, base = 600, step = 300 },
        { id = 'horn', label = 'Horn', kind = 'mod', mod = 14, base = 300, step = 100 },
        { id = 'wheeltype', label = 'Wheel type', kind = 'wheelType', price = 1000,
          labels = { 'Sport', 'Muscle', 'Lowrider', 'SUV', 'Offroad', 'Tuner', 'Bike', 'High End', "Benny's Original", "Benny's Bespoke", 'Open Wheel', 'Street', 'Track' } },
        { id = 'wheels', label = 'Wheels', kind = 'mod', mod = 23, base = 1200, step = 150 },
        { id = 'livery', label = 'Livery', kind = 'livery', price = 2500 },
        { id = 'primary', label = 'Primary color', kind = 'color', slot = 1, price = 1500 },
        { id = 'secondary', label = 'Secondary color', kind = 'color', slot = 2, price = 1000 },
        { id = 'pearl', label = 'Pearlescent', kind = 'color', slot = 3, price = 2000 },
        { id = 'wheelcolor', label = 'Wheel color', kind = 'color', slot = 4, price = 800 },
        { id = 'tint', label = 'Window tint', kind = 'tint', price = 600,
          labels = { 'None', 'Pure black', 'Dark smoke', 'Light smoke', 'Stock', 'Limo', 'Green' } },
        { id = 'plate', label = 'Plate style', kind = 'plate', price = 400,
          labels = { 'Blue on white 1', 'Yellow on black', 'Yellow on blue', 'Blue on white 2', 'Blue on white 3', 'Yankton' } },
        { id = 'extras', label = 'Extras', kind = 'extra', price = 300 },
    },
    -- Respray palette (GTA color indexes).
    palette = {
        { id = 0, label = 'Black' }, { id = 111, label = 'White' }, { id = 4, label = 'Silver' }, { id = 5, label = 'Blue silver' },
        { id = 27, label = 'Red' }, { id = 35, label = 'Candy red' }, { id = 38, label = 'Orange' }, { id = 89, label = 'Yellow' },
        { id = 53, label = 'Green' }, { id = 92, label = 'Lime' }, { id = 64, label = 'Blue' }, { id = 70, label = 'Bright blue' },
        { id = 145, label = 'Purple' }, { id = 135, label = 'Hot pink' }, { id = 120, label = 'Chrome' }, { id = 158, label = 'Gold' },
    },
}

Config.Strings = {
    enterGarage = 'Press ~INPUT_CONTEXT~ to enter garage', leaveGarage = 'Press ~INPUT_CONTEXT~ to leave',
    elevator = 'Press ~INPUT_CONTEXT~ to use the elevator', elevatorTitle = 'Elevator', driveOut = 'Accelerate to drive out',
    modshop = 'Press ~INPUT_CONTEXT~ to enter Los Santos Customs', impoundLot = 'Impound lot',
    notOwner = 'You do not own this garage. Buy it from Dynasty 8 in the hub (F1).',
    pickGarage = 'Choose a garage', floor = 'Floor %s',
    noGarage = 'You need a garage first — buy one from Dynasty 8.', garageFull = 'That garage is full.',
    maxGarages = 'You already own the maximum number of garages.', owned = 'You already own this property.',
    bought = 'Purchased %s', vehicleBought = '%s delivered to %s', noMoney = 'Not enough money.',
    mechanicOnWay = 'Mechanic is on the way with your %s.', mechanicCooldown = 'Mechanic available in %ss',
    notStored = 'That vehicle is not in a garage.', delivered = 'Your vehicle has been delivered.',
    returned = 'Vehicle returned to its garage.', claimed = 'Insurance claim filed. Ready in %s seconds.',
    claimReady = 'Insurance claim complete — vehicle is back in your garage.',
    destroyedBy = 'Your %s was destroyed by %s, who paid the insurance fee.', destroyed = 'Your %s was destroyed.',
    youPaid = 'You paid $%s insurance for destroying %s\'s vehicle.', impounded = 'Your %s was impounded (%s).',
    retrieved = 'Vehicle released from impound.', testDrive = 'Test drive', testOver = 'Test drive over.',
    tooFar = 'Your vehicle is too far away.', seized = 'Vehicle seized.', notAllowed = 'Not allowed.',
    pvTitle = 'Personal vehicle', noPv = 'No active personal vehicle', lock = 'Lock / unlock', engine = 'Engine on / off',
    lights = 'Lights', horn = 'Horn', doorsOpen = 'Open doors', doorsClose = 'Close doors', returnGarage = 'Return to garage',
    requestVehicle = 'Request vehicle (mechanic)', insurance = 'Insurance claims', locked = 'Locked', unlocked = 'Unlocked',
    stock = 'Stock', on = 'On', off = 'Off', level = 'Level %s', extraOn = 'Extra %s on', extraOff = 'Extra %s off', livery = 'Livery %s',
    noneAvailable = 'Nothing available', reason_abandoned = 'abandoned', reason_seized = 'seized by police',
    yourVehicle = 'Personal vehicle', other = 'Other',
}
