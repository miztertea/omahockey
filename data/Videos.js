.pragma library
.import "Clean.js" as Clean

// The league's videos of a game or a team, newest first:
// [{ id, title, game, at, seconds, picture }].

const PICTURE = /^https:\/\/media\.d3\.nhle\.com\/image\/private\/\{formatInstructions\}\/[\w\/-]{1,80}$/
// "PIT@CAR: " or "PIT at CAR | ", as the ones named by a machine start.
const MACHINE = /^[A-Z]{3}(@| at )[A-Z]{3}(:| \|) */

function parse(text) {
  const data = Clean.parseJson(text)
  if (!data || !Array.isArray(data.items)) return null
  return once(Clean.list(data.items, 100).map(read).filter(Boolean))
}

function read(raw) {
  const fields = raw?.fields || {}, id = Clean.matching(fields.brightcoveId, /^\d{10,16}$/)
  const title = Clean.text(raw?.title, 120)
  if (!id || !title) return null
  const length = Clean.matching(fields.duration, /^\d\d:\d\d:\d\d$/, "00:00:00")
  const [hours, minutes, seconds] = length.split(":").map(Number)
  const tag = Clean.list(raw.tags, 40).map(t => Clean.text(t?.slug, 40)).find(slug => /^gameid-\d{10}$/.test(slug))
  return {
    id, title, game: tag ? tag.slice(7) : "", at: Clean.time(raw.contentDate),
    seconds: hours * 3600 + minutes * 60 + seconds,
    picture: Clean.matching(raw.thumbnail?.templateUrl, PICTURE).replace("{formatInstructions}", "t_ratio16_9-size20")
  }
}

// Most are up twice: the same clip under a second name, or a recap cut twice.
// The name somebody made up is the better one.
function once(videos) {
  const kept = []
  const isRecap = ({ title }) => /\brecap\b/i.test(title)
  videos.forEach(video => {
    const twin = kept.findIndex(other => other.game === video.game && (isRecap(other) ? isRecap(video)
      : other.seconds === video.seconds && Math.abs(other.at - video.at) < 300000))
    if (twin < 0) kept.push(video)
    else if (MACHINE.test(kept[twin].title) && !MACHINE.test(video.title) && !isRecap(video)) kept[twin] = video
  })
  return kept.map(video => Object.assign(video, { title: video.title.replace(/^[A-Z]{3}@[A-Z]{3}: */, "") }))
}
