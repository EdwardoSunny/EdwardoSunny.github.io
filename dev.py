#!/usr/bin/env python3
"""Local preview: ./dev.py [port]. Rebuilds and reloads the browser on every save."""
import subprocess
import sys
import threading
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PUBLIC = ROOT / "public"
version = 0

RELOAD = b"""<script>
let v; setInterval(async () => {
  try {
    const n = await (await fetch('/__version')).text();
    if (v && v !== n) location.reload();
    v = n;
  } catch {}
}, 400);
</script>"""


def build():
    global version
    result = subprocess.run([ROOT / "build.sh"], capture_output=True, text=True)
    if result.returncode:
        print(result.stderr, "BUILD FAILED", sep="\n", flush=True)
    else:
        version = time.time_ns()
        print(time.strftime("%H:%M:%S"), "built", flush=True)


def snapshot():
    files = [ROOT / "build-site.el", ROOT / "build.sh"]
    for folder in ("content", "assets"):
        files += (ROOT / folder).rglob("*")
    state = {}
    for f in files:
        # Skip Emacs lock and autosave files.
        if f.name.startswith((".", "#")):
            continue
        try:
            state[f] = f.stat().st_mtime_ns
        except FileNotFoundError:
            pass
    return state


def watch(seen):
    while True:
        time.sleep(0.3)
        now = snapshot()
        if now != seen:
            seen = now
            build()


class Handler(SimpleHTTPRequestHandler):
    def do_GET(self):
        path = Path(self.translate_path(self.path))
        if path.is_dir():
            path /= "index.html"
        if self.path == "/__version":
            self.reply(str(version).encode(), "text/plain")
        elif path.suffix == ".html" and path.is_file():
            self.reply(path.read_bytes() + RELOAD, "text/html; charset=utf-8")
        else:
            super().do_GET()

    def reply(self, body, content_type):
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    before = snapshot()
    build()
    threading.Thread(target=watch, args=(before,), daemon=True).start()
    print(f"http://localhost:{port}", flush=True)
    ThreadingHTTPServer(("127.0.0.1", port), partial(Handler, directory=PUBLIC)).serve_forever()
