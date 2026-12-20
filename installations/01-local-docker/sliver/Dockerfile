# Local build stub — BishopFox/Sliver publishes release binaries; no
# official container image was found (checked 2026-12-20). LAB ONLY.
# amd64 only: the upstream release asset below is linux/amd64.
FROM debian:bookworm-slim
ARG SLIVER_URL=https://github.com/BishopFox/sliver/releases/latest/download/sliver-server_linux
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL "${SLIVER_URL}" -o /usr/local/bin/sliver-server \
    && chmod +x /usr/local/bin/sliver-server
# Compose overrides CMD with `sleep infinity`; start the server manually:
#   docker exec -it lab-sliver sliver-server
CMD ["sliver-server"]
