# Intentionally vulnerable Ubuntu target — LAB ONLY, never expose publicly.
# Privesc paths: SUID find, passwordless sudo for `less`, writable cron script,
# weak lab user. Docker-socket breakout / crAPI are added by Ansible/compose
# overlays in the full build (mounting docker.sock is opt-in, off by default).
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      openssh-server sudo cron curl python3 iproute2 iputils-ping \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/run/sshd \
    && useradd -m -s /bin/bash labuser \
    && echo 'labuser:change-me' | chpasswd \
    && chmod u+s /usr/bin/find \
    && echo 'labuser ALL=(root) NOPASSWD: /usr/bin/less' > /etc/sudoers.d/labuser \
    && printf '#!/bin/sh\necho lab-cron >> /tmp/lab-cron.log\n' > /opt/lab-cron.sh \
    && chmod 777 /opt/lab-cron.sh \
    && echo '* * * * * root /opt/lab-cron.sh' > /etc/cron.d/lab \
    && touch /etc/lab-vuln-ready
# LAB_USER_PASSWORD env (compose) is applied by provisioning; the baked
# password above is a change-me placeholder for the isolated lab network.
EXPOSE 22
CMD ["/bin/sh", "-c", "cron && /usr/sbin/sshd -D"]
