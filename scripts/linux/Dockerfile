# ---------------------------------------------------------------------------
# GrayWire — Linux track image
# A single host that runs sshd and hosts every graywireN account, in the
# spirit of OverTheWire's Bandit. Each level teaches a skill from Grayhats
# Labs 01 & 02 (external + internal Linux recon) and hands you the password
# to the next level.
# ---------------------------------------------------------------------------
FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

# Tooling: sshd + the exact commands a student needs to SOLVE the levels
# (ps, ss, cron, nc, nmap, ftp, find, grep) and to RUN the planted services.
RUN apt-get update && apt-get install -y --no-install-recommends \
        openssh-server \
        sudo \
        cron \
        procps \
        iproute2 \
        netcat-openbsd \
        nmap \
        ftp \
        python3 \
        python3-pyftpdlib \
        findutils \
        grep \
        less \
        nano \
        vim-tiny \
        ca-certificates \
        gettext-base \
    && rm -rf /var/lib/apt/lists/*

# sshd runtime dir + a login banner that greets students.
RUN mkdir -p /run/sshd /opt/graywire /etc/graywire
COPY motd /etc/motd
COPY lib/       /opt/graywire/lib/
COPY levels/    /opt/graywire/levels/
COPY services/  /opt/graywire/services/
COPY entrypoint.sh /opt/graywire/entrypoint.sh
RUN chmod +x /opt/graywire/entrypoint.sh /opt/graywire/levels/*.sh 2>/dev/null || true

# Harden-ish sshd config: password auth ON (that's the whole game), no root.
RUN sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config \
    && sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
    && sed -i 's/^#\?UsePAM.*/UsePAM yes/' /etc/ssh/sshd_config \
    && echo 'PrintMotd yes' >> /etc/ssh/sshd_config \
    && echo 'AcceptEnv LANG LC_*' >> /etc/ssh/sshd_config

# GRAYWIRE_SEED controls every derived password. OVERRIDE IT for real classes.
ENV GRAYWIRE_SEED="change-me-in-production"
ENV GRAYWIRE_MAX_LEVEL="10"

EXPOSE 22
ENTRYPOINT ["/opt/graywire/entrypoint.sh"]
