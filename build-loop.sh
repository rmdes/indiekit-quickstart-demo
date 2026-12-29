#!/bin/bash
# A full build at start and after every change to a post, each into a directory
# of its own that goes live only if the build succeeded (the way
# indiekit-cloudron does it). A failed build leaves the site as it was.
set -u
cd /app/code/site
CONTENT=/app/data/content RELEASES=/app/data/releases LIVE=/app/data/site
STAMP=/run/eleventy-cache/last-build

# One build per look, each at its own address. Daybook and Front page have one
# once their domain is set in Cloudron.
LOOKS=("blocks=$SITE_URL")
[[ -n "${DAYBOOK_DOMAIN:-}" ]] && LOOKS+=("daybook=https://$DAYBOOK_DOMAIN")
[[ -n "${FRONT_DOMAIN:-}" ]] && LOOKS+=("front=https://$FRONT_DOMAIN")

# What the quickstart does for DEMO=1: the demo's owner and responses, at this
# address, with the colours from site.json.
export THEME_SAMPLE_POSTS=demo SPEEDLIFY_OFFLINE=1 WEBMENTIONS_FIXTURE=/tmp/webmentions.json
# Where the theme reads what the extras collect.
export INDIEKIT_DATA_URL=http://127.0.0.1:3000
export SITE_FIXTURE=demo/site.json,/app/data/site.json,/tmp/look.json

build_look() { # <directory> <look> <address>
    printf '{"url":"%s","indiekit":"%s","theme":{"look":"%s"},"extras":["%s"]}\n' "$3" "$SITE_URL" "$2" "${EXTRAS//,/\",\"}" > /tmp/look.json
    sed "s|http://localhost:8080|$3|g" demo/webmentions.json > /tmp/webmentions.json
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

build
# What the extras show changes without a post: a second build once they had time
# to collect something, then one every 15 minutes.
NEXT=$((SECONDS + 90))
while sleep 5; do
    if [[ -n "$(find "$CONTENT" -newer "$STAMP" -print -quit)" ]] && sleep 2 || ((SECONDS >= NEXT)); then
        build
        NEXT=$((SECONDS + 900))
    fi
done
