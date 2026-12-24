#!/bin/bash
# A full build at start and after every change to a post, each into a directory
# of its own that goes live only if the build succeeded (the way
# indiekit-cloudron does it). A failed build leaves the site as it was.
set -u
cd /app/code/site
CONTENT=/app/data/content RELEASES=/app/data/releases LIVE=/app/data/site
STAMP=/run/eleventy-cache/last-build

# What the quickstart does for DEMO=1: the demo's owner and responses, at this
# address, with the look from site.json.
node -p 'JSON.stringify({ theme: JSON.parse(fs.readFileSync("/app/data/site.json", "utf8")).theme })' > /tmp/theme.json || exit 1
printf '{"url":"%s","indiekit":"%s"}\n' "$SITE_URL" "$SITE_URL" > /tmp/url.json
sed "s|http://localhost:8080|$SITE_URL|g" demo/webmentions.json > /tmp/webmentions.json
export THEME_SAMPLE_POSTS=demo SPEEDLIFY_OFFLINE=1 WEBMENTIONS_FIXTURE=/tmp/webmentions.json
export SITE_FIXTURE=demo/site.json,/tmp/theme.json,/tmp/url.json

build() {
    local out
    out="$RELEASES/$(date +%s%N)"
    touch "$STAMP"
    if npx @11ty/eleventy --quiet --output="$out" && [[ -s "$out/index.html" ]]; then
        ln -sfn "releases/${out##*/}" "$LIVE.new" && mv -T "$LIVE.new" "$LIVE"
        echo "site: built and live, ${out##*/}"
        # Keep this release and the one before it.
        ls -1dt "$RELEASES"/*/ | tail -n +3 | xargs -r rm -rf
    else
        rm -rf "$out"
        echo "site: BUILD FAILED, the previous version stays live"
    fi
}

build
while sleep 5; do
    [[ -n "$(find "$CONTENT" -newer "$STAMP" -print -quit)" ]] && sleep 2 && build
done
