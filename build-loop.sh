#!/bin/bash
# A full build at start and after every change to a post, each into a directory
# of its own that goes live only if the build succeeded (the way
# indiekit-cloudron does it). A failed build leaves the site as it was.
set -u
cd /app/code/site
CONTENT=/app/data/content RELEASES=/app/data/releases LIVE=/app/data/site
STAMP=/run/eleventy-cache/last-build
# The responses the demo really received, shown with the sample ones. Kept over a
# restart, or they would be gone until the second build.
RECEIVED=/app/data/received.json

# One build per look, each at its own address. Daybook and Front page have one
# once their domain is set in Cloudron.
LOOKS=("blocks=$SITE_URL")
[[ -n "${DAYBOOK_DOMAIN:-}" ]] && LOOKS+=("daybook=https://$DAYBOOK_DOMAIN")
[[ -n "${FRONT_DOMAIN:-}" ]] && LOOKS+=("front=https://$FRONT_DOMAIN")

# What the quickstart does for DEMO=1: the demo's owner, responses and plugin data,
# at this address, with the colours from site.json.
export THEME_SAMPLE_POSTS=demo SPEEDLIFY_OFFLINE=1 WEBMENTIONS_FIXTURE=/tmp/webmentions.json EXTRAS_FIXTURE=demo/extras
# A plugin that has data of its own shows that instead.
export INDIEKIT_DATA_URL=http://127.0.0.1:3000
export SITE_FIXTURE=demo/site.json,/app/data/site.json,/tmp/look.json

build_look() { # <directory> <look> <address>
    printf '{"url":"%s","indiekit":"%s","theme":{"look":"%s"}}\n' "$3" "$SITE_URL" "$2" > /tmp/look.json
    jq -s '.[0].children += .[1] | .[0]' demo/webmentions.json "$RECEIVED" \
        | sed "s|http://localhost:8080|$3|g; s|\"wm-target\": \"$SITE_URL/|\"wm-target\": \"$3/|" > /tmp/webmentions.json
    npx @11ty/eleventy --quiet --output="$1" && [[ -s "$1/index.html" ]] \
        && node /app/pkg/switcher.mjs "$1" "$2" "${LOOKS[@]}"
}

build() {
    local out entry ok=1
    out="$RELEASES/$(date +%s%N)"
    touch "$STAMP"
    for entry in "${LOOKS[@]}"; do
        build_look "$out/${entry%%=*}" "${entry%%=*}" "${entry#*=}" || { ok=0; break; }
    done
    if [[ $ok = 1 ]]; then
        ln -sfn "releases/${out##*/}" "$LIVE.new" && mv -T "$LIVE.new" "$LIVE"
        echo "site: built and live, ${out##*/}, ${#LOOKS[@]} look(s)"
        # Keep this release and the one before it.
        ls -1dt "$RELEASES"/*/ | tail -n +3 | xargs -r rm -rf
    else
        rm -rf "$out"
        echo "site: BUILD FAILED, the previous version stays live"
    fi
}

# Succeeds when what was received changed. Without an answer from Indiekit, it did not.
received() {
    curl -sf --max-time 10 "http://127.0.0.1:3000/conversations/api/responses?per-page=10000" \
        | jq -eS '.children | arrays' > "$RECEIVED.new" && ! cmp -s "$RECEIVED.new" "$RECEIVED" \
        && mv "$RECEIVED.new" "$RECEIVED"
}

# Succeeds when the data of a plugin changed since the last time.
PLUGINS=/run/eleventy-cache/plugins.sum
changed() {
    local path
    for path in podrollapi/feed.json blogrollapi/feed.json rssapi/feed.json cv/data.json github/api/repos; do
        curl -sf --max-time 20 "$INDIEKIT_DATA_URL/$path" || echo "$path: no answer"
    done | sha1sum > "$PLUGINS.new"
    ! cmp -s "$PLUGINS.new" "$PLUGINS" && mv "$PLUGINS.new" "$PLUGINS"
}

[[ -s "$RECEIVED" ]] || echo '[]' > "$RECEIVED"
# Without Indiekit the first build would show sample data. The version before is
# live meanwhile. After a minute, build anyway.
for _ in $(seq 30); do curl -sf -o /dev/null --max-time 2 "$INDIEKIT_DATA_URL/session/login" && break; sleep 2; done
changed || true
build
turn=0
while sleep 5; do
    if [[ -n "$(find "$CONTENT" -newer "$STAMP" -print -quit)" ]]; then
        sleep 2; build
    elif (( ++turn % 12 == 0 )) && received; then
        build
    elif (( turn % 180 == 0 )) && changed; then
        build
    fi
done
