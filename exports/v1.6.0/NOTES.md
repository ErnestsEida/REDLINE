# REDLINE 1.6.0-alpha: MEGABOSS

## Abaddon, the Hollow Titan (round 25)
- **Run flow:** clearing round 24 opens a red **rift** (shop beside it) into **THE MAW**, the megaboss arena: a ring of black stone (radius 22–46 m) around a bottomless abyss, with 8 monoliths. Round 25 is the titan alone. Killing it gives everyone a full heal and +1500 style, then the usual upgrade and portal take you to the next map at round 26.
- It never appears as an every-5th-round boss or a returning rotation boss. The regular boss cycle skips round 25, so no boss is lost. More megaboss rounds will follow (50/75/100: `Run.MEGABOSS_ROUNDS`).
- **The model:** built in Blender (`tools/blender/build_megaboss.py` → `assets/models/bosses/abaddon.glb`, about 35k triangles, 22 animated parts). A horned, crowned demon skull with an opening jaw, an obsidian body with magma cracks, a ribcage around a beating heart, spiked layered pauldrons, bone wings, shackle chains, and clawed hands with articulated fingers. Two-bone IK puts each hand exactly where it slams.
- **The fight:** the titan has no hitboxes. You damage it through weak points.
  1. **The Hands:** telegraphed hand slams (plus a jumpable shockwave). The resting hand opens an **eye core** for about 3.6 s. Each hand holds 1/6 of its health. It also does palm sweeps along the ring and meteor rain.
  2. **The Heart (66%):** 4 **pylons** chain it, and it's immune while any stand. It uses a tracking **eye beam** (break line of sight behind the monoliths), meteors, minion waves and slams. Break every pylon and **the titan falls**: it crashes its face onto the ring (stay out from under it) and the **heart** glows in its jaw for 9 s.
  3. **The Abyss (25%):** faster, only 3 pylons, 7 s heart windows, and **APOCALYPSE**: a 4 s crown charge, then a nova that hits everyone with a clear line to the crown. Hide behind a monolith.
- **Numbers:** 600 base HP (about 8–10× a regular boss), scaled by round, difficulty and players like every enemy. Big hits: slam 50, fall 80, apocalypse 60 base (×1.6 at round 25).
- **Co-op:** the host runs the titan; parts, phases, the heart and its death all show up for every player; the arena change and rejoin carry the boss stage.

## Also in 1.6.0
- **Healing from damage:** blood only healed you if you stood within about 5 m of the hit, so ranged weapons never healed. Now blood nobody drinks heals the player who drew it for 35% of the amount (`Tuning.ranged_heal_frac`). Close hits still heal in full, and it works in co-op.
- **Minigun:** damage per bullet 0.12 → 0.15 and maximum spread 4.5° → 3.6°. New cards:
  - **Shredder** (epic): each hit adds +3% damage taken from everything, up to +45%; it fades 2 s after you stop.
  - **Explosive Tips** (epic, ×2): every 6th bullet explodes (every 3rd at 2 stacks).
  - **Barrel Fever** (rare, ×2): damage ramps up by +40% per stack within 1 s, and the spread stops growing.
  - **Juggernaut** (epic): -35% damage taken while firing.
  - **Lead Storm** (epic): +1 bullet per shot at half damage.
- **Elite modifiers:** their names over enemies are hidden by default (only the effects show). Settings → Gameplay → *Elite modifier names* turns them back on, live.
- **Co-op:** the quick-restart key does nothing. The run-over screen and the host's pause menu still restart the run.

## Preview
`Play megaboss.bat` (or `REDLINE.exe -- --megaboss`) starts a solo run straight at the megaboss: round 25, no upgrades or power, so expect to die. It's for a look.

New tests: `megaboss` (run flow, IK reach, the full 3-phase fight), `net_megaboss` (the whole flow in co-op).

Protocol: `redline-1.6.0`.
