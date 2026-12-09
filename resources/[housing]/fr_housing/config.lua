Config = {}

Config.MaxHouses = 3
Config.SellBack = 0.5      -- share of the price refunded when selling

-- GTA Online apartment interiors (part of the base map, no IPL needed).
-- spot = where you appear inside and where the exit marker sits. Calibrate with /frpos if one is off.
Config.Interiors = {
    low  = { label = 'Low-end apartment',  spot = vector4(261.46, -998.82, -99.01, 0.0) },
    mid  = { label = 'Mid-range apartment', spot = vector4(346.48, -1012.43, -99.20, 0.0) },
    high = { label = 'High-end apartment', spot = vector4(-18.07, -583.67, 79.46, 160.0) },
    delperro = { label = 'Del Perro penthouse', spot = vector4(-1477.14, -538.75, 55.53, 35.0) },
    tinsel = { label = 'Tinsel Towers suite', spot = vector4(-614.86, 40.68, 97.60, 90.0) },
}

-- Houses for sale. entrance = door marker outside (also the spawn point when you choose "My apartment").
-- rank = level needed to buy. hue tints the card in the hub.
Config.Houses = {
    { id = 'forum_dr',   label = '1 Forum Drive',            area = 'Strawberry',    interior = 'low',      price = 65000,   rank = 1,  hue = 30,  entrance = vector4(-14.3, -1441.2, 31.1, 180.0) },
    { id = 'zancudo_av', label = '0232 Zancudo Avenue',      area = 'Sandy Shores',  interior = 'low',      price = 55000,   rank = 1,  hue = 45,  entrance = vector4(1973.7, 3815.3, 33.4, 300.0) },
    { id = 'amarillo',   label = '1645 Amarillo Vista',      area = 'El Burro',      interior = 'mid',      price = 145000,  rank = 5,  hue = 150, entrance = vector4(1273.9, -1719.7, 54.8, 20.0) },
    { id = 'delperro',   label = 'Del Perro Heights, Apt 7', area = 'Del Perro',     interior = 'delperro', price = 470000,  rank = 10, hue = 200, entrance = vector4(-1447.1, -538.0, 34.7, 35.0) },
    { id = 'tinsel',     label = 'Tinsel Towers, Apt 42',    area = 'Rockford Hills', interior = 'tinsel',  price = 650000,  rank = 15, hue = 260, entrance = vector4(-618.6, 37.6, 43.6, 180.0) },
    { id = 'integrity',  label = '4 Integrity Way, Apt 28',  area = 'Pillbox Hill',  interior = 'high',     price = 850000,  rank = 20, hue = 320, entrance = vector4(-47.2, -585.9, 37.9, 70.0) },
}

Config.Strings = {
    enter = 'Press ~INPUT_CONTEXT~ to enter your apartment', view = 'Press ~INPUT_CONTEXT~ to view this property',
    leave = 'Press ~INPUT_CONTEXT~ to leave', forSale = 'Property for sale', home = 'Your apartment',
    listing = '%s · %s', buyFor = 'Buy for $%s', needRank = 'Requires rank %s', alreadyOwn = 'You already own this apartment.',
    maxHouses = 'You already own the maximum number of apartments.', noMoney = 'Not enough money.',
    bought = 'Welcome home! You bought %s.', sold = 'Sold %s for $%s.', notOwner = 'You do not own this apartment.',
    wardrobe = 'Wardrobe', leaveMenu = 'Leave apartment', openHub = 'More in the hub: F1 › Garage › Apartments',
}
