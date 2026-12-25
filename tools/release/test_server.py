"""A pretend GitHub for tools/release/test_update.ps1: the releases API on one port, the download host on the next.
Serves release folders made by build.ps1. Usage: test_server.py PORT TOKEN LOG DIR [DIR...]
GET /control?corrupt=<asset>&cut=<n> changes how the download host behaves."""
import http.server, json, os, sys, threading, urllib.parse

port, token, log_path, dirs = int(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4:]
state = {"corrupt": "", "cut": 0}
assets, releases, lock = {}, [], threading.Lock()
for d in dirs:
    m = json.load(open(os.path.join(d, "manifest.json"), encoding="utf-8"))
    rows = []
    for f in m["files"] + [{"path": "manifest.json", "asset": "manifest.json"}]:
        i = 1000 + len(assets)
        assets[i] = os.path.join(d, f["path"])
        rows.append({"id": i, "name": f["asset"], "state": "uploaded", "size": os.path.getsize(assets[i])})
    releases.insert(0, {"tag_name": "build-%d" % m["build"], "draft": False, "target_commitish": m["commit"], "assets": rows})


def note(**kw):
    with lock, open(log_path, "a", encoding="utf-8") as f:
        f.write(json.dumps(kw) + "\n")


class Server(http.server.ThreadingHTTPServer):
    def handle_error(self, *a):
        pass  # The game closing a connection is normal.


class Base(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def reply(self, code, body=b"", **headers):
        self.send_response(code)
        for k, v in headers.items():
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


class Api(Base):
    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        if u.path == "/control":
            q = urllib.parse.parse_qs(u.query)
            state["corrupt"] = q.get("corrupt", [""])[0]
            state["cut"] = int(q.get("cut", ["0"])[0])
            return self.reply(200)
        note(host="api", path=u.path, auth=bool(self.headers.get("Authorization")))
        if self.headers.get("Authorization") != "Bearer " + token:
            return self.reply(404, b"{}")
        if "/releases/assets/" in u.path:
            return self.reply(302, Location="http://127.0.0.1:%d/dl/%s" % (port + 1, u.path.rsplit("/", 1)[1]))
        self.reply(200, json.dumps(releases).encode())


class Download(Base):
    def do_GET(self):
        path = assets[int(self.path.rsplit("/", 1)[1])]
        name, size = os.path.basename(path), os.path.getsize(path)
        a, b, code = 0, size - 1, 200
        r = self.headers.get("Range")
        if r:
            lo, hi = r.split("=")[1].split("-")
            a, b, code = int(lo), int(hi) if hi else size - 1, 206
        self.send_response(code)
        if r:
            self.send_header("Content-Range", "bytes %d-%d/%d" % (a, b, size))
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(b - a + 1))
        self.end_headers()
        sent, left, cut = 0, b - a + 1, False
        with open(path, "rb") as f:
            f.seek(a)
            while left > 0:
                chunk = f.read(min(left, 1 << 20))
                if state["corrupt"] == name:
                    chunk = bytes([chunk[0] ^ 255]) + chunk[1:]
                try:
                    self.wfile.write(chunk)
                except OSError:
                    break
                sent += len(chunk)
                left -= len(chunk)
                if state["cut"] > 0 and left > 0:
                    state["cut"] -= 1
                    self.close_connection = cut = True
                    break
        note(host="download", name=name, sent=sent, range=r or "", cut=cut, auth=bool(self.headers.get("Authorization")))


threading.Thread(target=Server(("127.0.0.1", port + 1), Download).serve_forever, daemon=True).start()
print("ready", flush=True)
Server(("127.0.0.1", port), Api).serve_forever()
