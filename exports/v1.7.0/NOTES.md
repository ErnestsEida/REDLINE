# REDLINE 1.7.0-alpha: four megabosses

Every 25th round is now a megaboss level: 25, 50, 75 and 100, then they repeat. The round before it opens a red rift into that megaboss's own arena. Each one fights alone, can't be hurt directly, and needs a strategy. Beating one fully heals you and gives +1500 style.

## Round 50: SERAPH-9, THE IRON ANGEL (The Halo)
A ~70 m mechanical angel (Blender: `tools/blender/build_seraph.py`). It circles an orbital platform above a planet. The platform has 6 cover blocks and a reactor dais.
1. **ARMOR:** bullets spark off it.
   - **Torpedoes** home on a player. Parry one and it locks onto the nearest armour plate and breaks it (4 plates; each costs it 6% HP).
   - **Blade fans:** knee-high laser lines sweep the deck. Jump them.
   - **Lance rain:** lines of strikes race toward you.
2. **CORE:** the chest core is exposed but **shielded**.
   - A parried torpedo cracks the shield for 10 s (and costs it 3% HP).
   - Also drones and orbital strikes.
3. **FALLEN ANGEL (30%):** it drops to the rim and fights from there.
   - The core is always open.
   - Lance stabs across the deck, shockwave stomps, overloading deck sectors.

## Round 75: XAL'THUUN, THE SERPENT GOD (The Sunken Sanctum)
A ~110 m feathered serpent (Blender: `build_serpent.py`; its body is a chain of 26 segments plus a tail that follows the head). It fights in a temple courtyard around a climbable ziggurat, with 3 altars and broken pillars. **Touching its body hurts.**
1. **THE BINDING:** capture the **3 altars** by standing in their rings (about 6 s; more players are faster).
   - Meanwhile it lunges, spits venom (pools) and coils around you.
   - All 3 lit → it is bound, its head pinned, and the **crown gem** is open for 10 s.
2. **THE SHEDDING (60%):** break the **6 glowing scale cores** riding on its body → it's stunned and the gem opens for 8 s.
3. **THE ECLIPSE (25%):** the sky goes dark and venom rains. The altars return with faster captures and 8 s gems.

## Round 100: THE MAW, THAT WHICH SWALLOWS (The Throat)
A colossal eye in a ring of teeth, with opening lids (Blender: `build_maw.py`). It floats over a floor of flesh, with 8 bone pillars and a rib cavern.
1. **TENDRILS:** 6 tendrils whip lines at you.
   - It sinks as they fall. All gone → the **eye** opens for 8 s, then they grow back.
   - Its gaze also drops red rings under you.
2. **ECHOES (60%):**
   - Ghost hand slams (Abaddon), torpedoes (Seraph; a parry into the open eye costs it 5% and holds the eye open longer) and serpent strike lines (Xal'Thuun).
   - The eye opens on a cycle.
3. **SINGULARITY (25%):** it pulls everyone toward its centre, and the middle burns. The eye stays open.

## Under the hood
- `MegabossBase`: shared part damage, phases, co-op parameter and message mirroring, minions, and the death sequence plus reward. Abaddon was refactored onto it.
- Parts can be **anchored** to a node of the boss model. They follow flying and moving bosses on every peer.
- `Run.is_megaboss_round(n)`: `n % 25 == 0`. Every `EnemyRegistry.MEGABOSSES` entry has its own arena map. The regular boss cycle skips megaboss rounds.
- **New barrier layer:** arena walls now stop bodies only. Shots, projectiles and line of sight pass through. This also fixes Abaddon's eye beam being blocked by its own pit wall.
- `Play megaboss.bat` asks which one to load (`--megaboss=1..4`).
- **New tests:**
  - `megaboss2/3/4` (every phase through its mechanic)
  - `net_megaboss2` (a client parries a torpedo into Seraph-9's armour)
  - the `megaboss` suite now checks all 4 rounds and arenas.

Protocol: `redline-1.7.0`.
