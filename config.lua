--[[ for more info github.com/AmirALiZzZ
AmirALiZzZ ]]
Config = {}

Config.Framework     = 'auto'
Config.AdminLevel    = 17
Config.AcePermission = 'ar_capture.admin'

Config.AdminIdentifiers = {
}

Config.Access = {
    admin   = { 'admin', 'superadmin', 'god' },
    setzone = { 'admin', 'superadmin', 'god' },
    delzone = { 'admin', 'superadmin', 'god' },
    start   = { 'admin', 'superadmin', 'god' },
    stop    = { 'admin', 'superadmin', 'god' },
    join    = { 'user' },
}

Config.Commands = {
    menu = 'capture', admin = 'captureadmin', leave = 'capleave', setzone = 'capsetzone', delzone = 'capdelzone',
    start = 'capstart', stop = 'capstop', die = 'die',
}

Config.Keys = { respawn = 'E', scoreboard = 'Q', hud = 'F4' }

Config.DefaultMinutes      = 30
Config.AutoStart           = false
Config.LegacyCommands      = false
Config.CaptureSeconds      = 10
Config.MaxPlayerInZone     = 32
Config.DefaultBucket       = 0
Config.ZoneRange           = 350.0
Config.SpawnProtection     = 6
Config.SpawnHeight         = 80.0
Config.SpawnRadius         = 8.0
Config.AutoParachute       = true
Config.ParachuteOpenHeight = 65.0
Config.InfiniteAmmo        = true

Config.Locale = {
    no_permission = 'You do not have permission.',
    not_active    = 'No capture is running.',
    active        = 'A capture is already running.',
    no_zones      = 'Create and enable a zone first: /captureadmin',
    zone_full     = 'This zone is full.',
    usage_setzone = 'Usage: /capsetzone <id 1-999> <world 1-63000> <label>',
    zone_saved    = 'Zone %s saved.',
    zone_deleted  = 'Zone %s deleted.',
    zone_missing  = 'Zone not found.',
    save_failed   = 'Could not write data/zones.json.',
    started       = 'Capture started for %s minutes. Use /capture to join.',
    saved         = 'Saved.',
    bad_input     = 'Enter a name and a world between 1 and 63000.',
    in_capture    = 'Leave the capture first.',
    announce      = 'Capture Started !!',
    announce_sub  = '%s minutes. Type /capture to join.',
    ended         = 'Capture ended. Winner: %s',
}
