extends Node
## 0.9.0 DEDICATED SERVER (scenes/server.tscn). Started by the "Dedicated Server" export
## (feature tag dedicated_server) or by any build with:  REDLINE --headless -- --server
## Options (command line beats server.cfg next to the executable / in user://):
##   --port=24565  --name="REDLINE SERVER"  --difficulty=0..4
## The server hosts the lobby without a player of its own (Net.dedicated), shows up in the LAN server
## finder, starts the run 3 s after every connected player is READY, restarts the run 15 s after a
## game over, and goes back to the lobby when everybody has left. Logs go to stdout.

const CFG_NAMES := ["server.cfg"]
var _countdown := -1.0
var _restart_t := -1.0
var _log_t := 0.0
var cfg := {"name": "REDLINE SERVER", "port": Net.GAME_PORT, "difficulty": 2}

static func is_dedicated_launch() -> bool:
	return OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args() \
		or "--server" in OS.get_cmdline_args()

static func log_line(msg: String) -> void:
	print("[%s] %s" % [Time.get_time_string_from_system(), msg])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_cfg()
	Net.dedicated = true
	Engine.max_fps = 60
	if not Net.is_online():
		Net.port = int(cfg["port"])
		Run.difficulty = clampi(int(cfg["difficulty"]), 0, Run.DIFFICULTIES.size() - 1)
		var err := Net.host(str(cfg["name"]))
		if err != OK:
			log_line("could not open UDP port %d: %s" % [Net.port, error_string(err)])
			get_tree().quit(1)
			return
		log_line("REDLINE dedicated server %s on UDP %d (%s) - difficulty %s" % [Net.PROTOCOL_VERSION, Net.port,
			str(cfg["name"]), Run.difficulty_name(Run.difficulty)])
	else:
		log_line("back in the lobby")
	Net.peer_joined.connect(func(id): log_line("+ %s joined (%s)" % [Net.name_of(id), Net.peer_ip(id)]))
	Net.peer_left.connect(func(id): log_line("- player %d left" % id))

func _load_cfg() -> void:
	for path in [OS.get_executable_path().get_base_dir().path_join("server.cfg"), "user://server.cfg"]:
		var c := ConfigFile.new()
		if c.load(path) == OK:
			for k in cfg:
				cfg[k] = c.get_value("server", k, cfg[k])
			log_line("config: " + path)
			break
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		for k in cfg:
			if a.begins_with("--%s=" % k):
				cfg[k] = a.substr(k.length() + 3).trim_prefix("\"").trim_suffix("\"")

func _process(delta: float) -> void:
	if Net.in_game:
		return
	var n := Net.players.size()
	var all_ready := n > 0
	for id in Net.players:
		if not Net.players[id].get("ready", false):
			all_ready = false
	if all_ready:
		if _countdown < 0.0:
			_countdown = 3.0
			log_line("everyone is ready - starting in 3 s")
		_countdown -= delta
		if _countdown <= 0.0:
			_countdown = -1.0
			log_line("starting the run (%d players)" % n)
			Net.start_game({"difficulty": Run.difficulty})
	else:
		_countdown = -1.0
