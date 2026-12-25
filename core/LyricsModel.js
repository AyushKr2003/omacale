.pragma library

// Pure logic for the desktop lyrics (style presets, blank-line gaps, current
// line lookup, sweep and dot progress, visible window, stable box size, and
// placement delegating to ClockModel.js). Free of Qt types so Node can test
// it directly (tests/test-lyrics.js).

var STYLES = ["apple", "neon", "minimal", "editorial"]
var DEFAULT_POSITION = "bottom-center"
var DEFAULT_WIDTH = 480
var MIN_WIDTH = 260
var MAX_WIDTH = 1100
var MIN_SCALE = 0.6
var MAX_SCALE = 2.4
var GAP_THRESHOLD = 3.5
var GAP_PAD = 0.15
var LINE_LEAD = 0.15
var LAST_LINE_DURATION = 4.0

var STYLE_SPECS = {
  apple: {
    defaultLines: 3, glowStrength: 0.40,
    activeToken: "titleMedium", activeMul: 1.28,
    inactiveToken: "bodyLarge", inactiveMul: 1.00,
    spacing: 8, activeRole: "primary",
    unsungRole: "onSurface", unsungAlpha: 0.45,
    inactiveRole: "secondary", inactiveAlpha: 0.76,
    glowRole: "primary",
    nearPast: 0.52, nearNext: 0.68, farBase: 0.54, farStep: 0.14, minOpacity: 0.24
  },
  neon: {
    defaultLines: 3, glowStrength: 0.85,
    activeToken: "titleMedium", activeMul: 1.32,
    inactiveToken: "bodyLarge", inactiveMul: 0.98,
    spacing: 8, activeRole: "primary",
    unsungRole: "tertiary", unsungAlpha: 0.48,
    inactiveRole: "secondary", inactiveAlpha: 0.72,
    glowRole: "primary",
    nearPast: 0.52, nearNext: 0.68, farBase: 0.54, farStep: 0.14, minOpacity: 0.24
  },
  minimal: {
    defaultLines: 1, glowStrength: 0.15,
    activeToken: "titleMedium", activeMul: 1.15,
    inactiveToken: "bodyMedium", inactiveMul: 0.95,
    spacing: 8, activeRole: "onSurface",
    unsungRole: "onSurface", unsungAlpha: 0.40,
    inactiveRole: "secondary", inactiveAlpha: 0.66,
    glowRole: "primary",
    nearPast: 0.50, nearNext: 0.50, farBase: 0.25, farStep: 0.0, minOpacity: 0.25
  },
  editorial: {
    defaultLines: 3, glowStrength: 0.0,
    activeToken: "headlineSmall", activeMul: 1.04,
    inactiveToken: "bodyMedium", inactiveMul: 0.92,
    spacing: 12, activeRole: "onSurface",
    unsungRole: "secondary", unsungAlpha: 0.48,
    inactiveRole: "secondary", inactiveAlpha: 0.62,
    glowRole: "primary",
    nearPast: 0.42, nearNext: 0.56, farBase: 0.46, farStep: 0.12, minOpacity: 0.22
  }
}

var WEIGHTS = { regular: 400, medium: 500, demibold: 600, bold: 700, black: 900 }

function clamp(v, lo, hi) {
  var n = Number(v)
  if (!isFinite(n)) return lo
  return Math.max(lo, Math.min(Math.max(lo, hi), n))
}

function resolveStyle(style) {
  var s = String(style || "apple")
  return STYLES.indexOf(s) >= 0 ? s : "apple"
}

function styleSpec(style) {
  return STYLE_SPECS[resolveStyle(style)]
}

function resolveWeight(weight) {
  var w = String(weight || "bold").toLowerCase()
  return WEIGHTS.hasOwnProperty(w) ? WEIGHTS[w] : 700
}

function resolveAlignment(alignment) {
  var a = Math.round(Number(alignment))
  return (a === 0 || a === 1 || a === 2) ? a : 1
}

function resolveWidth(w) {
  var n = Number(w)
  return isFinite(n) ? Math.round(clamp(n, MIN_WIDTH, MAX_WIDTH)) : DEFAULT_WIDTH
}

function resolveScale(s) {
  var n = Number(s)
  return isFinite(n) ? clamp(n, MIN_SCALE, MAX_SCALE) : 1.0
}

function resolveLineCount(opt, style) {
  var n = Number(opt)
  if (n === 1 || n === 3 || n === 5) return n
  return styleSpec(style).defaultLines
}

function resolvePosition(pos, validPositions) {
  var s = String(pos || "")
  if (validPositions && validPositions.indexOf(s) >= 0) return s
  return DEFAULT_POSITION
}

function lyricsPos(cm, cfgX, cfgY, position, screenW, screenH, boxW, boxH, margin, barPos, barExtra, area) {
  var pos = resolvePosition(position, cm.VALID_POSITIONS)
  return cm.clockPos(cfgX, cfgY, pos, screenW, screenH, boxW, boxH, margin, barPos, barExtra, area)
}

// Stable box height so the window never resizes or jumps per line.
function boxHeight(lineCount, scale, style) {
  var s = resolveScale(scale)
  var c = resolveLineCount(lineCount, style)
  var ed = resolveStyle(style) === "editorial"
  if (c === 1) return Math.round((ed ? 96 : 88) * s)
  if (c >= 5) return Math.round((ed ? 370 : 340) * s)
  return Math.round((ed ? 250 : 230) * s)
}

function isCjkCodePoint(cp) {
  return (cp >= 0x3040 && cp <= 0x30FF)
    || (cp >= 0x4E00 && cp <= 0x9FFF)
    || (cp >= 0x3400 && cp <= 0x4DBF)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xAC00 && cp <= 0xD7AF)
}

function containsCjkOrKana(s) {
  var str = String(s || "")
  for (var i = 0; i < str.length; i++) {
    var u = str.charCodeAt(i)
    if (isCjkCodePoint(u) && !(u >= 0xAC00 && u <= 0xD7AF)) return true
  }
  return false
}

// Groups timed syllables into renderable words (port of lyrics.cpp buildGroupsVariant).
function buildGroupsVariant(syls) {
  var groups = []
  if (!syls || !syls.length) return groups

  var curSyls = []
  var curText = ""
  var curStart = 0.0
  var curEnd = 0.0

  function flushGroup(trailingSpace) {
    if (!curSyls.length) return
    groups.push({
      text: curText,
      start: curStart,
      end: curEnd,
      trailingSpace: Boolean(trailingSpace),
      syllables: curSyls
    })
    curSyls = []
    curText = ""
  }

  for (var i = 0; i < syls.length; i++) {
    var s = syls[i]
    if (!s) continue
    var text = String(s.text || "")
    var trail = Boolean(s.trailingSpace)
    if (text === "") {
      if (trail && curSyls.length) flushGroup(true)
      continue
    }

    if (containsCjkOrKana(text) && curSyls.length) {
      flushGroup(false)
    }

    var sStart = Number(s.start) || 0
    var sEnd = isFinite(Number(s.end)) ? Number(s.end) : sStart
    if (!curSyls.length) {
      curStart = sStart
      curEnd = sEnd
    } else {
      curStart = Math.min(curStart, sStart)
      curEnd = Math.max(curEnd, sEnd)
    }
    curText += text
    curSyls.push({ text: text, start: sStart, end: sEnd })

    var breakAfterCjk = containsCjkOrKana(text) && (i + 1 < syls.length)
    if (trail || breakAfterCjk) {
      flushGroup(trail)
    }
  }
  flushGroup(false)
  return groups
}

function hasRichData(raw) {
  for (var i = 0; i < raw.length; i++) {
    var l = raw[i]
    if (!l) continue
    if ((l.words && l.words.length) || (l.bgWords && l.bgWords.length)) return true
    if ((l.groups && l.groups.length) || (l.bgGroups && l.bgGroups.length)) return true
    if (String(l.bgText || "").trim() !== "") return true
    if (String(l.translation || "").trim() !== "") return true
    if (String(l.romanization || "").trim() !== "") return true
    if (String(l.agent || "").trim() !== "") return true
    if (l.oppositeTurn) return true
  }
  return false
}

// Port of the fork's KaraokeWord.qml progress calculation.
function wordProgress(group, t, lineActive, linePast) {
  if (linePast) return 1.0
  if (!lineActive || !group) return 0.0
  var startTime = Number(group.start) || 0
  var endTime = isFinite(Number(group.end)) ? Number(group.end) : startTime
  var cur = Number(t) || 0
  if (cur <= startTime) return 0.0
  if (cur >= endTime) return 1.0

  var syllables = group.syllables
  if (syllables && syllables.length > 1) {
    var totalWeight = 0
    var doneWeight = 0
    for (var i = 0; i < syllables.length; i++) {
      var syl = syllables[i]
      var w = Math.max(1, String((syl && syl.text) || "").length)
      var sStart = isFinite(Number(syl && syl.start)) ? Number(syl.start) : startTime
      var sEnd = isFinite(Number(syl && syl.end)) ? Number(syl.end) : sStart
      totalWeight += w
      if (cur >= sEnd) {
        doneWeight += w
      } else if (cur > sStart) {
        var sDur = sEnd - sStart
        var frac = sDur > 0.001 ? clamp((cur - sStart) / sDur, 0, 1) : 1.0
        doneWeight += w * frac
      }
    }
    return totalWeight > 0 ? clamp(doneWeight / totalWeight, 0, 1) : 0.0
  }

  var dur = endTime - startTime
  if (dur <= 0.001) return cur >= startTime ? 1.0 : 0.0
  return clamp((cur - startTime) / dur, 0, 1)
}

function emptyInstLine(start, end) {
  return {
    isInstrumental: true,
    time: start,
    endTime: end,
    text: "",
    bgText: "",
    groups: [],
    bgGroups: [],
    isWordSynced: false,
    translation: "",
    romanization: "",
    agent: "",
    oppositeTurn: false
  }
}

// Converts raw lines into display entries. Line-only input returns the exact
// { isInstrumental, time, endTime, text } shape; rich/word-synced input follows
// the fork's DesktopLyrics.qml buildDisplayLines with groups and duet turns.
function buildDisplayLines(raw, includeDots) {
  var out = []
  if (!raw || !raw.length) return out

  if (!hasRichData(raw)) {
    var firstTextIdx = -1
    for (var f = 0; f < raw.length; f++) {
      if (String((raw[f] && raw[f].text) || "").trim() !== "") { firstTextIdx = f; break }
    }
    if (firstTextIdx < 0) return out

    var firstTime = Number(raw[firstTextIdx].time) || 0
    if (includeDots && firstTime >= GAP_THRESHOLD) {
      out.push({ isInstrumental: true, time: 0.0, endTime: Math.max(0.1, firstTime - GAP_PAD), text: "" })
    }

    for (var i = firstTextIdx; i < raw.length; i++) {
      var cur = raw[i]
      if (!cur) continue
      var curTime = Number(cur.time) || 0
      var curText = String(cur.text || "").trim()
      var nxt = i + 1 < raw.length ? raw[i + 1] : null

      if (curText === "") {
        // Blank line: collapse consecutive blanks into a single gap measured to the next sung line.
        var nextTextIdx = -1
        for (var j = i + 1; j < raw.length; j++) {
          if (String((raw[j] && raw[j].text) || "").trim() !== "") { nextTextIdx = j; break }
        }
        if (includeDots && nextTextIdx >= 0) {
          var nextTextTime = Number(raw[nextTextIdx].time) || 0
          var gapEnd = Math.max(curTime + 0.1, nextTextTime - GAP_PAD)
          if (gapEnd - curTime >= GAP_THRESHOLD - GAP_PAD) {
            out.push({ isInstrumental: true, time: curTime, endTime: gapEnd, text: "" })
          }
        }
        i = nextTextIdx >= 0 ? nextTextIdx - 1 : raw.length
        continue
      }

      var endTime = nxt ? Math.max(curTime + 0.2, Number(nxt.time) || curTime + 0.2) : curTime + LAST_LINE_DURATION
      out.push({ isInstrumental: false, time: curTime, endTime: endTime, text: curText })
    }
    return out
  }

  // First non-empty agent anchors the primary side; others alternate opposite.
  var primaryAgent = ""
  for (var a = 0; a < raw.length; a++) {
    var ag = raw[a] ? String(raw[a].agent || "") : ""
    if (ag !== "") { primaryAgent = ag; break }
  }

  var rich = []
  for (var r = 0; r < raw.length; r++) {
    var item = raw[r]
    if (!item) continue
    var groups = (item.groups && item.groups.length) ? item.groups : buildGroupsVariant(item.words)
    var bgGroups = (item.bgGroups && item.bgGroups.length) ? item.bgGroups : buildGroupsVariant(item.bgWords)
    var agent = String(item.agent || "")
    var oppositeTurn = (primaryAgent !== "" && agent !== "" && agent !== primaryAgent)
      || Boolean(item.oppositeTurn)
    rich.push({
      time: Number(item.time) || 0,
      endTime: Number(item.endTime) || 0,
      text: String(item.text || ""),
      bgText: String(item.bgText || ""),
      groups: groups,
      bgGroups: bgGroups,
      isWordSynced: groups.length > 0,
      translation: String(item.translation || ""),
      romanization: String(item.romanization || ""),
      agent: agent,
      oppositeTurn: oppositeTurn
    })
  }

  function itemStart(it) {
    if (it && it.isWordSynced && it.groups.length > 0 && Number(it.groups[0].start) > 0) {
      return Number(it.groups[0].start)
    }
    return Number((it && it.time) || 0)
  }

  var firstStart = itemStart(rich[0])
  if (includeDots && firstStart >= GAP_THRESHOLD) {
    out.push(emptyInstLine(0.0, Math.max(0.1, firstStart - GAP_PAD)))
  }

  var prevLineStart = -1
  for (var k = 0; k < rich.length; k++) {
    var line = rich[k]
    var nextLine = k + 1 < rich.length ? rich[k + 1] : null
    var lineText = line.text.trim()
    var lineBg = line.bgText.trim()
    var lineTime = line.time
    var lineEnd = line.endTime > lineTime ? line.endTime
      : (nextLine ? Math.max(lineTime + 0.2, nextLine.time) : lineTime + LAST_LINE_DURATION)
    var nextStart = nextLine ? itemStart(nextLine) : 0

    if (lineText === "" && lineBg === "") {
      if (includeDots && nextLine) {
        var bGapEnd = Math.max(lineTime + 0.1, nextStart - GAP_PAD)
        if (bGapEnd - lineTime >= GAP_THRESHOLD - GAP_PAD) {
          out.push(emptyInstLine(lineTime, bGapEnd))
        }
      }
      continue
    }

    var firstWordStart = line.isWordSynced ? Number(line.groups[0].start) : lineTime
    var lastWordEnd = line.isWordSynced ? Number(line.groups[line.groups.length - 1].end) : lineEnd
    var effStart = (line.isWordSynced && isFinite(firstWordStart) && firstWordStart > 0) ? firstWordStart : lineTime
    if (prevLineStart >= 0 && effStart < prevLineStart) effStart = prevLineStart
    prevLineStart = effStart
    var effEnd = Math.max(lineEnd, isFinite(lastWordEnd) ? lastWordEnd : lineEnd)

    out.push({
      isInstrumental: false,
      time: effStart,
      endTime: effEnd,
      text: line.text,
      bgText: line.bgText,
      groups: line.groups,
      bgGroups: line.bgGroups,
      isWordSynced: line.isWordSynced,
      translation: line.translation,
      romanization: line.romanization,
      agent: line.agent,
      oppositeTurn: line.oppositeTurn
    })

    if (includeDots && nextLine && effEnd > effStart && nextStart > effEnd) {
      var gStart = effEnd + GAP_PAD
      var gEnd = nextStart - GAP_PAD
      if (gEnd - gStart >= GAP_THRESHOLD) {
        out.push(emptyInstLine(gStart, gEnd))
      }
    }
  }
  return out
}

function findIndex(lines, t, lead) {
  if (!lines || !lines.length) return -1
  var target = (Number(t) || 0) + (lead === undefined ? LINE_LEAD : Number(lead))
  var lo = 0, hi = lines.length
  while (lo < hi) {
    var mid = (lo + hi) >> 1
    if ((Number(lines[mid].time) || 0) <= target) lo = mid + 1
    else hi = mid
  }
  return lo - 1
}

function sweepProgress(line, t) {
  if (!line) return 0
  var start = Number(line.time) || 0
  var end = Number(line.endTime)
  if (!isFinite(end) || end <= start) end = start + 3.0
  var dur = Math.max(0.2, end - start)
  return clamp(((Number(t) || 0) - start) / dur, 0, 1)
}

function dotsProgress(line, t) {
  return sweepProgress(line, t)
}

function dotFill(progress, index) {
  return clamp((clamp(progress, 0, 1) - (Number(index) || 0) / 3.0) * 3.0, 0, 1)
}

function visibleWindow(total, activeIndex, lineCount) {
  var n = Math.max(0, Math.floor(Number(total) || 0))
  var count = (lineCount === 1 || lineCount === 3 || lineCount === 5) ? lineCount : 3
  var half = (count - 1) >> 1
  if (n === 0) return { start: 0, end: -1, center: 0, half: half, count: count }
  var center = Math.max(0, Math.min(n - 1, activeIndex < 0 ? 0 : Math.floor(activeIndex)))
  return {
    start: Math.max(0, center - half),
    end: Math.min(n - 1, center + half),
    center: center,
    half: half,
    count: count
  }
}

function lineOpacity(distance, style, lineCount) {
  if (lineCount === 1) return distance === 0 ? 1.0 : 0.0
  var d = Math.floor(Number(distance) || 0)
  if (d === 0) return 1.0
  var ad = Math.abs(d)
  var sp = styleSpec(style)
  if (ad === 1) return d < 0 ? sp.nearPast : sp.nearNext
  return Math.max(sp.minOpacity, sp.farBase - sp.farStep * (ad - 1))
}

function inactiveScale(distance, activePt, inactivePt) {
  var ad = Math.abs(Math.floor(Number(distance) || 0))
  if (ad === 0) return 1.0
  var ratio = clamp((Number(inactivePt) || 1) / Math.max(1, Number(activePt) || 1), 0.74, 0.92)
  return ad === 1 ? ratio : Math.max(0.68, ratio - 0.05)
}

// `animating`: the view moves the position itself between readings, so a
// reading only nudges it. Otherwise the reading is taken as it is: blending a
// position that stood still since the last one would fall further behind.
function syncPosition(rawPos, smoothPos, lastRaw, isPlaying, gameMode, animating) {
  var raw = Number(rawPos)
  if (!isFinite(raw)) return { smooth: smoothPos, lastRaw: lastRaw }
  if (!isPlaying || gameMode || !animating) return { smooth: raw, lastRaw: raw }
  var changed = lastRaw < 0 || Math.abs(raw - lastRaw) > 0.005
  var drift = raw - smoothPos
  if (!changed) {
    return { smooth: Math.abs(drift) > 2.0 ? raw : smoothPos, lastRaw: lastRaw }
  }
  var next = Math.abs(drift) > 1.2 ? raw
    : (drift < -0.15 && drift > -0.65) ? smoothPos + drift * 0.12
    : smoothPos + drift * 0.25
  return { smooth: next, lastRaw: raw }
}

// Milliseconds until the line after `index` starts, when that is before the
// next reading (`interval`); otherwise -1.
function nextLineIn(lines, index, pos, rate, interval) {
  var next = lines && lines[index + 1]
  if (!next) return -1
  var ms = (next.time - LINE_LEAD - pos) * 1000 / (rate > 0 ? rate : 1)
  return ms > 0 && ms < interval ? Math.ceil(ms) : -1
}

// Where in the box the sung line stays (the fork's focusAnchorRatio).
function anchorRatio(anchor, lineCount) {
  if (lineCount === 1) return 0.5
  return anchor === "top" ? 0.28 : anchor === "bottom" ? 0.72 : 0.5
}
