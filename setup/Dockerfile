# Hostlinku setup installer — static nginx.
# The nginx master process binds port 80; workers run as the nginx user.
# Base image: nginx 1.30.9 (stable-alpine), digest di-resolve 2026-12-29.
ARG NGINX_IMAGE=nginx:stable-alpine@sha256:83cc137be6094da4a311e2882a048eb15d463ff06250f4c05dd611d27468bdce

FROM ${NGINX_IMAGE} AS archive
# Hanya 4 file plugin yang dibutuhkan; source lain di hostlinku/ tidak ikut.
COPY hostlinku/index.js hostlinku/models.js hostlinku/package.json hostlinku/openclaw.plugin.json /tmp/hostlinku/
RUN set -eu; \
    chown -R root:root /tmp/hostlinku; \
    chmod 0755 /tmp/hostlinku; \
    chmod 0644 /tmp/hostlinku/index.js /tmp/hostlinku/models.js /tmp/hostlinku/package.json /tmp/hostlinku/openclaw.plugin.json; \
    TZ=UTC touch -t 202001010000.00 /tmp/hostlinku /tmp/hostlinku/index.js /tmp/hostlinku/models.js /tmp/hostlinku/package.json /tmp/hostlinku/openclaw.plugin.json; \
    mkdir -p /srv/setup; \
    tar --no-recursion --numeric-owner -czf /srv/setup/openclaw-hostlinku.tgz -C /tmp \
      hostlinku \
      hostlinku/index.js \
      hostlinku/models.js \
      hostlinku/package.json \
      hostlinku/openclaw.plugin.json

FROM ${NGINX_IMAGE}
COPY default.conf /etc/nginx/conf.d/default.conf
COPY opencode.sh opencode.ps1 claudecode.sh claudecode.ps1 codex.sh codex.ps1 /srv/setup/
COPY openclaw.sh openclaw.ps1 hermes.sh hermes.ps1 pi.sh pi.ps1 /srv/setup/
COPY --from=archive /srv/setup/openclaw-hostlinku.tgz /srv/setup/openclaw-hostlinku.tgz
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
