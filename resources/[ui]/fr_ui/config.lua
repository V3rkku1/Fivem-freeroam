Config = {}

Config.Keys = { hub = 'F1', scoreboard = 'Z' }   -- scoreboard: hold to show the player list (TAB is the weapon wheel)
Config.Accent = '#5b8cff'
Config.MapImage = ''   -- optional URL of a GTA V map image for the spawn picker; a grid is drawn when empty

-- GTA frontend sounds: { name, set }
Config.Sounds = {
    hover = { 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    click = { 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    back = { 'BACK', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    error = { 'ERROR', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    buy = { 'PURCHASE', 'HUD_LIQUOR_STORE_SOUNDSET' },
}

-- Every string the NUI shows. %s placeholders are filled in order.
Config.Strings = {
    brand = 'FREEROAM', bankShort = 'BANK', buyAmmu = 'Buy it at Ammu-Nation',
    tab_freeroam = 'Freeroam', tab_gamemodes = 'Gamemodes', tab_garage = 'Garage', tab_profile = 'Profile',
    tab_leaderboards = 'Leaderboards', tab_settings = 'Settings', tab_admin = 'Admin',
    loading = 'Loading…', error = 'Something went wrong', close = 'Close', back = 'Back', save = 'Save',
    enable = 'Enable', disable = 'Disable', confirm = 'Confirm', cancel = 'Cancel', none = 'None',
    levelUp = 'Rank up! You reached rank %s', level = 'Rank %s', rank = 'Rank',
    rankUp = 'RANK UP', rankUpSub = 'New unlocks may be available in the hub (F1)',

    passive = 'Passive mode', passiveDesc = 'Ghosted, cannot deal or take player damage.', cooldown = 'Cooldown %ss',
    freeroamEvent = 'Freeroam event', noEvent = 'No event running. Next one starts soon.', joinEvent = 'Join event', joined = 'Joined',
    spawnPoint = 'Spawn point', changeSpawn = 'Choose spawn point', spawnDesc = 'Respawn at a location of your choice.',
    loadout = 'Weapon loadout', loadoutDesc = 'Pick up to %s weapons. Saved to your profile.',
    vehicles = 'Vehicle tools', vehiclesDesc = 'Spawn a free freeroam vehicle (one at a time).',

    party = 'Party', invite = 'Invite', leaveParty = 'Leave', accept = 'Accept', invitedBy = '%s invited you',
    leader = 'Leader', noParty = 'Solo — invite players to queue together.',
    playing = 'playing', inQueue = 'in queue', players = 'Players', duration = 'Duration', minutes = '%s min',
    rules = 'Rules', maps = 'Maps', rewards = 'Rewards', options = 'Options', joinQueue = 'Join queue',
    win = 'Win', kill = 'Kill', objective = 'Objective', participation = 'Participation', lateJoin = 'Late join',
    queueWaiting = 'Waiting for players %s/%s', queueCountdown = 'Starting in %s', queueRunning = 'In match',
    leaveQueue = 'Leave', openHubHint = 'F1',

    myVehicles = 'My vehicles', properties = 'Dynasty 8', dealer = 'Open dealer',
    allGarages = 'All garages', allClasses = 'All classes', allStatus = 'All statuses',
    st_stored = 'Stored', st_out = 'Out', st_destroyed = 'Destroyed', st_claiming = 'Claim pending', st_impounded = 'Impounded',
    request = 'Request', claim = 'Claim', claimInstant = 'Instant claim', retrieve = 'Retrieve', favorite = 'Favorite',
    unfavorite = 'Unfavorite', returnVeh = 'Return', manage = 'Manage', rename = 'Rename', move = 'Move to',
    garage = 'Garage', slot = 'Bay', bayFree = 'Empty', playersInJobs = '%s playing jobs', gmf_all = 'All', gmf_live = 'Live now', gmf_bots = 'With bots', gmf_big = 'Big lobbies',
    live = 'LIVE', bots = 'Bots', gmNone = 'Nothing here right now.', toNext = '%s RP to rank %s', winRate = 'Win rate',
    pg_money = 'Money', pg_combat = 'Combat', pg_jobs = 'Jobs', qaGarage = 'My vehicles', qaHomes = 'Properties', qaJobs = 'Play a job', qaDaily = 'Daily objectives', cashShort = 'Cash',
    on = 'On', off = 'Off', spawnHomes = 'Your properties', spawnSpots = 'Locations', spawnRandom = 'Random', spawnGo = 'Spawn here', sortPrice = 'Price: low to high', sortPriceDesc = 'Price: high to low', sortName = 'Name',
    needMore = 'Need %s more', afterBuy = '%s left after buying', bayHelp = 'Pick a bay. A taken bay swaps the two cars.', noVehicles = 'No vehicles yet. Visit the dealer.',
    buy = 'Buy', owned = 'Owned', setDefault = 'Set default', isDefault = 'Default', access = 'Visitors',
    acc_owner = 'Only me', acc_party = 'Party', acc_all = 'Everyone', slots = '%s cars',
    testDrive = 'Test drive', search = 'Search…', replaceTitle = 'All garages full — pick a car to replace',
    speed = 'Speed', accel = 'Acceleration', braking = 'Braking', handling = 'Handling', color = 'Color',
    dragRotate = 'Drag to rotate',

    modshop = 'Los Santos Customs', installed = 'Installed', stock = 'Stock',

    stats = 'Statistics', kills = 'Kills', deaths = 'Deaths', wins = 'Wins', matches = 'Matches', arrests = 'Arrests',
    playtime = 'Playtime', vigilante_level = 'Vigilante best level', vigilante_best_ms = 'Fastest takedown', kd = 'K/D',
    money = 'Money', xp = 'RP',

    set_hubOnLogin = 'Open hub after login', set_sounds = 'Interface sounds', set_killfeed = 'Show killfeed',
    set_hud = 'Show match HUD', keys = 'Keys',
    keyHints = 'F1 hub · M interaction menu · Z (hold) player list · E interact · F5 start Vigilante (in police car)',

    adm_players = 'Players', adm_kick = 'Kick', adm_ban = 'Ban', adm_money = 'Give $', adm_xp = 'Give XP', adm_reason = 'Reason',
    adm_hours = 'Hours (0 = permanent)', adm_amount = 'Amount', adm_world = 'World', adm_weather = 'Weather',
    adm_hour = 'Hour', adm_freeze = 'Freeze time', adm_apply = 'Apply', adm_announce = 'Announcement',
    adm_send = 'Send', adm_matches = 'Matches', adm_end = 'Force end', adm_vehicle = 'Vehicles',
    adm_spawn = 'Spawn', adm_give = 'Give to player ID', adm_model = 'Model', adm_target = 'Player ID',

    victory = 'VICTORY', defeat = 'DEFEAT', draw = 'MATCH OVER', mvp = 'MVP', backFreeroam = 'Back to Freeroam',
    playAgain = 'Play again', score = 'Score', player = 'Player', team = 'Team',
    scoreboard = 'Players %s/%s', ping = 'Ping', activity = 'Activity',
    spawnTitle = 'Choose spawn', spawnHint = '↑ ↓ or click to preview · click again / Enter to spawn',

    crNew = 'Create your character', crEdit = 'Edit appearance', crFinish = 'Save & continue', randomize = 'Randomize',
    sex = 'Sex', male = 'Male', female = 'Female', firstName = 'First name', lastName = 'Last name',
    nameRules = 'First and last name, 2-14 letters each. This is the name other players see.',
    mother = 'Mother', father = 'Father', resemblance = 'Resemblance', skinTone = 'Skin tone', eyeColor = 'Eye color',
    style = 'Style', opacity = 'Opacity', hairStyle = 'Hair style', hairColor = 'Hair color', highlight = 'Highlight', texture = 'Variant',
    editAppearance = 'Edit appearance',

    practiceSolo = 'Practice solo', practiceBots = 'Practice vs AI bots', practiceNote = 'Private match just for you (and your party). No rewards.',

    apartments = 'Apartments', apartmentsDesc = 'You own %s of %s apartments. Spawn at home, change outfits in the wardrobe.',
    housingOff = 'Apartments are not available right now.', gps = 'GPS', sell = 'Sell', sellConfirm = 'Sell for %s?', gpsSet = 'Waypoint set', buyConfirm = 'Confirm: pay %s', boughtGps = 'Bought! GPS set to the entrance.', withProperty = 'Comes with your apartment/office', myGarages = 'My garages', forSale = 'For sale', myProperties = 'My properties', kind_apt = 'Apartments & houses', kind_office = 'Executive offices',
    kind_biz = 'Businesses', perkGarage = 'Garage included', perkHeist = 'Heist planning board', perkIncome = 'Safe income %s every %s min',
    perkSpawn = 'Spawn point', limitReached = 'Limit reached',
    garagesDesc = 'Green on the map = yours. You own %s of %s buyable garages.',

    dealerName = 'Premium Deluxe Motorsport', dealerSub = 'Legendary Motorsport · Southern S.A. Super Autos',
    modshopSub = 'Upgrade · Respray · Customize', modshopCats = 'Categories', free = 'Free',
    modshopHint = '↑ ↓ preview · Enter / click buy · Backspace back',
}
