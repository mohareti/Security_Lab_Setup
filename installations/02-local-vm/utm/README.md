# Local VM on macOS — UTM notes

UTM (QEMU backend) is the supported macOS path. Read the architecture
caveat first; it decides which tiers are realistic on your machine.

## Apple Silicon (M-series, ARM64)

- **Windows:** only **Windows 11 ARM64** runs natively (virtualized).
  Download the Windows 11 **ARM64** evaluation image from Microsoft's
  Evaluation Center / Insider preview evaluation channel, and build the
  golden image with the ARM64 variant of the image-builder flow. x86_64
  Windows 10 / Server 2022 under UTM is **emulation** — it boots, but AD
  promotion, ADCS and LSASS exercises will be painfully slow. For the
  `high`/`complete` AD tiers on Apple Silicon, prefer
  [`03-gcp-cloud`](../../03-gcp-cloud/README.md) or an x86 host.
- **Linux:** ARM64 images for kali/ubuntu-vuln/metasploitable containers or
  VMs run natively and fast. Most offensive tooling is multi-arch now;
  check `impacket`/`netexec`/Sliver payload architecture when generating
  payloads for x86 targets.
- **RAM:** unified memory is shared with macOS. `basic`/`medium` fit on
  16 GB; `high` wants 32 GB; `complete` + detection is a 32–64 GB or cloud
  conversation.

## Intel Mac

- x86_64 Windows 10/11 and Server 2022 evaluation images virtualize
  normally (Hypervisor.framework backend in UTM, or VirtualBox/VMware via
  the [`Vagrantfile`](../Vagrantfile)).
- qcow2 golden images from `scripts/image-builder` import directly.

## Networking (the part that bites)

Docker on macOS runs inside a Linux utility VM, and UTM VMs live outside
it — containers and VMs do **not** share a LAN by default. Use the lab
gateway design from the `network/` folder:

1. Create a UTM **host-only / internal** network for lab VMs
   (`10.10.0.0/16` addressing per node: dc01 `10.10.30.5`, ws01
   `10.10.30.10`, kali `10.10.10.10`, …).
2. Run the WireGuard/VyOS gateway (`10.10.0.1`) bridging the Docker
   subnets and the UTM host-only network so kali containers, Wazuh and
   Windows VMs route to each other.
3. **Never** use UTM "Bridged" mode for lab VMs — intentionally vulnerable
   hosts must not join your home/office LAN. "Shared Network" (NAT) only
   while provisioning updates, then switch back to host-only.

## Golden images & reset in UTM

- Import a Packer-built qcow2: UTM → New VM → Virtualize → Other →
  attach the overlay disk created by
  [`../qemu/create-overlay.sh`](../qemu/create-overlay.sh) (install
  `qemu-img` via Homebrew: `brew install qemu`).
- Convert formats when needed:
  `qemu-img convert -O qcow2 win2022-base.vhdx win2022-base.qcow2`
- Reset: shut the VM down and either revert the `clean-state` snapshot
  ([`../qemu/reset.sh`](../qemu/reset.sh)) or delete/recreate the overlay.
  Keep golden images read-only (`chmod 444`).

## Browser access

Apache Guacamole (`10.10.50.40`, from the `basic` tier) gives RDP/VNC/SSH
in the browser, so UTM console quirks rarely matter after provisioning.
Reach it via the Local Web UI (`http://localhost:8080`) once the gateway
routes are up.
