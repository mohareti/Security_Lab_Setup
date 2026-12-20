#!/usr/bin/env python3
"""Local Web UI configurator & command center — http://127.0.0.1:8080
Zero-build: FastAPI + HTMX/Tailwind via CDN, server-rendered.
Binds localhost only by default. Credential vault is local-only: never
expose this UI beyond 127.0.0.1 / IAP / Tailscale.
Run:  uvicorn webui.app:app --host 127.0.0.1 --port 8080
"""
from __future__ import annotations
import json, os, platform, shutil, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cli"))
import labctl  # noqa: E402
from fastapi import FastAPI, Request  # noqa: E402
from fastapi.responses import HTMLResponse, JSONResponse, StreamingResponse  # noqa: E402

app = FastAPI(title="Security Lab Command Center")
CFG = labctl.load_tiers()

@app.get("/api/tiers")
def api_tiers():
    return {"attack": CFG["attack_tiers"], "detect": CFG["detect_tiers"],
            "nodes": CFG["nodes"], "subnets": CFG["subnets"]}

@app.get("/api/estimate")
def api_estimate(attack: str = "basic", detect: str = "none", spot: bool = False):
    return labctl.estimate(CFG, attack, detect, spot)

@app.get("/api/preflight")
def api_preflight():
    mem = None
    try:
        mem = round(os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_PHYS_PAGES") / 1e9, 1)
    except Exception:
        pass
    return {"os": platform.system(), "arch": platform.machine(), "ram_gb": mem,
            "tools": {t: bool(shutil.which(t)) for t in
                      ["docker", "git", "ansible", "tofu", "terraform", "packer", "python3"]},
            "state": labctl.load_state()}

@app.get("/api/topology")
def api_topology(attack: str = "basic", detect: str = "none"):
    nodes = labctl.select_nodes(CFG, attack, detect)
    return {"subnets": CFG["subnets"],
            "nodes": [{"id": n["id"], "ip": n["ip"], "subnet": n["subnet"],
                       "kind": n["kind"]} for n in nodes]}

@app.get("/api/credentials")
def api_credentials(request: Request):
    # Localhost only — this is a lab credential vault, not a web service.
    if request.client.host not in ("127.0.0.1", "::1", "testclient"):
        return JSONResponse({"error": "localhost only"}, status_code=403)
    if not labctl.CREDS_JSON.exists():
        return {"error": "run `labctl init` first"}
    return json.loads(labctl.CREDS_JSON.read_text())

@app.post("/api/up")
async def api_up(request: Request):
    body = await request.json()
    attack, detect = body.get("attack", "basic"), body.get("detect", "none")
    profiles = labctl.profiles(attack, detect)
    cmd = ["docker", "compose", "-f", str(labctl.COMPOSE)]
    for p in profiles:
        cmd += ["--profile", p]
    cmd += ["up", "-d"]
    def stream():
        yield f"$ {' '.join(cmd)}\n"
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        for line in proc.stdout:
            yield line
        yield f"\n[exit {proc.wait()}]\n"
    labctl.save_state(env="local", attack_tier=attack, detect_tier=detect)
    return StreamingResponse(stream(), media_type="text/plain")

@app.get("/", response_class=HTMLResponse)
def index():
    attack_opts = "".join(f'<option>{k}</option>' for k in CFG["attack_tiers"])
    detect_opts = "".join(f'<option>{k}</option>' for k in CFG["detect_tiers"])
    rows = "".join(
        f"<tr><td>{n['id']}</td><td>{n['ip']}</td><td>{n['kind']}</td>"
        f"<td>{list(n['tier'].values())[0]}</td><td>{n['description']}</td></tr>"
        for n in CFG["nodes"])
    return f"""<!doctype html><html><head><meta charset=utf-8>
<title>Security Lab</title><script src="https://cdn.tailwindcss.com"></script>
<script src="https://unpkg.com/htmx.org@1.9.12"></script></head>
<body class="bg-slate-950 text-slate-100 p-6 max-w-6xl mx-auto">
<h1 class="text-3xl font-bold">Cyber Range Command Center</h1>
<p class="text-amber-400 mt-1">Intentionally vulnerable — isolated lab network only.</p>
<div class="grid md:grid-cols-3 gap-4 mt-6">
 <label>Attack tier <select id=attack class="text-black w-full p-2 rounded">{attack_opts}</select></label>
 <label>Detect tier <select id=detect class="text-black w-full p-2 rounded">{detect_opts}</select></label>
 <button class="bg-emerald-600 rounded p-2 self-end" onclick="deploy()">Deploy (local Docker)</button>
</div>
<pre id=est class="bg-slate-900 p-4 rounded mt-4 overflow-auto">select tiers…</pre>
<pre id=log class="bg-black p-4 rounded mt-4 h-48 overflow-auto"></pre>
<h2 class="text-xl font-semibold mt-8">Nodes (config/tiers.yaml)</h2>
<table class="w-full text-sm mt-2"><tr class="text-left text-slate-400">
<th>Node</th><th>IP</th><th>Kind</th><th>Tier</th><th>Description</th></tr>{rows}</table>
<p class="mt-6 text-slate-400">Guacamole: <a class="underline" href="http://127.0.0.1:8081">127.0.0.1:8081</a> ·
Wazuh: https://127.0.0.1:8443 · Credentials: <a class="underline" href="/api/credentials">vault (localhost)</a> ·
Preflight: <a class="underline" href="/api/preflight">/api/preflight</a></p>
<script>
async function est(){{const a=attack.value,d=detect.value;
 estEl.textContent=JSON.stringify(await (await fetch(`/api/estimate?attack=${{a}}&detect=${{d}}`)).json(),null,2)}}
const estEl=document.getElementById('est'),attack=document.getElementById('attack'),detect=document.getElementById('detect');
attack.onchange=detect.onchange=est;est();
async function deploy(){{const r=await fetch('/api/up',{{method:'POST',headers:{{'Content-Type':'application/json'}},
 body:JSON.stringify({{attack:attack.value,detect:detect.value}})}});
 const rd=r.body.getReader(),dec=new TextDecoder(),log=document.getElementById('log');
 while(true){{const{{done,value}}=await rd.read();if(done)break;log.textContent+=dec.decode(value);log.scrollTop=1e9}}}}
</script></body></html>"""

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=int(os.environ.get("LAB_WEBUI_PORT", "8080")))
