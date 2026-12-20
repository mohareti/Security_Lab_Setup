# Kali with the tier-basic toolset preinstalled (bare kali-rolling has none).
# Build: docker build -t lab/kali installations/01-local-docker/kali
FROM kalilinux/kali-rolling:latest
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    nmap sqlmap ffuf nuclei metasploit-framework impacket-scripts netexec \
    hydra john hashcat bloodhound.py certipy-ad evil-winrm \
    openssh-server tightvncserver xfce4 curl git python3-pip \
 && rm -rf /var/lib/apt/lists/*
CMD ["sleep", "infinity"]
