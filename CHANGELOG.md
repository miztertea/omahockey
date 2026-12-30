# Changelog

What's new in each version. Until 1.0, anything may still change.

## 0.22.0

**New: pick what the scorebug comes up for**
- **Auto-Show**, under **Settings → Scorebug**: the full game, only for events, or off
- Pick the events: puck drop, a new period, your power plays, goals, their goals, milestones,
  overtime, wins and losses. And for how long
- What you had chosen stays as it was

**New: ten more things to be notified of**
- Periods starting and ending, shootouts, hat tricks, milestones, power plays, penalty kills,
  a pulled goalie, fights, and a game that's postponed
- Lay them out yourself: drag the message, the player, the score, the clock and the teams between
  the two lines, and pick a team's logo, an icon, or no picture
- Try any of them from the menu without switching it on
- The new ones are off until you pick them, and none of them asks the league for anything more

**New: webhooks**
- Send what happens to Discord, Home Assistant, ntfy, Telegram, Gotify, Slack, Mattermost, or
  anything that takes JSON
- Add as many as you like, each with events and a layout of its own: everything to Discord, and
  only goals to the lights
- Home Assistant gets the team's color with it, for the lights
- Under **Settings → Notifications**, where you can also send a test and see what came back

**New: an About page**
- The version you have, what changed in each, and where to report a bug
- And a goalie to beat, while you wait for the puck to drop

**Better: the settings line up**
- Switches for what's on or off, and sliders with notches for times and sizes, all in one column
- The settings are as wide as the rest of the menu, with everything in them larger
- The scorebug's size is one slider, and there's one for how far it is from the center
- Bar is now **Menu Bar**, as Omarchy calls it, and where the line goes is picked by name
- Hotkeys are now **Keybindings**, as Omarchy calls them, and are under **General**
- General shows what was downloaded in the last hour or day, how many requests that took, and what for
- Labels in place of explanations
- The preview is of your own team
- **Reset**, under the list of pages, puts the one you're on back the way it came, or all of them.
  Hold it for three seconds
- The value we suggest is in the middle of every slider, where it turns yellow
- Teams: a bar for all of a division, or the league, and a jersey on each of your teams for a logo set of its own

**Better: the standings**
- A line under the three of each division that are in

**Easier on the league**
- Logos wait their turn like everything else, and are always shown from your disk

**Better: less waiting**
- Your game's page and both teams' are there before you open them, and a player's is on its way
  once you point at them
- What you've opened is kept on disk for a week, and shown at once while it's brought up to date
- With no connection the game panel says so, instead of "One moment…"

**Better: the menu by keyboard**
- The arrows go to whatever is next to it, and 1 to 6 to the pages
- Shift with an arrow moves a piece of the bar's line, or of a notification
- J and K work like H and L, also in the calendar and the playoffs

**Better: the clock**
- While play is on it only counts, one second at a time, where it used to speed up, slow down,
  skip and wait
- It's put right only while it stands, at a whistle, and on the scorebug the new time fades in
- Goals and penalties come up while play is still stopped, without waiting out the delay

**Fixed**
- The report for a bug leaves out the addresses and tokens of your webhooks
- The panel stays on the game you opened it for: another team's goal, or its own puck drop,
  took it elsewhere
- A game picked with a click on its reminder is the one that opens
- With goals picked and wins not, an overtime winner comes up too
- Putting away the preview of a game doesn't keep it, or tonight's, from coming up at puck drop
- A period, overtime, a power play, a hat trick, a fight or a pulled goalie is told once, also when the
  league changes its mind or puts time back on the clock
- A game called off while it was on is told too
- The shot map stays readable at the largest sizes
- The menu can be used with only the keyboard: every game, bell and playoff series too. What has
  the focus stands out, and scrolls into view. In the calendar it goes along with the arrows
- The score in the bar is the way around the teams are, wherever you put it in the line. After
  both teams it could be the wrong way around
- A power play goes when its time is up or they score on it. It could stay for a minute more,
  until the next play
- A goalie who stopped everything has 1.000, not .000
- No empty net after an overtime winner, and the clock no longer runs out just before it
- With nothing new from the league for a minute, the clock waits instead of running on. The
  scorebug is dimmed, like the bar's line, whose tooltip says why
- In a language that's read from right to left, the menu isn't scrambled any more
- The warning that a key is taken can be read on light themes
- On a light theme, the bar's logos are on their team's color. Some couldn't be seen
- **Delay** is now **Broadcast Delay**, and is under **Scorebug**
- A team's name shows when you point at its logo in the settings
- With animations off, a goal is up as long as with them, and the score stays gold
- Letters are dark on the Ducks' orange and the Golden Knights' gold, where white was hard to read
- Pages say when they're still loading or can't reach the NHL, not that there's nothing
- The playoffs' old games go by the teams' names, as the bracket does
- Longer words fit in the settings and the game panel
- Without teams, the schedule has a button to pick them

## 0.21.0

**New: a Radio page in the menu**
- Every game on the air, from either team's booth, with the play-by-play as it comes in
- The radio plays on when the scorebug moves to another game
- A game you listen to joins the ones you follow
- The hotkey stops the radio, or starts the last broadcast again, or your top team's
- A lost signal comes back by itself, if it can
- The play-by-play is there at once when you come back to it

**New: the panel under the scorebug, redone**
- It wears both teams' colors, and has the menu's cards and tabs
- One page for the game: goals and shots by period, every goal with the score it made it, and
  the penalties in a list of their own. It's the preview before the game, and has the three
  stars after it
- Shots has a list of every shot under the rink: what kind, what came of it and from how far.
  Point at one to find it on the ice, and click a goal for its video
- A goal's page says what score it made, and that its video is pending until the league has it
- The tabs stay where they are. Projected lineups are on each team's page

**New: the menu goes where you want it**
- Drag it by its top bar, and pin it to keep it up next to your apps

**New: build your own line for the bar**
- Drag logos, names, icons, times and marks into place under **Settings → Menu Bar**, one line for
  between games and one for during them. Click a piece to add it or take it out
- Pieces for records, standings, streaks, shots, power plays, the latest goal, the channel, the
  arena, your last result, any team's logo and your own words
- Ready-made lines to start from. The bar you had stays as it was

**New: on to the next game sooner**
- Half an hour after the final horn, your next game takes the score's place in the bar,
  and when you open the scorebug. It used to take most of the night. Choose how long under
  **Settings → Bar**

**New: a steady clock, in step with your broadcast**
- Everything runs 25 seconds behind the game, so the clock knows where it's headed and
  doesn't jump back at a whistle
- Every clock on the screen ticks at the same moment, on the second
- Is your broadcast further behind? Set the **Delay** to match, up to 2 minutes. Or take
  the news as soon as it's there, at 0

**Faster, and easier on the league**
- The calendar opens with the whole season at once, also after a restart
- The plugin asks for the schedule about a quarter as often
- Requests wait their turn: live games first, then what you have open, then the rest. Never
  more than 60 a minute, live scores aside, and none for a while if the league says so
- Pictures and logos wait their turn too, at 2 MB a second at most. Once you have them, only
  the ones that changed are downloaded again
- Choose how often to look for stats, videos, the schedule, standings, players and teams, under
  **Settings → General**

**Fixed**
- Unplugging or switching off a display could crash Omarchy's shell
- The panel said there were no goals yet, for a moment, before it knew
- The radio went off at the final horn. Now you get the postgame too
- The scorebug could say "Pregame" for a minute after the horn
- With **Update in the background** off, what you have open now stays up to date
- An intermission's clock could jump back up in the bar, the menu and the list of games
- Clicking a live game in the menu opens its panel too, as it does for any other
- The clock on My Schedule stood still between updates in an intermission

## 0.20.0

The first release. Everything's here, and it needs miles: games, teams and screens it
hasn't seen yet. [Tell me what breaks](https://github.com/miztertea/omahockey/issues).

**On your screen**
- A live scorebug in six designs, that comes and goes with your teams' games
- A panel under it: goals, shots on the rink, stats, lineups, players, teams and videos
- The score or the next game in the bar, and desktop notifications
- Teams' radio broadcasts, and the league's clips

**In the menu**
- My Schedule, and a calendar of the whole season
- Standings, and this season's bracket as it stands
- Every playoffs since 1918, game by game
- Throwback logos, hotkeys, and settings for the rest

**Not seen in the wild yet**
- A live playoff game, and a postponed one
- Omarchy other than 4.6
