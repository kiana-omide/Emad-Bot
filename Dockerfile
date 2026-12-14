# EMAD × Viva: single-service Railway wrapper around the official PasarguardBot image.
# Keep upstream code/image attribution intact. See UPSTREAM.md.
ARG BOT_IMAGE_TAG=latest
FROM ghcr.io/amirkenzo/pasarguardbot:${BOT_IMAGE_TAG}

USER root

# Use a small internal Redis so Railway needs only one service.
# SQLite is stored on the Railway volume mounted at /data.
RUN apt-get update \
    && apt-get install -y --no-install-recommends redis-server redis-tools ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && uv pip install --python /app/.venv/bin/python aiosqlite

COPY railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh
RUN chmod 0755 /usr/local/bin/railway-entrypoint.sh

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    LOG_LEVEL=INFO

EXPOSE 6160
ENTRYPOINT ["/usr/local/bin/railway-entrypoint.sh"]
