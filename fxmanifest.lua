--[[ for more info github.com/AmirALiZzZ
AmirALiZzZ ]]
fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'AmirALiZzZ'
description 'An advanced standalone capture script for VMP/FiveM roleplay servers'
version '1.0.0'

shared_script 'config.lua'
client_scripts { 'bridge/client.lua', 'client/main.lua' }
server_scripts { 'bridge/server.lua', 'server/main.lua' }

ui_page 'ui/index.html'
files { 'ui/index.html', 'ui/style.css', 'ui/app.js', 'ui/*.woff2' }
