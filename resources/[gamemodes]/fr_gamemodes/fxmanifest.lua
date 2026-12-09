fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_gamemodes'
description 'Gamemode manager, matchmaking, parties and all modes (one folder per mode in modes/)'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua', 'shared/*.lua', 'modes/*/config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/*.lua', 'modes/*/server.lua' }
client_scripts { 'client/*.lua', 'modes/*/client.lua' }

dependencies { 'fr_core', 'fr_ui', 'fr_garage' }
