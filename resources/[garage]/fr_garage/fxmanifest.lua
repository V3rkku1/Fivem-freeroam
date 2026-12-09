fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_garage'
description 'Properties, garages, personal vehicles, mechanic, insurance, impound, dealer, mod shop'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua', 'server/vehicles.lua', 'server/interior.lua', 'server/modshop.lua' }
client_scripts { 'client/*.lua' }

dependencies { 'fr_core', 'fr_ui' }
