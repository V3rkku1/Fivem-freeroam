fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_housing'
description 'Apartments: buy from Dynasty 8 (hub), enter, private interior per owner, wardrobe, spawn at home'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
client_scripts { 'client/*.lua' }

dependencies { 'fr_core', 'fr_ui', 'fr_data' }
