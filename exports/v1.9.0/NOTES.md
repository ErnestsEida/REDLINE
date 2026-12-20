# REDLINE 1.9.0-alpha: every enemy remodelled

Every enemy, every boss and the co-op player avatar now has a Blender model in place of the old greybox blocks. That makes 32 models.

## Models
- **Enemies:**
  - Husk: a ribcaged ghoul. Ghoul and Ravager use the same model, recoloured.
  - Swarmer: a wasp (Hornet).
  - Spitter: a hooded long-necked cultist (Acid Spitter).
  - Leaper: a raptor-lizard (Stalker).
  - Drone: a quadcopter gunship.
  - Gunner: an armoured rifleman (Heavy Gunner, Sniper).
  - Bloater: a strapped-up rot sack (Detonator).
  - Brute: an ogre with a rune hammer. Juggernaut has its own heavier-plated model.
  - Shieldbearer: a tower-shield knight. Warden has its own model with a war banner.
  - Sentry: a tripod laser turret (Inferno Sentry).
  - Phantom: a hooded spectre (Wraith).
  - Mortar: a gas-masked grenadier (Siege Mortar).
  - Summoner: a horned necromancer.
- **Bosses:**
  - Mirror: a chrome duelist with blade wings.
  - Executioner: a hooded headsman.
  - Brute King: a crowned ogre in furnace plate.
  - Pestilent: a plague doctor.
  - High Priest: a four-armed hierophant. Its totems are rune obelisks.
  - Iron Colossus: a siege mech.
  - Broodmother: a spider queen.
  - Devourer: an armoured sandworm.
  - Archon: a seraph knight.
  - Tempest: a living thunderhead.
- **Player:** an armoured combat frame that wears the player's colour. Weapons and arms are unchanged.

## How it works
- `scripts/enemies/mob_skin.gd` (MobSkin) keeps every procedural pivot that drives animation, so rigs and hitboxes are unchanged. It swaps the greybox meshes for `assets/models/mobs/<script>.glb`, one mesh per pivot.
- **Material slots:**
  - `body` and `head` are the enemy's own materials, so variant colours, the hit flash, the wind-up glow and the Phantom fade still work.
  - Bosses expose their animated materials through `_skin_slots()`.
- Meshes the code animates are left alone: they carry meta `keep` (the spitter's throat sac, the bloater's pustules, rotor discs, the archon halo, the colossus beams).
- Builders live in `tools/blender/mobs/build_*.py`. The rig dump comes from suite `mobdump`, and `shots.sh` makes in-game review shots.

## Tests
- New suite `mobskin`: every type wears its model, no greybox is left, and the avatar keeps its weapons.
- Regression suites passed: enemies_old, enemies_new1/2, variants, elites, avatar, bosses, bosses_new, net_enemies, net_bosses_new.
