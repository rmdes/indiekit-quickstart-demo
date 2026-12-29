# Indiekit quickstart demo

[indiekit-quickstart](https://github.com/getindiekit/indiekit-quickstart) with
its demo content, as one Cloudron app: nginx, Indiekit and the Eleventy site.

`quickstart/` is a submodule and is used as it is: its `indiekit.config.js`,
its theme and the theme's demo posts. Indiekit comes from the published npm
packages. The build loop, where a release goes live only when its build
succeeds, follows indiekit-cloudron.

```sh
make install APP=demo.example.org   # the first time
make theme                          # take the latest quickstart, then commit
make deploy APP=demo.example.org    # build, push, update
```

The same posts are shown in the theme's three looks, each at its own domain:
Blocks at the app's, Daybook and Front page at `DAYBOOK_DOMAIN` and
`FRONT_DOMAIN`. A bar on every page (`switcher.mjs`) opens it in another look.
Indiekit runs at the app's domain only. An app installed before 1.1.0 needs the
domains once, after its update:

```sh
cloudron set-location --app demo.example.org -l demo.example.org \
  -s DAYBOOK_DOMAIN=daybook.example.org,FRONT_DOMAIN=front.example.org
```

The quickstart's extras are on, at its versions: podroll, blogroll, rss, cv, github and
conversations. `seed/` gives each something to show at the first start: a few public feeds
and the CV of the demo's owner. `/code/` shows the projects of `getindiekit`. Change
them in Indiekit, or `GITHUB_USERNAME` in `env.sh`. `/interactions/` shows the theme's
demo responses, not what the plugin collects.

On the server, in `/app/data` (restart the app after a change):

- `site.json`: colours and other theme settings, for all three looks.
- `env.sh`: the password hash. Make one at `/auth/new-password`. Without it,
  nobody can sign in.
- `content/`: the posts. Missing demo posts come back at every start.
