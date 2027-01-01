class_name SteamLink
extends Node
## Everything that talks to Steam. The library is looked up while running, so a PC without Steam (or without the library)
## simply has no Steam: on stays false, why says what is missing, and nothing else in the game notices.

signal hosting(lobby: int)
signal joined(lobby: int, owner_id: int)
signal failed(text: String)
signal invited(who: String, lobby: int)
signal asked_to_join(lobby: int) ## Accepted an invite, or pressed "Join game" in the friends list.
signal friends_found

const Boot := preload("res://src/net/steam_boot.gd")
const APP := 480 ## Spacewar, Valve's test game. Our lobbies carry our own name so they never mix with other people's.
const LOBBY_FRIENDS_ONLY := 1
const FRIENDS := 4
const ICE_OFF := 0
const ICE_ENABLE := 104

var on := false
var why := "Steam is not running."
var my_name := ""
var lobby := 0
var found := {} ## lobby -> {lobby, who, version, state, people}

var _s: Object
var _starting := false
var _joining := 0
var _who := {} ## lobby -> friend's name


static func wanted() -> bool:
	return (bool(Game.settings.steam) or Game.args.has("steam")) and not Game.args.has("nosteam")


func start() -> void:
	if on:
		return
	if not wanted():
		why = "Steam is switched off in the options. Playing on this network still works."
		return
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		why = "The Steam library is missing. LAN and offline play still work."
		return
	_s = Engine.get_singleton("Steam")
	if not _s.call("isSteamRunning"):
		why = "Steam is not running. Start it and try again."
		return
	if OS.has_feature("windows") and not Boot.from_steam():
		Boot.hands_off() # Also when it was not started twice.
	var r: Dictionary = _s.call("steamInitEx", APP, false)
	if int(r.get("status", 1)) != 0:
		why = "Steam didn't let the game in. (%s)" % str(r.get("verbal", "no reason given")).left(120)
		return
	on = true
	why = ""
	my_name = str(_s.call("getPersonaName"))
	# Valve's relays: no open ports needed, and nobody sees anybody's address.
	_s.call("setGlobalConfigValueInt32", ICE_ENABLE, ICE_OFF)
	_s.call("initRelayNetworkAccess")
	_s.connect("lobby_created", _created)
	_s.connect("lobby_joined", _entered)
	_s.connect("lobby_data_update", _data)
	_s.connect("lobby_invite", _invite)
	_s.connect("join_requested", func(id: int, _friend: int) -> void: asked_to_join.emit(id))
	var line := OS.get_cmdline_args()
	var i := line.find("+connect_lobby")
	if i >= 0 and i + 1 < line.size() and line[i + 1].is_valid_int():
		asked_to_join.emit.call_deferred(int(line[i + 1]))


func _process(_dt: float) -> void:
	if on:
		_s.call("run_callbacks")


func host_lobby(places: int) -> void:
	_starting = true
	_s.call("createLobby", LOBBY_FRIENDS_ONLY, places)


func _created(ok: int, id: int) -> void:
	if not _starting:
		if ok == 1:
			_s.call("leaveLobby", id)
		return
	_starting = false
	if ok != 1:
		failed.emit("Steam couldn't open a lobby (code %d)." % ok)
		return
	lobby = id
	hosting.emit(id)


## What friends see about this lobby before they join.
func tell(fields: Dictionary) -> void:
	if lobby != 0:
		for k: String in fields:
			_s.call("setLobbyData", lobby, k, str(fields[k]))


func join(id: int) -> void:
	leave()
	_joining = id
	_s.call("joinLobby", id)


func _entered(id: int, _permissions: int, _locked: bool, response: int) -> void:
	if id != _joining:
		return
	_joining = 0
	if response != 1:
		failed.emit({2: "That lobby is closed.", 3: "You can't join that lobby. Are you friends on Steam?", 4: "That lobby is full."}.get(response, "Steam couldn't join that lobby (code %d)." % response))
		return
	lobby = id
	var theirs := str(_s.call("getLobbyData", id, "game"))
	if theirs != Net.GAME:
		leave()
		failed.emit("That is a different game.")
		return
	var version := str(_s.call("getLobbyData", id, "version"))
	if version != Net.version():
		leave()
		failed.emit(Net.version_text(Net.version(), version))
		return
	joined.emit(id, int(_s.call("getLobbyOwner", id)))


func leave() -> void:
	_starting = false
	_joining = 0
	if lobby != 0 and on:
		_s.call("leaveLobby", lobby)
	lobby = 0


## The host passes messages on between friends (each is only connected to the host). The library has that switched off,
## and then the third and fourth PC would never see each other move.
func peer() -> MultiplayerPeer:
	var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	p.set("server_relay", true)
	p.call("set_server_relay", true)
	return p


# --- Friends ---------------------------------------------------------------------------------------------------------

## Asks Steam which friends are in one of our lobbies. The answers arrive bit by bit: friends_found.
func look_for_friends() -> void:
	if not on:
		return
	var now := {}
	for i: int in _s.call("getFriendCount", FRIENDS):
		var id: int = _s.call("getFriendByIndex", i, FRIENDS)
		var g: Dictionary = _s.call("getFriendGamePlayed", id)
		var l := int(str(g.get("lobby", 0))) if str(g.get("lobby", 0)).is_valid_int() else 0
		if l != 0 and l != lobby and int(g.get("id", 0)) == APP:
			now[l] = str(_s.call("getFriendPersonaName", id))
			_s.call("requestLobbyData", l)
	_who = now
	for l: int in found.keys():
		if not now.has(l):
			found.erase(l)
	friends_found.emit()


func _data(ok: int, id: int, _member: int) -> void:
	if ok != 1 or not _who.has(id) or str(_s.call("getLobbyData", id, "game")) != Net.GAME:
		return
	found[id] = {"lobby": id, "who": _who[id], "version": str(_s.call("getLobbyData", id, "version")), "state": str(_s.call("getLobbyData", id, "state")),
		"people": str(_s.call("getLobbyData", id, "people"))}
	friends_found.emit()


func _invite(from: int, id: int, app: int) -> void:
	if app & 0xffffff == APP:
		_who[id] = str(_s.call("getFriendPersonaName", from))
		invited.emit(_who[id], id)


## Friends who are online: [[steam id, name], ...]
func online_friends() -> Array:
	var out := []
	if on:
		for i: int in _s.call("getFriendCount", FRIENDS):
			var id: int = _s.call("getFriendByIndex", i, FRIENDS)
			if int(_s.call("getFriendPersonaState", id)) != 0:
				out.append([id, str(_s.call("getFriendPersonaName", id))])
		out.sort_custom(func(a: Array, b: Array) -> bool: return str(a[1]).naturalnocasecmp_to(b[1]) < 0)
	return out


func invite(friend: int) -> void:
	if lobby != 0:
		_s.call("inviteUserToLobby", lobby, friend)


func _exit_tree() -> void:
	if on:
		leave()
		_s.call("steamShutdown")
		on = false
