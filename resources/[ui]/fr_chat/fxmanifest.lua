fx_version 'cerulean'
game 'common'

name 'fr_chat'
description 'Chat theme matching fr_ui'
-- Skipped: replacing the cfx chat resource; its chat_theme hook loads this stylesheet. Start after `chat`.

file 'style.css'

chat_theme 'freeroam' {
    styleSheet = 'style.css',
    msgTemplates = { default = '<b>{0}</b><span>{1}</span>' },
}
