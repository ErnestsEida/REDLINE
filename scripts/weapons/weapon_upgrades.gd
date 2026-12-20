class_name WeaponUpgrades
## Weapon-specific upgrade cards (merged into the upgrade pool by Upgrades.all_defs()).
## State lives in Run (Run.stacks(id)), so it survives the player being rebuilt on every map.
## Weapons read their levels live with WeaponUpgrades.lv(id).
## Variant unlock cards are "var_<weapon id>_<variant index>" (see WeaponBase.variant_unlocked).

const DEFS := {
	# ---- variant unlocks
	"var_revolver_1": {"name": "Sharpshooter", "desc": "New REVOLVER variant (press 1 to cycle): charged beam that bounces off walls up to 3 times and homes onto heads.", "rarity": "rare", "max": 1, "abbr": "SS", "requires_weapon": "revolver"},
	"var_shotgun_1": {"name": "Sawblade Launcher", "desc": "New SHOTGUN variant (press 2 to cycle): RMB fires a ricocheting sawblade that grinds through enemies.", "rarity": "rare", "max": 1, "abbr": "SB", "requires_weapon": "shotgun"},
	"var_minigun_1": {"name": "Overheat Core", "desc": "New MINIGUN variant (press 3 to cycle): firing builds heat; RMB vents it as DRAGON'S BREATH, a burst of burning rounds.", "rarity": "rare", "max": 1, "abbr": "OH", "requires_weapon": "minigun"},
	"var_railcannon_1": {"name": "Tesla Rail", "desc": "New RAILCANNON variant (press 4 to cycle): the beam arcs lightning to every enemy near the ones it hits.", "rarity": "rare", "max": 1, "abbr": "TR", "requires_weapon": "railcannon"},
	"var_rocket_1": {"name": "Cannonball", "desc": "New ROCKET LAUNCHER variant (press 5 to cycle): hold RMB to charge a heavy cannonball. Punch it in flight for a devastating return.", "rarity": "rare", "max": 1, "abbr": "CB", "requires_weapon": "rocket"},
	# ---- revolver
	"rev_quickdraw": {"name": "Quickdraw", "desc": "Revolver fires 20% faster.", "rarity": "common", "max": 3, "abbr": "QD", "requires_weapon": "revolver"},
	"rev_splitcoin": {"name": "Split Coins", "desc": "Coin ricochets split and also hit the next-nearest enemy.", "rarity": "epic", "max": 1, "abbr": "SC", "requires_weapon": "revolver"},
	"rev_bankshot": {"name": "Bankshot", "desc": "Sharpshooter beams bounce +2 more times and deal +25% damage.", "rarity": "rare", "max": 2, "abbr": "BK", "requires_weapon": "revolver"},
	# 1.8.0 major revolver cards
	"rev_deadeye": {"name": "Deadeye", "desc": "Revolver headshots deal +100% damage and give back a coin.", "rarity": "epic", "max": 1, "abbr": "DE", "requires_weapon": "revolver"},
	"rev_marked": {"name": "Marked for Death", "desc": "Coin ricochets MARK their target for 4 s: marked enemies take +40% damage from every weapon.", "rarity": "epic", "max": 1, "abbr": "MD", "requires_weapon": "revolver"},
	"rev_twin": {"name": "Akimbo", "desc": "A second revolver: every shot also fires a twin bullet for 60% damage.", "rarity": "rare", "max": 1, "abbr": "AK", "requires_weapon": "revolver"},
	# ---- shotgun
	"sg_ricochet": {"name": "Ricochet Pellets", "desc": "Pellets that hit walls bounce once for half damage.", "rarity": "rare", "max": 1, "abbr": "RP", "requires_weapon": "shotgun"},
	"sg_bigcore": {"name": "Overloaded Core", "desc": "Cores and sawblades +30% damage, cores +20% blast radius.", "rarity": "common", "max": 3, "abbr": "OC", "requires_weapon": "shotgun"},
	"sg_choke": {"name": "Slug Choke", "desc": "Shotgun spread -35%, pellet damage +15%.", "rarity": "common", "max": 1, "abbr": "CH", "requires_weapon": "shotgun"},
	# 1.8.0 major shotgun cards
	"sg_dragon": {"name": "Dragon's Breath", "desc": "Shotgun blasts set enemies ablaze: +60% of the blast as burn over 1.5 s.", "rarity": "epic", "max": 1, "abbr": "DB", "requires_weapon": "shotgun"},
	"sg_double": {"name": "Double Barrel", "desc": "Every shotgun blast is followed by a second one (65% pellets) a moment later.", "rarity": "epic", "max": 1, "abbr": "2B", "requires_weapon": "shotgun"},
	"sg_kickback": {"name": "Kickback", "desc": "Shotgun blasts shove you backward (hard in mid-air) and point-blank hits (under 5 m) deal +50%.", "rarity": "rare", "max": 1, "abbr": "KB", "requires_weapon": "shotgun"},
	# ---- minigun
	"mg_rounds": {"name": "Armor-Piercing Rounds", "desc": "Minigun bullets deal +25% damage.", "rarity": "common", "max": 3, "abbr": "AP", "requires_weapon": "minigun"},
	"mg_barrels": {"name": "Greased Barrels", "desc": "Minigun spins up 35% faster and fires 10% faster.", "rarity": "rare", "max": 2, "abbr": "GB", "requires_weapon": "minigun"},
	# 1.6.0 major minigun cards
	"mg_shredder": {"name": "Shredder", "desc": "Minigun hits SHRED: each hit makes the target take +3% damage from everything (up to +45%, fades 2 s after you stop).", "rarity": "epic", "max": 1, "abbr": "SH", "requires_weapon": "minigun"},
	"mg_explosive": {"name": "Explosive Tips", "desc": "Every 6th minigun bullet explodes on impact (every 3rd at 2 stacks).", "rarity": "epic", "max": 2, "abbr": "ET", "requires_weapon": "minigun"},
	"mg_fever": {"name": "Barrel Fever", "desc": "Sustained fire ramps minigun damage up to +40% per stack within 1 s, and the spread no longer grows.", "rarity": "rare", "max": 2, "abbr": "BF", "requires_weapon": "minigun"},
	"mg_juggernaut": {"name": "Juggernaut", "desc": "While the minigun is firing you take 35% less damage.", "rarity": "epic", "max": 1, "abbr": "JG", "requires_weapon": "minigun"},
	"mg_storm": {"name": "Lead Storm", "desc": "Minigun fires a second barrel: +1 bullet per shot (half damage, slightly wider).", "rarity": "epic", "max": 1, "abbr": "LS", "requires_weapon": "minigun"},
	# ---- railcannon
	"rc_capacitor": {"name": "Capacitor Bank", "desc": "Railcannon recharges 25% faster.", "rarity": "rare", "max": 2, "abbr": "CP", "requires_weapon": "railcannon"},
	"rc_shrapnel": {"name": "Rail Shrapnel", "desc": "Where the rail beam ends, it explodes.", "rarity": "epic", "max": 1, "abbr": "RS", "requires_weapon": "railcannon"},
	# 1.8.0 major railcannon cards
	"rc_overcharge": {"name": "Overcharge", "desc": "Rail damage +40%; every enemy it pierces adds +25% to the next one.", "rarity": "epic", "max": 2, "abbr": "OV", "requires_weapon": "railcannon"},
	"rc_refund": {"name": "Feedback Loop", "desc": "Each rail kill refunds 35% of the recharge.", "rarity": "epic", "max": 1, "abbr": "FL", "requires_weapon": "railcannon"},
	"rc_aftershock": {"name": "Aftershock", "desc": "The rail's path stays electrified for 2.5 s, zapping anything that crosses it.", "rarity": "rare", "max": 1, "abbr": "AS", "requires_weapon": "railcannon"},
	# ---- rocket launcher
	"rk_payload": {"name": "Bigger Payload", "desc": "Rockets and cannonballs +30% damage, +15% blast radius.", "rarity": "common", "max": 3, "abbr": "PL", "requires_weapon": "rocket"},
	"rk_autoloader": {"name": "Autoloader", "desc": "Rocket launcher fires 30% faster.", "rarity": "rare", "max": 2, "abbr": "AL", "requires_weapon": "rocket"},
	"rk_cryo": {"name": "Cryo Tank", "desc": "Rocket freeze meter drains 40% slower.", "rarity": "common", "max": 1, "abbr": "CT", "requires_weapon": "rocket"},
}

## 1.8.0: weapon id a damage source belongs to ("" = not a weapon).
static func weapon_of(source: String) -> String:
	if source in ["revolver", "coin", "sharpshooter"]:
		return "revolver"
	if source in ["shotgun", "core", "saw", "sawblade"]:
		return "shotgun"
	if source.begins_with("minigun"):
		return "minigun"
	if source in ["rail", "railcannon", "tesla"]:
		return "railcannon"
	if source in ["rocket", "cannonball"]:
		return "rocket"
	return ""

static var _swap_time := -99.0
static var _last_hit_weapon := ""

static func note_swap() -> void:
	_swap_time = Time.get_ticks_msec() / 1000.0

## Extra damage multiplier for a LOCAL player hit (Marked, Quickswap, Combo Breaker, Full Armory).
## 1.8.0 Full Armory: unlocked weapons of the local player (0 without the card).
static func armory_count() -> int:
	if Run.stacks("armory") <= 0 or Game.player == null or Game.player.weapons == null:
		return 0
	var n := 0
	for w in Game.player.weapons.WEAPON_IDS:
		if Game.player.weapons.is_unlocked(w):
			n += 1
	return n

static func hit_mult(e: Node, info: Dictionary) -> float:
	var m := 1.0
	if e != null and e.get("mark_t") != null and float(e.mark_t) > 0.0:
		m *= 1.4
	var wid := weapon_of(str(info.get("source", "")))
	if wid == "":
		return m
	var qs := Run.stacks("quickswap")
	if qs > 0 and Time.get_ticks_msec() / 1000.0 - _swap_time < 2.5:
		m *= 1.0 + 0.15 * qs
	if Run.stacks("combo") > 0:
		if _last_hit_weapon != "" and wid != _last_hit_weapon:
			m *= 1.35
		_last_hit_weapon = wid
	if Run.stacks("armory") > 0:
		m *= 1.0 + 0.05 * armory_count()
	return m

## Stacks owned of a weapon card (0 when Run isn't available).
static func lv(id: String) -> int:
	return Run.stacks(id) if Run != null else 0

## Called by Upgrades.apply after Run.add_upgrade(id). Everything is read live via lv(),
## so there is nothing to mutate here except immediate feedback.
static func apply(id: String, player: Node) -> bool:
	if not DEFS.has(id):
		return false
	if id.begins_with("var_") and player != null and player.weapons != null:
		var parts := id.split("_")
		var wid := parts[1]
		var idx := int(parts[2])
		var i: int = player.weapons.WEAPON_IDS.find(wid)
		if i >= 0:
			Events.hud_message.emit("%s UNLOCKED\nPRESS %d TO CYCLE VARIANTS" % [DEFS[id]["name"].to_upper(), i + 1], 2.5)
	return true
