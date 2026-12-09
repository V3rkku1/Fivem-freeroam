Config = {}

Config.StartMoney = 25000
Config.SaveInterval = 60            -- seconds between batched profile writes
Config.PlayerModel = 'mp_m_freemode_01'
Config.FirstBucket = 1000           -- 0 is freeroam; instances and matches get ids from here up

-- XP needed to reach level L = floor(base * (L - 1) ^ exponent)
Config.Level = { base = 800, exponent = 1.35, max = 500, playtimeXP = 100, playtimeEvery = 300 }

-- Character creator: first-time creation happens in this room, in a private routing bucket.
Config.Creator = { room = vector4(402.86, -996.74, -99.01, 180.0) }

Config.DefaultSettings = {
    hubOnLogin = true,
    sounds = true,
    killfeed = true,
    hud = true,
}

-- Leaderboards rebuilt every `refresh` seconds into the leaderboards table (top `size`).
Config.Leaderboards = {
    refresh = 300,
    size = 50,
    boards = {
        { id = 'xp',        label = 'Experience',      column = 'p.xp' },
        { id = 'kills',     label = 'Kills',           column = 's.kills' },
        { id = 'wins',      label = 'Wins',            column = 's.wins' },
        { id = 'arrests',   label = 'Arrests',         column = 's.arrests' },
        { id = 'vigilante', label = 'Vigilante level', column = 's.vigilante_level' },
        { id = 'takedown',  label = 'Fastest takedown (ms)', column = 's.vigilante_best_ms', asc = true, where = 's.vigilante_best_ms > 0' },
        { id = 'playtime',  label = 'Playtime (s)',    column = 's.playtime' },
    },
}

Config.Strings = {
    noLicense = 'A Rockstar license identifier is required.',
    banned = 'You are banned: %s (expires: %s)',
    starting = 'Server is starting, try again in a moment.',
    kicked = 'Kicked: %s',
    announce = 'Announcement',
    moneyGiven = 'Received $%s', xpGiven = 'Received %s XP',
    never = 'never',
    badName = 'Use a first and last name: 2-14 letters each.',
    charSaved = 'Character saved',
}
