# 1.9.0 Blender mob models - progress

Pipeline: `scripts/enemies/mob_skin.gd` swaps an enemy's greybox meshes for `assets/models/mobs/<script>.glb`
(variants fall back to the script they extend). Builders: `tools/blender/mobs/build_<key>.py`
(`python3 tools/blender/mobs/build_<key>.py`), pivots from `rigs/<key>.json` (suite `mobdump`).
Check: `tools/blender/mobs/shots.sh husk,ghoul` -> /tmp/mobs.png.

Status: [x] done · [ ] todo

## Base mobs (variants inherit the model, recoloured)
- [x] husk (+ ghoul, ravager)
- [x] swarmer (+ hornet)
- [x] spitter (+ acid_spitter)
- [x] leaper (+ stalker)
- [x] drone
- [x] gunner (+ heavy_gunner, sniper)
- [x] bloater (+ detonator)
- [x] brute (+ juggernaut, own glb)
- [x] shieldbearer (+ warden, own glb)
- [x] sentry (+ inferno_sentry)
- [x] phantom (+ wraith)
- [x] mortar (+ siege_mortar)
- [x] summoner

## Player
- [x] player avatar (co-op / third person, scripts/net/avatar_model.gd)

## Bosses
- [x] mirror
- [x] executioner
- [x] brute_king
- [x] pestilent
- [x] high_priest (+ priest_totem, own glb)
- [x] colossus
- [x] broodmother
- [x] devourer
- [x] archon
- [x] tempest

(Megabosses abaddon / seraph / xalthuun / maw were already modelled in Blender in 1.6-1.7.)
