#!/bin/bash
set -eu

TYPES="articles audio bookmarks events jams likes notes pages photos replies reposts rsvps videos"

mkdir -p /app/data/releases /app/data/content/media /run/eleventy-cache /run/nginx
for d in $TYPES; do mkdir -p "/app/data/content/$d"; done

# Put back any demo post that is missing. Never overwrites one.
for d in $TYPES; do cp -n /app/code/demo-content/$d/* "/app/data/content/$d/" 2>/dev/null || true; done

if [[ ! -f /app/data/env.sh ]]; then
    cat > /app/data/env.sh <<'ENV'
# Read at every start. Restart the app after a change.
# To sign in, open /auth/new-password on the site and paste the hash here,
# between single quotes.
export PASSWORD_SECRET=''
ENV
fi
# The look and its colours: "blocks", "daybook" or "front".
[[ -f /app/data/site.json ]] || echo '{ "theme": { "look": "blocks" } }' > /app/data/site.json
[[ -f /app/data/.secret ]] || (umask 077; openssl rand -hex 32 > /app/data/.secret)

source /app/data/env.sh
export SECRET="$(cat /app/data/.secret)"
export SITE_URL="$CLOUDRON_APP_ORIGIN" PUBLICATION_URL="$CLOUDRON_APP_ORIGIN"
export MONGO_URL="$CLOUDRON_MONGODB_URL"

# Something to serve, and to answer the health check, until the first build.
if [[ ! -L /app/data/site ]]; then
    mkdir -p /app/data/releases/placeholder
    echo '<!doctype html><meta http-equiv="refresh" content="5"><title>Building</title><p>Building the site…</p>' > /app/data/releases/placeholder/index.html
    ln -s releases/placeholder /app/data/site
fi

chown -R cloudron:cloudron /app/data /run/eleventy-cache
exec /usr/bin/supervisord --nodaemon --configuration /app/pkg/supervisord.conf
