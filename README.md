# REDLINE — Alpha 1.9.0

> The project was called **Megakill** until 2026-12-02 and is now **REDLINE**. Older builds in `exports/` keep the old name.

A fast, bloody, style-driven arena FPS in the spirit of Ultrakill, built with **Godot 4.7.2** (GDScript, Jolt physics, 120 Hz). Everything (maps, enemies, effects) is built from code. Weapons and the megaboss are modelled in Blender, and sound and music are generated.

- **Website / downloads:** https://ernestseida.github.io/REDLINE/ (source in `docs/`). The latest release is always at https://github.com/ErnestsEida/REDLINE/releases/latest
- **Changelog:** `CHANGELOG.md` (one line per version); full notes in `exports/vX.Y.Z/NOTES.md`.

## Play
- **`Play latest.bat`**: unzips and runs the newest exported build (`exports/vX.Y.Z/`).
- **`Play megaboss.bat`**: pick one of the 4 megabosses and start a solo run straight at it, with no upgrades. It's for a look; expect to die. You can also run `REDLINE.exe -- --megaboss=1..4`.
- **`Open in Godot.bat`**: opens the project in the bundled Godot editor (`tools/godot/`). Press **F5** in the editor to play.
- **`Run from source.bat`**: runs the game from source without opening the editor.

## How a run works
Main menu → **Play** (pick one of 5 difficulties), **Daily Run** (same seed for everyone today) or **Practice** (P = spawn panel).
- **Before round 1** you pick a **character power**: Gigantism, Rapidshot, Chronosphere, Hellfire, Berserker, Spectre, Stormcaller or Doppelganger. Fight to charge it, then press **V** to unleash it. A power costs 4% more charge every round (up to ×4), so late-game unleashes are rarer.
- You start with the **revolver** (with coins). The shotgun, minigun, railcannon and rocket launcher come from upgrade cards.
- After **every round** you pick **1 of 3 upgrades** (1 free reroll, R).
  - Stat cards roll a rarity: **Common / Rare / Epic / Legendary**, for ×1 / ×1.6 / ×2.5 / ×4 effect. The odds of the rarer ones climb every round and with Luck.
  - There are also proc cards (burn, chain lightning, corpse explosions, echo hits, orbiting blades, sky lightning, executions...), visual "arsenal" cards (daggers, missiles, drones, cluster bombs, prism beam...), and weapon variant and weapon upgrade cards (every weapon has its own, e.g. Deadeye, Dragon's Breath, Overcharge).
  - Every card belongs to a **build archetype**: Precision, Spray, Demolition, Blood, Mobility, Arcane, Guardian or Arsenal (shown on the card). Offers lean toward the archetypes you invest in, and weapon cards for weapons you have few cards for show up more often, so you are never stuck on one gun. Arsenal cards (Quickswap, Combo Breaker, Full Armory) reward switching weapons.
- **Every 5th round** a **boss** joins the wave. After it, a **portal** opens to the next map, with the **Blood Market** shop next to it (you pay in style points).
- **Every 25th round is a megaboss level** (see below). Clearing the round before it opens a red rift instead of a normal portal.
- **10 big maps, all solid ground**, in a **random order every run**: Foundry, Cathedral, Sand Citadel, Drowned City, Frostbite Station, Neon District, Jungle Temple, Metro Terminal, Red Canyon, Orbital Hangar. Arenas reshape between rounds. After every map has appeared once, the rotation reshuffles and loops harder.
- From **round 16** every round rolls a **map event**, in 4 stages (16 / 21 / 26 / 31): Rockfall, Enchanting Rays, Hellfire Beams, Blood Moon, Low Gravity, Acid Rain, Quake, Minefield, Blackout, Elite Surge, Frenzy.
- **Power-ups** drop from enemies and supply crates: Health, Quad Damage, Haste, Aegis, Ricochet Rounds, Explosive Rounds, Bloodlust. Explosive barrels chain into each other.
- **Enemies:**
  - **26 enemy types** join over the first 18 rounds.
  - **Elites** carry random modifiers (Giant, Swift, Armored, Volatile, Splitting...), and they get more common every round. Their names are hidden by default; turn them on in Settings → Gameplay.
  - Health and damage scale forever.
- Die → run-over screen. **R** = new run, **Esc** = main menu.

### Bosses
- **10 bosses** cycle on every 5th round:
  - **The Mirror:** your rival, with your moves.
  - **The Executioner:** dash-cleaves, a parryable axe, blade lines.
  - **The Brute King**
  - **The Pestilent:** poison clouds, smoke teleports.
  - **The High Priest:** break its totems first.
  - **The Iron Colossus:** stomps, mortars, a spinning laser.
  - **The Broodmother**
  - **The Devourer:** burrows and erupts under you.
  - **The Archon**
  - **The Tempest:** flies, orbs, lightning fields, dives.
- Once beaten, a boss **comes back in regular waves** at 60% health.

### Megabosses (rounds 25 / 50 / 75 / 100, then they repeat)
Each one fights alone in its own arena, can't be hurt directly, and needs a strategy. Beating one heals you fully and gives +1500 style; then you move on to the next map. They never appear as regular or returning bosses.

#### Round 25: Abaddon, the Hollow Titan
A ~55 m titan standing in a bottomless pit in the middle of its own ring arena, **The Maw**. Only it spawns. The titan itself can't be shot; you hurt it through weak points:
1. **The Hands:** it slams a hand onto the ring after a telegraph. The resting hand opens an **eye core**: shoot it. Break both hands. It also sweeps its palm along the ring and drops meteors.
2. **The Heart (66%):** **pylons** chain it, and it can't be hurt while any stand. Its **eye beam** tracks you (hide behind the monoliths); it also drops meteors and summons minions. Break every pylon and it **falls**: its face crashes onto the ring (don't be under it) and its **heart** glows in its jaw for a few seconds.
3. **The Abyss (25%):** faster, with 3 pylons, plus **APOCALYPSE**: a crown nova that hits everyone it can see. Hide behind a monolith.

#### Round 50: Seraph-9, the Iron Angel (The Halo)
A ~70 m mechanical angel circling an orbital platform.
1. **Armour:** bullets spark off it. Its torpedoes home on you: **punch (parry) one** and it flies back into the nearest armour plate and breaks it. Also watch for knee-high blade fans (jump them) and lance rain.
2. **Core:** the chest core is out but **shielded**; a parried torpedo cracks the shield for 10 s. Drones and orbital strikes.
3. **Fallen Angel (30%):** it drops to the rim. The core is always open; lance stabs across the deck, stomps, overloading deck sectors.

#### Round 75: Xal'Thuun, the Serpent God (The Sunken Sanctum)
A ~110 m feathered serpent; touching its body hurts.
1. **The Binding:** light the **3 altars** (stand in the ring; more players = faster) while it lunges, spits venom and coils around you. All 3 lit → it's bound and its **crown gem** opens.
2. **The Shedding (60%):** break the **6 glowing scales** riding on its body to stun it.
3. **The Eclipse (25%):** the sky goes dark, venom rains, the altars come back (faster).

#### Round 100: The Maw, That Which Swallows (The Throat)
A colossal eye in a ring of teeth over a floor of flesh.
1. **Tendrils:** cut down the 6 tendrils whipping at you. It sinks as they fall; when all are gone the **eye** opens.
2. **Echoes (60%):** ghost hand slams, Seraph torpedoes (**parry them into the open eye**) and serpent strike lines. The eye opens on a cycle.
3. **Singularity (25%):** it drags everyone toward its burning centre. The eye stays open.

## LAN co-op (up to 4 players)
1. Everyone on the same network: main menu → **MULTIPLAYER**, set your name and colour.
2. One player picks **HOST** (choose difficulty) → **CREATE LOBBY**.
3. The others pick **JOIN**. The game appears in the LAN list automatically, or type the host's IP (shown in the lobby).
4. Clients press **READY**, the host presses **START**.
- Allow REDLINE through your firewall: UDP **24565** (game) and **24566** (LAN discovery).
- The host runs the world (enemies, rounds, bosses, shop stock). Your own movement and shooting are local, so there's no input lag.
- **Rules:**
  - Enemies scale with player count.
  - At 0 HP you're **downed**; a teammate revives you by standing next to you for 3 s. The run ends when everyone is down.
  - Everyone picks their own upgrade card and has their own Blood Market wallet. Stats (kills, style, score) are your own.
  - The portal starts a 10 s countdown when the first player enters. No friendly fire (rocket jumps still work).
  - The quick-restart key is off in co-op; the host restarts from the pause menu or the run-over screen.
- **Rejoin:** if your game crashes or disconnects mid-run, start REDLINE again and join the same host (it shows **IN GAME → REJOIN**). You land on the same map and round with your upgrades restored.

### Dedicated server
Download **REDLINE_Server_Windows.zip** or **REDLINE_Server_Linux.zip** (same version as the game), unzip and run `start_server.bat` / `./start_server.sh`.
- Settings live in `server.cfg` (name, port, difficulty) or on the command line: `--name="My Server" --port=24565 --difficulty=2`.
- The server is not a player. It appears in the LAN list as *(SERVER)* and starts the run when every connected player is READY.
- It restarts 15 s after a game over and goes back to the lobby 60 s after the last player leaves.
- Any build can also run as a server: `REDLINE --headless -- --server`.

## Controls
Default bindings. Every one can be rebound in Settings → Controls.

| Key | Action |
|---|---|
| WASD / Space | Move / jump (wall-jump in the air) |
| Shift | Dash (stamina pips, brief invulnerability). Dash + Space on the ground = dash-jump |
| Ctrl / C | Slide (keeps your speed, gains speed downhill) · slam in the air (Space right after landing = slam-bounce, stores speed) |
| 1–5 / wheel | Revolver · Shotgun · Minigun · Railcannon · Rocket Launcher (locked ones need a card). Press a weapon's key again = next variant |
| Q (hold) | Weapon wheel: every weapon + variant; point and release to equip |
| LMB / RMB | Fire / alt-fire (Marksman coins · Sharpshooter charge · Shotgun core / sawblade · Minigun spin / vent · Rail charge · Rocket freeze / cannonball) |
| F | Punch with the current arm. **Feedbacker**: combo punches, parry projectiles and glowing attacks (heals + next shot ×2), punch coins, punch right after a shotgun blast = projectile boost. **Knuckleblaster**: hold to charge a blast that launches enemies (and you) |
| E / G | Grappling hook / switch arm |
| V | Unleash your character power |
| TAB (hold) | Character stats sheet: health, healing, radii, damage, fire rate, power cost, weapon cards, archetypes |
| P | Practice: spawn panel |
| R | Quick restart (solo only) |
| Esc | Pause (settings, restart, main menu) · F1 live tuning · F2 god · F3 spawn · F4 slow-mo (solo only) |

## Mechanics
- **Healing:**
  - **Blood heals:** hits close to you heal in full.
  - Hits on enemies too far away to drink their blood still heal you for 35% (ranged healing).
  - **Hard damage** (grey bar) can't be healed for a while.
- **Momentum:**
  - Ground speed is kept between moves.
  - Dashing keeps your speed, landings have a short grace window, slams store speed, and slides speed up downhill.
  - Chaining techs (**TECH CHAIN**) stacks speed. The soft cap is 75 m/s, the hard cap 110 m/s.
- **Style** D → S: varied kills, ricochets, parries, airborne kills, speed. **Weapon freshness**: a weapon you keep using pays less (FRESH → DULL), so switch it up. Getting hit drains it.
- **Explosions** hurt you too: a rocket or core at your feet = rocket jump. **Shockwaves**: jump them.

## Project layout
```
scenes/main_menu.tscn     entry scene (main menu)
scenes/main.tscn          game scene (map + player + round director, built from code)
scripts/autoload/         Events, Tuning (all numbers), Game, Sfx, Music, Settings, Run (run state), Net (co-op)
scripts/player/           player.gd (movement), weapons.gd (weapon manager), arms.gd (punch / parry / grapple)
scripts/enemies/          enemy_base, rig, elites, registry + 13 enemy scripts, variants/ (13 more),
                          bosses/ (10 + boss_base), megaboss/ (megaboss_base + abaddon, seraph, xalthuun, maw + their parts)
scripts/combat/           projectile, coin, core, explosion, shockwave, ...
scripts/maps/             map_base.gd + the 10 maps + megaboss arenas (the_maw, the_halo, sunken_sanctum, the_throat)
scripts/run/              round_director, upgrades, upgrade_screen, portal, shop, powers, map_events, run_over, ...
scripts/weapons/          one script per weapon, weapon_upgrades.gd (weapon cards), vm.gd (viewmodel helpers)
scripts/net/              co-op session, dedicated server
scripts/ui/               hud, style_meter, menus, main_menu, settings_panel, lobby, ...
scripts/tests/            autotest.gd (suite runner), test_*.gd suites, test_net_*.gd (co-op), shots.gd (screenshots)
assets/models/            weapons/*.glb, bosses/{abaddon,seraph,xalthuun,maw}.glb (built by tools/blender/)
assets/icons/cards/       upgrade card icons (built by tools/icons/build_card_icons.py)
tools/blender/            build_weapons.py, build_megaboss.py, build_seraph.py, build_serpent.py, build_maw.py
                          (+ weaponlib.py, bosslib.py) - pip bpy, headless
tools/export_all.sh       exports Windows / Linux / macOS + dedicated servers to exports/vX.Y.Z/
tools/run_tests.sh        runs the headless suites · tools/net_test.sh runs the co-op suites (host + clients)
```

## Testing
- `Run tests.bat` / `tools/run_tests.sh` runs the headless suites.
- One suite: `godot --headless --path . res://scenes/main.tscn -- --autotest --suite=<name> --map=<map script> --no-rounds`.
  - Examples: `--suite=megaboss --map=res://scripts/maps/the_maw.gd`, or `--suite=minigun --map=res://scripts/tests/test_range_map.gd`.
- Co-op suites: `tools/net_test.sh <godot> <clients> net_megaboss net_rounds ...`.

## Editor setup
- `tools/godot/` holds the Godot 4.7.2 editor in **self-contained mode** (the `_sc_` file), so its settings stay in that folder. It's ignored by git.
- VS Code: install the recommended *godot-tools* extension. `.vscode/settings.json` already points it at the bundled editor.

## Export
`tools/export_all.sh <version> <godot>` writes `REDLINE_Windows/Linux/macOS.zip` and `REDLINE_Server_Windows/Linux.zip` to `exports/v<version>/`. From the editor: Project → Export. The first time, click **Manage Export Templates → Download and Install**.
