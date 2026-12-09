fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_world'
description 'GTA Online world: stores, ATMs, snacks and armor, holdups, bounties, mugger, cops, freeroam activities, phone'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua' }
server_scripts { 'server/*.lua' }
client_scripts { 'client/*.lua' }

dependencies { 'fr_core', 'fr_ui', 'fr_freeroam' }
