import argparse
import json
import os
import re
import signal
import subprocess
import tempfile
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path


class Probe(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/":
            self.send_error(404)
            return
        self.server.ua = self.headers["User-Agent"]
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.end_headers()
        self.wfile.write(rb"""<!doctype html><style>
        :root {background:white;color:black}
        @media(prefers-color-scheme:dark){:root{background:black;color:white}}
        </style><div id="blocks"><div>alpha</div><div>beta</div></div><script>
        const identity = () => ({platform:navigator.platform, ua:navigator.userAgent,
                                  appVersion:navigator.appVersion, oscpu:navigator.oscpu});
        const worker = new Worker(URL.createObjectURL(new Blob([
          'postMessage((' + identity + ')())'], {type:'text/javascript'})));
        worker.onmessage = async ({data}) => {
          const audio = new AudioContext();
          const result = {window:identity(), worker:data, latency:audio.outputLatency};
          await audio.close();
          result.closedLatency = audio.outputLatency;
          const parts = ['a\nb\rc\r\nd\0\u00e9', new Uint8Array([10]), 'e\n'];
          result.native = await new Blob(parts, {endings:'native'}).text();
          result.transparent = await new Blob(parts).text();
          result.file = await new File(['\n'], 'test', {endings:'native'}).text();
          const selection = getSelection();
          selection.selectAllChildren(document.querySelector('#blocks'));
          result.selection = selection.toString();
          for (const format of ['gzip', 'deflate', 'deflate-raw']) {
            const compressed = new Blob(['hello']).stream().pipeThrough(new CompressionStream(format));
            const bytes = await new Response(compressed).arrayBuffer();
            const decoded = new Blob([bytes]).stream().pipeThrough(new DecompressionStream(format));
            result[format] = {bytes:[...new Uint8Array(bytes)], text:await new Response(decoded).text()};
          }
          await fetch('/', {method:'POST',body:JSON.stringify(result)});
        };
        </script>""")

    def do_POST(self):
        self.server.result = json.loads(
            self.rfile.read(int(self.headers["Content-Length"]))
        )
        self.send_response(204)
        self.end_headers()


parser = argparse.ArgumentParser()
parser.add_argument("firefox")
parser.add_argument(
    "--windows", action="store_true", help="set UA, oscpu and appVersion, not platform"
)
args = parser.parse_args()

with tempfile.TemporaryDirectory() as profile, HTTPServer(
    ("127.0.0.1", 0), Probe
) as server:
    env = os.environ.copy()
    env.pop("LD_AUDIT", None)
    if args.windows:
        version = subprocess.check_output(
            [args.firefox, "--version"], env=env, text=True
        )
        major = re.search(r"Firefox (\d+)\.", version)[1]
        Path(profile, "user.js").write_text(
            f"""user_pref("general.oscpu.override", "Windows NT 10.0; Win64; x64");
user_pref("general.appversion.override", "5.0 (Windows)");
user_pref("general.useragent.override", "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:{major}.0) Gecko/20100101 Firefox/{major}.0");
"""
        )
    proc = subprocess.Popen(
        [
            args.firefox,
            "-headless",
            "-no-remote",
            "-profile",
            profile,
            f"http://127.0.0.1:{server.server_port}/",
        ],
        env=env,
        start_new_session=True,
    )
    try:
        server.timeout = 0.25
        deadline = time.monotonic() + 20
        while not hasattr(server, "result"):
            if proc.poll() is not None or time.monotonic() > deadline:
                raise SystemExit(f"no report, browser status: {proc.poll()}")
            server.handle_request()
        print(json.dumps(dict(http=server.ua, **server.result)))
    finally:
        if proc.poll() is None:
            os.killpg(proc.pid, signal.SIGTERM)
            try:
                proc.wait(timeout=4)
            except subprocess.TimeoutExpired:
                os.killpg(proc.pid, signal.SIGKILL)
                proc.wait()
