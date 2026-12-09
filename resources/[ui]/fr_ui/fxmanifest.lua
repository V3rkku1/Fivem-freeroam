fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fr_ui'
description 'Hub NUI, HUD, notifications, scoreboard, killfeed, results'

shared_scripts { '@fr_core/shared/lib.lua', 'config.lua' }
client_scripts { 'client.lua' }

ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/app.js' }

dependency 'fr_core'
