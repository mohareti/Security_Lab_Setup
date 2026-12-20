import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "cli"))
import labctl

CFG = labctl.load_tiers()

def ids(a, d): return {n["id"] for n in labctl.select_nodes(CFG, a, d)}

def test_additive_attack():
    assert ids("basic", "none") < ids("medium", "none") < ids("high", "none") < ids("complete", "none")

def test_additive_detect():
    assert ids("basic", "none") < ids("basic", "basic") < ids("basic", "medium") < ids("basic", "advanced")

def test_core_nodes():
    assert {"kali", "metasploitable", "guacamole"} <= ids("basic", "none")
    assert "dc01" in ids("high", "none") and "dc01" not in ids("medium", "none")
    assert "ai-range" in ids("complete", "none")
    assert "wazuh" in ids("basic", "basic") and "wazuh" not in ids("basic", "none")

def test_ips_unique_and_in_network():
    ips = [n["ip"] for n in CFG["nodes"]]
    assert len(ips) == len(set(ips))
    assert all(ip.startswith("10.10.") for ip in ips)

def test_estimate_grows():
    assert labctl.estimate(CFG, "complete", "advanced")["gcp_usd_hr"] > \
           labctl.estimate(CFG, "basic", "none")["gcp_usd_hr"] > 0

def test_profiles():
    assert labctl.profiles("basic", "none") == ["attack-basic"]
    assert "detect-advanced" in labctl.profiles("complete", "advanced")
