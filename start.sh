#!/bin/bash
set -eu

TYPES="articles audio bookmarks events jams likes notes pages photos replies reposts rsvps videos"

mkdir -p /app/data/releases /app/data/content/media /run/eleventy-cache /run/nginx
for d in $TYPES; do mkdir -p "/app/data/content/$d"; done

# The demo posts of this version, in place of those of the one before. Posts
# written on the site have other names and stay.
rm -f /app/data/content/*/fixture-demo-*
for d in $TYPES; do cp /app/code/demo-content/$d/* "/app/data/content/$d/" 2>/dev/null || true; done

if [[ ! -f /app/data/env.sh ]]; then
    cat > /app/data/env.sh <<'ENV'
# Read at every start. Restart the app after a change. Write values between
# single quotes. A service you leave empty stays off.
# To sign in, open /auth/new-password on the site and paste the hash here,
# between single quotes.
export PASSWORD_SECRET=''
ENV
fi
node /app/pkg/env-settings.mjs /app/data/env.sh /app/pkg/.env.example /app/code/extras.json
# Colours and other theme settings, for all three looks.
[[ -f /app/data/site.json ]] || echo '{ "theme": {} }' > /app/data/site.json
[[ -f /app/data/.secret ]] || (umask 077; openssl rand -hex 32 > /app/data/.secret)

source /app/data/env.sh
export SECRET="$(cat /app/data/.secret)"
export SITE_URL="$CLOUDRON_APP_ORIGIN" PUBLICATION_URL="$CLOUDRON_APP_ORIGIN"
export MONGO_URL="$CLOUDRON_MONGODB_URL"
# Whose projects /code/ shows. env.sh can name another, or add a GITHUB_TOKEN.
export GITHUB_USERNAME="${GITHUB_USERNAME:-getindiekit}"

# Something to serve, and to answer the health check, until the first build.
if [[ ! -f /app/data/site/blocks/index.html ]]; then
    mkdir -p /app/data/releases/placeholder/{blocks,daybook,front}
    echo '<!doctype html><meta http-equiv="refresh" content="5"><title>Building</title><p>Building the site…</p>' \
        | tee /app/data/releases/placeholder/{blocks,daybook,front}/index.html > /dev/null
    ln -sfn releases/placeholder /app/data/site
fi

# Where nginx sends Indiekit's pages when asked for them on another look.
echo "map \$server_port \$main { default \"$CLOUDRON_APP_ORIGIN\"; }" > /run/nginx/main.conf

chown -R cloudron:cloudron /app/data /run/eleventy-cache
exec /usr/bin/supervisord --nodaemon --configuration /app/pkg/supervisord.conf
