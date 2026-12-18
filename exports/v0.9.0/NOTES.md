# REDLINE Alpha 0.9.0

## Balance
- Knuckleblaster reverted to the 0.7 behaviour (0.8 s cooldown, 3.0 dmg, 3.6 m blast, erases projectiles).
  Feedbacker keeps the 0.8 changes (combo/Haymaker, parry charge, 1.0 dmg, heals on hit).

## Arsenal upgrade cards (visual: new projectiles / bullet types)
- Rare: Spectral Daggers (every 3rd shot, minigun 8th: piercing daggers), Frost Rounds (hits chill = 45% slower),
  Fireworks (kills launch homing sparks).
- Epic: Micro-Missiles (every 4th shot, minigun 12th: homing missiles), Seeker Drones (laser drones),
  Cluster Bombs (your explosions scatter bomblets).
- Legendary: Prism Beam (every 3rd shot, minigun 10th: piercing rainbow beam), Singularity (kills open black holes).
- Co-op: projectiles mirrored to teammates, enemy effects (chill, knockback, damage) routed through the host.

## Upgrade screen lenience
- Cards are locked for 0.6 s (solo) / 1.2 s (co-op) with a fill bar; co-op cards appear 1.6 s after the clear.

## Dedicated server
- REDLINE_Server_Windows.zip / REDLINE_Server_Linux.zip (headless "dedicated_server" export): start_server.bat/.sh,
  server.cfg (name, port, difficulty). Any build: REDLINE --headless -- --server [--port= --name= --difficulty=].
- Not a player; starts 3 s after every connected player is READY; restarts 15 s after a game over;
  back to the lobby 60 s after the last player leaves.

## Rejoin
- The host remembers the IPs of the run's players; a known IP may join mid-game (server list: IN GAME -> REJOIN).
- The rejoiner loads the same map/round, gets every existing enemy/prop/power-up and the director state, and
  re-applies its upgrades from user://rejoin.cfg (saved on every pick, same run seed only).

Protocol: redline-0.9.0.

## Performance (late rounds, co-op and solo)
- Enemy rigs merge their static pieces per material: ~87 -> ~25 draw calls per enemy.
- Map geometry merged per material per 32 m cell: Foundry 709 -> 567 draw calls.
- Primitive meshes and merged enemy geometry cached: spawning 30 enemies 624 ms -> ~170 ms (no spawn hitches).
- Enemy shadows from one capsule proxy instead of every body part (bosses keep full shadows).
- Animation LOD: full rate within 12 m, then 60/30/15 Hz by distance; none on a headless server.
- AI LOD: non-boss enemies beyond 32 m think every 2nd physics tick.
- Particle bursts and flash lights capped when many are alive.
- Co-op: cosmetic FX (tracers, flashes, bursts, sounds, explosions) batched into one unreliable packet per frame; enemy hit events unreliable-ordered.
- Bench (Foundry, ~38 enemies, CPU per physics tick): 4.08 ms -> 2.52 ms. Draw calls 3399 -> ~1500.
- Fix: a proc hitting an enemy that had just been freed spammed script errors.
