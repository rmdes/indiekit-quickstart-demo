# The indiekit-quickstart demo as one Cloudron app: nginx, Indiekit and the
# Eleventy site builder. The theme, indiekit.config.js and the demo posts come
# from the quickstart submodule, unchanged.
FROM cloudron/node-base:24-20260920@sha256:d984683ec59bf2379130bf41cf3c2b6bc0453f327297d7183525cb05424e7b34

# Indiekit, from the published packages
WORKDIR /app/code
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund && npm cache clean --force
COPY quickstart/indiekit.config.js ./

# The quickstart's extras, at its versions. Not youtube, which needs an API key.
# webmention-sender only sends for posts written on the site: the samples are files,
# which Indiekit does not know.
# indiekit.config.js loads the plugins named in /app/code/extras.json.
ENV EXTRAS=podroll,blogroll,rss,cv,github,conversations,webmention-sender
COPY quickstart/extras.json /tmp/extras.json
RUN node -e ' \
  const all = JSON.parse(fs.readFileSync("/tmp/extras.json", "utf8")); \
  const chosen = process.env.EXTRAS.split(",").map((name) => [name, all[name]]); \
  fs.writeFileSync("extras.json", JSON.stringify(Object.fromEntries(chosen))); \
  console.log(chosen.flatMap(([, extra]) => [extra, ...(extra.with ?? [])]).map((extra) => `${extra.package}@${extra.version}`).join("\n"));' \
  > /tmp/packages \
  && npm install --no-save --omit=dev --no-audit --no-fund --legacy-peer-deps $(cat /tmp/packages) \
  && npm cache clean --force
RUN ln -s /app/data/content content

# The theme. Its tooling is all in devDependencies, so everything is installed.
WORKDIR /app/code/site
COPY quickstart/site/package.json quickstart/site/package-lock.json ./
RUN npm ci --no-audit --no-fund && npm cache clean --force
COPY quickstart/site/ ./
# Each post directory becomes a link into the store. The demo posts are kept
# aside first; start.sh puts them in the store.
RUN mkdir /app/code/demo-content \
 && for d in articles audio bookmarks events jams likes notes pages photos replies reposts rsvps videos; do \
      mkdir -p /app/code/demo-content/$d; \
      cp content/$d/fixture-demo-* /app/code/demo-content/$d/ 2>/dev/null || true; \
      rm -rf content/$d; ln -s /app/data/content/$d content/$d; \
    done \
 && rm -rf content/media .cache && ln -s /app/data/content/media content/media && ln -s /run/eleventy-cache .cache

COPY quickstart/.env.example quickstart/bootstrap.lib.mjs /app/pkg/
COPY start.sh env-settings.mjs build-loop.sh switcher.mjs nginx.conf supervisord.conf /app/pkg/
RUN chmod +x /app/pkg/*.sh
ENV NODE_ENV=production
CMD [ "/app/pkg/start.sh" ]
