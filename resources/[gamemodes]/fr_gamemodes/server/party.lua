-- Parties: invite, accept, leave. The leader queues for everyone; teams keep a party together.
local Str = Config.Strings
local Parties, PartyOf, Invites = {}, {}, {}   -- id -> { id, leader, members }, src -> id, target -> { [partyId] = { from, at } }
local nextId = 0

function GM.partyOf(src) return Parties[PartyOf[src]] end

local function remove(src)
    local party = GM.partyOf(src)
    PartyOf[src] = nil
    if not party then return end
    for i, id in ipairs(party.members) do if id == src then table.remove(party.members, i) break end end
    if #party.members <= 1 then
        for _, id in ipairs(party.members) do PartyOf[id] = nil end
        Parties[party.id] = nil
        return
    end
    if party.leader == src then party.leader = party.members[1] end
    for _, id in ipairs(party.members) do FR.notify(id, Str.partyLeft:format(exports.fr_core:getName(src) or src), 'info') end
end

function GM.partyView(src)
    local party, members, invites, players = GM.partyOf(src), {}, {}, {}
    for _, id in ipairs(party and party.members or { src }) do
        members[#members + 1] = { id = id, name = exports.fr_core:getName(id), leader = party and party.leader == id }
    end
    for pid, inv in pairs(Invites[src] or {}) do
        if Parties[pid] and os.time() - inv.at < Config.Party.inviteTimeout then
            invites[#invites + 1] = { party = pid, name = exports.fr_core:getName(inv.from) }
        end
    end
    for _, sid in ipairs(GetPlayers()) do
        local id = tonumber(sid)
        if id ~= src and (not party or PartyOf[id] ~= party.id) and exports.fr_core:isLoaded(id) then
            players[#players + 1] = { id = id, name = exports.fr_core:getName(id) }
        end
    end
    return { members = members, invites = invites, players = players, isLeader = not party or party.leader == src }
end

FR.callback('party:invite', function(src, d)
    local target = type(d) == 'table' and FR.int(d.target, 1)
    if not target or target == src or not exports.fr_core:isLoaded(target) then return false end
    local party = GM.partyOf(src)
    if not party then
        nextId = nextId + 1
        party = { id = nextId, leader = src, members = { src } }
        Parties[party.id], PartyOf[src] = party, party.id
    end
    if #party.members >= Config.Party.max then FR.notify(src, Str.partyFull, 'error') return false end
    Invites[target] = Invites[target] or {}
    Invites[target][party.id] = { from = src, at = os.time() }
    FR.notify(target, Str.partyInvite:format(exports.fr_core:getName(src)), 'info')
    FR.notify(src, Str.inviteSent:format(exports.fr_core:getName(target)), 'success')
    return true
end, 1)

FR.callback('party:accept', function(src, d)
    local pid = type(d) == 'table' and FR.int(d.party, 1)
    local inv = pid and Invites[src] and Invites[src][pid]
    local party = pid and Parties[pid]
    if not inv or not party or os.time() - inv.at >= Config.Party.inviteTimeout then return false end
    if #party.members >= Config.Party.max then FR.notify(src, Str.partyFull, 'error') return false end
    Invites[src][pid] = nil
    remove(src)
    party.members[#party.members + 1] = src
    PartyOf[src] = party.id
    for _, id in ipairs(party.members) do FR.notify(id, Str.partyJoined:format(exports.fr_core:getName(src)), 'success') end
    return true
end, 2)

FR.callback('party:leave', function(src) remove(src) return true end, 2)

AddEventHandler('playerDropped', function()
    local src = source
    remove(src)
    Invites[src] = nil
end)

exports('sameParty', function(a, b) return PartyOf[a] ~= nil and PartyOf[a] == PartyOf[b] end)
