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
}

-- Houses for sale. entrance = door marker outside (also the spawn point when you choose "My apartment").
-- rank = level needed to buy. hue tints the card in the hub. garage = fr_garage property that comes with it.
-- office = true: Executive office (counts toward MaxOffices, has the business safe).
Config.Houses = {
    { id = 'forum_dr',   label = '1 Forum Drive',            area = 'Strawberry',    interior = 'low',      price = 65000,   rank = 1,  hue = 30,  entrance = vector4(-14.3, -1441.2, 31.1, 180.0), garage = 'apt_forum_dr' },
    { id = 'zancudo_av', label = '0232 Zancudo Avenue',      area = 'Sandy Shores',  interior = 'low',      price = 55000,   rank = 1,  hue = 45,  entrance = vector4(1973.7, 3815.3, 33.4, 300.0), garage = 'apt_zancudo_av' },
    { id = 'amarillo',   label = '1645 Amarillo Vista',      area = 'El Burro',      interior = 'mid',      price = 145000,  rank = 5,  hue = 150, entrance = vector4(1273.9, -1719.7, 54.8, 20.0), garage = 'apt_amarillo' },
    { id = 'delperro',   label = 'Del Perro Heights, Apt 7', area = 'Del Perro',     interior = 'delperro', price = 470000,  rank = 10, hue = 200, entrance = vector4(-1447.1, -538.0, 34.7, 35.0), garage = 'apt_delperro' },
    { id = 'tinsel',     label = 'Tinsel Towers, Apt 42',    area = 'Rockford Hills', interior = 'tinsel',  price = 650000,  rank = 15, hue = 260, entrance = vector4(-618.6, 37.6, 43.6, 180.0), garage = 'apt_tinsel' },
    { id = 'integrity',  label = '4 Integrity Way, Apt 28',  area = 'Pillbox Hill',  interior = 'high',     price = 850000,  rank = 20, hue = 320, entrance = vector4(-47.2, -585.9, 37.9, 70.0), garage = 'apt_integrity' },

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
    safeEmpty = 'The safe is empty.', insideGarage = 'Leave the garage first.',
}
