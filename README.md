![OmaHockey](preview.png)

# OmaHockey

Follow your hockey teams on [Omarchy](https://omarchy.org), with a live
broadcast-style scorebug that floats over whatever you're doing.

- **The scorebug**: score, period, clock and shots, with tabs for power plays,
  delayed penalties and empty nets, shootout attempts, and a list of the
  game's goals and penalties.
- **Six designs** to pick from: Barn Burner, Top Shelf, Face-Off, Fresh Sheet,
  Five-Hole and Bar Down.
- **As many teams as you like**: when several play at once, the top one in your
  list is shown. A button on the scorebug lists the rest as mini scorebugs;
  click one to switch.
- **The playoff bracket**: as it would be if the season ended today, with a lock
  on the teams that have clinched, then the real thing, series by series.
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
| Right click the bar | Schedule, scorebug designs and settings |
| Click the scorebug | Goals and penalties |
| Click the button on its end | Your teams' other games |
| Right click the scorebug | Arrange it: drag it along the top or bottom of the screen, drag either end to resize, then click it when done |

To move it, drag it along the bar like any other widget, or name a section
(`left`, `centerBegin`, `centerEnd`, `right` or `tray`):

```bash
omarchy bar move miztertea.omahockey --section right
```

For a hotkey, add a line like this to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + H", "Hockey scorebug", "omarchy-shell -q omahockey toggle")
```

Other commands: `tray`, `list`, `resize`, `card schedule`, `card playoffs`, `card scorebug`, `card settings`, `refresh`,
`state`, and `demo <name>` to see any situation without waiting for it
(`demo list`, `demo pp`, `demo win`; `demo off` to stop; `demo playoffs` opens
last spring's bracket). `notify <kind>` sends
a sample notification: `soon`, `start`, `goal`, `against` or `final`.

## Settings

All in the card's Scorebug and Settings tabs. They're kept in the widget's entry in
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
| `style` | `barnburner` | The design: `barnburner`, `topshelf`, `faceoff`, `freshsheet`, `fivehole` or `bardown` |
| `size` | `medium` | `small`, `medium`, `large` or `custom` |
| `scale` | `1` | How big `custom` is next to medium, 0.5 to 3. The slider and resizing set it |
| `edge` | `top` | `top` or `bottom` of the screen |
| `x` | `0` | How far from the middle toward the left (`-1`) or right (`1`). Dragging sets it |
| `monitor` | focused | A screen's name, such as `DP-1` |

The card takes its colors from your Omarchy theme; the scorebug keeps its
broadcast look on every theme. Both follow `omarchy display text size`.

## Data and network use

Everything comes from the NHL's public web services (`api-web.nhle.com`, and
logos from `assets.nhle.com`), fetched with `curl`. No account, ads or
tracking. Nothing is fetched until you pick a team.

- The league schedule every 30 minutes, and team records every 6 hours.
- While one of your games is on: that game, and one request for all your
  others, each time the league publishes a new copy. It says when the next one
  is due (every 20 seconds, last we looked), so there's no asking in between.
- The playoff bracket along with the records. Opening
  the Playoffs tab brings both up to date, and every 5 minutes while it's open.
- Logos once a month.

The schedule, records, bracket and logos are cached in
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
node tests/playoffs.test.js # who is in the bracket, and where
node tests/feed.test.js     # the real thing against a pretend NHL
sh tests/looks.sh out.png    # every scorebug design in every situation
sh tests/bracket.sh out.png # the playoff bracket, projected to won
node tests/record.test.js   # recording a game, and playing it back
sh tests/install.sh         # copy into the running shell and restart it
```

To test against a real game, record one and play it back:

```sh
node tests/record.js recordings CAR BOS    # each team's next game, start to finish
node tests/replay.js recordings/<file>             # a whole evening in minutes: every goal and final must come up
node tests/replay.js recordings/<file> --screen --from 30   # watch it on the scorebug, from 30 minutes in
node tests/replay.js recordings/<file> --stats     # how often the league published, and how late
```

The recorder waits for the first game, and stops 10 minutes after the last one
ends. It keeps every reply with its time and headers. Recordings stay out of
the repo: the data is the NHL's.

### Adding a scorebug design

A design is one file in `bugs/`, built on `Look.qml` from the pieces beside it.
The banners, tabs, lists, clicks and resizing come with it. Add it to `STYLES`
in `League.js` and name it in `i18n/en.json` (`bug.<id>` and `bugAbout.<id>`),
then run `tests/looks.sh` to see it in every situation.

## License

[MIT](LICENSE). An unofficial fan project, not affiliated with or endorsed by
the NHL or its teams. Team names and logos belong to their owners.
