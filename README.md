# OmaHockey

Follow your hockey teams on [Omarchy](https://omarchy.org): a live
broadcast-style scorebug, scores in the bar, and what's on next.

**In development: not ready to install yet.**

## Data

Everything comes from the NHL's public web services (`api-web.nhle.com`, and
logos from `assets.nhle.com`), fetched with `curl`. No account, ads or
tracking. The schedule, team records and logos are cached in
`~/.cache/omarchy/miztertea.omahockey/`, which is safe to delete.

## Tests

```bash
node tests/model.test.js    # parsing the feeds
node tests/league.test.js   # teams, schedule, picking a game, cache
node tests/feed.test.js     # the real thing against a pretend NHL (needs quickshell)
```

## License

[MIT](LICENSE). An unofficial fan project, not affiliated with or endorsed by
the NHL or its teams. Team names and logos belong to their owners.
