# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

(The closest value the schema has. OmaHockey is a native desktop plugin: QML, run by
Quickshell inside the Omarchy shell. No HTML, CSS or browser is involved, so guidance about
those doesn't apply.)

## Users

First, a hockey fan at work on their Omarchy desktop, who follows one or a few NHL teams
while doing something else. The job: know what's happening in the game at a glance, without
leaving what's on the screen.

The menu and the game panel are for a closer look, when the fan wants one. Watching along
on a second screen and following the whole league are supported, but come second.

## Product Purpose

A live, broadcast-style NHL scorebug on top of whatever you're doing, and everything that
goes with it: the game panel, radio, clips, the calendar, standings, playoffs, notifications
and a line in the bar.

It works when it comes up at puck drop, is right about the game, and leaves when it's over,
without the fan having to manage it.

## Positioning

The game as a part of the Omarchy desktop, not another app or browser tab. No account, no
API key, no ads, no tracking.

## Operating Context

- Lives in Omarchy's bar and as an overlay, over working windows and fullscreen apps.
- Used on laptops and desktops from 720p to ultrawide, with the bar on any side.
- Up for a whole game, some three hours, beside other work, a stream or the radio.
- Configured in its own menu, or in `~/.config/omarchy/shell.json`.
- Installed and updated with `omarchy plugin`. Everybody gets what's on `main`.

## Capabilities and Constraints

- QML and plain JavaScript. Omarchy's and Qt's own parts come before anything new, and
  nothing needs installing that Omarchy doesn't come with.
- Everything shown comes from the NHL's public web services, with as few requests as
  possible: live games go first, and no other page is asked for once 60 were in the last minute.
- Light: about 10 MB of memory, nothing running that isn't needed.
- The menu follows the Omarchy theme: colors, font and text size, dark or light. No custom
  colors. The scorebug and the game panel wear the teams' colors.
- No sounds of its own. The radio and clips play only when asked.
- NHL only.
- Every string of its own is in `i18n/`; names, penalties and streaks are as the league writes
  them. Layouts have to survive longer words. The menu
  reads left to right in every language until there are words in one that doesn't.
- Settings say what they do without prose, line up, and use Omarchy's terms: keybindings,
  menu bar, notifications.
- Undecided: when it's ready for 1.0.

## Brand Commitments

- The name is OmaHockey, with the logo in `docs/logo.png`.
- Scorebug designs have hockey-slang names of their own: Barn Burner, Top Shelf, Face-Off,
  Fresh Sheet, Five-Hole, Bar Down. Never a TV network's name or logo.
- Plain, short, friendly words, by a fan for fans.
- Free, under the MIT license.

## Evidence on Hand

- Pictures and recordings in `docs/`, `preview.png` and `preview.gif`: a made-up league, made
  by `tests/league/`. Public pictures never show the NHL's data, players or teams.
- Tests in `tests/`, and sheets of every design and page from `tests/render.sh`.
- There are no testimonials, user counts or press. Don't make any up.

## Product Principles

1. **Omarchy native.** It should feel like it came with Omarchy: its theme, its terms, its
   controls, its motion. The menu can be driven by the keyboard, with the keys Omarchy's own
   panels use. A key of its own has to save a fan real time, and what's rarely done, or is
   plainly for a mouse, doesn't need a fast way.
2. **A glance is enough.** The score and what's happening come first. Detail waits until
   it's asked for.
3. **Stay out of the way.** It comes and goes by itself, covers little, and never takes the
   keyboard while the fan is typing somewhere else.
4. **Right, or not shown.** What the league hasn't said isn't guessed at.
5. **Less.** Before adding a control, a request or a line of code, ask whether it has to exist.

## Accessibility & Inclusion

- Everything in the menu can be reached and changed from the keyboard, with Tab and the
  arrows, and it shows where you are. The scorebug and the game panel are for the mouse, so
  they never take the keys.
- Omarchy's own choices are followed, such as its text size and turning animations off.
- No outside standard, such as WCAG, has been set.
