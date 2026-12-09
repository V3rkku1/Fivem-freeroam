Config = {}

Config.StartMoney = 25000          -- goes to the bank

-- Cash on hand is lost on death (the killer picks it up). ATMs move money between cash and bank.
Config.Bank = {
    deathLoss = 0.1,                -- share of cash dropped when killed in freeroam
    atmModels = { 'prop_atm_01', 'prop_atm_02', 'prop_atm_03', 'prop_fleeca_atm' },
}

-- Daily objectives: three random picks per player per day. stat = delta of a player stat since the day started,
-- custom = counter other resources bump with exports.fr_core:dailyProgress(src, key, n).
Config.Daily = {
    reward = { xp = 2000, money = 10000 },      -- per objective
    allBonus = { xp = 5000, money = 25000 },    -- all three done
    streak = { money = 5000, max = 7 },         -- login bonus: money * consecutive days (capped)
    pool = {
        { id = 'kills', stat = 'kills', n = 5, label = 'Kill 5 players' },
        { id = 'win', stat = 'wins', n = 1, label = 'Win a job' },
        { id = 'jobs', stat = 'matches', n = 3, label = 'Play 3 jobs' },
        { id = 'play', stat = 'playtime', n = 1800, label = 'Play for 30 minutes', time = true },
        { id = 'holdup', custom = 'holdup', n = 1, label = 'Hold up a store' },
        { id = 'snack', custom = 'snack', n = 3, label = 'Eat 3 snacks' },
        { id = 'event', custom = 'event', n = 1, label = 'Take part in a freeroam event' },
        { id = 'atm', custom = 'deposit', n = 1, label = 'Deposit cash at an ATM' },
        { id = 'bounty', custom = 'bounty', n = 1, label = 'Claim a bounty' },
        { id = 'lsc', custom = 'modshop', n = 1, label = 'Modify a vehicle at Los Santos Customs' },
        { id = 'mission', custom = 'mission', n = 1, label = 'Complete a contact mission' },
    },
}

-- Bad sport: destroying other players' personal vehicles adds points; points decay per hour.
Config.BadSport = { perVehicle = 1, threshold = 5, decayPerHour = 1 }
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
    deposited = 'Deposited $%s', withdrew = 'Withdrew $%s', notEnough = 'Not enough money.',
    cashLost = 'You dropped $%s cash.', cashPicked = 'You picked up $%s from %s.',
    dailyTitle = 'Daily objectives', dailyDone = 'DAILY OBJECTIVE', dailyAll = 'All daily objectives complete!',
    streak = 'Daily login bonus: day %s, $%s', badSport = 'You are now a Bad Sport for destroying personal vehicles.',
    badSportOff = 'You are no longer a Bad Sport.',
    never = 'never',
    badName = 'Use a first and last name: 2-14 letters each.',
    charSaved = 'Character saved',
}
