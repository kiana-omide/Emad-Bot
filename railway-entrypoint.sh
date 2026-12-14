#!/bin/sh
set -eu

cd /app

: "${API_ID:?Set API_ID in Railway Variables}"
: "${API_HASH:?Set API_HASH in Railway Variables}"
: "${BOT_TOKEN:?Set BOT_TOKEN in Railway Variables}"
: "${ADMIN_ID:?Set ADMIN_ID in Railway Variables}"

DATA_DIR="${DATA_DIR:-/data}"
PORT_VALUE="${PORT:-6160}"
mkdir -p "$DATA_DIR" "$DATA_DIR/logs" "$DATA_DIR/sessions" "$DATA_DIR/redis" "$DATA_DIR/pwa_icons" /app/logs /app/sessions /app/data/pwa_icons

# Keep Telethon/SQLite state and logs on Railway's persistent volume.
# The upstream config reads a RepositoryEnv(.env) file, so we render Railway
# environment variables into /app/.env at container startup.
python - <<'PY'
import os
from pathlib import Path

required = ("API_ID", "API_HASH", "BOT_TOKEN", "ADMIN_ID")
for key in required:
    if not os.environ.get(key, "").strip():
        raise SystemExit(f"Missing required Railway variable: {key}")

port = os.environ.get("PORT", "6160").strip() or "6160"
try:
    port_num = int(port)
    if not 1 <= port_num <= 65535:
        raise ValueError
except ValueError:
    raise SystemExit("PORT must be an integer between 1 and 65535")

public_domain = os.environ.get("RAILWAY_PUBLIC_DOMAIN", "").strip()
webapp_url = os.environ.get("WEBAPP_URL", "").strip()
if not webapp_url and public_domain:
    if not public_domain.startswith(("http://", "https://")):
        public_domain = "https://" + public_domain
    webapp_url = public_domain.rstrip("/") + "/api/webapp"

values = {
    "API_ID": os.environ["API_ID"].strip(),
    "API_HASH": os.environ["API_HASH"].strip(),
    "BOT_TOKEN": os.environ["BOT_TOKEN"].strip(),
    "ADMIN_ID": os.environ["ADMIN_ID"].strip(),
    "BOT_TAG": os.environ.get("BOT_TAG", "viva_vpn_Ibot").strip(),
    "CHANNEL_ID_TAG": os.environ.get("CHANNEL_ID_TAG", "Viva_VPN_iran").strip(),
    "ADMIN_ID_TAG": os.environ.get("ADMIN_ID_TAG", "").strip(),
    "LOG_CHANNEL": os.environ.get("LOG_CHANNEL", "").strip(),
    "WEBAPP_URL": webapp_url,
    "FASTAPI_PORT": str(port_num),
    "SQLALCHEMY_DATABASE_URL": "sqlite+aiosqlite:////data/pasarguardbot.db",
    "REDIS_URL": "redis://127.0.0.1:6379/0",
    "REDIS_NAMESPACE_PREFIX": os.environ.get("REDIS_NAMESPACE_PREFIX", "emad-viva").strip() or "emad-viva",
    "LOG_LEVEL": os.environ.get("LOG_LEVEL", "INFO").strip() or "INFO",
    "LOG_DIR": "/data/logs",
    "LOG_TO_FILE": "true",
    "TELETHON_SESSION_PATH": "/data/sessions/KenzoSession",
    "API_DOCS_ENABLED": "false",
    "SEND_QUEUE_ENABLED": os.environ.get("SEND_QUEUE_ENABLED", "false").strip() or "false",
}

# .env values are kept unquoted because these variables use simple URL, ID,
# hash, token, or boolean syntax. Newlines are rejected to prevent injection.
lines = []
for key, value in values.items():
    if "\n" in value or "\r" in value:
        raise SystemExit(f"Newline is not allowed in {key}")
    lines.append(f"{key}={value}")
path = Path("/app/.env")
path.write_text("\n".join(lines) + "\n", encoding="utf-8")
os.chmod(path, 0o600)
PY

# Run Redis locally in this container. User data is stored on /data.
redis-server \
  --bind 127.0.0.1 \
  --port 6379 \
  --dir "$DATA_DIR/redis" \
  --appendonly yes \
  --daemonize yes \
  --pidfile /tmp/emad-viva-redis.pid \
  --logfile "$DATA_DIR/logs/redis.log"

attempt=0
until redis-cli -h 127.0.0.1 -p 6379 ping 2>/dev/null | grep -q PONG; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 20 ]; then
    echo "[EMAD/VIVA] Redis did not become ready" >&2
    exit 1
  fi
  sleep 1
done

printf '%s\n' '[EMAD/VIVA] Persistent volume and internal Redis are ready.'
printf '%s\n' '[EMAD/VIVA] Starting the official PasarguardBot entrypoint.'

# The official entrypoint runs Alembic migrations then starts main.py.
exec /docker-entrypoint.sh uv run main.py
