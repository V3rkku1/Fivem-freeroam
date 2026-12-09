# Fivem-freeroam

Standalone FiveM server base: freeroam core with selectable gamemodes, a GTA Online style garage/personal-vehicle system and a glass NUI hub. Lua 5.4, OneSync Infinity, oxmysql. No ESX/QBCore, no UI framework.

## Install with txAdmin (recommended)

1. The GitHub repo must be **public**: txAdmin downloads it without credentials.
2. Start `FXServer.exe` and open txAdmin. In the setup, choose **Remote URL Template** and paste:
   `https://raw.githubusercontent.com/V3rkku1/Fivem-freeroam/claude/fivem-server-base-hldd7z/txadmin/recipe.yaml`
3. Enter your license key and MySQL login when asked. The recipe downloads this base, the cfx default resources and oxmysql, creates the database and writes `server.cfg` from `txadmin/server.cfg`.
4. Start the server. The console prints `[fr_data] applied 001_init`.

## Install manually

1. **Server:** get the latest FXServer artifacts and a `server-data` folder (cfx default resources: `chat`).
2. **Resources:** copy `resources/*` from this repo into `server-data/resources/`, keeping the `[core]`, `[data]`, … folders.
3. **oxmysql:** install [oxmysql](https://github.com/overextended/oxmysql/releases) into `resources/`.
4. **Database:** create an empty MySQL/MariaDB database, for example `fivem`. Tables are created on first start by `fr_data`, from the migrations listed in `[data]/fr_data/server.lua`. Applied migrations are tracked, so restarts are safe. To change the schema, add a new numbered `.sql` file and append its name to that list.
5. **Config:** copy `server.cfg.example` to `server-data/server.cfg`. Set `sv_licenseKey` and `mysql_connection_string`. Keep the `ensure` order.
6. **Admins:** give yourself admin, either with `add_principal identifier.license:<yours> group.admin` or in txAdmin. The `fr.admin` ace unlocks the Admin tab; `fr.police` allows `/impound`.
7. **Start:** start the server. The F1 hub opens on first join.

Do **not** run `spawnmanager` or `basic-gamemode`: `fr_core` owns spawning.

## Resources

| Folder | Resource | Role |
|---|---|---|
| `[data]` | `fr_data` | Runs SQL migrations, then sets `GlobalState.frDb`. |
| `[core]` | `fr_core` | Profiles, money/XP/levels, stats, bans, routing buckets, callbacks, world markers, admin, leaderboards. |
| `[ui]` | `fr_ui` | NUI: hub (F1), menus, HUD, toasts, queue pill, results, scoreboard (TAB). |
| `[ui]` | `fr_chat` | Theme for the cfx `chat` resource. Ensure it after `chat`. |
| `[freeroam]` | `fr_freeroam` | Spawn picker, loadouts, passive mode, interaction menu (M), emotes, weather/clock, freeroam events. |
| `[garage]` | `fr_garage` | Properties, garages and interiors, personal vehicles, mechanic, insurance, impound, dealer, mod shop. |
| `[housing]` | `fr_housing` | Apartments and executive offices (Dynasty 8 in the hub), private interiors, bundled garages, office safe income. |
| `[world]` | `fr_world` | Stores, ATMs, inventory, holdups, wanted/cops, phone, crate drops, gang attacks, Simeon, bounties, mugger, contact missions, CEO/VIP work, special cargo, heist lite. |
| `[ui]` | `fr_loading` | Loading screen. |
| `[gamemodes]` | `fr_gamemodes` | Manager, matchmaking, parties, and modes: TDM, FFA, Racing, CTF, KOTH, LTS, Derby, Cops & Robbers, Vigilante, Hunted. |

Everything a player sees or earns is set in each resource's `config.lua`: strings, prices, spawns, rewards, keys.

## Keys

| Key | Action |
|---|---|
| F1 | Hub |
| TAB | Scoreboard |
| M | Interaction menu: vehicle spawner, vehicle options, teleport, noclip, player options |
| F2 | Noclip (if allowed) |
| Up arrow | Phone: contacts (missions, Lester, Merryweather, Simeon), Maze Bank, SecuroServ, services, dailies |
| Z | Big map and cash/bank |
| F11 | Voice range (pma-voice) |
| E / G / H | Gamemode primary / secondary / tertiary action |
| F5 | Start Vigilante (driver seat of a police car) |

All keys are rebindable in GTA settings → Key Bindings → FiveM.

Chat commands: `/tpm`, `/tp <id>` or `/tp <x> <y> <z>`, `/car <model>`, `/dv`, `/fix`, `/noclip`, `/heal`, `/god` (same permissions as the M menu), and for admins `/money <amount> [id]`, `/xp <amount> [id]` (also from the server console with an id).

Death in freeroam shows WASTED, then respawns you on a street near where you died with brief spawn protection. Press Space on the WASTED screen for the spawn picker instead (`Config.Respawn` in `fr_freeroam`).

Who gets which M menu feature is set in `Config.MenuPerms` (`[freeroam]/fr_freeroam/config.lua`): `true` for everyone, an ace such as `'fr.admin'`, or `false`. Teleport, noclip and player options default to admins. Weaponized vehicles are blocked in `Config.Spawner.blacklist`.

## Architecture

- **Callbacks** (`@fr_core/shared/lib.lua`, global `FR`):
  - Server: `FR.callback(name, fn(src, ...), perSec)` registers a handler.
  - Client: `FR.await(name, ...)` calls one.
  - Server→client: `FR.awaitClient(src, name, ...)` calls `FR.clientCallback`.
  - Every callback is rate-limited with a token bucket, and arguments are validated with `FR.int/str/vec`.
- **Server bus** (local `TriggerEvent`):
  - `fr:bus:playerLoaded(src, pid)`
  - `fr:bus:playerReady(src, pid)`
  - `fr:bus:playerDropped(src, pid)`
  - `fr:bus:playerDied(src, killer, weapon)`: the killer is resolved server-side.
  - `fr:bus:levelUp`
  - `fr:bus:matchJoin(src)`
- **UI bridge:** use `FR.push(src, kind, data)` for HUD, queue, results and kill feed, and `FR.notify(src, text, kind)` for toasts. NUI calls reach server callbacks through the `call` NUI callback.
- **World markers:** `FR.world(src, ns, { blips, zones, checkpoint })` sets markers per namespace (`fre` = freeroam events, `gm` = matches).
- **State bags:**
  - Player: `name`, `level`, `bucket`, `activity`, `passive`, `garage`, `match`, `team`, `teamBlip`, `role`, `loot`, `admin`.
  - Global: `frDb`, `weather`, `clock`.
- **Routing buckets:** freeroam is bucket 0. Matches and garage interiors take a bucket from `exports.fr_core:allocBucket()`, counted up from `Config.FirstBucket`.
- **Vehicles:** spawned server-side (`CreateVehicleServerSetter`, orphan mode 2). Mods/colours travel in the `fr:props` entity state bag.

### Core exports (server)

`getProfile, getPlayerId, getSource, getName, getMoney, addMoney, removeMoney, addXP, getStats, addStat, setStat, allocBucket, freeBucket, setBucket, isLoaded`

Client exports: `spawn(coords, opts)`, `setProps(veh, props)`.

Other exports:
- `fr_freeroam`: `giveLoadout`
- `fr_garage`: `raceVehicles`, `raceVehicle`
- `fr_gamemodes`: `registerMode`, `getMatch`, `sameParty`

## Gamemode API

`GM.registerMode(def)` takes these fields:
- Identity and card: `id, name, description, icon, hue, order`
- Players and timing: `minPlayers, maxPlayers, duration, teams, maps, lateJoin, partyOnly, countdown, respawnDelay`
- Loadout and lobby: `weapons, armor, options`
- Text and payout: `rules, rewards, text`

Hooks (all optional):

```
onStart(m)  onPlayerJoin(m, src)  onPlayerLeave(m, src, p)  onPlayerDeath(m, src, killer, weapon)
onTick(m)  onTimeout(m)  onAction(m, src, action)  onCheckpoint(m, src, idx)  onEnd(m, results)
spawnPoint(m, src)  spawnOpts(m, src)  preferTeam(m, src)  cleanup(m)
```

Manager flow:
1. `gm:queue` from the hub, or `GM.joinLobby`.
2. The lobby fills, then a countdown runs.
3. `GM.startMatch` gives the match its own bucket, assigns teams (parties stay together) and calls `onStart`.
4. Ticks run every 1 s.
5. `m:finish(winner)` pays rewards, writes `match_history`, shows the results screen and returns players to where they queued from.

### Adding a mode

1. Copy `resources/[gamemodes]/fr_gamemodes/template/` to `modes/<id>/`.
2. In both files, rename `Modes.template` to `Modes.<id>` and set `id = '<id>'`.
3. Fill `config.lua` with maps, spawns, teams, rewards and strings. Write the hooks you need in `server.lua`; the comments list every `m:` helper.
4. Optional: add `modes/<id>/client.lua` for client-only logic. Gate it on `LocalPlayer.state.match.mode == '<id>'`.
5. `restart fr_gamemodes`. The hub card, detail panel, options and queue appear automatically.

The manifest globs `modes/*/`, so no other file changes are needed.

## Updating with git (no re-download)

Easiest: copy `update.bat` into your `server-data` folder (next to `resources`) and double-click it. The first run clones the repo into `fr-src`, moves the old `resources\[fr]` to `fr-backup-NNNN` (keeping saved garage layouts) and links the clone in. Later runs pull updates. `update.bat /auto` runs without pauses, for Task Scheduler. Restart the server afterwards.

Manual setup: keep the repo as a git clone and link its `resources` folder into the server, then `git pull` to update.

Windows (run once in `server-data`, Command Prompt):
```
git clone -b claude/fivem-server-base-hldd7z https://github.com/V3rkku1/Fivem-freeroam fr-src
rmdir /s /q "resources\[fr]"
mklink /J "resources\[fr]" "fr-src\resources"
```
Linux: `git clone -b claude/fivem-server-base-hldd7z https://github.com/V3rkku1/Fivem-freeroam fr-src && rm -rf 'resources/[fr]' && ln -s ../fr-src/resources 'resources/[fr]'`

Update: `cd fr-src && git pull --ff-only`, then restart the server (or `restart <resource>` in the txAdmin console). To automate, schedule that pull a few minutes before a txAdmin scheduled restart (Windows Task Scheduler or cron). `server.cfg` is not touched by updates; garage layouts (`fr_garage/data/layouts.json`) are git-ignored and survive pulls. Do not edit files inside `fr-src`, or the pull will refuse to merge.

## Testing apartments and offices

1. Make sure `ensure fr_housing` is in `server.cfg` (after `fr_garage`). Restart; the console prints `[fr_data] applied 003_office_safe`.
2. Give yourself admin (see Install), join, open **F1 › Admin**. Type an amount and press **Give $** (and **Give XP**: apartments need a rank).
3. **F1 › Garage › Apartments**: press **GPS** on one, then **Buy**. Its garage is added to **My vehicles › garages** automatically.
4. Walk to the marker, press **E** to enter. Inside, **M › Apartment / Office**: wardrobe, **Go to garage**, office safe, leave.
5. First time in each garage interior, as admin, a freecam opens: place the entry spot, the elevator (multi-floor garages), then every parking spot (Enter place, Backspace undo, scroll rotate, Esc cancel). It is saved to `[garage]/fr_garage/data/layouts.json` for everyone. Non-admins cannot enter a garage until it is set up. Redo with `/frgaragesetup` inside.

Offices: Maze Bank West, Arcadius, Lombank West, Maze Bank Tower. Each comes with a 60-car office garage (3 floors × 20). The safe fills with `Config.Office.income` every `interval` seconds, up to `cap`.

## Jobs and businesses

- **Contact missions**: phone › Contacts › Gerald / Martin / Lester. Steps and pay in `Config.Contacts` (`[world]/fr_world/config.lua`).
- **CEO**: own an office, then **M › SecuroServ › Register as a CEO**. Hire associates (they get `Config.Org.share` of every job), run VIP work (Headhunter, Sightseer). Org name shows on player tags.
- **Special cargo** (CEO): SecuroServ › Special cargo. Source crates one at a time to your office (max `Config.Cargo.cap`), then sell them all in a van delivery.
- **Heist**: own a high-end apartment, stilt house, Eclipse Towers or the yacht. Inside, **M › Apartment › Heist planning**: setups in order, then the finale (wanted stars, lose the cops).
- **Businesses**: nightclub, bunker, MC clubhouse in Dynasty 8 (hub). Each has a safe with income (`biz` in `[housing]/fr_housing/config.lua`).

## Calibration (do this before going live)

Coordinates were written without in-game testing and are approximate:
- Garage entrances (Dynasty 8, apartment and office garages)
- Apartment and office entrances and interior spots
- Race checkpoints
- C&R banks, vaults and escape points
- Hunted escape zones
- Freeroam spawns
- Stores, crate drops, gang hideouts, Simeon dropoff (`fr_world`)
- Mission, VIP, cargo and heist points (`fr_world`)
- Stilt house, Eclipse Towers, yacht, nightclub, bunker and clubhouse entrances and spots (`fr_housing`)

Stand at each spot and run `/frpos`, which prints `vector4(x, y, z, h)` to F8. Paste the result into the matching `config.lua`.

## Known shortcuts

- Vehicle damage and fuel are not persisted; only mods, colours and plate are.
- C&R jail is a timer, not a spectate cell.
- AI suspects in Vigilante are driven by whichever client owns them. Their tasks are re-issued when network ownership moves, so a chase can stutter briefly at that moment.
