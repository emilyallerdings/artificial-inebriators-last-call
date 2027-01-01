extends Node
## Does Steam let the game in as app 480, and can a table be opened? Opens a friends-only lobby for a moment and leaves it.


func _ready() -> void:
	# In a window, started from outside Steam: must say true, true and how many controllers are switched on, or they stay dead (src/net/steam_boot.gd).
	print("STARTED TWICE ", OS.has_environment("LAST_CALL_SECOND_START"), ", Steam Input kept out ", OS.get_environment("EnableConfiguratorSupport") == "0", ", controllers ", Input.get_connected_joypads().size())
	Net.steam.start()
	await get_tree().create_timer(1.0).timeout
	print("CONTROLLERS with Steam ", Array(Input.get_connected_joypads()).map(func(d: int) -> String: return Input.get_joy_name(d)))
	print("STEAM ", "on" if Net.steam.on else "off: " + Net.steam.why)
	if not Net.steam.on:
		get_tree().quit()
		return
	Net.closed.connect(func(t: String) -> void: print("CLOSED ", t))
	Net.entered.connect(func() -> void: print("TABLE OPEN"))
	Net.open_steam()
	await get_tree().create_timer(6.0).timeout
	var s := Net.steam
	print("LOBBY ", "yes" if s.lobby != 0 else "no", ", connected ", Net.link == Net.Link.STEAM, ", host ", Net.is_host(), ", app ", s._s.call("getAppID"))
	if s.lobby != 0:
		print("DATA game=", s._s.call("getLobbyData", s.lobby, "game"), " version=", s._s.call("getLobbyData", s.lobby, "version"), " state=", s._s.call("getLobbyData", s.lobby, "state"))
	print("RELAY status ", s._s.call("getRelayNetworkStatus"), " (100 = ready)")
	print("RELAYED MESSAGES between friends: ", multiplayer.multiplayer_peer.is_server_relay_supported())
	s.look_for_friends()
	print("FRIENDS online: ", s.online_friends().size() > 0, ", at a table: ", s.found.size())
	Net.leave()
	print("LEFT, lobby gone: ", s.lobby == 0, ", offline again: ", multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()
