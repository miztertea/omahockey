<p align="center"><img src="docs/logo.png" alt="OmaHockey" width="720"></p>

<p align="center"><b>The game, on top of whatever you're doing.</b><br>
A live broadcast scorebug for your NHL teams, made for <a href="https://omarchy.org">Omarchy</a>.</p>

<p align="center"><img src="preview.gif" alt="Carolina scores on the power play, Toronto pulls its goalie, and the Canes win" width="960"></p>

You can't always watch, but you can always know. OmaHockey floats a scorebug over
your desktop like the one on TV: it comes up at puck drop, celebrates when your
team scores, and stays out of the way of everything under it.

## What you get

**A scorebug that knows hockey.** Score, period, clock and shots, updated as fast
as the league publishes them. Tabs slide out for power plays, delayed penalties
and pulled goalies. Shootouts go attempt by attempt.

**The whole story, one click away.** Click the scorebug and it opens up. Before
the game: the matchup with its goalies, the players on a roll, who's a goal or two
from a milestone, both teams' last ten, every meeting ever, and where to watch.
During it: every goal and penalty, a map of the shots, who's leading the way, and
the numbers. After it: the three stars and the highlights. Click a goal to see who
set it up, and to watch it. Drag it to a corner and pin it to keep the stats up
all night.

**Everybody on the ice.** Projected lineups line by line on game day. Click any
player for their season, career, last five games, and how their top speed and
hardest shot compare with the league's. Click a team for its leaders, news,
roster, and the numbers hanging in its rafters. And when one of yours scores
their 200th, the scorebug says so.

![A player's page, a team's, and the projected lineups](docs/pages.png)

**Video and radio, no browser needed.** Every goal, big save and recap the league
puts up plays right in the panel, or over the whole screen. Can't watch? Click the headphones for your
team's own radio broadcast, or switch to the other one. Green waves around the puck
in the bar show that it's on.

![The preview of a game, and its numbers, shot map and videos](docs/panel.png)

**Six designs.** Barn Burner, Top Shelf, Face-Off, Fresh Sheet, Five-Hole and Bar
Down. Drag it anywhere along the top or bottom of the screen, at any size.

![The six designs, on a power play](docs/designs.png)

**Throwbacks.** Put the league back in its '70s, '80s, '90s or 2000s logos and
colors, from the NHL's own collection. The Canes are the Whalers again.

![The same game in '80s logos, with Carolina as the Hartford Whalers](docs/throwbacks.png)

**All of your teams.** Follow as many as you like, in order. When several play at
once, the top one gets the scorebug, and the rest are a click away as mini
scorebugs. A whole division, or the whole league, is one click too.

**And any other game.** Ring the bell of any game on the schedule or in the calendar
and it's treated like a favorite's: it comes up at puck drop, sends its
notifications, and is gone when it's over. Switch off the bell of one of your own
teams' games and that one stays quiet.

**The whole season on one page.** The calendar paints each day in the colors of
who plays, with the opponent and the time, or how it went, and frames the next one in
gold. See your own games,
everybody's, a division's, or click any of the 32 logos for that team's season, and the
whole page puts on its colors. Every
other night says how many games there are, and a click lists them.

![The calendar, with the games of the Canes and the Bruins](docs/calendar.png)

**The road to the Cup.** The playoff bracket as it would be if the season ended
today, with a lock on the teams that have clinched. Come spring it's the real one,
game by game, and through the summer it belongs to whoever won.

And so does every other spring since 1918. Pick a year from the champions along the
top, and the whole page puts on their colors. Press play along the bottom to see it
unfold, or drag to any night of it. Click a series for its games and who scored.

![The playoff bracket, with the Canes winning the Cup](docs/playoffs.png)

**The standings.** Every division at a glance: points, goal difference, the last
ten and the streak, with your teams picked out.

![The standings, with the Canes on top of the Metropolitan](docs/standings.png)

**The rest of your day.** The score or your next game sits in the bar, with the
schedule a right click away. You pick what shows and when: the whole game, only
the big moments, or nothing until you ask. Notifications are there if you want
them.

**Nothing else.** No account, no ads, no tracking. It's free, and it takes its
menu's colors and text size from your Omarchy theme.

## Install

```bash
omarchy plugin add https://github.com/miztertea/omahockey.git --enable
```

It asks where on the bar to go; Enter puts it beside the clock. Then click **Pick
your teams** in the bar. Put them in order, turn on the bell for those that may pop
up on screen, and turn on notifications if you want them. **Send a test** shows you one:

<p align="center"><img src="docs/teams.gif" alt="Opening the menu from the bar, picking three teams, moving one up, turning on another's bell, and turning on notifications" width="640"></p>

No game on? Under Settings, Scorebug, **Play a game** shows you the end of a close
one, and **Open the panel** all there is to see about it.

There's nothing else to install: it needs only what Omarchy comes with. If you've
removed `yt-dlp` or `ffmpeg`, videos and radio open in your browser instead.

It adds about 10 MB to the shell's memory, and a video some 230 MB while it's
open. About 80 MB of that, the system's video player, stays until the shell restarts.

### Update

```bash
omarchy plugin update miztertea.omahockey
omarchy restart shell
```

The new version starts with the shell, so don't skip the second line. Your teams
and settings stay as they are.

### Move to another computer

Your teams and settings are in `~/.config/omarchy/shell.json`, along with the rest of
your bar. Copy that file over, or keep it with your dotfiles, then on the new computer:

```bash
omarchy plugin add https://github.com/miztertea/omahockey.git --enable --yes
omarchy restart shell
```

It finds its settings and its place on the bar there. Copying all of
`~/.config/omarchy` brings the plugin itself too.

### Remove

```bash
omarchy plugin remove miztertea.omahockey
rm -r ~/.cache/omarchy/miztertea.omahockey
```

The second line is for the logos and pictures it saved. Removing it, or only
disabling it, takes it off the bar, and Omarchy forgets its settings with that. To
have them back later, keep a copy of its entry in `~/.config/omarchy/shell.json`.

## Use

| | |
|---|---|
| Left click the puck | Show or hide the scorebug |
| Right click the puck | The menu: schedule, standings, playoffs and settings |
| Click the scorebug | All about the game: goals, shots, stats, the preview before it and the recap after |
| Drag that panel by its top bar | Put it anywhere on the screen. Back near the scorebug, it snaps into place |
| Click its pin | It stays when the scorebug goes, until you close it |
| Click its headphones | Your team's radio broadcast, during a game. It goes on with the panel closed |
| Click a player or a team there | All about them |
| Click a goal | Who scored it, who set it up, and the clip once the league has it up |
| Move the mouse over a video | Play and pause, skip along it, the volume, and fullscreen, where space, the arrow keys, M and Escape work too |
| Click the button on its end | Your teams' other games. Click any of them to switch |
| Click a game in the schedule | Anybody's: a finished one opens with its recap, one to come with its preview, and one that's on is followed until you put it away |
| Right click a game there, or click its bell | Follow that one game, or keep it quiet. The bell on the game's panel does the same |
| Click a logo in the calendar | That team's games only. Again for your own. The arrow keys move by day and week, Page Up and Page Down by month, and Home is today |
| Click a year in the playoffs | That spring. The left and right arrows go a year back and on, Page Up and Page Down ten, Home is this season, up and down go game by game, and space plays it |
| Right click the scorebug | Arrange it: drag it to move, drag either end to resize, and click it when done |

Everything else is in the menu. What there is to see is on the left, and the
settings are on the right, on pages of their own. Each shows you what a change does
as you make it:

<table>
<tr>
<td width="50%" valign="top"><b>My Schedule</b><br>Your next game up top, what's coming and where to watch it, tonight's scores around the league, and your latest results</td>
<td width="50%" valign="top"><b>Settings: Scorebug</b><br>The designs with your own teams, how big, where, and when, on your own wallpaper</td>
</tr>
<tr>
<td valign="top"><img src="docs/schedule.png" alt="Schedule"></td>
<td valign="top"><img src="docs/scorebug.png" alt="Settings: Scorebug"></td>
</tr>
<tr>
<td width="50%" valign="top"><b>Settings: Bar</b><br>What to show between games and during one, and where</td>
<td width="50%" valign="top"><b>Settings: Hotkeys</b><br>For the scorebug, its panel, the radio and more</td>
</tr>
<tr>
<td valign="top"><img src="docs/bar.png" alt="Settings: Bar"></td>
<td valign="top"><img src="docs/hotkeys.png" alt="Settings: Hotkeys"></td>
</tr>
</table>

For a hotkey, click its button under Settings, Hotkeys, and press the keys. If
something else has them, it tells you what, and replaces it only if you say so.
Your Hyprland config stays as it is: turn the hotkey off and the old one is back.

Under Settings, Bar picks the icon, what's beside it, and where on the bar it
goes. It moves like any other widget too: drag it, or name a section (`left`,
`centerBegin`, `center`, `centerEnd`, `tray` or `right`). On a bar down the side
of the screen there's only the icon, and the rest is in its tooltip.

```bash
omarchy bar move miztertea.omahockey --section right
```

## Details

### Settings

All in the menu, under Settings. They're kept in the widget's entry
in `~/.config/omarchy/shell.json`, so the widget has to be on the bar.

| Key | Default | |
|---|---|---|
| `teams` | none | Followed teams, highest priority first |
| `favorites` | the first team | Teams that may pop up |
| `games` | none | Games with a bell of their own, by the league's number: `{ "2026020612": true }` follows one, and `false` keeps one of your teams' quiet. Cleared 12 hours after they start, once they're over |
| `show` | `game` | When the scorebug comes up for a favorite: the whole `game`, only for its big `moments` (goals, overtime, the final score), or never by itself (`asked`) |
| `finalHold` | `90` | Seconds it stays after a game: `30`, `90` or `300` |
| `fullscreen` | `over` | Show `over` fullscreen apps, or stay `behind` them |
| `notifications` | `false` | Send desktop notifications for favorites. Needs `autoRefresh` |
| `notifySoon` | `15` | Minutes before the game: `5`, `15`, `30` or `60`, or `0` for none |
| `notifyStart` | `true` | Puck drop |
| `notifyGoals` | `true` | A favorite scores |
| `notifyAgainst` | `false` | The other team scores |
| `notifyOvertime` | `true` | Overtime |
| `notifyFinal` | `true` | Final score |
| `autoRefresh` | `true` | Update in the background |
| `cacheLimit` | `100` | How many MB to keep on disk at most: `25`, `50`, `100` or `250` |
| `cacheDays` | `30` | Days to keep a picture nobody looks at: `7`, `30`, `90`, or `0` for ever |
| `barIcon` | `puck` | In the bar: `puck`, `sticks`, `skate`, `whistle`, `trophy`, a team's `logo`, or `none` |
| `barLogo` | `auto` | Whose logo that is: `auto` for your top team, or whoever plays in another game you follow on its day, or any team, like `BOS` |
| `barNextTeams` | `opponent`, or `both` with several teams | Between games: `both` teams, just the `opponent`, or `off` |
| `barNextWhen` | `time` | Between games: the `time`, a `countdown`, or `off` |
| `barLiveTeams` | `both` | During a game: `both` teams, just the `opponent`, or `off` |
| `barScore`, `barClock`, `barMore` | `true` | During a game: the score, the clock, and how many others are on |
| `hotkeys` | none | Such as `{ "scorebug": "SUPER + SHIFT + H" }`. Also for the `panel`, `pin`, `radio`, `games` and `menu` |
| `style` | `barnburner` | The design: `barnburner`, `topshelf`, `faceoff`, `freshsheet`, `fivehole` or `bardown` |
| `logos` | `today` | Whose logos and colors: `today`, or from the `2000s`, `90s`, `80s` or `70s` |
| `ownLogos` | none | Teams that go their own way, such as `{ "CAR": "80s" }`. In the menu, it's all under Teams |
| `size` | `medium` | `small`, `medium`, `large` or `custom` |
| `scale` | `1` | How big `custom` is next to medium, 0.5 to 3. The slider and resizing set it |
| `edge` | `top` | `top` or `bottom` of the screen |
| `x` | `0` | How far from the middle toward the left (`-1`) or right (`1`). Dragging sets it |
| `panelAt` | none | Where the panel about the game is, as shares of the screen: `{ "x": 0, "y": 0 }` is the top left. Dragging sets it |
| `monitor` | focused | A screen's name, such as `DP-1` |

The menu takes its colors from your Omarchy theme; the scorebug keeps its
broadcast look on every theme. Both follow `omarchy display text size`.

### Commands

`omarchy-shell omahockey <command>` takes:

| | |
|---|---|
| `toggle`, `tray`, `list` | The scorebug, the panel under it, the other games |
| `pin` | Keep that panel open when the scorebug goes, or not |
| `radio` | Your team's broadcast, on or off |
| `bell <game>` | Follow a game, by the league's number for it, or keep it quiet |
| `resize` | Arrange it, as a right click does |
| `card schedule` | The menu, at `schedule`, `calendar`, `standings`, `playoffs`, `teams`, `scorebug`, `bar`, `notifications`, `hotkeys` or `general` |
| `demo game` | The end of a close one. Or any situation by itself: `pp`, `so`, `list`, `panel`... An unknown name lists them all, and `off` stops |
| `notify goal` | A sample notification: `soon`, `start`, `goal`, `against`, `overtime` or `final` |
| `refresh`, `state` | Ask the NHL again; what the plugin knows, as JSON |

## Your data and the network

Everything comes from the NHL's public web services (`api-web.nhle.com`, and
logos from `assets.nhle.com`), fetched with `curl`. Nothing is fetched until you
pick a team or a game, or open the schedule.

- The league schedule every 30 minutes, from two weeks back, and the standings every 6 hours.
  The calendar gets the rest of a month when you open it, and a game you follow is looked
  up by itself if it has moved.
- While one of your games is on: that game, and one request for all your
  others, each time the league publishes a new copy. It says when the next one
  is due (every 20 seconds, last we looked), so there's no asking in between.
  With the schedule open, that goes for the rest of the league's games too, and
  for somebody else's game while you have it up.
- Past playoffs come with the plugin. Only the logos, the pictures and the goals of
  a game are asked for, as you look at them, and once a year's playoffs are on,
  their schedule.
- The playoff bracket along with the standings. Opening either tab brings both
  up to date, and every 5 minutes while it's open.
- More about a game while you have it open, once a minute during it and every 5
  otherwise, with pictures of the players from `assets.nhle.com`.
- With it, the list of its videos, or before it both teams' latest, from
  `forge-dapi.d3.nhle.com`, and their
  pictures from `media.d3.nhle.com`. A page that doesn't come is asked for again
  after 10 seconds.
- Before a game you have open: the lineups its writers expect, from
  `forge-dapi.d3.nhle.com`, the rosters, and the two teams' record from
  `records.nhl.com`. All about a player or a team when you open one. Each is good
  for 10 minutes.
- Who's close to a milestone, from `api.nhle.com`, every 3 hours but not during
  your teams' games.
- Radio while you listen, from the address the league gives for each team, played
  by `ffmpeg`, which comes with Omarchy too.
- A clip when you open it. `yt-dlp`, which comes with Omarchy, looks up the
  league's video at its host, Brightcove, and it streams from there.
- Logos once a month, and older ones when you pick them.

The schedule, standings, bracket, logos and pictures are cached in
`~/.cache/omarchy/miztertea.omahockey/`, so the bar isn't empty at login and a
page you've seen opens at once. A picture is fetched once, and again after a week
if it's still in use. Settings, General shows how much space it all takes, sets
how much it may and for how long, opens the folder, and clears it.

## Development

| | |
|---|---|
| `Service.qml` | The long-lived half: ties the feed, the director and the scorebug together, and takes commands |
| `BarWidget.qml` | The puck in the bar, and the menu's anchor |
| `Notifier.qml` | Desktop notifications |
| `Radio.qml` | The teams' radio broadcasts |
| `Hotkeys.qml` | Puts the hotkeys into Hyprland while it runs |
| `data/` | Getting the league's data and making sense of it. `Feed.qml` fetches the games and `Almanac.qml` everything else; the `.js` files parse, and check everything on the way in |
| `lib/` | Settings, times and scores in words, demo games |
| `scorebug/` | `Director.qml` decides what's up and when, `ScorebugWindow.qml` where, and `ScoreBug.qml` draws it with one of the `designs/` made of `parts/`, with what opens under it in `panel/` |
| `menu/` | A file for each tab, with those of the settings in `settings/`, made of `controls/` |
| `i18n/` | Every string. Another language is another file |
| `tests/` | Comes along when you install it, but never runs |
| `tools/` | `springs.js` adds the latest finished playoffs to `data/springs.json`, once a year |

The tests need Node 22, and all but the first an installed Omarchy:

```bash
node --test tests/unit/*.test.js            # parsing, schedule, bracket, settings
node --test tests/shell/*.test.js           # the real feed and director against a pretend NHL
sh tests/render.sh Designs out.png   # every design in every situation, in one picture
sh tests/render.sh Panels out.png    # every page of the panel under it
sh tests/render.sh Brackets out.png  # the playoffs, from projected to won
sh tests/render.sh Standings out.png # the league table
sh tests/render.sh Pages out.png     # the schedule and the settings
sh tests/render.sh Throwbacks out.png # every team in every era
sh tests/install.sh                  # put this checkout in the running shell, over the installed one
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
it to `DESIGNS` in `lib/Settings.js` and name it in `i18n/en.json` (`design.<id>`),
then draw it in every situation with `tests/render.sh`.

## License

[MIT](LICENSE). An unofficial fan project, not affiliated with or endorsed by
the NHL or its teams. Team names and logos belong to their owners.
