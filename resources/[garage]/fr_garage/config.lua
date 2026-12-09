Config = {}

Config.MaxGarages = 5

-- Garage tiers. Multi-floor tiers reuse one interior: each floor shows the next block of bays.
Config.Tiers = {
    ['2car']  = { label = '2-Car Garage',  slots = 2,  floors = 1, interior = 'low',  basePrice = 25000 },
    ['6car']  = { label = '6-Car Garage',  slots = 6,  floors = 1, interior = 'mid',  basePrice = 90000 },
    ['10car'] = { label = '10-Car Garage', slots = 10, floors = 1, interior = 'high', basePrice = 180000 },
    ['20car'] = { label = '20-Car Garage', slots = 20, floors = 2, interior = 'high', basePrice = 400000 },
    ['50car'] = { label = '50-Car Garage', slots = 50, floors = 5, interior = 'high', basePrice = 1100000 },
    office    = { label = 'Office Garage', slots = 60, floors = 3, basePrice = 0 },   -- interior set per property
}

-- GTA Online garage interiors. Vehicle bays (and entry/elevator spots) are placed in-game:
-- the first admin to enter an interior gets a freecam setup, saved to data/layouts.json.
-- /frgaragesetup inside a garage redoes it. entry/exit/elevator here are only defaults.
-- anchor = where the setup starts when no entry exists yet. ipl/sets load Import/Export office garages.
Config.Interiors = {
    low = { entry = vector4(179.1, -1000.8, -99.0, 90.0) },
    mid = { entry = vector4(207.1, -999.0, -99.0, 90.0) },
    high = { entry = vector4(240.7, -1004.7, -99.0, 90.0), elevator = vector3(238.0, -1004.7, -99.0) },
    office_arcadius = { anchor = vector3(-191.01, -579.14, 136.0), ipl = 'imp_dt1_02_cargarage_a' },
    office_mbt      = { anchor = vector3(-84.22, -823.09, 222.0), ipl = 'imp_dt1_11_cargarage_a' },
    office_lombank  = { anchor = vector3(-1581.11, -567.25, 86.5), ipl = 'imp_sm_13_cargarage_a' },
    office_mbw      = { anchor = vector3(-1388.84, -478.74, 57.1), ipl = 'imp_sm_15_cargarage_a' },
}
-- Entity sets switched on in every office garage (decor, lights, floor numbers).
Config.OfficeGarageSets = { 'garage_decor_01', 'lighting_option01', 'numbering_style01_n1' }

-- Properties: price = tier.basePrice * mult. entrance = walk/drive-in marker, exit = where cars come out.
-- bundled = comes with an apartment or office (fr_housing): not sold here, not counted in MaxGarages.
Config.Properties = {
    { id = 'sandy_2',     label = 'Alhambra Dr Garage',     area = 'Sandy Shores',  tier = '2car',  mult = 0.6, entrance = vector3(1700.0, 3600.0, 35.4), exit = vector4(1705.0, 3592.0, 35.4, 210.0) },
    { id = 'davis_2',     label = 'Grove St Garage',        area = 'Davis',         tier = '2car',  mult = 0.8, entrance = vector3(-58.0, -1835.0, 26.6), exit = vector4(-64.0, -1840.0, 26.6, 140.0) },
    { id = 'mirror_6',    label = 'Nikola Ave Garage',      area = 'Mirror Park',   tier = '6car',  mult = 1.1, entrance = vector3(1030.0, -770.0, 58.0), exit = vector4(1022.0, -765.0, 58.0, 315.0) },
    { id = 'vespucci_6',  label = 'Vespucci Canals Garage', area = 'Vespucci',      tier = '6car',  mult = 1.0, entrance = vector3(-1180.0, -1500.0, 4.4), exit = vector4(-1188.0, -1495.0, 4.4, 35.0) },
    { id = 'legion_10',   label = 'Legion Square Garage',   area = 'Downtown',      tier = '10car', mult = 1.3, entrance = vector3(215.8, -810.0, 30.7), exit = vector4(229.0, -800.0, 30.6, 160.0) },
    { id = 'paleto_10',   label = 'Paleto Blvd Garage',     area = 'Paleto Bay',    tier = '10car', mult = 0.7, entrance = vector3(-250.0, 6250.0, 31.4), exit = vector4(-243.0, 6243.0, 31.4, 225.0) },
    { id = 'rockford_20', label = 'Rockford Hills Garage',  area = 'Rockford Hills', tier = '20car', mult = 1.4, entrance = vector3(-650.0, -300.0, 35.0), exit = vector4(-643.0, -306.0, 35.0, 210.0) },
    { id = 'pillbox_50',  label = 'Pillbox Hill Tower',     area = 'Pillbox Hill',  tier = '50car', mult = 1.6, entrance = vector3(-75.0, -818.0, 26.0), exit = vector4(-68.0, -812.0, 26.0, 250.0) },

    -- Apartment garages (fr_housing Config.Houses[].garage). Calibrate entrances with /frpos.
    { id = 'apt_forum_dr',  label = '1 Forum Drive Garage',      area = 'Strawberry',     tier = '2car',  mult = 0, bundled = true, entrance = vector3(-20.5, -1446.0, 30.6), exit = vector4(-24.0, -1450.0, 30.6, 180.0) },
    { id = 'apt_zancudo_av', label = '0232 Zancudo Ave Garage', area = 'Sandy Shores',   tier = '2car',  mult = 0, bundled = true, entrance = vector3(1979.0, 3820.0, 32.4), exit = vector4(1983.0, 3824.0, 32.4, 300.0) },
    { id = 'apt_amarillo',  label = '1645 Amarillo Vista Garage', area = 'El Burro',      tier = '6car',  mult = 0, bundled = true, entrance = vector3(1279.0, -1714.0, 54.5), exit = vector4(1283.0, -1710.0, 54.5, 20.0) },
    { id = 'apt_delperro',  label = 'Del Perro Heights Garage',  area = 'Del Perro',      tier = '10car', mult = 0, bundled = true, entrance = vector3(-1452.0, -502.0, 32.0), exit = vector4(-1457.0, -498.0, 32.0, 35.0) },
    { id = 'apt_tinsel',    label = 'Tinsel Towers Garage',      area = 'Rockford Hills', tier = '10car', mult = 0, bundled = true, entrance = vector3(-624.0, 56.0, 43.7), exit = vector4(-628.0, 60.0, 43.7, 90.0) },
    { id = 'apt_integrity', label = '4 Integrity Way Garage',    area = 'Pillbox Hill',   tier = '10car', mult = 0, bundled = true, entrance = vector3(-29.0, -614.0, 35.3), exit = vector4(-24.0, -609.0, 35.3, 250.0) },

    -- Office garages (Executive offices in fr_housing).
    { id = 'off_arcadius', label = 'Arcadius Garage',        area = 'Pillbox Hill', tier = 'office', interior = 'office_arcadius', mult = 0, bundled = true, entrance = vector3(-144.0, -577.0, 32.4), exit = vector4(-148.0, -571.0, 32.4, 160.0) },
    { id = 'off_mbt',      label = 'Maze Bank Tower Garage', area = 'Pillbox Hill', tier = 'office', interior = 'office_mbt',      mult = 0, bundled = true, entrance = vector3(-84.0, -786.0, 38.4), exit = vector4(-89.0, -780.0, 38.0, 20.0) },
    { id = 'off_lombank',  label = 'Lombank West Garage',    area = 'Del Perro',    tier = 'office', interior = 'office_lombank',  mult = 0, bundled = true, entrance = vector3(-1538.0, -576.0, 25.7), exit = vector4(-1533.0, -580.0, 25.7, 215.0) },
    { id = 'off_mbw',      label = 'Maze Bank West Garage',  area = 'Del Perro',    tier = 'office', interior = 'office_mbw',      mult = 0, bundled = true, entrance = vector3(-1362.0, -471.0, 31.6), exit = vector4(-1357.0, -475.0, 31.6, 215.0) },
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
    showroom = vector3(-56.5, -1096.6, 26.4),                -- walk-in marker + map blip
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

-- Mod shop (Los Santos Customs, drive-in zones). price for level i (0-based) = base + step * i. Stock (-1) is free.
-- group = menu section; cam = camera angle while previewing (front, rear, side, wheel, interior, top).
Config.ModShop = {
    zones = {
        vector3(-337.4, -136.9, 38.6), vector3(-1155.5, -2007.2, 12.7), vector3(731.8, -1088.8, 21.7),
        vector3(1175.0, 2640.2, 37.3), vector3(111.0, 6626.4, 31.4),
    },
    radius = 6.0,
    categories = {
        -- Performance
        { id = 'repair', group = 'Performance', label = 'Repair', kind = 'repair', price = 500 },
        { id = 'engine', group = 'Performance', label = 'Engine', kind = 'mod', mod = 11, base = 4000, step = 5000, cam = 'front' },
        { id = 'brakes', group = 'Performance', label = 'Brakes', kind = 'mod', mod = 12, base = 2000, step = 3000, cam = 'wheel' },
        { id = 'transmission', group = 'Performance', label = 'Transmission', kind = 'mod', mod = 13, base = 3000, step = 4000 },
        { id = 'suspension', group = 'Performance', label = 'Suspension', kind = 'mod', mod = 15, base = 1000, step = 1500, cam = 'side' },
        { id = 'armor', group = 'Performance', label = 'Armor', kind = 'mod', mod = 16, base = 2500, step = 3000 },
        { id = 'turbo', group = 'Performance', label = 'Turbo', kind = 'toggle', key = 'turbo', price = 15000, cam = 'front' },
        { id = 'bptires', group = 'Performance', label = 'Bulletproof tires', kind = 'toggle', key = 'bpTires', price = 25000, cam = 'wheel' },
        -- Body
        { id = 'spoiler', group = 'Bodywork', label = 'Spoiler', kind = 'mod', mod = 0, base = 1000, step = 500, cam = 'rear' },
        { id = 'fbumper', group = 'Bodywork', label = 'Front bumper', kind = 'mod', mod = 1, base = 800, step = 400, cam = 'front' },
        { id = 'rbumper', group = 'Bodywork', label = 'Rear bumper', kind = 'mod', mod = 2, base = 800, step = 400, cam = 'rear' },
        { id = 'skirts', group = 'Bodywork', label = 'Side skirts', kind = 'mod', mod = 3, base = 700, step = 300, cam = 'side' },
        { id = 'exhaust', group = 'Bodywork', label = 'Exhaust', kind = 'mod', mod = 4, base = 600, step = 300, cam = 'rear' },
        { id = 'frame', group = 'Bodywork', label = 'Roll cage', kind = 'mod', mod = 5, base = 900, step = 400, cam = 'interior' },
        { id = 'grille', group = 'Bodywork', label = 'Grille', kind = 'mod', mod = 6, base = 500, step = 250, cam = 'front' },
        { id = 'hood', group = 'Bodywork', label = 'Hood', kind = 'mod', mod = 7, base = 700, step = 350, cam = 'front' },
        { id = 'fender', group = 'Bodywork', label = 'Fender', kind = 'mod', mod = 8, base = 600, step = 300, cam = 'side' },
        { id = 'roof', group = 'Bodywork', label = 'Roof', kind = 'mod', mod = 10, base = 600, step = 300, cam = 'top' },
        { id = 'livery', group = 'Bodywork', label = 'Livery', kind = 'livery', price = 2500, cam = 'side' },
        { id = 'liverymod', group = 'Bodywork', label = 'Livery (custom)', kind = 'mod', mod = 48, base = 2500, step = 250, cam = 'side' },
        { id = 'extras', group = 'Bodywork', label = 'Extras', kind = 'extra', price = 300, cam = 'side' },
        -- Wheels
        { id = 'wheeltype', group = 'Wheels', label = 'Wheel type', kind = 'wheelType', price = 1000, cam = 'wheel',
          labels = { 'Sport', 'Muscle', 'Lowrider', 'SUV', 'Offroad', 'Tuner', 'Bike', 'High End', "Benny's Original", "Benny's Bespoke", 'Open Wheel', 'Street', 'Track' } },
        { id = 'wheels', group = 'Wheels', label = 'Rims', kind = 'mod', mod = 23, base = 1200, step = 150, cam = 'wheel' },
        { id = 'customtires', group = 'Wheels', label = 'Custom tires', kind = 'toggle', key = 'customTires', price = 2500, cam = 'wheel' },
        { id = 'smoke', group = 'Wheels', label = 'Tire smoke', kind = 'rgb', key = 'smoke', price = 2000, cam = 'wheel' },
        -- Respray
        { id = 'painttype', group = 'Respray', label = 'Paint type', kind = 'paintType', price = 1000, cam = 'side',
          labels = { 'Normal', 'Metallic', 'Pearlescent', 'Matte', 'Brushed metal', 'Chrome' } },
        { id = 'primary', group = 'Respray', label = 'Primary color', kind = 'color', slot = 1, price = 1500, cam = 'side' },
        { id = 'secondary', group = 'Respray', label = 'Secondary color', kind = 'color', slot = 2, price = 1000, cam = 'side' },
        { id = 'pearl', group = 'Respray', label = 'Pearlescent', kind = 'color', slot = 3, price = 2000, cam = 'side' },
        { id = 'wheelcolor', group = 'Respray', label = 'Rim color', kind = 'color', slot = 4, price = 800, cam = 'wheel' },
        -- Lights
        { id = 'xenon', group = 'Lights', label = 'Xenon headlights', kind = 'toggle', key = 'xenon', price = 2500, cam = 'front' },
        { id = 'xenoncolor', group = 'Lights', label = 'Headlight color', kind = 'xenonColor', price = 1500, cam = 'front',
          labels = { 'White', 'Blue', 'Electric blue', 'Mint green', 'Lime green', 'Yellow', 'Golden shower', 'Orange', 'Red', 'Pony pink', 'Hot pink', 'Purple', 'Blacklight' } },
        { id = 'neon', group = 'Lights', label = 'Neon layout', kind = 'neon', price = 6000, cam = 'top',
          labels = { 'None', 'Front', 'Back', 'Sides', 'Front and back', 'Front, back and sides' } },
        { id = 'neoncolor', group = 'Lights', label = 'Neon color', kind = 'rgb', key = 'neonColor', price = 1500, cam = 'top' },
        -- Interior
        { id = 'interiorcolor', group = 'Interior', label = 'Interior color', kind = 'icolor', key = 'interior', price = 900, cam = 'interior' },
        { id = 'dashcolor', group = 'Interior', label = 'Dashboard color', kind = 'icolor', key = 'dashboard', price = 900, cam = 'interior' },
        { id = 'trim', group = 'Interior', label = 'Trim', kind = 'mod', mod = 27, base = 800, step = 200, cam = 'interior' },
        { id = 'dashboard', group = 'Interior', label = 'Dashboard', kind = 'mod', mod = 29, base = 800, step = 200, cam = 'interior' },
        { id = 'seats', group = 'Interior', label = 'Seats', kind = 'mod', mod = 32, base = 900, step = 250, cam = 'interior' },
        { id = 'steering', group = 'Interior', label = 'Steering wheel', kind = 'mod', mod = 33, base = 600, step = 150, cam = 'interior' },
        { id = 'shifter', group = 'Interior', label = 'Shift lever', kind = 'mod', mod = 34, base = 400, step = 100, cam = 'interior' },
        -- Plates, windows, horn
        { id = 'tint', group = 'Plates and more', label = 'Window tint', kind = 'tint', price = 600, cam = 'side',
          labels = { 'None', 'Pure black', 'Dark smoke', 'Light smoke', 'Stock', 'Limo', 'Green' } },
        { id = 'plate', group = 'Plates and more', label = 'Plate style', kind = 'plate', price = 400, cam = 'rear',
          labels = { 'Blue on white 1', 'Yellow on black', 'Yellow on blue', 'Blue on white 2', 'Blue on white 3', 'Yankton' } },
        { id = 'horn', group = 'Plates and more', label = 'Horn', kind = 'mod', mod = 14, base = 300, step = 100 },
    },
    -- Neon layouts: { left, right, front, back }
    neon = {
        { false, false, false, false }, { false, false, true, false }, { false, false, false, true },
        { true, true, false, false }, { false, false, true, true }, { true, true, true, true },
    },
    -- Light colors for neon and tire smoke.
    rgb = {
        { label = 'White', rgb = { 255, 255, 255 }, hex = '#ffffff' }, { label = 'Blue', rgb = { 2, 21, 255 }, hex = '#0215ff' },
        { label = 'Electric blue', rgb = { 3, 83, 255 }, hex = '#0353ff' }, { label = 'Mint green', rgb = { 0, 255, 140 }, hex = '#00ff8c' },
        { label = 'Lime green', rgb = { 94, 255, 1 }, hex = '#5eff01' }, { label = 'Yellow', rgb = { 255, 255, 0 }, hex = '#ffff00' },
        { label = 'Golden shower', rgb = { 255, 150, 0 }, hex = '#ff9600' }, { label = 'Orange', rgb = { 255, 62, 0 }, hex = '#ff3e00' },
        { label = 'Red', rgb = { 255, 1, 1 }, hex = '#ff0101' }, { label = 'Pony pink', rgb = { 255, 50, 100 }, hex = '#ff3264' },
        { label = 'Hot pink', rgb = { 255, 5, 190 }, hex = '#ff05be' }, { label = 'Purple', rgb = { 35, 1, 255 }, hex = '#2301ff' },
        { label = 'Blacklight', rgb = { 15, 3, 255 }, hex = '#0f03ff' },
    },
    -- Respray palette (GTA color indexes) with an approximate swatch.
    palette = {
        { id = 0, label = 'Black', hex = '#0d1116' }, { id = 1, label = 'Graphite', hex = '#1c1d21' }, { id = 111, label = 'White', hex = '#f0f0f0' },
        { id = 4, label = 'Silver', hex = '#b5b9bd' }, { id = 5, label = 'Blue silver', hex = '#99a1ad' }, { id = 7, label = 'Shadow silver', hex = '#5f6669' },
        { id = 27, label = 'Red', hex = '#c00e1a' }, { id = 35, label = 'Candy red', hex = '#9a0c0c' }, { id = 30, label = 'Blaze red', hex = '#f21f24' },
        { id = 38, label = 'Orange', hex = '#f78616' }, { id = 89, label = 'Yellow', hex = '#f5d80d' }, { id = 88, label = 'Taxi yellow', hex = '#ffcf20' },
        { id = 53, label = 'Green', hex = '#155c2d' }, { id = 92, label = 'Lime', hex = '#98d223' }, { id = 55, label = 'Lime green', hex = '#66b81f' },
        { id = 64, label = 'Blue', hex = '#2354a1' }, { id = 70, label = 'Bright blue', hex = '#0b9cf1' }, { id = 62, label = 'Midnight blue', hex = '#0d1a33' },
        { id = 145, label = 'Purple', hex = '#621276' }, { id = 135, label = 'Hot pink', hex = '#f21f99' }, { id = 137, label = 'Salmon pink', hex = '#df5891' },
        { id = 96, label = 'Chocolate', hex = '#4a301e' }, { id = 120, label = 'Chrome', hex = '#d8d8d8' }, { id = 158, label = 'Gold', hex = '#c2944f' },
        { id = 117, label = 'Brushed steel', hex = '#6a7378' }, { id = 12, label = 'Matte black', hex = '#13181f' }, { id = 131, label = 'Matte white', hex = '#fcf9f1' },
    },
}

Config.Strings = {
    enterGarage = 'Press ~INPUT_CONTEXT~ to enter garage', leaveGarage = 'Press ~INPUT_CONTEXT~ to leave',
    elevator = 'Press ~INPUT_CONTEXT~ to use the elevator', elevatorTitle = 'Elevator', driveOut = 'Accelerate to drive out',
    modshop = 'Press ~INPUT_CONTEXT~ to enter Los Santos Customs', impoundLot = 'Impound lot',
    notOwner = 'You do not own this garage. Buy it from Dynasty 8 in the hub (F1).',
    pickGarage = 'Choose a garage', floor = 'Floor %s',
    noGarage = 'You need a garage first — buy one from Dynasty 8.', garageFull = 'That garage is full.',
    maxGarages = 'You already own the maximum number of garages.', bundledOnly = 'This garage comes with the apartment/office above it. Buy that in the hub (F1).',
    forSaleInfo = '%s · %s', forSaleDesc = '%s parking spots. Buying adds it to your garages.', buyFor = 'Buy for $%s',
    myGarage = 'My garage: %s', garageForSale = 'Garage for sale: %s', owned = 'You already own this property.',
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
    notSetUp = 'This garage is not set up yet. An admin has to place the parking spots first.',
    setupStep = '~b~%s~s~~n~Mouse look, WASD move, Space/Ctrl up/down, Shift fast~n~Scroll rotate · ~INPUT_FRONTEND_ACCEPT~ place · ~INPUT_FRONTEND_RRIGHT~ undo · ~INPUT_FRONTEND_PAUSE_ALTERNATE~ cancel',
    setupTitle = 'Garage setup', setupOverlap = 'Too close to another bay', setupEntryTag = 'ENTRY', setupElevatorTag = 'ELEVATOR',
    setupKeys = '~INPUT_FRONTEND_ACCEPT~ place  ~INPUT_FRONTEND_PAUSE_ALTERNATE~ cancel  ~INPUT_FRONTEND_RRIGHT~ undo  WASD/Space/Ctrl move, Shift fast',
    setupKeysBay = '~INPUT_FRONTEND_ACCEPT~ place  ~INPUT_ENTER~ repeat spacing  Q/E turn 90°  G same angle  scroll turn 5°  ~INPUT_FRONTEND_RRIGHT~ undo  ~INPUT_FRONTEND_PAUSE_ALTERNATE~ cancel',
    setupEntry = 'Entry: where players appear and leave', setupElevator = 'Elevator (floor switch)', setupBay = 'Parking spot %s / %s',
    setupSaved = 'Garage layout saved.', setupCancelled = 'Garage setup cancelled.',
    showroom = 'Premium Deluxe Motorsport', openDealer = 'Press ~INPUT_CONTEXT~ to browse vehicles',
    lscBlip = 'Los Santos Customs', notPersonal = 'Los Santos Customs only works on your personal vehicle. Buy one at the dealer, then request it (M > Personal vehicle).',
}
