Config = {}

Config.MaxHouses = 3       -- apartments
Config.MaxOffices = 1
-- Office business: the safe fills with `income` every `interval` seconds, up to `cap`. Collect it in the office (M menu).
Config.Office = { income = 10000, interval = 1800, cap = 300000 }
Config.SellBack = 0.5      -- share of the price refunded when selling

-- GTA Online apartment interiors (part of the base map, no IPL needed).
-- spot = where you appear inside and where the exit marker sits. Calibrate with /frpos if one is off.
Config.Interiors = {
    low  = { label = 'Low-end apartment',  spot = vector4(261.46, -998.82, -99.01, 0.0) },
    mid  = { label = 'Mid-range apartment', spot = vector4(346.48, -1012.43, -99.20, 0.0) },
    high = { label = 'High-end apartment', spot = vector4(-18.07, -583.67, 79.46, 160.0) },
    delperro = { label = 'Del Perro penthouse', spot = vector4(-1477.14, -538.75, 55.53, 35.0) },
    tinsel = { label = 'Tinsel Towers suite', spot = vector4(-614.86, 40.68, 97.60, 90.0) },
    -- Executive offices (Finance & Felony). ipl picks the decor style: swap the _02b suffix for
    -- _01a/_01b/_01c/_02a/_02c/_03a/_03b/_03c. Load only one style per building.
    office_arcadius = { label = 'Executive office', spot = vector4(-141.20, -620.91, 168.82, 0.0), ipl = 'ex_dt1_02_office_02b' },
    office_mbt      = { label = 'Executive office', spot = vector4(-75.85, -826.99, 243.39, 0.0), ipl = 'ex_dt1_11_office_02b' },
    office_lombank  = { label = 'Executive office', spot = vector4(-1579.76, -565.07, 108.52, 0.0), ipl = 'ex_sm_13_office_02b' },
    office_mbw      = { label = 'Executive office', spot = vector4(-1392.67, -480.47, 72.04, 0.0), ipl = 'ex_sm_15_office_02b' },
    -- High-end apartments and stilt houses (base map). heist = the planning board (Heists) is in here.
    eclipse   = { label = 'Eclipse Towers penthouse', spot = vector4(-773.41, 341.77, 211.40, 0.0), heist = true },
    stilt_wild = { label = 'Stilt house', spot = vector4(-169.29, 486.49, 137.44, 0.0), heist = true },
    stilt_conker = { label = 'Stilt house', spot = vector4(340.94, 437.18, 149.39, 0.0), heist = true },
    stilt_hill = { label = 'Stilt house', spot = vector4(-676.13, 588.61, 145.17, 0.0), heist = true },
    stilt_whispy = { label = 'Stilt house', spot = vector4(120.50, 549.95, 184.10, 0.0), heist = true },
    -- Businesses. ipl = one name or a list; sets = interior entity sets switched on (decor, equipment).
    yacht = { label = 'Super yacht', spot = vector4(-2043.97, -1031.58, 11.98, 0.0), heist = true,
        ipl = { 'hei_yacht_heist', 'hei_yacht_heist_enginrm', 'hei_yacht_heist_Lounge', 'hei_yacht_heist_Bridge', 'hei_yacht_heist_Bar', 'hei_yacht_heist_Bedrm', 'hei_yacht_heist_DistantLights', 'hei_yacht_heist_LODLights' } },
    nightclub = { label = 'Nightclub', spot = vector4(-1569.38, -3017.04, -74.41, 0.0),
        sets = { 'Int01_ba_clubname_01', 'Int01_ba_Style01', 'Int01_ba_style01_podium', 'Int01_ba_equipment_setup', 'Int01_ba_equipment_upgrade',
                 'Int01_ba_security_upgrade', 'Int01_ba_dj01', 'Int01_ba_lights_screen', 'Int01_ba_bar_content', 'Int01_ba_booze_01', 'Int01_ba_dry_ice', 'Int01_ba_trad_lights' } },
    bunker = { label = 'Bunker', spot = vector4(894.0, -3245.0, -98.26, 90.0),
        sets = { 'Bunker_Style_C', 'upgrade_bunker_set', 'security_upgrade', 'Office_Upgrade_set', 'gun_wall_blocker', 'gun_range_lights' } },
    clubhouse = { label = 'MC clubhouse', spot = vector4(1121.0, -3152.5, -37.06, 0.0),
        sets = { 'Walls_01', 'Furnishings_02', 'Decorative_02', 'Mural_01', 'Gun_Locker', 'Mod_Booth' } },
}

-- Houses for sale. entrance = door marker outside (also the spawn point when you choose "My apartment").
-- rank = level needed to buy. hue tints the card in the hub. garage = fr_garage property that comes with it.
-- office = true: Executive office (counts toward MaxOffices, has the business safe).
-- biz = { income, interval, cap }: business with its own safe (one of each, no limit). blip = map sprite.
Config.Houses = {
    { id = 'forum_dr',   label = '1 Forum Drive',            area = 'Strawberry',    interior = 'low',      price = 65000,   rank = 1,  hue = 30,  entrance = vector4(-14.3, -1441.2, 31.1, 180.0), garage = 'apt_forum_dr' },
    { id = 'zancudo_av', label = '0232 Zancudo Avenue',      area = 'Sandy Shores',  interior = 'low',      price = 55000,   rank = 1,  hue = 45,  entrance = vector4(1973.7, 3815.3, 33.4, 300.0), garage = 'apt_zancudo_av' },
    { id = 'amarillo',   label = '1645 Amarillo Vista',      area = 'El Burro',      interior = 'mid',      price = 145000,  rank = 5,  hue = 150, entrance = vector4(1273.9, -1719.7, 54.8, 20.0), garage = 'apt_amarillo' },
    { id = 'delperro',   label = 'Del Perro Heights, Apt 7', area = 'Del Perro',     interior = 'delperro', price = 470000,  rank = 10, hue = 200, entrance = vector4(-1447.1, -538.0, 34.7, 35.0), garage = 'apt_delperro' },
    { id = 'tinsel',     label = 'Tinsel Towers, Apt 42',    area = 'Rockford Hills', interior = 'tinsel',  price = 650000,  rank = 15, hue = 260, entrance = vector4(-618.6, 37.6, 43.6, 180.0), garage = 'apt_tinsel' },
    { id = 'integrity',  label = '4 Integrity Way, Apt 28',  area = 'Pillbox Hill',  interior = 'high',     price = 850000,  rank = 20, hue = 320, entrance = vector4(-47.2, -585.9, 37.9, 70.0), garage = 'apt_integrity' },
    { id = 'eclipse',    label = 'Eclipse Towers, Penthouse', area = 'Rockford Hills', interior = 'eclipse', price = 1100000, rank = 25, hue = 280, entrance = vector4(-773.9, 311.6, 85.7, 180.0) },
    { id = 'wild_oats',  label = '3655 Wild Oats Drive',     area = 'Vinewood Hills', interior = 'stilt_wild',   price = 940000, rank = 20, hue = 120, entrance = vector4(-174.6, 502.6, 137.4, 190.0) },
    { id = 'n_conker',   label = '2044 North Conker Avenue', area = 'Vinewood Hills', interior = 'stilt_conker', price = 1000000, rank = 20, hue = 90, entrance = vector4(346.5, 440.6, 147.7, 300.0) },
    { id = 'hillcrest',  label = '2862 Hillcrest Avenue',    area = 'Vinewood Hills', interior = 'stilt_hill',   price = 1250000, rank = 25, hue = 60, entrance = vector4(-686.1, 596.6, 143.6, 225.0) },
    { id = 'whispymound', label = '2677 Whispymound Drive',  area = 'Vinewood Hills', interior = 'stilt_whispy', price = 1100000, rank = 25, hue = 340, entrance = vector4(119.3, 564.2, 183.9, 180.0) },
    { id = 'yacht',      label = 'Galaxy Super Yacht',       area = 'Pacific Ocean (boat from Del Perro Pier)', interior = 'yacht', price = 6000000, rank = 50, hue = 190, blip = 455, entrance = vector4(-1838.0, -1250.0, 8.6, 140.0) },

    { id = 'nightclub',  label = 'La Mesa Nightclub', area = 'La Mesa',      interior = 'nightclub', price = 1500000, rank = 1, hue = 300, blip = 614, entrance = vector4(757.0, -1332.3, 27.3, 0.0), biz = { income = 15000, interval = 1800, cap = 250000 } },
    { id = 'bunker',     label = 'Farmhouse Bunker',  area = 'Grand Senora', interior = 'bunker',    price = 1750000, rank = 1, hue = 70,  blip = 557, entrance = vector4(1571.9, 2224.4, 78.3, 180.0), biz = { income = 20000, interval = 1800, cap = 350000 } },
    { id = 'clubhouse',  label = 'Sandy Shores MC Clubhouse', area = 'Sandy Shores', interior = 'clubhouse', price = 300000, rank = 1, hue = 20, blip = 492, entrance = vector4(1737.0, 3709.0, 34.1, 20.0), biz = { income = 8000, interval = 1800, cap = 120000 } },

    { id = 'off_mbw',      label = 'Maze Bank West',  area = 'Del Perro',    interior = 'office_mbw',      office = true, price = 1000000, rank = 1, hue = 0,   entrance = vector4(-1370.4, -503.5, 33.2, 145.0), garage = 'off_mbw' },
    { id = 'off_arcadius', label = 'Arcadius Business Center', area = 'Pillbox Hill', interior = 'office_arcadius', office = true, price = 2250000, rank = 1, hue = 100, entrance = vector4(-117.0, -604.6, 36.3, 250.0), garage = 'off_arcadius' },
    { id = 'off_lombank',  label = 'Lombank West',    area = 'Del Perro',    interior = 'office_lombank',  office = true, price = 3100000, rank = 1, hue = 180, entrance = vector4(-1581.0, -558.3, 34.95, 35.0), garage = 'off_lombank' },
    { id = 'off_mbt',      label = 'Maze Bank Tower', area = 'Pillbox Hill', interior = 'office_mbt',      office = true, price = 4000000, rank = 1, hue = 40,  entrance = vector4(-66.8, -802.4, 44.2, 340.0), garage = 'off_mbt' },
}

Config.Strings = {
    enter = 'Press ~INPUT_CONTEXT~ to enter your apartment', view = 'Press ~INPUT_CONTEXT~ to view this property',
    leave = 'Press ~INPUT_CONTEXT~ to leave', forSale = 'Property for sale', home = 'Your apartment',
    listing = '%s · %s', buyFor = 'Buy for $%s', needRank = 'Requires rank %s', alreadyOwn = 'You already own this apartment.',
    maxHouses = 'You already own the maximum number of apartments.', noMoney = 'Not enough money.',
    bought = 'Welcome home! You bought %s.', sold = 'Sold %s for $%s.', notOwner = 'You do not own this apartment.',
    wardrobe = 'Wardrobe', leaveMenu = 'Leave apartment', openHub = 'More in the hub: F1 › Garage › Apartments',
    maxOffices = 'You already own an office.', officeBlip = 'Executive office', officeForSale = 'Office for sale',
    enterOffice = 'Press ~INPUT_CONTEXT~ to enter your office',
    menuApartment = 'Apartment', menuOffice = 'Office', toGarage = 'Go to garage', toGarageDesc = 'Take the elevator down to your garage.',
    safe = 'Office safe', safeDesc = 'Business income collects here every %s minutes (max $%s).', collected = 'Collected $%s from the office safe.',
    safeEmpty = 'The safe is empty.', enterBiz = 'Press ~INPUT_CONTEXT~ to enter', menuBiz = 'Business', heist = 'Heist planning',
    heistDesc = 'Plan and run a heist from your planning board.', insideGarage = 'Leave the garage first.',
}
