<p align="center"><img src="docs/logo.png" alt="OmaHockey" width="720"></p>

<p align="center"><b>The game, on top of whatever you're doing.</b><br>
A live, broadcast-style NHL scorebug for <a href="https://omarchy.org">Omarchy</a>, and everything that goes with it.</p>

<p align="center">
<a href="https://github.com/miztertea/omahockey/actions/workflows/test.yml"><img src="https://github.com/miztertea/omahockey/actions/workflows/test.yml/badge.svg" alt="Tests"></a>
<a href="https://omarchy.org"><img src="https://img.shields.io/badge/Omarchy-4.6-7aa2f7" alt="For Omarchy 4.6"></a>
<a href="https://github.com/miztertea/omahockey/releases"><img src="https://img.shields.io/github/v/release/miztertea/omahockey?color=bb9af7" alt="Latest release"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-9ece6a" alt="MIT license"></a>
</p>

<p align="center">
<a href="#quickstart">Quickstart</a> ·
<a href="#features">Features</a> ·
<a href="#install">Install</a> ·
<a href="#controls">Controls</a> ·
<a href="#settings">Settings</a> ·
<a href="#privacy-and-network">Privacy</a> ·
<a href="#questions">Questions</a> ·
<a href="CONTRIBUTING.md">Contributing</a>
</p>

<p align="center"><img src="preview.gif" alt="The Omaha Owls score on the power play against the Reno Rockets, the panel opens on the goals, and the Owls win" width="960"></p>

<p align="center"><sub>The teams, players and numbers in these pictures are made up. On your screen they're the NHL's.</sub></p>

It comes up at puck drop, celebrates when your team scores, and leaves when the game
is over. No account, no ads, no tracking, and no browser.

## Quickstart

```bash
omarchy plugin add https://github.com/miztertea/omahockey.git --enable
```

## Features

| | |
|---|---|
| **Live scorebug** | Score, clock, period, shots, power plays, pulled goalies and shootouts, in six designs |
| **Game panel** | The score by period, goals, penalties, a shot map, stats, lineups, player and team pages, recaps |
| **Radio** | Any game's broadcast, from either team's booth, with the play-by-play as it comes in |
| **Video** | The league's clips, without a browser |
| **Calendar** | The whole season, for your teams, a division or any one team |
| **Standings** | All four divisions on one page |
| **Playoffs** | This season's bracket, and every one since 1918, game by game |
| **Notifications** | Goals, fights, power plays, hat tricks, the final score and more, each on its own switch |
| **Bar** | The score or your next game, on any side of the screen, in a line you build yourself |
| **Keybindings** | For the scorebug, the panel, the radio and more, set in the menu |
| **Throwbacks** | Logos and colors of the '70s, '80s, '90s and 2000s |
| **Your theme** | The menu takes its colors, font and text size from Omarchy |

### Click the scorebug for the whole story

<p align="center"><img src="docs/panel.webp" alt="The panel under the scorebug: the score by period, the three stars and the goals, a goal and its clip, the shot map, stats, a team, a player and videos" width="640"></p>

| Before the game | During it | After it |
|---|---|---|
| Goalies and projected lineups | The score by period, every goal, and the penalties | The three stars |
| Who's hot, who's hurt, who's near a milestone | Every shot, on the rink and in a list, by period | The recap and highlights |
| Last ten, head to head, where to watch | Team stats, and who leads the way | Every goal, with its clip |

Click any player or team in it for a page of their own. Drag the panel anywhere and pin
it to keep it up.

![The preview of a game, every shot of one on the ice and in a list, and a finished game with its three stars](docs/pages.webp)

### Listen in

<p align="center"><img src="docs/radio.webp" alt="The Radio page: the matchup, the player, the play-by-play, and what else is on the air" width="900"></p>

Pick any game that's on the air, and either team's booth. It plays on with the menu closed,
whatever the scorebug shows, and through the postgame. A game you listen to joins the ones
you follow. Broadcasts start about half an hour before the game.

### Relive any playoffs since 1918

<p align="center"><img src="docs/playoffs.webp" alt="Picking 2006, dragging through its playoffs until the Owls win the Cup, then 1980 and another champion" width="900"></p>

Pick a champion along the top, and press play or drag along the bottom. Click a series
for its games and who scored. This season's bracket shows where things stand today.

### See the whole season

<p align="center"><img src="docs/calendar.webp" alt="The calendar changing from two teams' games to one's, another's and a third's, and on to February" width="900"></p>

Click a logo for that team's season. Click a bell to follow any one game, whoever plays.

<table>
<tr>
<td width="50%" valign="top"><b>My Schedule</b><br>What's next and where to watch it, tonight's scores, and your latest results</td>
<td width="50%" valign="top"><b>Standings</b><br>Points, goal difference, the last ten and the streak</td>
</tr>
<tr>
<td valign="top"><img src="docs/schedule.png" alt="My Schedule"></td>
<td valign="top"><img src="docs/standings.png" alt="The standings"></td>
</tr>
</table>

### It wears your theme

<p align="center"><img src="docs/themes.webp" alt="The menu in Tokyo Night, Everforest, Gruvbox, Rosé Pine, Kanagawa, Ethereal, Hackerman and Retro 82, on a different page each time" width="900"></p>

Switch your Omarchy theme and the menu switches with it: colors, font and text size, dark
or light. Nothing to set.

### Make it yours

Six designs, any size, along the top or bottom of the screen:

![Barn Burner, Top Shelf, Face-Off, Fresh Sheet, Five-Hole and Bar Down, on a power play](docs/designs.webp)

Pick a decade under **Settings → Teams**, and everybody wears what they wore then. In the '80s,
the Canes are the Whalers.

<table>
<tr>
<td width="50%" valign="top"><b>Scorebug</b><br>How it looks, where, and when</td>
<td width="50%" valign="top"><b>Menu Bar</b><br>Build your own line, piece by piece</td>
</tr>
<tr>
<td valign="top"><img src="docs/scorebug.png" alt="Settings: Scorebug"></td>
<td valign="top"><img src="docs/bar.png" alt="Settings: Menu Bar"></td>
</tr>
<tr>
<td valign="top"><b>Notifications</b><br>What for, and how they read. Webhooks are under them</td>
<td valign="top"><b>General</b><br>What it downloads and keeps, and the keybindings</td>
</tr>
<tr>
<td valign="top"><img src="docs/notifications.png" alt="Settings: Notifications"></td>
<td valign="top"><img src="docs/general.png" alt="Settings: General"></td>
</tr>
</table>

## Install

```bash
omarchy plugin add https://github.com/miztertea/omahockey.git --enable
```

Then click **Pick your teams** in the bar:

<p align="center"><img src="docs/teams.webp" alt="Picking three teams in the menu, moving one up, ringing its bell, and looking at the scorebug's settings" width="560"></p>

The highest team gets the scorebug when several play at once. A bell means it may pop up
and notify you.

**No game on?** Under **Settings → Scorebug**, the **Scorebug** button beside Preview plays the end of a close one.

### Requirements

| | |
|---|---|
| Omarchy | Made and tested on 4.6 |
| `curl` | Comes with Omarchy |
| `yt-dlp`, `ffmpeg` | Come with Omarchy. Without them, videos and radio open in your browser |

### Update, move and remove

| | |
|---|---|
| **Update** | `omarchy plugin update miztertea.omahockey`, then `omarchy restart shell`. Your settings stay |
| **Move to another computer** | Copy `~/.config/omarchy/shell.json`, install it there, then `omarchy restart shell` |
| **Remove** | `omarchy plugin remove miztertea.omahockey`, and `rm -r ~/.cache/omarchy/miztertea.omahockey` for the pictures and pages it saved |

Omarchy forgets a plugin's settings when you remove or disable it. To have them back
later, keep a copy of its entry in `~/.config/omarchy/shell.json`.

## Controls

| In the bar | |
|---|---|
| Left click | Show or hide the scorebug |
| Right click | Open the menu |

| Scorebug | |
|---|---|
| Click | Open or close the game panel |
| Click the button on its end | Your teams' other games. Click one to switch |
| Right click | Arrange it: drag to move, drag an end to resize, click when done |

| Game panel | |
|---|---|
| Drag its top bar | Put it anywhere. Near the scorebug, it snaps back |
| Pin | Keep it up after the scorebug goes |
| Headphones | This game's radio broadcast. It plays on with the panel closed |
| Bell | Follow this one game, or keep it quiet |
| Click a goal, a player or a team | All about it |

| Menu | |
|---|---|
| Click a game | Its preview, its recap, or the live game |
| Drag its top bar | Put it anywhere. Near its place under the bar, it snaps back |
| Pin | Keep it up while you do something else |
| Right click a game, or click its bell | Follow it, or keep it quiet |
| Radio | Click a game on the air to listen. Space starts and stops it |
| Keys | Tab or the arrows to anything, H, J, K and L too. Return or Space for a click, Escape to close |
| Page keys | 1 to 5 for the pages, 6 for the settings |
| Layout keys | Shift with left and right moves a piece of the bar's line, or of a notification |
| Calendar keys | On a day, arrows by day and week, Page Up and Page Down by month, Home for today |
| Playoffs keys | Left and right by year, Page Up and Page Down by ten, up and down by game, also in an open series, Space to play, Home for this season |

| Videos | |
|---|---|
| Fullscreen keys | Space to pause, arrows to skip and for the volume, M to mute, Escape to leave |

**Keybindings** are yours to pick under Settings, General. If something else has the keys, it says
what, and only takes them over if you agree. Your Hyprland config isn't touched.

## Settings

It's all in the menu, and each setting shows what it does as you change it. For those who
like files, it's in the widget's entry in `~/.config/omarchy/shell.json`:

<details>
<summary><b>Every setting</b></summary>

| Key | Default | |
|---|---|---|
| `teams` | none | Followed teams, highest priority first |
| `favorites` | the first team | Teams that may pop up |
| `games` | none | Games with a bell of their own, by the league's number: `{ "2026020612": true }` follows one, and `false` keeps one of your teams' quiet. Cleared 12 hours after they start, once they're over |
| `show` | `game` | When the scorebug comes up by itself for a favorite: the full `game`, only for `moments` you pick, or never (`asked`) |
| `upGoals`, `upMilestone`, `upOvertime`, `upWin`, `upLoss` | `true` | The moments: a favorite's goal, a milestone, overtime, a win or a loss |
| `upStart`, `upPeriod`, `upPowerPlay`, `upAgainst` | `false` | And the puck drop, the second and third period, a favorite's power play or the other team's goal |
| `upFor` | `12` | Seconds it stays for a moment: `6`, `8`, `10`, `12`, `20`, `30` or `60` |
| `finalHold` | `90` | Seconds it stays after a game: `30`, `60`, `90`, `180` or `300` |
| `fullscreen` | `over` | Show `over` fullscreen apps, or stay `behind` them |
| `notifications` | `false` | Send desktop notifications for favorites. Needs `autoRefresh` |
| `webhooks` | none | Where else to send notifications, each with events of its own: see [Webhooks](#webhooks) |
| `notifySoon` | `15` | Minutes before the game: `5`, `15`, `30` or `60`, or `0` for none |
| `notifyStart` | `true` | Puck drop |
| `notifyGoals` | `true` | A favorite scores |
| `notifyAgainst` | `false` | The other team scores |
| `notifyOvertime` | `true` | Overtime |
| `notifyFinal` | `true` | Final score |
| `notifyPeriod`, `notifyBreak`, `notifyShootout` | `false` | The second or third period starts, a period ends, a shootout |
| `notifyPowerPlay`, `notifyKill` | `false` | A favorite's power play, or the other team's |
| `notifyHatTrick`, `notifyMilestone`, `notifyFight`, `notifyPulled` | `false` | A hat trick, a round number for one of your players, a fight, a pulled goalie |
| `notifyOff` | `false` | A game is postponed or canceled |
| `noteIcon` | `logo` | The picture on a notification: the `logo` of the team it's about, always `mine`, `none`, or an icon such as `puck`, the same as in the bar |
| `noteTop`, `noteBottom` | `["matchup", "clock"]`, `["player", "message"]` | Its two lines, from `message`, `player`, `score`, `clock` and `matchup` |
| `autoRefresh` | `true` | Background refresh. Off, only what you have open is kept up to date |
| `delay` | `25` | Seconds to run behind the game, 0 to 120, to match your broadcast. While play is on, the clock only counts; it's put right when play stops, and under 25 that happens more often |
| `cacheLimit` | `100` | How many MB to keep on disk at most: `25`, `50`, `100`, `250` or `500` |
| `everyStats` | `1` | Minutes between looks at a live game you have open: `0.5`, `1` or `5` |
| `everyVideos` | `5` | The same for its videos: `2`, `3`, `5`, `10` or `30` |
| `everySchedule` | `30` | The same for this week's schedule: `15`, `30` or `60` |
| `everyStandings` | `360` | The same for the standings and the bracket: `180`, `360` or `720` |
| `everyPages` | `60` | The same for a player or a team you have open: `30`, `60` or `180` |
| `cacheDays` | `30` | Days to keep a picture nobody looks at: `7`, `14`, `30`, `90`, or `0` for ever |
| `barNext` | puck, opponent (both teams if you follow several), day and time | The line in the bar between games, a list of bricks: see below |
| `barLive` | puck, teams, score, period, clock, and how many more are on | The same during a game |
| `barFinal` | `30` | Minutes a final score stays, in the bar and when you open the scorebug, before your next game takes its place: `15`, `30`, `60` or `120`, or `0` for none |
| `hotkeys` | none | The keybindings, such as `{ "scorebug": "SUPER + SHIFT + H" }`. Also for the `panel`, `pin`, `radio`, `games` and `menu` |
| `style` | `barnburner` | The design: `barnburner`, `topshelf`, `faceoff`, `freshsheet`, `fivehole` or `bardown` |
| `logos` | `today` | Whose logos and colors: `today`, or from the `2000s`, `90s`, `80s` or `70s` |
| `ownLogos` | none | Teams that go their own way, such as `{ "CAR": "80s" }`. In the menu, it's all under Teams |
| `size` | `medium` | `small`, `medium`, `large` or `custom` |
| `scale` | `1` | How big `custom` is next to medium, 0.5 to 3. The slider and resizing set it |
| `edge` | `top` | `top` or `bottom` of the screen |
| `x` | `0` | How far from the middle toward the left (`-1`) or right (`1`). Dragging sets it |
| `menuAt` | none | Where the menu is, the same way as `panelAt` |
| `panelAt` | none | Where the panel about the game is, as shares of the screen: `{ "x": 0, "y": 0 }` is the top left. Dragging sets it |
| `monitor` | focused | A screen's name, such as `DP-1` |

`barNext` and `barLive` are lists of bricks, in the order they show. **Settings → Menu Bar** writes them for you, or do it by hand:

```json
"barNext": ["our.logo", "at", "their.logo", "bar", "day", "time"]
```

| Bricks | |
| --- | --- |
| A side and what of it, like `our.logo` | `our`, `their`, `away` or `home`, with `logo`, `abbrev`, `name`, `record`, `place`, `points`, `streak`, `lastTen` or `goals` (the difference). In `barLive` also `score` and `shots` |
| The game | `at` (vs or @), `tv` and `arena` |
| Only in `barNext` | `day`, `date`, `time`, `countdown` and `last` (your last result) |
| Only in `barLive` | `score`, `period`, `clock`, `situation` (a power play or an empty net), `goal` (the latest) and `more` (how many other games you follow are on) |
| Marks | `dot`, `bar`, `dash`, `slash`, `bullet` and `space` |
| Icons | `puck`, `sticks`, `skate`, `whistle`, `trophy`, `siren`, `fire`, `bolt`, `star`, `crown`, `calendar`, `clockFace`, `screen` and `stadium` |
| Any team's logo | `logo.BOS` |
| Your own words | `text.Go Canes`, up to 24 letters |

</details>

<details>
<summary><b>Commands</b>, for scripts and your own key bindings</summary>

`omarchy-shell omahockey <command>` takes:

| | |
|---|---|
| `toggle`, `tray`, `list` | The scorebug, the panel under it, the other games |
| `pin` | Keep that panel open when the scorebug goes, or not |
| `radio` | Stops the radio, or starts the last broadcast again, or your top team's |
| `bell <game>` | Follow a game, by the league's number for it, or keep it quiet |
| `resize` | Arrange it, as a right click does |
| `card schedule` | The menu, at `schedule`, `calendar`, `standings`, `playoffs`, `radio`, `teams`, `scorebug`, `bar`, `notifications`, `general` or `about` |
| `demo game` | The end of a close one. Or any situation by itself: `pp`, `so`, `list`, `panel`... An unknown name lists them all, and `off` stops |
| `notify goal` | A sample notification: `soon`, `start`, `goal`, `against`, `overtime`, `final`... An unknown name lists them all |
| `refresh`, `state` | Ask the NHL again; what the plugin knows, as JSON |

</details>

## Webhooks

Under **Settings → Notifications → Webhooks**, add as many as you like. Each has its own events
and layout, so Discord can get all of it and Home Assistant only the goals. They work with the
desktop notifications off too, but need **Background Refresh** just the same. **Send test** shows
what the service answered.

| Service | What it needs |
|---|---|
| Discord | The channel's webhook URL |
| Home Assistant | `http://<your server>:8123/api/webhook/<your webhook ID>` |
| ntfy | The topic's URL, such as `https://ntfy.sh/your-topic`, and a token if it's protected |
| Telegram | Your bot's token, and the ID of the chat |
| Gotify | The server's URL, and an application's token |
| Slack / Mattermost | The incoming webhook's URL |
| Generic JSON | Any URL that takes a `POST`: n8n, Node-RED, a script of your own |

Home Assistant and Generic JSON get all of it:

```json
{
  "source": "omahockey", "event": "goal", "test": false,
  "title": "Canes goal!", "message": "Stankoven · BOS 1–4 CAR · 2nd 8:46",
  "game_id": "2026020612", "state": "LIVE", "period": 2, "period_type": "REG", "clock": "8:46",
  "away": "BOS", "home": "CAR", "away_name": "Bruins", "home_name": "Canes",
  "away_score": 1, "home_score": 4,
  "team": "CAR", "team_name": "Canes", "player": "Stankoven",
  "color": "#CE1126", "rgb": [206, 17, 38]
}
```

`event` is one of `soon`, `start`, `period`, `break`, `overtime`, `shootout`, `goal`, `against`,
`hatTrick`, `milestone`, `powerPlay`, `kill`, `pulled`, `fight`, `off` and `final`. To flash a
light in the team's color when yours scores:

```yaml
triggers:
  - trigger: webhook
    webhook_id: your-webhook-id
    local_only: true
conditions:
  - "{{ trigger.json.event == 'goal' }}"
actions:
  - action: light.turn_on
    target: { entity_id: light.living_room }
    data: { rgb_color: "{{ trigger.json.rgb }}", flash: long }
```

The URLs and tokens are as good as passwords. They're in `~/.config/omarchy/shell.json` as they
are, so leave `webhooks` out if you share that file.

## Privacy and network

Everything comes from the NHL's own public web services, over HTTPS. Nothing about you is
sent anywhere, and nothing is fetched until you pick a team or open the menu. If you set up
a [webhook](#webhooks), the events you picked for it go to that address, and nothing else does.

| What | From | When |
|---|---|---|
| Scores | `api-web.nhle.com` | During your games, each time the league publishes: about every 20 seconds |
| Schedule | `api-web.nhle.com` | This week's every 30 minutes, the next two twice a day, and the rest of the season every 3 days. A day that's over, once |
| Standings and bracket | `api-web.nhle.com` | Every 6 hours, and every 5 minutes while you look at them |
| Milestones | `api.nhle.com` | Every 3 hours, but not during your games |
| A game, a player, a team | `api-web.nhle.com`, `records.nhl.com`, `forge-dapi.d3.nhle.com` | Your current or next game and its two teams ahead of time, twice a day at most and once more when it has started. A player when you point at one. Then while you look: a live game every minute, its videos every 5, a player or a team every hour |
| Logos and photos | `assets.nhle.com`, `media.d3.nhle.com` | Once, then from your disk. After a week or a month it asks whether they've changed, and only then gets them again |
| Clips | The league's video host, Brightcove | When you play one |
| Radio | The team's own stream | While you listen |
| Its play-by-play | `api-web.nhle.com` | About every 20 seconds, while you listen or have the Radio page open |
| Past playoffs | They come with the plugin. Who scored is from `api-web.nhle.com` | When you open a series |

Live games go first, and everything else waits its turn: no page once 60 were asked for in the
last minute, pictures a few at a time, and nothing for a while if the league says it's too many. Pick how often to look for
the rest under Settings, General. Pictures and logos come at 2 MB a second at most.

To stop all background updates, turn off **Background Refresh** under Settings, General.
What you have open still keeps up. That page also shows how much was downloaded in the last hour
and day and for what, clips and radio aside, and how much space the saved pictures and pages take, with a
limit to set. They're in `~/.cache/omarchy/miztertea.omahockey/`.

## Questions

| | |
|---|---|
| **Can I watch games with it?** | No. It plays the clips the league puts up for free, and the teams' radio broadcasts. The panel says which channels have the game |
| **Why isn't the play-by-play in step with the radio?** | They come separately, so either can be a little ahead. The **Broadcast Delay** under Settings, Scorebug, holds back the play-by-play |
| **Will it spoil my stream?** | It can be ahead of one. Raise the **Broadcast Delay** under Settings, Scorebug, until they match. Or set the scorebug to come up only when you open it, and turn off notifications, or turn off that game's bell |
| **Is it heavy?** | About 10 MB of memory. A video takes some 230 MB while it's open, and about 80 MB of that stays until the shell restarts |
| **Do I need an account?** | No, and no API key |
| **Bar on the side? Light theme? 720p?** | Yes to all three. On a side bar there's only your line's first icon or logo, and the rest is in its tooltip |
| **Other leagues?** | No. It does one thing |
| **Is it finished?** | It all works, but it's young: 1.0 comes when it has seen more games, teams and screens. See the [changelog](CHANGELOG.md) |
| **Was AI used?** | Yes, it's written with Claude Code, directed and tested by a Canes fan, with more than 200 automated tests |

### Something wrong?

```bash
sh ~/.config/omarchy/plugins/miztertea.omahockey/tools/report.sh
```

It copies what's needed to find out: versions, screens, settings, what the plugin knows and
its lines in the log, without your user name or where your webhooks go. Look through it,
then paste it in a [new issue](https://github.com/miztertea/omahockey/issues/new/choose).

## Contributing

Bug reports, translations and new scorebug designs are welcome. [CONTRIBUTING.md](CONTRIBUTING.md)
says how it's put together, how to test it without a live game, and how to add a design.

## License

The code is [MIT](LICENSE).

OmaHockey is an unofficial fan project, not affiliated with, sponsored or endorsed by the
National Hockey League or its teams. The scores, statistics, logos, photos and videos it shows
are theirs. They come to your computer straight from the league, for your own, non-commercial
use, under the NHL's [Terms of Service](https://www.nhl.com/info/terms-of-service) and
[Privacy Policy](https://www.nhl.com/info/privacy-policy).

NHL, the NHL Shield and the word mark and image of the Stanley Cup are registered trademarks of
the National Hockey League. NHL and NHL team marks are the property of the NHL and its teams.

There's none of the league's logos, photos or footage in the pictures here. The teams are made
up, the players and the goal are AI-generated, and the emblems are
[Material Design Icons](https://pictogrammers.com/library/mdi/) (Apache 2.0).
