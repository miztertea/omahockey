![OmaHockey](preview.png)

# OmaHockey

Follow your hockey teams on [Omarchy](https://omarchy.org), with a live
broadcast-style scorebug that floats over whatever you're doing.

![The six designs, on a power play](docs/designs.png)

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
| Right click the bar | The menu: schedule, playoffs, designs and settings |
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

`omarchy-shell omahockey <command>` also takes:

| | |
|---|---|
| `toggle`, `tray`, `list` | The scorebug, its goals and penalties, the other games |
| `resize` | Arrange it, as a right click does |
| `card schedule` | The menu, at `schedule`, `playoffs`, `scorebug` or `settings` |
| `demo pp` | Any situation without waiting for it: `list`, `pp`, `win`, `so`... An unknown name lists them all, and `off` stops |
| `notify goal` | A sample notification: `soon`, `start`, `goal`, `against` or `final` |
| `refresh`, `state` | Ask the NHL again; what the plugin knows, as JSON |

## Settings

All in the menu, under Scorebug and Settings. They're kept in the widget's entry
in `~/.config/omarchy/shell.json`, so the widget has to be on the bar.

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

The menu takes its colors from your Omarchy theme; the scorebug keeps its
broadcast look on every theme. Both follow `omarchy display text size`.

## Data and network use

Everything comes from the NHL's public web services (`api-web.nhle.com`, and
logos from `assets.nhle.com`), fetched with `curl`. No account, ads or
tracking. Nothing is fetched until you pick a team.

- The league schedule every 30 minutes, and team records every 6 hours.
- While one of your games is on: that game, and one request for all your
  others, each time the league publishes a new copy. It says when the next one
  is due (every 20 seconds, last we looked), so there's no asking in between.
- The playoff bracket along with the records. Opening the Playoffs tab brings
  both up to date, and every 5 minutes while it's open.
- Logos once a month.

The schedule, records, bracket and logos are cached in
`~/.cache/omarchy/miztertea.omahockey/`, so the bar isn't empty at login.

## Remove

```bash
omarchy plugin remove miztertea.omahockey
rm -r ~/.cache/omarchy/miztertea.omahockey
```

## Development

| | |
|---|---|
| `Service.qml` | The long-lived half: ties the feed, the director and the scorebug together, and takes commands |
| `BarWidget.qml` | The puck in the bar, and the menu's anchor |
| `Notifier.qml` | Desktop notifications |
| `data/` | Getting the league's data and making sense of it. `Feed.qml` fetches; the `.js` files parse, and check everything on the way in |
| `lib/` | Settings, times and scores in words, demo games |
| `scorebug/` | `Director.qml` decides what's up and when, `ScorebugWindow.qml` where, and `ScoreBug.qml` draws it with one of the `designs/` made of `parts/` |
| `menu/` | A file for each tab |
| `i18n/` | Every string. Another language is another file |
| `tests/` | None of it ships |

The tests need Node 22, and all but the first an installed Omarchy:

```bash
node --test tests/unit/*.test.js            # parsing, schedule, bracket, settings
node --test tests/shell/*.test.js           # the real feed and director against a pretend NHL
sh tests/render.sh Designs out.png   # every design in every situation, in one picture
sh tests/render.sh Brackets out.png  # the playoffs, from projected to won
sh tests/render.sh Pages out.png     # the rest of the menu
sh tests/install.sh                  # put this checkout in the running shell
```

To test against a real game, record one and play it back:

```bash
node tests/record.js recordings CAR BOS     # each team's next game, start to finish
node tests/replay.js recordings/<file>      # every goal and final has to come up, once
node tests/replay.js recordings/<file> --screen --from 30   # on your screen, 30 minutes in
node tests/replay.js recordings/<file> --stats              # how the league published it
```

The recorder waits for the first game and stops 10 minutes after the last one
ends. Recordings stay out of the repo: the data is the NHL's.

### Adding a scorebug design

A design is one file in `scorebug/designs/`, built on `parts/Design.qml` from the
pieces beside it. The banners, tabs, lists, clicks and resizing come with it. Add
it to `DESIGNS` in `lib/Settings.js` and name it in `i18n/en.json` (`design.<id>`
and `designAbout.<id>`), then draw it in every situation with `tests/render.sh`.

## License

[MIT](LICENSE). An unofficial fan project, not affiliated with or endorsed by
the NHL or its teams. Team names and logos belong to their owners.
