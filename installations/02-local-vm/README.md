# Installation 02 — Local VM

Full virtual machines on your own workstation: the only installation with a
real Windows 10/11 Enterprise Evaluation workstation, golden-image
snapshots/rollback, and no cloud bill. Pick
[`01-local-docker`](../01-local-docker) for the lightweight container subset
and [`03-gcp-cloud`](../03-gcp-cloud/README.md) for team/GPU scale.

> **Isolation rule:** every lab VM attaches to a host-only / internal /
> private network (`10.10.0.0/16`, gateway `10.10.0.1`) with **no bridged
> adapter**. These machines are intentionally vulnerable; they must never be
> reachable from your LAN or the internet. Outbound updates go through the
> lab gateway/NAT only, and only while provisioning.

## Pick your hypervisor

| Host | Hypervisor | Path in this folder | Notes |
|---|---|---|---|
| Linux (x86_64) | QEMU/KVM (+ libvirt) | [`qemu/`](qemu/) scripts, or Vagrant+libvirt | Fastest path; qcow2 copy-on-write overlays, instant reset |
| Windows 10/11 Pro/Ent | Hyper-V | [`hyperv/New-LabVM.ps1`](hyperv/New-LabVM.ps1) | Differencing VHDX off golden images; internal switch |
| macOS (Apple Silicon) | UTM (QEMU backend) | [`utm/README.md`](utm/README.md) | Windows 11 **ARM64** evaluation only; x86 Windows is emulation — slow |
| macOS (Intel) / any | VirtualBox or VMware | [`Vagrantfile`](Vagrantfile) | Convenient, slower; check licence terms for VMware |
| Any | Vagrant wrapper | [`Vagrantfile`](Vagrantfile) | libvirt / VirtualBox / Hyper-V providers, tier via env var |

## Tier → nodes (local RAM guide)

| Attack tier | Nodes | Est. RAM |
|---|---|---|
| `basic` | kali `10.10.10.10`, metasploitable `10.10.20.10`, guacamole/gateway `10.10.0.1` + `10.10.50.40` | ~4–6 GB |
| `medium` | + ubuntu-vuln `10.10.20.20`, ws01 `10.10.30.10` (Win10/11 Eval) | ~10–12 GB |
| `high` | + dc01 `10.10.30.5` (Server 2022 Eval DC, corp.local), caldera/sliver | ~16–24 GB |
| `complete` | + srv01 `10.10.30.20`, ai-range `10.10.40.10`, ollama `10.10.40.20` | ~24–32+ GB |

Detection tiers add Wazuh `10.10.50.10` + Suricata (`basic`), Sysmon/auditd
+ Cowrie/Beelzebub honeypot (`medium`), Velociraptor + Zeek (`advanced`) —
usually as containers/VMs from the other installation folders, enrolled by
Ansible. Subnets: attacker `10.10.10.0/24`, linux `10.10.20.0/24`,
windows `10.10.30.0/24`, ai `10.10.40.0/24`, soc `10.10.50.0/24`.

## Golden images first (do not reinstall Windows per node)

Build once with Packer, clone forever:

```bash
# From repo root -- see scripts/image-builder/README.md
labctl build-base        # or the manual Packer flow documented there
# Produces golden images, e.g.:
#   images/win10-base.qcow2  (or .vhdx)   Windows 10/11 Enterprise Evaluation
#   images/win2022-base.qcow2 (or .vhdx)  Windows Server 2022 Evaluation
```

Windows images come **only** from Microsoft's Evaluation Center (90-day
desktop / 180-day server evaluation). No pre-activated or third-party ISOs.
When evaluation expires, rebuild the golden image — do not crack activation.

Each runtime VM is a copy-on-write overlay/differencing disk backed by a
golden image, with a `clean-state` snapshot taken right after Ansible
provisioning. `reset` = throw the overlay away / revert the snapshot, so a
compromised VM is clean again in seconds.

## Typical flows

Linux / QEMU:

```bash
cd installations/02-local-vm/qemu
./create-overlay.sh ~/lab-images/win2022-base.qcow2 ~/lab-vms/dc01.qcow2 80G
./snapshot.sh create ~/lab-vms/dc01.qcow2 clean-state   # after provisioning
./reset.sh ~/lab-vms/dc01.qcow2 clean-state             # roll back
```

Windows / Hyper-V (elevated PowerShell):

```powershell
cd installations\02-local-vm\hyperv
.\New-LabVM.ps1 -Name dc01 -GoldenVhdx C:\lab-images\win2022-base.vhdx `
  -MemoryGB 8 -CPUs 4 -SwitchName "Lab-Internal"
.\Reset-LabVM.ps1 -Name dc01   # revert to clean-state checkpoint
```

Vagrant (any provider):

```bash
cd installations/02-local-vm
ATTACK_TIER=high vagrant up --provider=libvirt   # or virtualbox / hyperv
vagrant snapshot save dc01 clean-state
vagrant snapshot restore dc01 clean-state
```

Bring `dc01` up and let Ansible promote it **before** domain-joining `ws01`
and `srv01` (high/complete tiers); the CLI/Web UI sequencing does this for
you, manual Vagrant runs should respect the same order.

## Files

- `Vagrantfile` — tier-aware node definitions, provider blocks, placeholder
  boxes to swap for your Packer-built golden boxes.
- `qemu/create-overlay.sh`, `qemu/snapshot.sh`, `qemu/reset.sh` —
  copy-on-write overlays and clean-state rollback.
- `hyperv/New-LabVM.ps1`, `hyperv/Reset-LabVM.ps1` — differencing-VHDX VMs
  on an internal switch, checkpoint rollback.
- `utm/README.md` — macOS/UTM notes, ARM64 evaluation caveats, networking.
