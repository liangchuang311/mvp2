FROM postgres:15-bookworm

RUN apt-get update && apt-get install -y \
    python3 \
    python3-pip \
    python3-dev \
    python3-venv \
    gcc \
    git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt .
RUN python3 -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
RUN pip install --no-cache-dir -r requirements.txt

COPY . .
RUN chmod +x /app/entrypoint.sh

ENV POSTGRES_USER=dc_user
ENV POSTGRES_PASSWORD=dc_pass_2024
ENV POSTGRES_DB=data_catalog_db
ENV DATABASE_URL=postgresql+asyncpg://dc_user:dc_pass_2024@localhost:5432/data_catalog_db
ENV SYNC_DATABASE_URL=postgresql+psycopg://dc_user:dc_pass_2024@localhost:5432/data_catalog_db
ENV SECRET_KEY=your-secret-key-change-in-production-mvp-only
ENV ALGORITHM=HS256
ENV ACCESS_TOKEN_EXPIRE_MINUTES=480
ENV PYTHONPATH=/app

RUN git init && git config user.email "builder@example.com" && git config user.name "Builder" && git add -A && git commit -m "baseline"


# ========== SSH plugin (pluggable, for Cursor/Trae vibe coding) ==========
# Drop-in block: copy the same `ssh_plugin/` folder next to this Dockerfile
# and paste this block at the end of any business Dockerfile. Nothing else
# in the business logic needs to change.
#
# Optional customisation (add BEFORE this block if needed):
#   ENV SSH_PASSWORD=mysecret           # change root password (default: password)
#   ENV SSH_PORT=2222                   # change sshd port     (default: 22)
#   ENV ORIG_ENTRYPOINT=/docker-entrypoint.sh   # chain base image's ENTRYPOINT
#                                                # (e.g. postgres, mysql, jupyter)
#
# NOTE: this block runs as root (required to install sshd). If the base image
#       uses a non-root USER, restore it at the very end, e.g. `USER node`.
USER root
COPY ssh_plugin/ /opt/ssh_plugin/
RUN chmod +x /opt/ssh_plugin/*.sh && /opt/ssh_plugin/install_ssh.sh
EXPOSE 22
ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]
# USER <original-user>   # uncomment & set if the base image requires non-root
# ========== end SSH plugin ==========