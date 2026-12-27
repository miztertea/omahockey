.pragma library
.import "../data/Teams.js" as Teams

// A page dressed as a team, see Skin.qml.

// What lights up: a goal, tonight, the game that is on.
const GOLD = "#F5C542"

const solid = ({ r, g, b }) => String(Qt.rgba(r, g, b, 1))
// The page under so much of the team's color.
function washed({ primary }, share, { popups }) {
  const channel = name => popups.background[name] * (1 - share) + Qt.color(primary)[name] * share
  return String(Qt.rgba(channel("r"), channel("g"), channel("b"), 1))
}

// How strong it can be at the top, with the theme's text still easy to read.
function strength(kit, theme) {
  return [0.55, 0.45, 0.35, 0.25]
    .find(share => Teams.contrast(washed(kit, share, theme), solid(theme.popups.text)) >= 4) ?? 0.18
}

// Which of its colors marks things there, or the theme's own without a team, or
// if they'd both be lost.
function accentOn(kit, theme) {
  return kit ? Teams.mark(kit, washed(kit, 0.3, theme), solid(theme.popups.text)) : theme.accent
}
