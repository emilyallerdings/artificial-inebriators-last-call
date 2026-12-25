class_name UpdateHttp
extends RefCounted
## A plain blocking HTTPS GET for the updater's thread. It never follows a redirect by itself: the caller
## sees where it leads, so a sign-in is never passed on to another host.

const IDLE_TIMEOUT_MSEC := 15000


class Reply:
	extends RefCounted
	## 0 when nothing came back; `error` says why.
	var code: int = 0
	var headers: Dictionary[String, String] = {}
	var error: String = ""
	var body: PackedByteArray = []


## Set from the main thread to stop at once.
var cancelled: bool = false
## Testing only: http:// to this computer is allowed.
var allow_loopback: bool = false
var connect_timeout_msec: int = 8000
var _client: HTTPClient
var _origin: String = ""


## {scheme, host, port, path}, or {} if the address isn't one the updater may talk to.
func split_url(url: String) -> Dictionary:
	var scheme := "https" if url.begins_with("https://") else ("http" if url.begins_with("http://") else "")
	if scheme == "":
		return {}
	var rest := url.substr(scheme.length() + 3)
	var slash := rest.find("/")
	var authority := rest if slash < 0 else rest.left(slash)
	var host := authority.get_slice(":", 0)
	var port := 443 if scheme == "https" else 80
	if authority.contains(":"):
		if not authority.get_slice(":", 1).is_valid_int():
			return {}
		port = int(authority.get_slice(":", 1))
	if host == "" or authority.contains("@"):
		return {}
	if scheme == "http" and not (allow_loopback and host == "127.0.0.1"):
		return {}
	return {"scheme": scheme, "host": host.to_lower(), "port": port, "path": "/" if slash < 0 else rest.substr(slash)}


## GET. With a `sink` (Callable(chunk: PackedByteArray) -> bool) a 2xx body goes there piece by piece and a
## false stops the download; `accept` (Callable(reply: Reply) -> bool) looks at the headers first and can turn the
## body down. Other bodies, and all without a sink, come back in `body` (at most `max_body`).
func get_url(url: String, headers: PackedStringArray, sink: Callable = Callable(), accept: Callable = Callable(), max_body: int = 32 * 1024 * 1024) -> Reply:
	var r := Reply.new()
	var u := split_url(url)
	if u.is_empty():
		r.error = "refused address"
		return r
	if not _connect(u, r):
		return r
	var all := PackedStringArray(["User-Agent: game-updater"])
	all.append_array(headers)
	if _client.request(HTTPClient.METHOD_GET, String(u["path"]), all) != OK:
		return _fail(r, "couldn't send the request")
	var t := Time.get_ticks_msec()
	while _client.get_status() == HTTPClient.STATUS_REQUESTING:
		_client.poll()
		if cancelled or Time.get_ticks_msec() - t > IDLE_TIMEOUT_MSEC:
			return _fail(r, "cancelled" if cancelled else "no answer")
		OS.delay_msec(2)
	if not _client.has_response():
		return _fail(r, "connection lost")
	r.code = _client.get_response_code()
	var got := _client.get_response_headers_as_dictionary()
	for k: Variant in got:
		r.headers[str(k).to_lower()] = str(got[k])
	var length := _client.get_response_body_length()
	var received := 0
	var streaming := sink.is_valid() and r.code >= 200 and r.code < 300
	if streaming and accept.is_valid() and not accept.call(r):
		return _fail(r, "unexpected answer")
	t = Time.get_ticks_msec()
	while _client.get_status() == HTTPClient.STATUS_BODY:
		_client.poll()
		if cancelled:
			return _fail(r, "cancelled")
		if _client.get_status() != HTTPClient.STATUS_BODY:
			break
		var chunk := _client.read_response_body_chunk()
		if chunk.is_empty():
			if Time.get_ticks_msec() - t > IDLE_TIMEOUT_MSEC:
				return _fail(r, "download stalled")
			OS.delay_msec(2)
			continue
		t = Time.get_ticks_msec()
		received += chunk.size()
		if streaming:
			if not sink.call(chunk):
				return _fail(r, "stopped")
		elif received > max_body:
			return _fail(r, "answer too long")
		else:
			r.body.append_array(chunk)
	if length >= 0 and received < length:
		return _fail(r, "connection lost")
	if _client.get_status() != HTTPClient.STATUS_CONNECTED:
		close()
	return r


func close() -> void:
	if _client != null:
		_client.close()
	_client = null
	_origin = ""


func _fail(r: Reply, why: String) -> Reply:
	r.error = why
	close()
	return r


func _connect(u: Dictionary, r: Reply) -> bool:
	var origin := "%s://%s:%d" % [u["scheme"], u["host"], u["port"]]
	if _client != null and _origin == origin:
		_client.poll()
		if _client.get_status() == HTTPClient.STATUS_CONNECTED:
			return true
	close()
	_client = HTTPClient.new()
	_client.read_chunk_size = 512 * 1024
	var tls: TLSOptions = TLSOptions.client() if u["scheme"] == "https" else null
	if _client.connect_to_host(String(u["host"]), int(u["port"]), tls) != OK:
		_fail(r, "couldn't connect")
		return false
	var t := Time.get_ticks_msec()
	while _client.get_status() in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]:
		_client.poll()
		if cancelled or Time.get_ticks_msec() - t > connect_timeout_msec:
			_fail(r, "cancelled" if cancelled else "couldn't connect")
			return false
		OS.delay_msec(5)
	if _client.get_status() != HTTPClient.STATUS_CONNECTED:
		_fail(r, "couldn't connect")
		return false
	_origin = origin
	return true
