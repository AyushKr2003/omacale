.pragma library

// The weather tab's arithmetic, pure (node tests/test-weather.js): the fork's
// modules/dashboard/WeatherTab.qml. Entries are { time, temp, code, day, rain }
// from scripts/weather.sh; `time` is local to the place and has no zone, so it
// is read by its parts, never through Date's UTC rules.

const SNOW = [71, 73, 75, 77, 85, 86]
const WET = [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99].concat(SNOW)

// "2026-12-24T18:00" -> { y, m, d, h }; null when it does not read so.
function parts(time) {
  const m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2})/.exec(time || "")
  return m ? { y: +m[1], m: +m[2], d: +m[3], h: +m[4] } : null
}

function hourOf(e) { const p = e && parts(e.time); return p ? p.h : -1 }

// Comparable key for local "YYYY-MM-DDTHH:00" strings without host TZ rules.
function hourKey(p) { return Date.UTC(p.y, p.m - 1, p.d, p.h) }

// Entries from the location's current hour onward (keeping the hour under way
// as "Now"). Uses Open-Meteo's utc_offset_seconds with UTC nowMs; falls back
// to fallbackLocalTime (e.g. current.time) when an older payload lacks it.
function upcomingHours(entries, nowMs, utcOffsetSeconds, fallbackLocalTime) {
  if (!entries || !entries.length) return []
  let cut = null
  if (typeof utcOffsetSeconds === "number" && isFinite(utcOffsetSeconds)
      && typeof nowMs === "number" && isFinite(nowMs)) {
    const d = new Date(nowMs + utcOffsetSeconds * 1000)
    cut = Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate(), d.getUTCHours())
  } else {
    const p = parts(fallbackLocalTime)
    if (p) cut = hourKey(p)
  }
  return entries.filter(e => {
    const p = e && parts(e.time)
    if (!p) return false
    return cut === null || hourKey(p) >= cut
  })
}

function formatHour(h, h12) {
  if (h12) return (h % 12 === 0 ? 12 : h % 12) + (h >= 12 ? "PM" : "AM")
  return String(h).padStart(2, "0") + ":00"
}

// The hour cell's label: "Now" for the first entry, the weekday at midnight
// (dayName(y, m, d) is the caller's locale), the hour otherwise.
function hourLabel(entries, i, h12, nowText, dayName) {
  if (i === 0) return nowText
  const p = parts(entries[i] && entries[i].time)
  if (!p) return ""
  return p.h === 0 ? dayName(p.y, p.m, p.d) : formatHour(p.h, h12)
}

const isMidnight = (entries, i) => i > 0 && hourOf(entries[i]) === 0
const rainOf = e => e && e.rain !== null && e.rain !== undefined ? e.rain : 0

// One sentence: "Clear now, rain from 18:00, high of 24°." `high` is today's
// max (null: none yet), `early` is before 17:00, fmtTemp and fmtHour (h, h12-less
// 0-23) are the caller's formatters.
function summary(entries, desc, high, early, fmtTemp, fmtHour) {
  const hours = (entries || []).slice(0, 12)
  if (!desc || hours.length === 0 || high === null || high === undefined) return ""
  const at = e => fmtHour(hourOf(e))
  // The hour under way is "now"; a change is from the next one on.
  const later = hours.slice(1)
  const out = [desc + " now"]
  if (WET.indexOf(hours[0].code) >= 0) {
    const dry = later.find(e => rainOf(e) < 30)
    out.push(dry ? "easing around " + at(dry) : "staying wet for hours")
  } else {
    const wet = later.find(e => rainOf(e) >= 50)
    out.push(wet ? (SNOW.indexOf(wet.code) >= 0 ? "snow from " : "rain from ") + at(wet) : "staying dry")
  }
  out.push(early ? "high of " + fmtTemp(high) : "down to " + fmtTemp(Math.min.apply(null, hours.map(e => e.temp))) + " overnight")
  return out.join(", ") + "."
}

function clampIndex(i, n) { return Math.max(0, Math.min(n - 1, i)) }

function span(temps, a, b) {
  let lo = Infinity, hi = -Infinity
  for (let i = a; i <= b; i++) { lo = Math.min(lo, temps[i]); hi = Math.max(hi, temps[i]) }
  return lo <= hi ? { lo: lo, hi: hi } : { lo: 0, hi: 0 }
}

// The dots in view: those whose centre is inside the window.
function visibleRange(temps, scrollPos, windowSize) {
  const n = temps.length
  if (n === 0) return { lo: 0, hi: 0 }
  return span(temps, clampIndex(Math.ceil(scrollPos - 0.5), n), clampIndex(Math.floor(scrollPos + windowSize - 0.5), n))
}

// The scale the curve is drawn against: a few pages around the view, so the
// curve does not rescale at every step. `pages` is how many pages it spans.
function scaleRange(temps, scrollPos, windowSize, pages) {
  const n = temps.length
  if (n === 0) return { lo: 0, hi: 0 }
  const p = pages || 3, before = Math.floor((p - 1) / 2)
  return span(temps, clampIndex(Math.floor(scrollPos) - before * windowSize, n),
    clampIndex(Math.ceil(scrollPos) + (p - before) * windowSize - 1, n))
}

// First column built and how many: only those near the viewport.
function slots(scrollPos, windowSize, n) {
  const first = Math.max(0, Math.floor(scrollPos) - 1)
  return { first: first, count: Math.max(0, Math.min(windowSize + 3, n - first)) }
}

function maxOffset(n, windowSize) { return Math.max(0, n - windowSize) }

// SVG path of the smooth curve through columns first..first+count-1.
function curvePath(temps, first, count, xAt, yAt) {
  if (count < 2) return ""
  let d = "M " + xAt(first) + " " + yAt(temps[first])
  for (let i = first + 1; i < first + count; i++) {
    const x0 = xAt(i - 1), y0 = yAt(temps[i - 1]), x1 = xAt(i), y1 = yAt(temps[i])
    const cx = (x0 + x1) / 2
    d += " C " + cx + " " + y0 + ", " + cx + " " + y1 + ", " + x1 + " " + y1
  }
  return d
}
