# Contributing

Bug reports, translations and scorebug designs are all welcome. For something larger,
open an issue first, so nobody works for nothing.

Fork it, make your change on a branch, and open a pull request. The tests have to pass, and
the maintainer merges. Security problems go [another way](SECURITY.md).

## How it's put together

| | |
|---|---|
| `Service.qml` | The long-lived half: ties the feed, the director and the scorebug together, and takes commands |
| `BarWidget.qml` | The puck in the bar, and the menu's anchor |
| `Notifier.qml` | Desktop notifications |
| `Webhooks.qml` | The same to other services; `lib/Webhooks.js` has how each wants them |
| `Tuner.qml`, `Radio.qml` | Which radio broadcast is on, and what plays it |
| `Hotkeys.qml` | Puts the hotkeys into Hyprland while it runs |
| `data/` | Getting the league's data and making sense of it. `Feed.qml` fetches the games and `Almanac.qml` everything else; the `.js` files parse, and check everything on the way in |
| `lib/` | Settings, times and scores in words, demo games |
| `scorebug/` | `Director.qml` decides what's up and when, `ScorebugWindow.qml` where, and `ScoreBug.qml` draws it with one of the `designs/` made of `parts/`, with what opens under it in `panel/` |
| `menu/` | A file for each tab, with those of the settings in `settings/`, and parts of the larger ones in `calendar/` and `playoffs/`, made of `controls/` |
| `i18n/` | Every string. Another language is another file |
| `tests/` | Comes along when you install it, but never runs |
| `tools/` | `report.sh` gathers what a bug report needs, and `springs.js` adds the latest finished playoffs to `data/springs.json`, once a year |

## Testing

`sh tests/all.sh` runs all that need no screen, as GitHub does for every change. GitHub also
draws each of the pictures below, with `OFFLINE=1`, and an error in one fails too. They need
Node 22 and Omarchy. Or one at a time:

```bash
node --test tests/unit/*.test.js       # parsing, schedule, bracket, settings
node --test tests/shell/*.test.js      # the real feed, director, menu and webhooks, against pretend servers
sh tests/lint.sh                       # qmllint, with Omarchy's own modules, and no line over 120
sh tests/render.sh Designs out.png     # every design in every situation, in one picture
sh tests/render.sh Panels out.png      # every page of the panel under it
sh tests/render.sh Brackets out.png    # the playoffs, from projected to won
sh tests/render.sh Standings out.png   # the league table
sh tests/render.sh Pages out.png       # the schedule and the settings
sh tests/render.sh Throwbacks out.png  # every team in every era
sh tests/install.sh                    # put this checkout in the running shell, over the installed one
```

To test against a real game, record one and play it back:

```bash
node tests/record.js recordings CAR BOS                    # each team's next game, start to finish
node tests/replay.js recordings/<file>                     # every goal and final has to come up, once
node tests/replay.js recordings/<file> --screen --from 30  # on your screen, 30 minutes in
node tests/replay.js recordings/<file> --stats             # how the league published it
```

The recorder waits for the first game and stops 10 minutes after the last one
ends. Whole recordings stay out of the repo: the data is the NHL's.

### Scenes

The one piece of them that's in the repo is `tests/scenes/scenes.jsonl.gz`: short scenes cut from
real games, one for each thing that has gone wrong or could, such as a whistle learned late, a goal
entered off by 2 seconds or a lost network. Teams and players in it are made up, and only the clock
readings and what happened when are real. Those marked `made_up` in the list have been changed, for
what nobody has recorded yet. `sh tests/all.sh` runs them twice:

```bash
node --test tests/unit/scenes.test.js    # each in pretend time, in a second
node --test tests/shell/scenes.test.js   # all at once through the real Feed, in about 4 minutes
node tests/scenes.js recordings/<file> 0 15 25 35   # the same measures over a whole recording
```

To add a scene, add it to `tests/scenes/scenes.json`: a name, the start of the recording's file
name, which of its games (1 or 2), and `from` and `to` in minutes into it, with about a minute
before what it's about. `skip` cuts ranges of minutes out of a long stop, `drop` loses them as a lost
network would, and `edits` changes what was recorded, see `tests/cut.js`. `delay` is the seconds to
run behind, 25 if left out, and `feed: "scores"` plays the scores feed; such a scene runs in pretend
time only. Then rebuild the file with
`node tests/cut.js <folder of recordings>`, which needs the recordings of every scene. In
`tests/unit/scenes.test.js`, say in `HOLDS` how to tell that the scene holds what it's named after,
and write down in its `expect` what the clock does and what comes up, once you've checked that it's
right.

For the same reason, the pictures in the README are of a made-up league. This turns a recording
into one, with other teams, names, faces and numbers, and makes a copy of the plugin that asks
it instead of the NHL:

```bash
node tests/league/serve.js <folder> 178                    # from its 178th minute; the copy is in <folder>/plugin
```

`tests/league/serve.js` says what else it needs.

## Adding a scorebug design

A design is one file in `scorebug/designs/`, built on `parts/Design.qml` from the
pieces beside it. The banners, tabs, lists, clicks and resizing come with it. Add
it to `DESIGNS` in `lib/Settings.js` and name it in `i18n/en.json` (`design.<id>`),
then draw it in every situation with `tests/render.sh`.

## Adding a language

Copy `i18n/en.json` to your language's code, such as `fr.json`, and translate the values.
What's missing falls back to English. `%1` and the like are filled in, so keep them, in
whatever order your language needs. What the league writes itself stays as it is: names, penalties,
and short forms such as a W3 streak.

## Releasing

Everybody gets what's on `main` with their next update, so it has to work at all times, and
only takes pull requests. For a release, merge one with the version in `manifest.json` and
what's new in `CHANGELOG.md`, and push a tag: `git tag v1.2.3 && git push origin v1.2.3`.
GitHub tests it and writes the release, which can't be changed after.
