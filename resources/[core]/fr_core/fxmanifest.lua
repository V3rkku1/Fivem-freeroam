fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_core'
description 'Players, profiles, sessions, routing buckets, permissions, callbacks, world markers'

shared_scripts { 'shared/lib.lua', 'config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua', 'server/admin.lua', 'server/character.lua', 'server/economy.lua' }
client_scripts { 'client/*.lua' }

dependencies { 'oxmysql', 'fr_data' }
