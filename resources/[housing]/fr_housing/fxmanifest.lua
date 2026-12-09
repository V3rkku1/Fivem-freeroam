fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_housing'
description 'Apartments and executive offices: buy from Dynasty 8 (hub), private interiors, bundled garages, office safe income'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
client_scripts { 'client/*.lua' }

dependencies { 'fr_core', 'fr_ui', 'fr_data', 'fr_garage' }
