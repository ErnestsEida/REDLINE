class_name EnemyRegistry
## Every enemy type. The round director spawns from this list; scripts that don't exist yet are skipped.
##   id, path, cost (round budget points), first (first round it can appear), weight (spawn preference),
##   flying (spawns from air points), max_per_round (0 = unlimited; scales +1 per 8 rounds)

const TYPES := [
	{"id": "husk",         "path": "res://scripts/enemies/husk.gd",         "cost": 1, "first": 1, "weight": 5.0, "flying": false, "max": 0},
	{"id": "swarmer",      "path": "res://scripts/enemies/swarmer.gd",      "cost": 1, "first": 2, "weight": 2.0, "flying": true,  "max": 0},
	{"id": "spitter",      "path": "res://scripts/enemies/spitter.gd",      "cost": 2, "first": 2, "weight": 2.5, "flying": false, "max": 0},
	{"id": "leaper",       "path": "res://scripts/enemies/leaper.gd",       "cost": 2, "first": 3, "weight": 2.0, "flying": false, "max": 0},
	{"id": "drone",        "path": "res://scripts/enemies/drone.gd",        "cost": 2, "first": 3, "weight": 2.0, "flying": true,  "max": 0},
	{"id": "gunner",       "path": "res://scripts/enemies/gunner.gd",       "cost": 3, "first": 4, "weight": 1.8, "flying": false, "max": 0},
	{"id": "bloater",      "path": "res://scripts/enemies/bloater.gd",      "cost": 2, "first": 4, "weight": 1.5, "flying": false, "max": 0},
	{"id": "brute",        "path": "res://scripts/enemies/brute.gd",        "cost": 6, "first": 5, "weight": 1.0, "flying": false, "max": 1},
	{"id": "shieldbearer", "path": "res://scripts/enemies/shieldbearer.gd", "cost": 4, "first": 6, "weight": 1.2, "flying": false, "max": 2},
	{"id": "sentry",       "path": "res://scripts/enemies/sentry.gd",       "cost": 4, "first": 7, "weight": 1.0, "flying": false, "max": 2},
	{"id": "phantom",      "path": "res://scripts/enemies/phantom.gd",      "cost": 4, "first": 8, "weight": 1.0, "flying": false, "max": 2},
	{"id": "mortar",       "path": "res://scripts/enemies/mortar.gd",       "cost": 4, "first": 9, "weight": 1.0, "flying": false, "max": 2},
	{"id": "summoner",     "path": "res://scripts/enemies/summoner.gd",     "cost": 5, "first": 10, "weight": 0.8, "flying": false, "max": 1},
	# ---- 0.7.0 variants (group = spawned together as a pack)
	{"id": "ghoul",          "path": "res://scripts/enemies/variants/ghoul.gd",          "cost": 2, "first": 6,  "weight": 1.6, "flying": false, "max": 0, "group": 3},
	{"id": "hornet",         "path": "res://scripts/enemies/variants/hornet.gd",         "cost": 2, "first": 8,  "weight": 1.3, "flying": true,  "max": 0},
	{"id": "acid_spitter",   "path": "res://scripts/enemies/variants/acid_spitter.gd",   "cost": 3, "first": 7,  "weight": 1.3, "flying": false, "max": 3},
	{"id": "stalker",        "path": "res://scripts/enemies/variants/stalker.gd",        "cost": 3, "first": 9,  "weight": 1.1, "flying": false, "max": 3},
	{"id": "detonator",      "path": "res://scripts/enemies/variants/detonator.gd",      "cost": 3, "first": 8,  "weight": 1.1, "flying": false, "max": 3},
	{"id": "sniper",         "path": "res://scripts/enemies/variants/sniper.gd",         "cost": 4, "first": 11, "weight": 0.9, "flying": false, "max": 2},
	{"id": "wraith",         "path": "res://scripts/enemies/variants/wraith.gd",         "cost": 4, "first": 12, "weight": 0.9, "flying": false, "max": 2},
	{"id": "ravager",        "path": "res://scripts/enemies/variants/ravager.gd",        "cost": 5, "first": 12, "weight": 1.0, "flying": false, "max": 2},
	{"id": "heavy_gunner",   "path": "res://scripts/enemies/variants/heavy_gunner.gd",   "cost": 6, "first": 13, "weight": 0.8, "flying": false, "max": 2},
	{"id": "warden",         "path": "res://scripts/enemies/variants/warden.gd",         "cost": 6, "first": 14, "weight": 0.7, "flying": false, "max": 1},
	{"id": "inferno_sentry", "path": "res://scripts/enemies/variants/inferno_sentry.gd", "cost": 6, "first": 15, "weight": 0.7, "flying": false, "max": 1},
	{"id": "siege_mortar",   "path": "res://scripts/enemies/variants/siege_mortar.gd",   "cost": 7, "first": 16, "weight": 0.6, "flying": false, "max": 1},
	{"id": "juggernaut",     "path": "res://scripts/enemies/variants/juggernaut.gd",     "cost": 9, "first": 18, "weight": 0.6, "flying": false, "max": 1},
]

static func available() -> Array:
	var out: Array = []
	for t in TYPES:
		if ResourceLoader.exists(t["path"]):
			out.append(t)
	return out

static func by_id(id: String) -> Dictionary:
	for t in TYPES:
		if t["id"] == id:
			return t
	return {}

static func script_of(id: String) -> Script:
	var t := by_id(id)
	return load(t["path"]) if not t.is_empty() and ResourceLoader.exists(t["path"]) else null

## Bosses: one spawns on every 5th round (with that round's normal wave), cycling through the list.
const BOSSES := [   # 1.5.0: 10 bosses, the new ones interleaved so they show up early
	{"id": "mirror", "path": "res://scripts/enemies/bosses/mirror.gd", "name": "THE MIRROR"},
	{"id": "executioner", "path": "res://scripts/enemies/bosses/executioner.gd", "name": "THE EXECUTIONER"},
	{"id": "brute_king", "path": "res://scripts/enemies/bosses/brute_king.gd", "name": "THE BRUTE KING"},
	{"id": "pestilent", "path": "res://scripts/enemies/bosses/pestilent.gd", "name": "THE PESTILENT"},
	{"id": "high_priest", "path": "res://scripts/enemies/bosses/high_priest.gd", "name": "THE HIGH PRIEST"},
	{"id": "colossus", "path": "res://scripts/enemies/bosses/colossus.gd", "name": "THE IRON COLOSSUS"},
	{"id": "broodmother", "path": "res://scripts/enemies/bosses/broodmother.gd", "name": "THE BROODMOTHER"},
	{"id": "devourer", "path": "res://scripts/enemies/bosses/devourer.gd", "name": "THE DEVOURER"},
	{"id": "archon", "path": "res://scripts/enemies/bosses/archon.gd", "name": "THE ARCHON"},
	{"id": "tempest", "path": "res://scripts/enemies/bosses/tempest.gd", "name": "THE TEMPEST"},
]

static func boss_by_id(id: String) -> Dictionary:
	for b in BOSSES:
		if b["id"] == id:
			return b
	return {}

static func bosses_available() -> Array:
	return BOSSES.filter(func(b): return ResourceLoader.exists(b["path"]))

## Boss for a given round (every 5th round), or {} if none.
static func boss_for_round(n: int) -> Dictionary:
	if n % 5 != 0 or Run.is_megaboss_round(n):
		return {}   # 1.6.0: megaboss rounds have only the megaboss
	var list := bosses_available()
	if list.is_empty():
		return {}
	var skipped := (n - 1) / Run.MEGABOSS_EVERY   # megaboss rounds don't use up a slot in the cycle
	return list[(n / 5 - 1 - skipped) % list.size()]

## 1.6.0 megabosses (one per megaboss round, cycling).
const MEGABOSSES := [
	{"id": "abaddon", "path": "res://scripts/enemies/megaboss/abaddon.gd", "name": "ABADDON, THE HOLLOW TITAN",
		"map": "res://scripts/maps/the_maw.gd"},
	{"id": "seraph", "path": "res://scripts/enemies/megaboss/seraph.gd", "name": "SERAPH-9, THE IRON ANGEL",
		"map": "res://scripts/maps/the_halo.gd"},
	{"id": "xalthuun", "path": "res://scripts/enemies/megaboss/xalthuun.gd", "name": "XAL'THUUN, THE SERPENT GOD",
		"map": "res://scripts/maps/sunken_sanctum.gd"},
	{"id": "maw", "path": "res://scripts/enemies/megaboss/maw.gd", "name": "THE MAW, THAT WHICH SWALLOWS",
		"map": "res://scripts/maps/the_throat.gd"},
]

static func megaboss_for_round(n: int) -> Dictionary:
	if not Run.is_megaboss_round(n):
		return {}
	var mb: Dictionary = MEGABOSSES[(n / Run.MEGABOSS_EVERY - 1) % MEGABOSSES.size()]
	return mb if ResourceLoader.exists(mb["path"]) else MEGABOSSES[0]
