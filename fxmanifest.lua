fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

lua54 'yes'

author 'Nubetastic'
description 'Mission Location Manager'
version '1.0.0'

client_script {
    'client/main.lua',
    --'client/bucketManager.lua'
}

server_script {
    'server/main.lua',
    --'server/bucketServer.lua'
}

client_exports {
    'CheckMissionLocation'
}

server_exports {
    'ReserveMissionLocation',
    'ClearMissionLocation',
    'CheckMissionLocation',
    'ClearScriptReservations',
    'server/versionchecker.lua'
}
