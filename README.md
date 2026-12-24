![OmaHockey](preview.png)

# OmaHockey

Follow your hockey teams on [Omarchy](https://omarchy.org), with a live
broadcast-style scorebug that floats over whatever you're doing.

- **The scorebug**: score, period, clock and shots, with tabs for power plays,
  delayed penalties and empty nets, shootout attempts, and a list of the
  game's goals and penalties.
- **As many teams as you like**: when several play at once, the top one in your
  list is shown. A button on the scorebug lists the rest as mini scorebugs;
  click one to switch.
- **In the bar**: the live score, or your teams' next game.
- **Pop-ups only for your favorites**: star the teams that may come up on
  screen for puck drop, goals and wins.
- **Notifications** if you want them: 15 minutes before the game, puck drop,
  goals, goals against and the final score, each with its own switch. Click one
  to bring up the game.

## Install

```bash
omarchy plugin add https://github.com/miztertea/omahockey.git --enable
```

Then click the puck in the bar and pick your teams.

It needs nothing beyond what Omarchy comes with; it uses `curl` to reach the
NHL.

## Use

| | |
|---|---|
| Left click the bar | Show or hide the scorebug |
| Right click the bar | Schedule and settings |
| Click the scorebug | Goals and penalties |
| Click the button on its end | Your teams' other games |
| Right click the scorebug | Resize it: drag either end, then click the middle |

To move it, drag it along the bar like any other widget, or name a section
(`left`, `centerBegin`, `centerEnd`, `right` or `tray`):

```bash
omarchy bar move miztertea.omahockey --section right
```

For a hotkey, add a line like this to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + H", "Hockey scorebug", "omarchy-shell -q omahockey toggle")
```

Other commands: `tray`, `list`, `resize`, `card schedule`, `card settings`, `refresh`,
`state`, and `demo <name>` to see any situation without waiting for it
(`demo list`, `demo pp`, `demo win`; `demo off` to stop). `notify <kind>` sends
a sample notification: `soon`, `start`, `goal`, `against` or `final`.

## Settings

All in the card's Settings tab. They're kept in the widget's entry in
`~/.config/omarchy/shell.json`, so the widget has to be on the bar.

| Key | Default | |
|---|---|---|
| `teams` | none | Followed teams, highest priority first |
| `favorites` | the first team | Teams that may pop up |
| `showAtPuckDrop` | `true` | Show the scorebug when a favorite's game starts |
| `showGoals` | `true` | Pop up when a favorite scores |
| `celebrateWins` | `true` | Celebrate a win; pops up for favorites |
| `notifications` | `false` | Send desktop notifications for favorites. Needs `autoRefresh` |
| `notifySoon` | `true` | 15 minutes before the game |
| `notifyStart` | `true` | Puck drop |
| `notifyGoals` | `true` | A favorite scores |
| `notifyAgainst` | `false` | The other team scores |
| `notifyFinal` | `true` | Final score |
| `autoRefresh` | `true` | Update in the background |
| `barText` | `always` | Beside the puck in the bar: the score or next game `always`, only while a game is on (`live`), or `never` |
| `size` | `medium` | `small`, `medium`, `large` or `custom` |
| `scale` | `1` | How big `custom` is next to medium, 0.5 to 3. The slider and resizing set it |
| `monitor` | focused | A screen's name, such as `DP-1` |

The card takes its colors from your Omarchy theme; the scorebug keeps its
broadcast look on every theme. Both follow `omarchy display text size`.

## Data and network use

Everything comes from the NHL's public web services (`api-web.nhle.com`, and
logos from `assets.nhle.com`), fetched with `curl`. No account, ads or
tracking. Nothing is fetched until you pick a team.

- The league schedule every 30 minutes, and team records every 6 hours.
- While one of your games is on: that game every 10 seconds, and your other
  games every 20.
- Logos once a month.

The schedule, records and logos are cached in
`~/.cache/omarchy/miztertea.omahockey/`, so the bar isn't empty at login.

## Remove

```bash
omarchy plugin remove miztertea.omahockey
rm -r ~/.cache/omarchy/miztertea.omahockey
```

## Development

Needs `node` and `quickshell` for the tests, nothing beyond Omarchy to run.

```bash
node tests/model.test.js    # parsing the feeds
node tests/league.test.js   # teams, schedule, picking a game, cache
node tests/feed.test.js     # the real thing against a pretend NHL
sh tests/install.sh         # copy into the running shell and restart it
```

## License

[MIT](LICENSE). An unofficial fan project, not affiliated with or endorsed by
the NHL or its teams. Team names and logos belong to their owners.
