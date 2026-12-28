.pragma library
.import "../data/Clean.js" as Clean
.import "../data/Teams.js" as Teams
.import "Format.js" as Format

// Where else the notifications can go, and how each service wants them. Kept as
// { discord: { on, address }, ... }, as in FIELDS. Nothing here sends anything:
// see Webhooks.qml.

const FIELDS = {
  discord: ["address"], homeAssistant: ["address"], ntfy: ["address", "token"], telegram: ["token", "chat"],
  gotify: ["address", "token"], slack: ["address"], json: ["address"]
}
const SERVICES = Object.keys(FIELDS)
// What each field looks like, for who fills it in.
const EXAMPLES = {
  discord: { address: "https://discord.com/api/webhooks/…" },
  homeAssistant: { address: "http://homeassistant.local:8123/api/webhook/…" },
  ntfy: { address: "https://ntfy.sh/your-topic", token: "tk_…" },
  telegram: { token: "123456:ABC…", chat: "123456789" },
  gotify: { address: "https://gotify.example.com", token: "A…" },
  slack: { address: "https://hooks.slack.com/services/…" },
  json: { address: "http://localhost:1880/hockey" }
}

const ADDRESS = /^https?:\/\/[^\s"\\]{1,1000}$/
const TOPIC = /^(https?:\/\/[^\s"\\?#]{1,1000})\/([\w-]{1,64})\/?$/
const TOKEN = /^[\w:.~+\/=-]{1,300}$/
const CHAT = /^(-?\d{1,20}|@\w{1,64})$/

// What was typed, or "" if it can't be right.
function clean(service, field, value) {
  const pattern = field === "token" ? TOKEN : field === "chat" ? CHAT : service === "ntfy" ? TOPIC : ADDRESS
  return Clean.matching(String(value ?? "").trim(), pattern)
}

function read(raw) {
  const kept = {}
  SERVICES.forEach(service => {
    const saved = raw?.[service]
    if (!saved || typeof saved !== "object") return
    kept[service] = { on: saved.on === true }
    FIELDS[service].forEach(field => { kept[service][field] = clean(service, field, saved[field]) })
  })
  return kept
}

// It has all it needs. ntfy only asks for a token where a topic is protected.
function isReady(hooks, service) {
  return FIELDS[service].every(field => hooks[service]?.[field] || (service === "ntfy" && field === "token"))
}
function isOn(hooks, service) { return isReady(hooks, service) && hooks[service].on }
function active(hooks) { return SERVICES.filter(service => isOn(hooks, service)) }

// The settings to save with this one changed.
function change(hooks, service, values) {
  return { webhooks: Object.assign({}, hooks, { [service]: Object.assign({}, hooks[service], values) }) }
}

// All about it, as Home Assistant and the like get it. game is a reading, or one
// from the schedule. note: see write() in Notifier.qml. isTest is for made up ones.
function describe(kind, game, note, color, isTest) {
  const away = game.away.abbrev || game.away, home = game.home.abbrev || game.home
  const hex = Clean.matching(color, /^#[0-9a-f]{6}$/i, "#3A3A3A")
  return {
    source: "omahockey", event: kind, test: isTest,
    title: note.body ? note.title : "OmaHockey",
    message: [note.body || note.title, note.score].filter(Boolean).join("\n"),
    game_id: game.id, state: game.state,
    period: game.period ?? 0, period_type: game.periodType ?? "",
    clock: game.seconds === undefined ? "" : Format.clock(game.seconds),
    away, home, away_name: Teams.nickname(away), home_name: Teams.nickname(home),
    away_score: game.away.score ?? game.awayScore ?? 0, home_score: game.home.score ?? game.homeScore ?? 0,
    team: note.team, team_name: Teams.nickname(note.team), player: note.player,
    color: hex, rgb: [1, 3, 5].map(at => parseInt(hex.slice(at, at + 2), 16))
  }
}

// These stand out where a service has levels for it.
const LOUD = ["goal", "hatTrick", "overtime", "shootout", "final"]

// Slack and Telegram both take these three for their own, and nothing else.
function escape(text) { return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }

// { url, headers, body } for one of them.
function request(service, hook, event) {
  const { title, message, color } = event, { address, token, chat } = hook, isLoud = LOUD.includes(event.event)
  if (service === "discord") {
    return { url: address, headers: [], body: {
      embeds: [{ title, description: message, color: parseInt(color.slice(1), 16) }],
      allowed_mentions: { parse: [] }
    } }
  }
  if (service === "ntfy") {
    // As JSON it goes to the server, with the topic inside.
    const [, server, topic] = TOPIC.exec(address)
    return { url: server, headers: token ? ["Authorization: Bearer " + token] : [],
      body: { topic, title, message, priority: isLoud ? 4 : 3 } }
  }
  if (service === "telegram") {
    return { url: "https://api.telegram.org/bot" + token + "/sendMessage", headers: [],
      body: { chat_id: chat, text: `<b>${escape(title)}</b>\n${escape(message)}`, parse_mode: "HTML" } }
  }
  if (service === "gotify") {
    return { url: address.replace(/\/+$/, "") + "/message", headers: ["X-Gotify-Key: " + token],
      body: { title, message, priority: isLoud ? 8 : 5 } }
  }
  if (service === "slack") {
    // An attachment has a color, and its title is bold in Mattermost too.
    return { url: address, headers: [], body: { attachments: [{
      fallback: escape(title + ": " + message), color, title: escape(title), text: escape(message)
    }] } }
  }
  return { url: address, headers: [], body: event }
}

// As a config file for curl. Quoted as in JSON, which it reads the same way.
function curlConfig({ url, headers, body }) {
  return [["url", url], ["header", "Content-Type: application/json"]]
    .concat(headers.map(header => ["header", header]), [["data-raw", JSON.stringify(body)]])
    .map(([option, value]) => option + " = " + JSON.stringify(value) + "\n").join("")
}
