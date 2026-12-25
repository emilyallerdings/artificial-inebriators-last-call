extends RefCounted
## A tiny web server on this computer that answers like GitHub's releases API and its download host, for the
## updater's tests. Runs on its own thread. "/dl/…" plays the separate download host.

var port: int = 0
## Token that is accepted ("" = anyone may read).
var token: String = ""
var releases: Array = []
## asset id -> bytes
var assets: Dictionary[int, PackedByteArray] = {}
var ranges_supported: bool = true
## Cut the connection after this many body bytes, this many times.
var cut_after: int = -1
var cuts_left: int = 0
## Every request: {path, auth, range}.
var log: Array[Dictionary] = []
## Body bytes sent from the download host.
var sent: int = 0
## Where the API sends a download instead ("" = here).
var redirect_to: String = ""

var _server := TCPServer.new()
var _thread := Thread.new()
var _stop: bool = false


func start() -> void:
	_server.listen(0, "127.0.0.1")
	port = _server.get_local_port()
	_thread.start(_run)


func stop() -> void:
	_stop = true
	_thread.wait_to_finish()
	_server.stop()


func url() -> String:
	return "http://127.0.0.1:%d" % port


## Publishes a build made of these files ({name: bytes}); manifest.json is added. Returns the manifest's data.
func add_build(number: int, files: Dictionary[String, PackedByteArray], work_dir: String) -> Dictionary:
	var rows: Array = []
	var listed: Array = []
	for n: String in files:
		var path := work_dir.path_join("src-%d-%s" % [number, n])
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(files[n])
		f.close()
		rows.append({"path": n, "asset": n, "size": files[n].size(), "sha256": UpdateFiles.sha256_of(path), "segments": UpdateManifest.segments_for(path)})
		listed.append(_asset(n, files[n]))
	var data := {"format": 1, "game": UpdateManifest.GAME, "build": number, "commit": "abc", "files": rows}
	listed.append(_asset(UpdateManifest.ASSET_NAME, JSON.stringify(data).to_utf8_buffer()))
	releases.push_front({"tag_name": "build-%d" % number, "draft": false, "assets": listed})
	return data


func _asset(n: String, bytes: PackedByteArray) -> Dictionary:
	var id := 100 + assets.size()
	assets[id] = bytes
	return {"id": id, "name": n, "state": "uploaded", "size": bytes.size()}


func asset_id(n: String) -> int:
	for a: Dictionary in releases[0]["assets"]:
		if a["name"] == n:
			return a["id"]
	return -1


func _run() -> void:
	while not _stop:
		if not _server.is_connection_available():
			OS.delay_msec(2)
			continue
		var c := _server.take_connection()
		c.set_no_delay(true)
		_serve(c)
		c.disconnect_from_host()


## One connection, until the other side closes it or asks for something from another "host".
func _serve(c: StreamPeerTCP) -> void:
	while not _stop:
		var text := ""
		var idle := 0
		while not text.ends_with("\r\n\r\n"):
			c.poll()
			if c.get_status() != StreamPeerTCP.STATUS_CONNECTED or _stop or _server.is_connection_available():
				return
			if c.get_available_bytes() == 0:
				idle += 1
				if idle > 3000:
					return
				OS.delay_msec(1)
				continue
			text += c.get_string(1)
		var lines := text.split("\r\n")
		var path := lines[0].get_slice(" ", 1)
		var auth := ""
		var span := ""
		for l: String in lines:
			if l.to_lower().begins_with("authorization: "):
				auth = l.substr(15)
			elif l.to_lower().begins_with("range: bytes="):
				span = l.substr(13)
		log.append({"path": path, "auth": auth, "range": span})
		if not _answer(c, path, auth, span):
			return


func _answer(c: StreamPeerTCP, path: String, auth: String, span: String) -> bool:
	if path.begins_with("/dl/"):
		var body: PackedByteArray = assets[int(path.trim_prefix("/dl/"))]
		var from := 0
		var to := body.size() - 1
		var head := "HTTP/1.1 200 OK\r\n"
		if span != "" and ranges_supported:
			from = int(span.get_slice("-", 0))
			to = int(span.get_slice("-", 1))
			head = "HTTP/1.1 206 Partial Content\r\nContent-Range: bytes %d-%d/%d\r\n" % [from, to, body.size()]
		var part := body.slice(from, to + 1)
		c.put_data((head + "Content-Length: %d\r\n\r\n" % part.size()).to_utf8_buffer())
		if cuts_left > 0 and part.size() > cut_after:
			cuts_left -= 1
			c.put_data(part.slice(0, cut_after))
			sent += cut_after
			OS.delay_msec(50)
			return false
		c.put_data(part)
		sent += part.size()
		return true
	if token != "" and auth != "Bearer " + token:
		_text(c, "404 Not Found", "{}")
	elif path.contains("/releases/assets/"):
		var to_url := (redirect_to if redirect_to != "" else url()) + "/dl/" + path.get_file()
		c.put_data(("HTTP/1.1 302 Found\r\nLocation: %s\r\nContent-Length: 0\r\n\r\n" % to_url).to_utf8_buffer())
	else:
		_text(c, "200 OK", JSON.stringify(releases))
	return true


func _text(c: StreamPeerTCP, code: String, body: String) -> void:
	var b := body.to_utf8_buffer()
	c.put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\n\r\n" % [code, b.size()]).to_utf8_buffer())
	c.put_data(b)
