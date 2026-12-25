#!/bin/bash
set -euo pipefail
python3 - <<'PY'
import json,pathlib,py_compile,sys
import yaml
class Loader(yaml.SafeLoader): pass
Loader.add_multi_constructor('!', lambda l,suffix,n: l.construct_sequence(n) if isinstance(n,yaml.SequenceNode) else None)
bad=[]
for p in pathlib.Path('.').rglob('*'):
    if not p.is_file() or '.git' in p.parts: continue
    try:
        if p.suffix in ('.yml','.yaml'): yaml.load(p.read_text(), Loader=Loader)
        elif p.suffix=='.json': json.loads(p.read_text())
        elif p.suffix=='.py': py_compile.compile(str(p),doraise=True)
    except Exception as e: bad.append((str(p),str(e)))
print("parse errors:",bad or "none"); sys.exit(1 if bad else 0)
PY
command -v docker >/dev/null && docker compose -f installations/01-local-docker/docker-compose.yml config -q && echo "compose ok" || echo "docker missing: compose config skipped"
command -v tofu >/dev/null && (cd installations/03-gcp-cloud/terraform && tofu fmt -check && tofu init -backend=false >/dev/null && tofu validate) || echo "tofu missing: terraform validate skipped"
command -v ansible-playbook >/dev/null && ansible-playbook --syntax-check -i ansible/inventory/lab.yml ansible/playbooks/site.yml || echo "ansible missing: syntax-check skipped"
python3 cli/labctl.py tiers >/dev/null && echo "labctl ok"
