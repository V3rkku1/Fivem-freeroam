Config = {}

Config.Countdown = 15         -- s once minPlayers is reached (modes may override with `countdown`)
Config.FullCountdown = 5      -- s once the lobby is full
Config.RespawnDelay = 4000    -- ms default respawn

-- Default rewards; a mode's `rewards` table overrides any key.
Config.Rewards = {
    win = { xp = 500, money = 5000 },
    kill = { xp = 40, money = 200 },
    objective = { xp = 100, money = 750 },
    participation = { xp = 150, money = 1000 },
}

Config.Party = { max = 6, inviteTimeout = 60 }
Config.Keys = { primary = 'E', secondary = 'G', tertiary = 'H', vigilante = 'F5' }

Config.Strings = {
    notLeader = 'Only the party leader can queue.', alreadyQueued = 'You are already in a queue or match.',
    notFreeroam = 'Queue from freeroam (not inside a garage or event).', queued = 'Queued for %s',
    left = 'Left %s', partyInvite = '%s invited you to a party. Open the hub (F1) → Gamemodes to accept.',
    partyJoined = '%s joined the party.', partyFull = 'Party is full.', partyLeft = '%s left the party.',
    inviteSent = 'Invite sent to %s', matchStarting = '%s starting on %s', youAre = 'You are %s',
    teamWin = '%s win!', playerWin = '%s wins!', draw = 'Draw', respawnIn = 'Respawning…',
    eliminated = 'Eliminated', spectating = 'Spectating',
}

-- Filled by modes/*/config.lua
Modes = {}
