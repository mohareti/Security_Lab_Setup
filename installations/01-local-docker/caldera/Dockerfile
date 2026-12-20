# Local build stub — MITRE Caldera has no maintained official Docker image.
# LAB ONLY. Builds from upstream source; pin CALDERA_REF for reproducibility.
FROM python:3.11-slim
ARG CALDERA_REF=master
RUN apt-get update && apt-get install -y --no-install-recommends \
      git curl gcc libffi-dev \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "${CALDERA_REF}" \
      https://github.com/mitre/caldera.git /opt/caldera \
    && cd /opt/caldera \
    && git submodule update --init --recursive --depth 1 \
    && pip install --no-cache-dir -r requirements.txt
WORKDIR /opt/caldera
EXPOSE 8888
# Set the admin password in config/local.yml via labctl/Ansible before use;
# CALDERA_ADMIN_PASSWORD env is a placeholder consumed by that provisioning.
CMD ["python", "server.py", "--insecure"]
