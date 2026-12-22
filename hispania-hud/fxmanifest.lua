fx_version 'cerulean'
game 'common'
lua54 'yes'

name 'hispania-hud'
author 'Hispania RP'
version '2.0.0'
description 'HUD unificado Hispania RP: interfaz, chat, notificaciones y velocimetro'

shared_scripts { 'config.lua', 'speedometer/config.lua' }
server_scripts { 'moderation.lua', 'server.lua' }
client_script 'client.lua'

ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/script.js', 'html/app.js', 'html/speedometer.css', 'html/fonts/*.ttf', 'html/vipshop.css', 'html/vipshop.js', 'html/console.js', 'html/img/*.png' }
