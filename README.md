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

On the server, in `/app/data` (restart the app after a change):

- `site.json`: the look (`blocks`, `daybook`, `front`) and its colours.
- `env.sh`: the password hash. Make one at `/auth/new-password`. Without it,
  nobody can sign in.
- `content/`: the posts. Missing demo posts come back at every start.
