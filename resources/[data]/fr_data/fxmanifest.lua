fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_data'
description 'SQL schema and migrations'

server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
files { 'migrations/*.sql' }
dependency 'oxmysql'
