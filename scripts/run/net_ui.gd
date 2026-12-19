class_name NetUi
## Menus/overlays in LAN co-op must never pause the shared world. Offline they pause the tree as before;
## online they only stop the local player's weapons/arms (so clicking UI doesn't shoot) and free the mouse.

static var _locks := 0
static var _hold := false   # 1.1: after the last UI closes, inputs stay locked until fire/alt-fire are released

## 1.1: is player input locked right now (a blocking UI is open, or the click that closed it is still held)?
static func locked() -> bool:
	if _locks > 0:
		return true
	if _hold:
		if Input.is_action_pressed("fire") or Input.is_action_pressed("alt_fire") or Input.is_action_pressed("punch"):
			return true
		_hold = false
	return false

## on = a blocking UI opened, off = it closed.
static func block(tree: SceneTree, on: bool) -> void:
	_locks = maxi(0, _locks + (1 if on else -1))
	if _locks == 0:
		_hold = true
	if not Net.in_game:
		tree.paused = _locks > 0   # 1.1: stacked UIs (shop -> extra upgrade) keep the game paused until the last closes
		return
	var p: Node = Game.player
	if p == null or not is_instance_valid(p):
		return
	for n in [p.get("weapons"), p.get("arms")]:
		if n != null and is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_DISABLED if _locks > 0 else Node.PROCESS_MODE_INHERIT

static func reset() -> void:
	_locks = 0
	_hold = false
