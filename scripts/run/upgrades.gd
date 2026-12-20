class_name Upgrades
## Upgrade card definitions + offer logic (0.6.0: a pick after EVERY round).
##
## Two kinds of cards:
##  - TIERED stat cards ("tiered": true): the same card rolls at a random rarity tier and its
##    effect is multiplied by TIER_MULT (common x1, rare x1.6, epic x2.5, legendary x4).
##    Offer ids look like "damage#2" (base id + tier index). Stacks are counted per base id.
##  - fixed cards: one rarity, unique effects (procs live in scripts/run/procs.gd).
## Rarity odds climb with the round number and the Luck stat, so late runs see far more epics
## and legendaries. Most upgrades write Tuning (reset at a new run); per-player effects are
## re-applied via Run.apply_to_player().

const TIERS := ["common", "rare", "epic", "legendary"]
const TIER_MULT := [1.0, 1.6, 2.5, 4.0]
const RARITY_COLORS := {
	"common": Color(0.75, 0.75, 0.78),
	"rare": Color(0.3, 0.65, 1.0),
	"epic": Color(0.8, 0.35, 1.0),
	"legendary": Color(1.0, 0.55, 0.1),
	"weapon": Color(1.0, 0.85, 0.25),
}

## {name, desc ("%s" = value at the card's tier), rarity (fixed cards), tiered, base (value at x1),
##  fmt (value formatting), max, abbr}
const DEFS := {
	# ---- tiered stat cards
	"damage": {"name": "Hollow Points", "desc": "+%s damage with everything.", "tiered": true, "base": 6.0, "fmt": "%d%%", "max": 99, "abbr": "DM"},
	"firerate": {"name": "Hair Trigger", "desc": "+%s fire rate.", "tiered": true, "base": 5.0, "fmt": "%d%%", "max": 99, "abbr": "FR"},
	"maxhp": {"name": "Iron Heart", "desc": "+%s max health.", "tiered": true, "base": 8.0, "fmt": "%d", "max": 99, "abbr": "HP"},
	"regen": {"name": "Second Breath", "desc": "+%s stamina (dash) regeneration.", "tiered": true, "base": 10.0, "fmt": "%d%%", "max": 30, "abbr": "SR"},
	"speed": {"name": "Fleet Foot", "desc": "+%s movement speed.", "tiered": true, "base": 3.0, "fmt": "%.1f%%", "max": 20, "abbr": "MS"},
	"slide": {"name": "Grease", "desc": "+%s slide speed.", "tiered": true, "base": 6.0, "fmt": "%d%%", "max": 10, "abbr": "SL"},
	"jump": {"name": "Spring Heels", "desc": "+%s jump height.", "tiered": true, "base": 100.0, "vals": [100.0, 150.0, 200.0, 300.0], "fmt": "%d%%", "max": 3, "abbr": "JP"},
	"hemophage": {"name": "Hemophage", "desc": "+%s healing from blood.", "tiered": true, "base": 12.0, "fmt": "%d%%", "max": 30, "abbr": "BL"},
	"bang": {"name": "Bigger Bang", "desc": "+%s explosion radius and damage.", "tiered": true, "base": 7.0, "fmt": "%d%%", "max": 20, "abbr": "EX"},
	"killheal": {"name": "Leech", "desc": "Kills heal +%s more.", "tiered": true, "base": 4.0, "fmt": "%d", "max": 30, "abbr": "LC"},
	"thickskin": {"name": "Thick Skin", "desc": "%s less of each hit becomes hard damage.", "tiered": true, "base": 8.0, "fmt": "%d%%", "max": 10, "abbr": "TS"},
	"armor": {"name": "Plating", "desc": "Take %s less damage.", "tiered": true, "base": 4.0, "fmt": "%d%%", "max": 30, "abbr": "AR"},
	"crit": {"name": "Crit Lens", "desc": "+%s critical hit chance (crits deal double).", "tiered": true, "base": 4.0, "fmt": "%d%%", "max": 40, "abbr": "CC"},
	"critdmg": {"name": "Sharpened Edge", "desc": "+%s critical damage.", "tiered": true, "base": 15.0, "fmt": "%d%%", "max": 30, "abbr": "CD"},
	"luck": {"name": "Four-Leaf", "desc": "+%s luck: rarer upgrades show up more often.", "tiered": true, "base": 10.0, "fmt": "%d%%", "max": 30, "abbr": "LK"},
	"greed": {"name": "Greed", "desc": "+%s style points earned (Blood Market money).", "tiered": true, "base": 10.0, "fmt": "%d%%", "max": 30, "abbr": "GR"},
	"vampire": {"name": "Vampirism", "desc": "Heal %s of all damage you deal.", "tiered": true, "base": 0.8, "fmt": "%.1f%%", "max": 20, "abbr": "VP"},
	"riposte": {"name": "Riposte", "desc": "Parries heal +%s more.", "tiered": true, "base": 10.0, "fmt": "%d", "max": 10, "abbr": "RP"},
	"coinregen": {"name": "Loaded Purse", "desc": "+%s coin regeneration (Marksman).", "tiered": true, "base": 15.0, "fmt": "%d%%", "max": 10, "abbr": "CR"},
	# ---- rare (fixed)
	"stamina": {"name": "Extra Gear", "desc": "+1 stamina pip (one more dash).", "rarity": "rare", "max": 3, "abbr": "+D"},
	"walls": {"name": "Wall Crawler", "desc": "+2 wall jumps per airtime.", "rarity": "rare", "max": 3, "abbr": "WJ"},
	"buckshot": {"name": "Buckshot", "desc": "+3 shotgun pellets.", "rarity": "rare", "max": 4, "abbr": "BS", "requires_weapon": "shotgun"},
	"blink": {"name": "Blink", "desc": "+25% dash distance.", "rarity": "rare", "max": 3, "abbr": "BK"},
	"spite": {"name": "Spite", "desc": "Getting hit deals 15 damage (per stack) to enemies within 5 m.", "rarity": "rare", "max": 5, "abbr": "SP"},
	"pockets": {"name": "Deep Pockets", "desc": "+1 max coin.", "rarity": "rare", "max": 2, "abbr": "+C"},
	"meteor": {"name": "Meteor", "desc": "+30% slam speed, +25% slam bounce.", "rarity": "rare", "max": 2, "abbr": "MT"},
	"dice": {"name": "Loaded Dice", "desc": "+1 free reroll on every upgrade screen.", "rarity": "rare", "max": 3, "abbr": "RR"},
	"tinder": {"name": "Tinder", "desc": "Hits have a 15% chance (per stack) to IGNITE: +75% of the hit as burn over 1.5 s.", "rarity": "rare", "max": 5, "abbr": "IG"},
	"arc": {"name": "Arc Coil", "desc": "Hits have a 15% chance to chain lightning to 2 (+1 per stack) nearby enemies for 60% damage.", "rarity": "rare", "max": 5, "abbr": "AC"},
	"gasoline": {"name": "Gasoline", "desc": "Kills explode for 20 damage (+20 per stack) around the corpse.", "rarity": "rare", "max": 5, "abbr": "GS"},
	"echo": {"name": "Echo Strike", "desc": "Hits have a 12% chance (per stack) to strike again a moment later.", "rarity": "rare", "max": 5, "abbr": "EC"},
	# ---- 0.9.0 arsenal cards (visual: extra projectiles / bullet types), handled by scripts/run/arsenal.gd
	"daggers": {"name": "Spectral Daggers", "desc": "Every 3rd shot (minigun: 8th) also throws a piercing ghost dagger. +1 dagger per stack.", "rarity": "rare", "max": 3, "abbr": "SD"},
	"frost": {"name": "Frost Rounds", "desc": "Your hits chill enemies: 45% slower for a moment, with an icy burst.", "rarity": "rare", "max": 3, "abbr": "IC"},
	"fireworks": {"name": "Fireworks", "desc": "Kills launch firework sparks that dive into nearby enemies.", "rarity": "rare", "max": 3, "abbr": "FW"},
	"missiles": {"name": "Micro-Missiles", "desc": "Every 4th shot (minigun: 12th) launches a homing missile from your shoulder. +1 missile per stack.", "rarity": "epic", "max": 3, "abbr": "MM"},
	"drones": {"name": "Seeker Drones", "desc": "A drone hovers over your shoulder and lasers nearby enemies. +1 drone per stack.", "rarity": "epic", "max": 3, "abbr": "DR"},
	"cluster": {"name": "Cluster Bombs", "desc": "Your explosions scatter 3 bouncing bomblets (+3 per stack).", "rarity": "epic", "max": 2, "abbr": "CL"},
	"prism": {"name": "Prism Beam", "desc": "Every 3rd shot (minigun: 10th) also fires a piercing rainbow beam.", "rarity": "legendary", "max": 2, "abbr": "PB"},
	"singularity": {"name": "Singularity", "desc": "Kills can tear open a black hole that drags enemies in and grinds them.", "rarity": "legendary", "max": 2, "abbr": "SG"},
	# ---- epic (fixed)
	"frenzy": {"name": "Blood Frenzy", "desc": "+8% damage per style rank (D=0 ... S=4).", "rarity": "epic", "max": 3, "abbr": "BF"},
	"secondwind": {"name": "Second Wind", "desc": "Once per stack: survive death with 50% health.", "rarity": "epic", "max": 3, "abbr": "2W"},
	"glass": {"name": "Glass Cannon", "desc": "x1.5 damage, -30 max health.", "rarity": "epic", "max": 2, "abbr": "GC"},
	"adrenaline": {"name": "Adrenaline", "desc": "Kills refund half a stamina pip.", "rarity": "epic", "max": 2, "abbr": "AD"},
	"overkill": {"name": "Overkill", "desc": "Excess damage from a kill (+2) splashes onto the nearest enemy (x1 per stack).", "rarity": "epic", "max": 3, "abbr": "OK"},
	"warcry": {"name": "Warcry", "desc": "Kills give +3% damage for 5 s, stacking up to 10x (+10 per stack).", "rarity": "epic", "max": 3, "abbr": "WC"},
	"orbit": {"name": "Orbiting Blades", "desc": "Blades circle you and shred anything they touch. +1 blade per stack.", "rarity": "epic", "max": 5, "abbr": "OB"},
	"nova": {"name": "Death Nova", "desc": "Every 10th kill (-2 per stack) releases a blast around you.", "rarity": "epic", "max": 3, "abbr": "NV"},
	# ---- legendary (fixed)
	"skyfury": {"name": "Wrath of Heaven", "desc": "Lightning strikes a random enemy every 2.5 s (faster per stack).", "rarity": "legendary", "max": 3, "abbr": "WH"},
	"executioner": {"name": "Executioner", "desc": "Hitting a non-boss enemy under 15% health (+5% per stack) kills it outright.", "rarity": "legendary", "max": 3, "abbr": "EX"},
	"hydra": {"name": "Hydra Rounds", "desc": "Every hit has a 20% chance (per stack) to also strike another enemy nearby for full damage.", "rarity": "legendary", "max": 3, "abbr": "HY"},
	"overdrive": {"name": "Overdrive", "desc": "+25% damage, +20% fire rate, +10% speed.", "rarity": "legendary", "max": 3, "abbr": "OD"},
	"undying": {"name": "Undying", "desc": "+1 Second Wind, +40 max health, regenerate 1.5 HP/s.", "rarity": "legendary", "max": 2, "abbr": "UD"},
	# ---- 1.8.0 arsenal strategy: reward using several weapons
	"quickswap": {"name": "Quickswap", "desc": "Switching weapons gives +15% damage (per stack) for 2.5 s.", "rarity": "rare", "max": 3, "abbr": "QS"},
	"combo": {"name": "Combo Breaker", "desc": "A hit with a different weapon than your last hit deals +35% damage.", "rarity": "epic", "max": 1, "abbr": "CB"},
	"armory": {"name": "Full Armory", "desc": "+5% damage and +4% fire rate for every weapon you have unlocked.", "rarity": "epic", "max": 1, "abbr": "FA"},
	# ---- weapon unlocks (only offered when the weapon exists and is locked)
	"unlock_shotgun": {"name": "Shotgun", "desc": "Unlock the SHOTGUN (slot 2). Point blank, big spread, big damage.", "rarity": "weapon", "max": 1, "abbr": "SG", "weapon": "shotgun"},
	"unlock_minigun": {"name": "Minigun", "desc": "Unlock the MINIGUN (slot 3). Spin it up and hose them down.", "rarity": "weapon", "max": 1, "abbr": "MG", "weapon": "minigun"},
	"unlock_railcannon": {"name": "Railcannon", "desc": "Unlock the RAILCANNON (slot 4). One shot, one hole.", "rarity": "weapon", "max": 1, "abbr": "RC", "weapon": "railcannon"},
	"unlock_rocket": {"name": "Rocket Launcher", "desc": "Unlock the ROCKET LAUNCHER (slot 5). Ride the blast.", "rarity": "weapon", "max": 1, "abbr": "RL", "weapon": "rocket"},
}

## 1.8.0 ARCHETYPES: every card belongs to 1-2 build styles. Owning cards of a style makes more of that
## style show up (synergy), while weapon-specific cards favour the weapons you have the fewest cards for -
## builds grow around a play style, not around one gun.
const ARCHETYPES := {
	"precision": {"name": "PRECISION", "color": Color(1.0, 0.85, 0.3)},
	"spray": {"name": "SPRAY", "color": Color(0.9, 0.9, 1.0)},
	"demolition": {"name": "DEMOLITION", "color": Color(1.0, 0.5, 0.15)},
	"blood": {"name": "BLOOD", "color": Color(0.95, 0.15, 0.2)},
	"mobility": {"name": "MOBILITY", "color": Color(0.4, 0.9, 1.0)},
	"arcane": {"name": "ARCANE", "color": Color(0.7, 0.5, 1.0)},
	"guardian": {"name": "GUARDIAN", "color": Color(0.5, 0.9, 0.5)},
	"arsenal": {"name": "ARSENAL", "color": Color(1.0, 0.7, 0.9)},
}
const TAGS := {
	"damage": ["precision", "spray"], "firerate": ["spray"], "maxhp": ["guardian"], "regen": ["mobility"],
	"speed": ["mobility"], "slide": ["mobility"], "jump": ["mobility"], "hemophage": ["blood"], "bang": ["demolition"],
	"killheal": ["blood"], "thickskin": ["guardian"], "armor": ["guardian"], "crit": ["precision"], "critdmg": ["precision"],
	"luck": ["arcane"], "greed": ["arsenal"], "vampire": ["blood"], "riposte": ["blood", "guardian"], "coinregen": ["precision"],
	"stamina": ["mobility"], "walls": ["mobility"], "buckshot": ["spray"], "blink": ["mobility"], "spite": ["guardian"],
	"pockets": ["precision"], "meteor": ["mobility", "demolition"], "dice": ["arcane"], "tinder": ["spray", "arcane"],
	"arc": ["arcane"], "gasoline": ["demolition"], "echo": ["spray"], "daggers": ["precision"], "frost": ["arcane"],
	"fireworks": ["demolition"], "missiles": ["demolition"], "drones": ["arcane"], "cluster": ["demolition"],
	"prism": ["precision", "arcane"], "singularity": ["arcane"], "frenzy": ["blood"], "secondwind": ["guardian"],
	"glass": ["precision"], "adrenaline": ["mobility", "blood"], "overkill": ["spray"], "warcry": ["blood"],
	"orbit": ["arcane"], "nova": ["demolition"], "skyfury": ["arcane"], "executioner": ["precision"], "hydra": ["arcane"],
	"overdrive": ["spray"], "undying": ["guardian"], "quickswap": ["arsenal"], "combo": ["arsenal"], "armory": ["arsenal"],
	# weapon cards
	"rev_quickdraw": ["precision"], "rev_splitcoin": ["precision"], "rev_bankshot": ["precision"], "rev_deadeye": ["precision"],
	"rev_marked": ["precision", "arsenal"], "rev_twin": ["precision", "spray"],
	"sg_ricochet": ["spray"], "sg_bigcore": ["demolition"], "sg_choke": ["precision"], "sg_dragon": ["spray", "arcane"],
	"sg_double": ["spray"], "sg_kickback": ["mobility"],
	"mg_rounds": ["spray"], "mg_barrels": ["spray"], "mg_shredder": ["spray", "arsenal"], "mg_explosive": ["demolition"],
	"mg_fever": ["spray"], "mg_juggernaut": ["guardian"], "mg_storm": ["spray"],
	"rc_capacitor": ["precision"], "rc_shrapnel": ["demolition"], "rc_overcharge": ["precision"], "rc_refund": ["precision"],
	"rc_aftershock": ["arcane"],
	"rk_payload": ["demolition"], "rk_autoloader": ["demolition"], "rk_cryo": ["demolition"],
}

static func tags_of(id: String) -> Array:
	return TAGS.get(base_id(id), [])

## How many cards of each archetype the player owns (stacks count).
static func archetype_counts() -> Dictionary:
	var out := {}
	for id in Run.upgrade_stacks:
		for t in tags_of(id):
			out[t] = int(out.get(t, 0)) + int(Run.upgrade_stacks[id])
	return out

## Weapon-specific cards owned for weapon `wid`.
static func weapon_cards_owned(wid: String) -> int:
	var n := 0
	for id in Run.upgrade_stacks:
		var d: Dictionary = all_defs().get(id, {})
		if str(d.get("requires_weapon", "")) == wid:
			n += int(Run.upgrade_stacks[id])
	return n

## Offer weight of a card: synergy with owned archetypes, weapon cards spread across weapons.
static func offer_weight(id: String) -> float:
	var counts := archetype_counts()
	var w := 1.0
	for t in tags_of(id):
		w += 0.25 * minf(float(counts.get(t, 0)), 6.0)
	var d: Dictionary = all_defs().get(base_id(id), {})
	if d.has("requires_weapon") and not str(base_id(id)).begins_with("var_"):
		w *= 1.8 / (1.0 + 0.6 * weapon_cards_owned(str(d["requires_weapon"])))
	return w

static func _weighted(list: Array, rr: RandomNumberGenerator) -> String:
	var total := 0.0
	for id in list:
		total += offer_weight(id)
	var r := rr.randf() * total
	for id in list:
		r -= offer_weight(id)
		if r <= 0.0:
			return id
	return list[-1]

## Extra card definitions from other systems (weapon-specific cards live in
## scripts/weapons/weapon_upgrades.gd as `const DEFS` + `static func apply(id, player) -> bool`).
static var EXTRA_SOURCES := ["res://scripts/weapons/weapon_upgrades.gd"]
static var _all: Dictionary = {}

static func all_defs() -> Dictionary:
	if _all.is_empty():
		_all = DEFS.duplicate()
		for path in EXTRA_SOURCES:
			if ResourceLoader.exists(path):
				_all.merge(load(path).DEFS)
	return _all

## "damage#2" -> "damage"
static func base_id(id: String) -> String:
	var k := id.find("#")
	return id.substr(0, k) if k >= 0 else id

## Tier index of an offer id (fixed cards: their rarity's index; weapon cards: -1).
static func tier_of(id: String) -> int:
	var k := id.find("#")
	if k >= 0:
		return clampi(int(id.substr(k + 1)), 0, 3)
	return TIERS.find(str(all_defs().get(id, {}).get("rarity", "common")))

static func rarity_of(id: String) -> String:
	var d: Dictionary = all_defs().get(base_id(id), {})
	if d.get("tiered", false):
		if id.contains("#"):
			return TIERS[tier_of(id)]
		# owned card (HUD): colour by the average tier picked so far
		var n := Run.stacks(id)
		var avg := float(Run.upgrade_power.get(id, 0.0)) / float(maxi(n, 1))
		var best := 0
		for t in 4:
			if avg >= TIER_MULT[t] - 0.01:
				best = t
		return TIERS[best]
	return str(d.get("rarity", "common"))

## Definition of a card; for tiered offers, "rarity" and the filled-in "desc" match the tier.
## 1.3: card icon (assets/icons/cards/<base id>.png, made by tools/icons/build_card_icons.py), or null.
static func icon(id: String) -> Texture2D:
	var path := "res://assets/icons/cards/%s.png" % base_id(id)
	return load(path) if ResourceLoader.exists(path) else null

static func def(id: String) -> Dictionary:
	var d: Dictionary = all_defs().get(base_id(id), {})
	if d.is_empty() or not d.get("tiered", false):
		return d
	var out := d.duplicate()
	var t := tier_of(id) if id.contains("#") else 0
	out["rarity"] = TIERS[t]
	var v: float = float(d["vals"][t]) if d.has("vals") else float(d["base"]) * TIER_MULT[t]
	var txt: String = d["fmt"] % (int(round(v)) if d["fmt"].begins_with("%d") else v)
	out["desc"] = str(d["desc"]) % txt
	return out

static func color(id: String) -> Color:
	return RARITY_COLORS.get(rarity_of(id), Color.WHITE)

static func is_eligible(id: String, player: Node) -> bool:
	id = base_id(id)
	var d: Dictionary = all_defs().get(id, {})
	if d.is_empty() or Run.stacks(id) >= int(d["max"]):
		return false
	if d.has("weapon"):
		var w: Node = player.weapons if player != null else null
		if w == null or not ("WEAPON_IDS" in w):
			return false
		var wid: String = d["weapon"]
		return wid in w.WEAPON_IDS and not w.is_unlocked(wid)
	if d.has("requires_weapon"):
		var w2: Node = player.weapons if player != null else null
		if w2 == null or not w2.is_unlocked(d["requires_weapon"]):
			return false
	if id == "glass" and Tuning.max_hp <= 70.0:
		return false
	return true

## Card RNG. Single-player: the run RNG (daily runs stay reproducible). LAN co-op: a per-player stream
## (run seed + round + peer + rerolls) so every teammate gets their own offers.
static var reroll_count := 0
static func card_rng() -> RandomNumberGenerator:
	if not Net.in_game:
		return Run.rng
	var r := RandomNumberGenerator.new()
	r.seed = hash([Run.seed_value, Run.round, Net.local_id(), Run.upgrades_taken.size(), Run.shop_visits, reroll_count])
	return r

## Rarity weights for round n (common, rare, epic, legendary). Luck boosts everything above common.
static func tier_weights(n: int) -> Array:
	var l := 1.0 + Tuning.luck
	return [100.0, (40.0 + 2.0 * n) * l, (10.0 + 1.2 * n) * l, (1.0 + 0.5 * n) * l]

## `count` distinct offers. While a weapon is locked, a weapon unlock is offered every 5th round
## and 35% of the time otherwise.
static func roll(player: Node, count := 3) -> Array:
	var rr := card_rng()
	var pool := []
	for id in all_defs():
		if is_eligible(id, player):
			pool.append(id)
	var out := []
	var weapon_cards := pool.filter(func(id): return all_defs()[id].get("rarity", "") == "weapon")
	for w in weapon_cards:
		pool.erase(w)
	if not weapon_cards.is_empty() and count > 0 and (Run.round % 5 == 0 or Run.round <= 1 or rr.randf() < 0.35):
		out.append(weapon_cards[rr.randi() % weapon_cards.size()])
	var weights := tier_weights(Run.round)
	var total_w := 0.0
	for w in weights:
		total_w += w
	var guard := 0
	while out.size() < count and not pool.is_empty() and guard < 50:
		guard += 1
		# roll a tier, then a card that can come at that tier (fall back to lower tiers)
		var r := rr.randf() * total_w
		var tier := 0
		for t in 4:
			r -= weights[t]
			if r <= 0.0:
				tier = t
				break
		var pick := ""
		for t in range(tier, -1, -1):
			var cands := pool.filter(func(id): return all_defs()[id].get("tiered", false) or TIERS.find(str(all_defs()[id].get("rarity", ""))) == t)
			if cands.is_empty():
				continue
			# fixed cards of exactly this tier first-class; tiered cards fill in
			var exact := cands.filter(func(id): return not all_defs()[id].get("tiered", false))
			var use: Array = exact if not exact.is_empty() and rr.randf() < 0.4 else cands
			var id: String = _weighted(use, rr)   # 1.8.0: archetype synergy + weapon spread
			pick = (id + "#" + str(t)) if all_defs()[id].get("tiered", false) else id
			break
		if pick == "":
			continue
		out.append(pick)
		pool.erase(base_id(pick))
	return out

## Applies one stack of an upgrade (offer id, tiered or not) and records it in Run.
static func apply(id: String, player: Node) -> void:
	var b := base_id(id)
	var d: Dictionary = all_defs().get(b, {})
	var m: float = TIER_MULT[tier_of(id)] if d.get("tiered", false) and id.contains("#") else 1.0
	Run.add_upgrade(b, m)
	Run.offer_log.append(id)
	Run.save_rejoin()
	for path in EXTRA_SOURCES:
		if ResourceLoader.exists(path) and load(path).DEFS.has(b):
			load(path).apply(b, player)
			Events.upgrade_picked.emit(b)
			return
	var v: float = float(d.get("base", 0.0)) * m
	if d.has("vals") and id.contains("#"):
		v = float(d["vals"][tier_of(id)])   # 1.8.0: cards with their own tier values (Spring Heels)
	match b:
		"damage":
			Run.damage_base += v / 100.0
		"firerate":
			Tuning.fire_rate_mult += v / 100.0
		"maxhp":
			Tuning.max_hp += v
			if player: player.heal(v)
		"regen":
			Tuning.stamina_regen *= 1.0 + v / 100.0
		"speed":
			Tuning.walk_speed *= 1.0 + v / 100.0
			Tuning.air_max_speed *= 1.0 + v / 100.0
		"slide":
			Tuning.slide_speed *= 1.0 + v / 100.0
		"jump":
			Tuning.jump_velocity *= sqrt(1.0 + v / 100.0)   # height ~ v^2
		"hemophage":
			Tuning.blood_heal_per_damage *= 1.0 + v / 100.0
		"bang":
			Tuning.explosion_radius *= 1.0 + v / 100.0
			Tuning.explosion_damage *= 1.0 + v / 100.0
		"killheal":
			Tuning.kill_heal += v
		"thickskin":
			Tuning.hard_ratio *= maxf(0.2, 1.0 - v / 100.0)
		"armor":
			Tuning.armor_mult = maxf(0.3, Tuning.armor_mult * (1.0 - v / 100.0))
			Tuning.enemy_damage_mult *= maxf(0.3, 1.0 - v / 100.0)   # this round too
		"crit":
			Tuning.crit_chance = minf(1.0, Tuning.crit_chance + v / 100.0)
		"critdmg":
			Tuning.crit_mult += v / 100.0
		"luck":
			Tuning.luck += v / 100.0
		"greed":
			Tuning.style_gain += v / 100.0
		"vampire":
			Tuning.lifesteal += v / 1000.0   # lifesteal heals amount * lifesteal * 10
		"riposte":
			Tuning.parry_heal += v
		"coinregen":
			Tuning.coin_regen *= 1.0 + v / 100.0
		"stamina":
			Tuning.stamina_max += 1.0
			if player: player.stamina = Tuning.stamina_max
		"walls":
			Tuning.wall_jumps += 2
		"buckshot":
			Tuning.shotgun_pellets += 3
		"blink":
			Tuning.dash_distance *= 1.25
		"pockets":
			Tuning.coin_max += 1.0
		"meteor":
			Tuning.slam_speed *= 1.3
			Tuning.slam_jump_per_sec *= 1.25
			Tuning.slam_jump_max *= 1.25
		"dice":
			Tuning.rerolls += 1
		"secondwind":
			Run.second_winds += 1
		"glass":
			Run.damage_base *= 1.5
			Tuning.max_hp -= 30.0
			if player: player.hp = minf(player.hp, Tuning.max_hp)
		"overdrive":
			Run.damage_base += 0.25
			Tuning.fire_rate_mult += 0.2
			Tuning.walk_speed *= 1.1
			Tuning.air_max_speed *= 1.1
		"undying":
			Run.second_winds += 1
			Tuning.max_hp += 40.0
			if player: player.heal(40.0)
		# spite / frenzy / adrenaline / procs (tinder, arc, gasoline, echo, overkill, warcry, orbit,
		# nova, skyfury, executioner, hydra, undying regen): handled live by Run / Procs via Run.stacks()
		_:
			if d.has("weapon"):
				var wid: String = d["weapon"]
				if wid not in Run.unlocked_weapons:
					Run.unlocked_weapons.append(wid)
				if player and player.weapons and player.weapons.has_method("unlock"):
					player.weapons.unlock(wid)
	Events.upgrade_picked.emit(b)
