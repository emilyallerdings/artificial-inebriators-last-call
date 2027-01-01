extends Node
## Who plays together: the table of eight seats, the connection, and starting and ending matches on every machine at once.
## Offline is the same thing with nobody else there. The host owns the table; the others ask. During a match src/arena/arena.gd
## does the talking.

signal changed ## The table, the rules or who is here.
signal entered ## Now sitting at a table (own or somebody else's).
signal match_starting ## Load the match in Game.seats and Game.rules, then call loaded().
signal match_ready ## Everybody has loaded: the countdown begins.
signal match_ended ## Back to the table.
signal closed(text: String) ## The connection is gone; alone again.
signal said(text: String) ## One line worth showing.

enum Link { ALONE, LAN, STEAM }

const GAME := "artificial-inebriators-last-call"
const PROTOCOL := 3 ## Raise when messages change in a way older builds don't understand.
const PORT := 24570
const PLACES := 8
const PER_MACHINE := 4
const ANSWER_TIME := 15.0
const LOAD_TIME := 90.0

var link := Link.ALONE
var seats: Array[Dictionary] = [] ## Always eight; empty ones have kind EMPTY.
var rules := {}
var playing := false ## From the start of loading until everybody is back at the table.
var fighting := false ## Everybody has loaded.
var watching := false ## The person at this table gave their seat to a computer player and only looks on.
var busy := "" ## Connecting: what is happening right now.
var steam := SteamLink.new()
var my_devices: Array[int] = [Pad.KBM] ## Who sits down from this machine when joining.

var _match_seats: Array[int] = [] ## Seat in the match -> seat at the table (host).
var _waiting_in: Array[int] = [] ## Joined during a match: let in when it ends (host).
var _hello := {} ## peer -> seconds left to say what game it is (host).
var _loading := {} ## Peers that still load (host).
var _load_left := 0.0
var _answer_left := 0.0
var _bind := "*"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(steam)
	steam.hosting.connect(_steam_hosting)
	steam.joined.connect(_steam_joined)
	steam.failed.connect(func(t: String) -> void: _drop(t))
	var mp := multiplayer as SceneMultiplayer
	mp.auth_callback = _auth
	mp.auth_timeout = 0.0
	mp.peer_authenticating.connect(_authenticating)
	mp.peer_authentication_failed.connect(func(id: int) -> void:
		_hello.erase(id)
		_waiting_in.erase(id))
	mp.peer_connected.connect(_came)
	mp.peer_disconnected.connect(_went)
	mp.connected_to_server.connect(_in)
	mp.connection_failed.connect(func() -> void: _drop("Couldn't reach the host."))
	mp.server_disconnected.connect(func() -> void: _drop("The host has left, so the table is closed."))
	if Game.args.has("local"):
		_bind = "127.0.0.1"
	rules = Game.rules.duplicate()
	clear_table()


static func version() -> String:
	if Game.args.has("fake_version"): # tools/check/net.sh build
		return Game.args.fake_version
	return "%s-%d-%d" % [ProjectSettings.get_setting("application/config/version", "0"), UpdateConfig.build_number(), PROTOCOL]


static func version_text(yours: String, theirs: String) -> String:
	return "You have different builds of the game (yours %s, theirs %s). Update both and try again." % [yours.left(24), theirs.left(24)]


func is_host() -> bool:
	return link == Link.ALONE or multiplayer.is_server()


func alone() -> bool:
	return link == Link.ALONE


func me() -> int:
	return multiplayer.get_unique_id()


func my_name() -> String:
	var n: String = str(Game.settings.name).strip_edges()
	if n == "":
		n = steam.my_name
	return n.left(18) if n != "" else "Player"


func machines() -> int:
	return 1 + (multiplayer.get_peers().size() if not alone() else 0)


# --- Opening, joining, leaving ---------------------------------------------------------------------------------------

## A table on this PC only.
func open_alone() -> void:
	leave()
	entered.emit()


func open_lan() -> bool:
	leave()
	var p := ENetMultiplayerPeer.new()
	p.set_bind_ip(_bind)
	var err := p.create_server(int(Game.args.get("port", PORT)), PLACES)
	if err != OK:
		closed.emit("Couldn't open port %d. Is another copy of the game hosting?" % PORT)
		return false
	multiplayer.multiplayer_peer = p
	link = Link.LAN
	entered.emit()
	changed.emit()
	return true


func open_steam() -> void:
	leave()
	steam.start()
	if not steam.on:
		closed.emit(steam.why)
		return
	_busy("Opening a table on Steam...")
	steam.host_lobby(PLACES)


func _steam_hosting(_lobby: int) -> void:
	var p := steam.peer()
	var err: int = p.call("create_host", 0)
	if err != OK:
		_drop("Steam couldn't open a connection (code %d)." % err)
		return
	multiplayer.multiplayer_peer = p
	link = Link.STEAM
	_busy("")
	_advertise()
	entered.emit()
	changed.emit()


func join_address(where: String) -> void:
	leave()
	var host := where.strip_edges()
	var port := PORT
	if host.count(":") == 1:
		port = int(host.get_slice(":", 1))
		host = host.get_slice(":", 0)
	if host == "" or port < 1 or port > 65535:
		closed.emit("Type the host's address, like 192.168.1.20")
		return
	var p := ENetMultiplayerPeer.new()
	if p.create_client(host, port) != OK:
		closed.emit("That address doesn't work.")
		return
	multiplayer.multiplayer_peer = p
	link = Link.LAN
	_busy("Joining %s..." % host)


func join_lobby(id: int) -> void:
	leave()
	steam.start()
	if not steam.on:
		closed.emit(steam.why)
		return
	_busy("Joining through Steam...")
	steam.join(id)


func _steam_joined(_lobby: int, owner_id: int) -> void:
	var p := steam.peer()
	var err: int = p.call("create_client", owner_id, 0)
	if err != OK:
		_drop("Steam couldn't reach the host (code %d)." % err)
		return
	multiplayer.multiplayer_peer = p
	link = Link.STEAM


## Leaves quietly and sits alone again.
func leave() -> void:
	steam.leave()
	var p := multiplayer.multiplayer_peer
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if p and not p is OfflineMultiplayerPeer:
		p.close()
	link = Link.ALONE
	playing = false
	fighting = false
	_hello.clear()
	_loading.clear()
	_waiting_in.clear()
	_busy("")
	for i in PLACES:
		if seats[i].kind == Game.Kind.HUMAN and seats[i].peer != 1:
			seats[i] = _nobody()


func _drop(text: String) -> void:
	var was := busy != "" or link != Link.ALONE
	leave()
	if was:
		clear_table()
		closed.emit(text)


func _busy(text: String) -> void:
	busy = text
	_answer_left = ANSWER_TIME
	changed.emit()


func _process(dt: float) -> void:
	if busy != "" and not waiting():
		_answer_left -= dt
		if _answer_left <= 0.0:
			_drop("No answer from the host.")
	for id: int in _hello.keys():
		_hello[id] -= dt
		if _hello[id] <= 0.0:
			_hello.erase(id)
			multiplayer.disconnect_peer(id)
	if playing and not fighting and is_host():
		_load_left -= dt
		if _load_left <= 0.0:
			for id: int in _loading.keys():
				if id != 1:
					multiplayer.disconnect_peer(id)
			_load_left = LOAD_TIME


# --- At the door: the same game and build? ---------------------------------------------------------------------------
# Runs before a machine counts as connected, so a stranger or another build never sees a game message.

func _authenticating(id: int) -> void:
	var mp := multiplayer as SceneMultiplayer
	if mp.is_server():
		_hello[id] = 10.0
	else:
		mp.send_auth(id, var_to_bytes({"game": GAME, "version": version(), "people": my_devices.size()}))
		mp.complete_auth(id)


func _auth(id: int, data: PackedByteArray) -> void:
	var mp := multiplayer as SceneMultiplayer
	var d: Variant = bytes_to_var(data) if data.size() < 2000 else null
	if not d is Dictionary:
		return
	if not mp.is_server():
		if d.has("no"):
			_drop(str(d.no).left(200))
		elif d.has("wait"):
			_busy("They are in the middle of a match. You join when it ends.")
			_answer_left = INF
		return
	if not _hello.has(id):
		return
	_hello.erase(id)
	var no := ""
	if d.get("game") != GAME:
		no = "That is a different game."
	elif d.get("version") != version():
		no = version_text(str(d.get("version", "?")), version())
	elif _people() >= PLACES:
		no = "That table is full."
	if no != "":
		mp.send_auth(id, var_to_bytes({"no": no}))
		await get_tree().create_timer(1.0).timeout
		if id in mp.get_authenticating_peers():
			mp.disconnect_peer(id)
	elif playing:
		_waiting_in.append(id)
		mp.send_auth(id, var_to_bytes({"wait": true}))
	else:
		mp.complete_auth(id)


func waiting() -> bool:
	return is_inf(_answer_left)


func _people() -> int:
	return seats.filter(func(s: Dictionary) -> bool: return s.kind == Game.Kind.HUMAN).size()


func _in() -> void:
	_patience(1)
	_busy("")
	clear_table()
	entered.emit()
	for d in my_devices:
		sit(d)


## A machine that is busy loading isn't gone.
func _patience(id: int) -> void:
	var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if p and p.get_peer(id):
		p.get_peer(id).set_timeout(0, 12000, 25000)


func _came(id: int) -> void:
	if multiplayer.is_server():
		_patience(id)
		_table.rpc_id(id, seats, rules)
		Sfx.ui("ui_confirm")


func _went(id: int) -> void:
	_waiting_in.erase(id)
	if not multiplayer.is_server():
		return
	var names := []
	for i in PLACES:
		if seats[i].kind == Game.Kind.HUMAN and seats[i].peer == id:
			names.append(seats[i].name)
			seats[i] = _nobody()
	if playing:
		for i in Game.seats.size():
			if Game.seats[i].kind == Game.Kind.HUMAN and Game.seats[i].peer == id:
				_replace.rpc(i)
	if _loading.erase(id):
		_check_loaded()
	if not names.is_empty():
		tell_all.rpc("%s left%s" % [" and ".join(names), ". A bot takes over." if playing else "."])
	_send_table()


@rpc("authority", "call_local", "reliable")
func tell_all(text: String) -> void:
	said.emit(text)


# --- The table -------------------------------------------------------------------------------------------------------

func _nobody() -> Dictionary:
	return Game.seat(Game.Kind.EMPTY)


func clear_table() -> void:
	watching = false
	seats.clear()
	for i in PLACES:
		seats.append(_nobody())


func seat_of(device: int, peer := 0) -> int:
	for i in PLACES:
		if seats[i].kind == Game.Kind.HUMAN and seats[i].device == device and seats[i].peer == (peer if peer > 0 else me()):
			return i
	return -1


func mine(i: int) -> bool:
	return seats[i].kind == Game.Kind.HUMAN and seats[i].peer == me()


## May this machine change this seat?
func may(i: int) -> bool:
	return mine(i) or (is_host() and seats[i].kind != Game.Kind.HUMAN)


## Someone at this machine sits down with this device.
func sit(device: int, fighter := "random") -> void:
	_to_host("sit", device, fighter)


func stand_up(i: int) -> void:
	_to_host("stand", i)


func choose(i: int, fighter: String) -> void:
	_to_host("fighter", i, fighter)


## Done choosing, or not any more. Nobody is ready without having picked somebody, and whoever is ready keeps their fighter.
func set_ready(i: int, on: bool) -> void:
	_to_host("ready", i, on)


## Which of a fighter's two sets of moves they use (see Game.KITS).
func set_kit(i: int, kit: int) -> void:
	_to_host("kit", i, kit)


func set_team(i: int, team: int) -> void:
	_to_host("team", i, team)


func set_level(i: int, level: int) -> void:
	if is_host():
		seats[i].level = posmod(level, Game.LEVELS.size())
		_send_table()


func add_bot(i: int, fighter := "random", level := Game.USUAL_LEVEL) -> void:
	if is_host() and seats[i].kind == Game.Kind.EMPTY:
		seats[i] = Game.seat(Game.Kind.BOT, fighter, {"level": level, "team": _smaller_team()})
		_send_table()


## Host: a computer player takes over somebody's seat at this machine, with the same fighter.
func make_cpu(i: int) -> void:
	if is_host() and not playing and mine(i):
		seats[i] = Game.seat(Game.Kind.BOT, seats[i].fighter, {"level": Game.USUAL_LEVEL, "kit": seats[i].kit, "team": seats[i].team})
		watching = true
		_send_table()


## Host: and the other way round.
func make_player(i: int, device: int) -> void:
	if not is_host() or playing or seats[i].kind != Game.Kind.BOT or seat_of(device) >= 0 or _here(me()) >= PER_MACHINE:
		return
	seats[i] = Game.seat(Game.Kind.HUMAN, seats[i].fighter, {"peer": me(), "device": device, "kit": seats[i].kit, "name": _called(me(), my_name()), "team": seats[i].team})
	watching = false
	_send_table()


func set_rule(key: String, value: Variant) -> void:
	if is_host():
		rules[key] = value
		_send_table()


func _smaller_team() -> int:
	var n := [0, 0]
	for s in seats:
		if s.kind != Game.Kind.EMPTY:
			n[s.team] += 1
	return 0 if n[0] <= n[1] else 1


func _to_host(what: String, a: Variant, b: Variant = null) -> void:
	if is_host():
		_do(1, what, a, b, my_name())
	else:
		_ask.rpc_id(1, what, a, b, my_name())


@rpc("any_peer", "call_remote", "reliable")
func _ask(what: String, a: Variant, b: Variant, who: String) -> void:
	if multiplayer.is_server():
		_do(multiplayer.get_remote_sender_id(), what, a, b, who)


## How many people play at one machine.
func _here(peer: int) -> int:
	return seats.filter(func(s: Dictionary) -> bool: return s.kind == Game.Kind.HUMAN and s.peer == peer).size()


## The name on the seat of the next person at a machine.
func _called(peer: int, who: String) -> String:
	var clean := who.strip_edges().left(18).strip_escapes()
	if clean == "":
		clean = "Player"
	var here := _here(peer)
	if here > 0 or (peer == 1 and alone() and clean == "Player"):
		clean = "%s %d" % [clean.left(15), here + 1]
	return clean


func _do(peer: int, what: String, a: Variant, b: Variant, who: String) -> void:
	if not a is int or playing:
		return
	if what == "sit":
		if a < Pad.KBM or a > 15 or seat_of(a, peer) >= 0:
			return
		if _here(peer) >= PER_MACHINE:
			return
		# The first free chair, or else a bot's.
		var at := -1
		for i in PLACES:
			if seats[i].kind == Game.Kind.EMPTY and at < 0:
				at = i
		for i in range(PLACES - 1, -1, -1):
			if at < 0 and seats[i].kind == Game.Kind.BOT:
				at = i
		if at < 0:
			return
		seats[at] = Game.seat(Game.Kind.HUMAN, _known(b), {"peer": peer, "device": a, "name": _called(peer, who), "team": _smaller_team()})
		if peer == 1:
			watching = false
	else:
		if a < 0 or a >= PLACES:
			return
		var s := seats[a]
		var allowed: bool = s.peer == peer if s.kind == Game.Kind.HUMAN else peer == 1
		match what:
			"stand":
				if not allowed and peer != 1:
					return
				if s.kind == Game.Kind.HUMAN and s.peer != 1 and s.peer != peer:
					# The host asks somebody to leave: the whole machine goes.
					multiplayer.disconnect_peer(s.peer)
					return
				seats[a] = _nobody()
			"fighter":
				if not allowed or s.kind == Game.Kind.EMPTY:
					return
				if s.ready:
					return
				s.fighter = _known(b)
				s.picked = true
			"ready":
				if not allowed or s.kind != Game.Kind.HUMAN or not b is bool or (b and not s.picked):
					return
				s.ready = b
			"kit":
				if not allowed or not b is int or s.ready:
					return
				s.kit = clampi(b, 0, 1) if Game.KITS.has(s.fighter) else 0
			"team":
				if not (allowed or peer == 1) or not b is int:
					return
				s.team = clampi(b, 0, 1)
	_send_table()


func _known(id: Variant) -> String:
	return id if id is String and id in Game.fighters() else "random"


func _send_table() -> void:
	if is_host():
		if not alone():
			_table.rpc(seats, rules)
			_advertise()
		changed.emit()


@rpc("authority", "call_remote", "reliable")
func _table(seats_: Array, rules_: Dictionary) -> void:
	if seats_.size() != PLACES:
		return
	seats.assign(seats_)
	rules = rules_
	changed.emit()


func _advertise() -> void:
	if link == Link.STEAM and is_host():
		steam.tell({"game": GAME, "version": version(), "state": "match" if playing else "table", "people": _people()})


# --- Matches ---------------------------------------------------------------------------------------------------------

## Why the match can't start, or "".
func problem() -> String:
	var here := seats.filter(func(s: Dictionary) -> bool: return s.kind != Game.Kind.EMPTY)
	if here.size() < 2:
		return "Add at least one more fighter."
	if rules.mode == Game.Mode.TEAMS and here.all(func(s: Dictionary) -> bool: return s.team == here[0].team):
		return "Everybody is on the same team."
	return ""


## The seats of the people who aren't ready yet. The table waits for them (LobbyScreen); a rematch doesn't ask.
func unready() -> Array[int]:
	var out: Array[int] = []
	for i in PLACES:
		if seats[i].kind == Game.Kind.HUMAN and not seats[i].ready:
			out.append(i)
	return out


func start_match() -> void:
	if not is_host() or playing or problem() != "":
		return
	Game.seats.clear()
	_match_seats.clear()
	for i in PLACES:
		if seats[i].kind != Game.Kind.EMPTY:
			Game.seats.append(seats[i].duplicate())
			_match_seats.append(i)
	Game.rules = rules.duplicate()
	Game.rules.draw = randi() # Who starts where, the same on every machine.
	Game.resolve_random()
	for s in Game.seats:
		if Game.def(s.fighter) == null: # A script that doesn't load must not take the match down.
			s.fighter = "jotaro"
	playing = true
	fighting = false
	_load_left = LOAD_TIME
	_loading = {1: true}
	if not alone():
		for id in multiplayer.get_peers():
			_loading[id] = true
		_load.rpc(Game.seats, Game.rules)
	_advertise()
	match_starting.emit()


@rpc("authority", "call_remote", "reliable")
func _load(seats_: Array, rules_: Dictionary) -> void:
	Game.seats.assign(seats_)
	Game.rules = rules_
	playing = true
	fighting = false
	match_starting.emit()


## This machine has the match on screen.
func loaded() -> void:
	if is_host():
		_loading.erase(1)
		_check_loaded()
	else:
		_have_loaded.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _have_loaded() -> void:
	if multiplayer.is_server() and _loading.erase(multiplayer.get_remote_sender_id()):
		_check_loaded()


func _check_loaded() -> void:
	if playing and not fighting and _loading.is_empty():
		if alone():
			_go()
		else:
			_go.rpc()


@rpc("authority", "call_local", "reliable")
func _go() -> void:
	fighting = true
	match_ready.emit()


@rpc("authority", "call_local", "reliable")
func _replace(i: int) -> void:
	if i < 0 or i >= Game.seats.size():
		return
	if Arena.current:
		Arena.current.take_over(i)
	else:
		Game.seats[i].merge({"kind": Game.Kind.BOT, "peer": 1, "level": Game.USUAL_LEVEL}, true)


## Host: everybody back to the table.
func end_match() -> void:
	if not is_host() or not playing:
		return
	for s in seats: # Everybody gets ready anew, still on the fighter they had.
		s.ready = false
	if not alone():
		_end.rpc()
		_send_table()
	_end()
	for id in _waiting_in:
		if id in (multiplayer as SceneMultiplayer).get_authenticating_peers():
			(multiplayer as SceneMultiplayer).complete_auth(id)
	_waiting_in.clear()
	_advertise()


@rpc("authority", "call_remote", "reliable")
func _end() -> void:
	playing = false
	fighting = false
	match_ended.emit()


## Host: the same people and rules once more, unless somebody is waiting to sit down.
func again() -> void:
	var somebody := not _waiting_in.is_empty()
	end_match()
	if not somebody:
		start_match()
