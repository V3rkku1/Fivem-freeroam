fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_freeroam'
description 'Freeroam world: spawns, loadouts, passive mode, vehicle tools, time/weather, freeroam events'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua' }
client_scripts { 'client/*.lua' }

dependencies { 'fr_core', 'fr_ui' }
