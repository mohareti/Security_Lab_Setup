# Prerequisites & install matrix
Check first: `labctl preflight --for docker|vm|gcp|ai|proxmox|all`
Install missing package-manager tools: add `--install` (preview) then `--install --yes`.

| Tool | Linux (apt) | macOS (brew) | Windows (winget) |
|---|---|---|---|
| Git | `sudo apt install git` | `brew install git` | `winget install Git.Git` |
| Python 3.11+ | `sudo apt install python3 python3-pip python3-venv` | `brew install python@3.12` | `winget install Python.Python.3.12` |
| Docker | Docker Engine docs (get.docker.com) | Docker Desktop / OrbStack | Docker Desktop (WSL2) |
| Ansible | `pipx install ansible` | `brew install ansible` | WSL2 Ubuntu + pipx |
| OpenTofu | opentofu.org install | `brew install opentofu` | `winget install OpenTofu.Tofu` |
| Packer | HashiCorp apt repo | `brew tap hashicorp/tap && brew install hashicorp/tap/packer` | `winget install Hashicorp.Packer` |
| gcloud | Google Cloud SDK apt repo | `brew install --cask google-cloud-sdk` | `winget install Google.CloudSDK` |
| QEMU | `sudo apt install qemu-kvm libvirt-daemon-system` | UTM app | Hyper-V (Win Pro) / VirtualBox |

Also: enable VT-x/AMD-V in BIOS/UEFI, WSL2 on Windows for Ansible,
`vm.max_map_count=262144` for Wazuh indexer (Linux/WSL2).
