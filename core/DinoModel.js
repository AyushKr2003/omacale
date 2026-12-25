.pragma library

// The empty sidebar's dinosaur game, without its drawing (the fork's
// components/DinoGame.qml). Sizes are px at 1x and heights count up from the
// ground; DinoGame.qml scales them. Tested by tests/test-dino.js.

var GRAVITY = 2000, JUMP = 600, START_SPEED = 300, MAX_SPEED = 800
var DINO_X = 40
var STAND = { w: 44, h: 42 }, DUCK = { w: 59, h: 27 }
// Birds fly at head height (run under), chest height (duck) or the ground (jump).
var BIRD_LIFTS = [45, 25, 0]
// The fork's hidden code: ↑↑↓↓←→←→ after a crash turns collisions off.
var CODE = ["up", "up", "down", "down", "left", "right", "left", "right"]

function create() {
  return { state: "ready", alt: 0, vy: 0, ducking: false, speed: START_SPEED, obstacles: [],
    spawn: 0, nextSpawn: 1.2, scoreTime: 0, score: 0, high: 0, frame: 0, frameTime: 0, code: 0, ghost: false }
}

function start(g) {
  const fresh = create()
  fresh.high = g.high
  fresh.ghost = g.ghost
  fresh.state = "playing"
  Object.assign(g, fresh)
}

function size(g) { return g.ducking ? DUCK : STAND }

function jump(g) {
  if (g.state !== "playing") { start(g); return }
  if (g.alt > 1) return
  g.vy = JUMP
  g.alt = 1
  g.ducking = false
}

function duck(g, on) {
  if (g.ducking === on || g.state === "over") return
  g.ducking = on
  // Ducking in the air drops faster.
  if (on && g.alt > 5) g.vy -= 800
}

// One key of the hidden code; true when it was the next one.
function codeKey(g, key) {
  if (g.state !== "over" && !(g.state === "playing" && g.ghost)) { g.code = 0; return false }
  if (key !== CODE[g.code]) { g.code = 0; return false }
  if (++g.code === CODE.length) { g.ghost = !g.ghost; g.code = 0 }
  return true
}

function obstacle(x, random) {
  const kind = Math.floor(random() * 5)
  if (kind < 2) return { type: "cactus", x: x, lift: 0, w: 25, h: 52 }
  if (kind < 4) return { type: "cacti", x: x, lift: 0, w: 52, h: 52 }
  return { type: "bird", x: x, lift: BIRD_LIFTS[Math.floor(random() * 3)], w: 46, h: 40 }
}

// The pictures don't fill their boxes, so a near miss is a miss.
function hits(g, o) {
  const s = size(g)
  return DINO_X + s.w - 8 >= o.x + 6 && DINO_X + 8 <= o.x + o.w - 6
    && g.alt + s.h - 8 >= o.lift + 4 && g.alt + 4 <= o.lift + o.h - 6
}

// `dt` seconds on, in a playing area `width` wide.
function step(g, dt, width, random) {
  if (g.state !== "playing") return
  dt = Math.min(dt, 0.1)

  g.frameTime += dt
  if (g.frameTime >= 0.1) { g.frame = 1 - g.frame; g.frameTime = 0 }

  if (g.alt > 0 || g.vy > 0) {
    g.vy -= GRAVITY * dt
    g.alt += g.vy * dt
    if (g.alt <= 0) { g.alt = 0; g.vy = 0 }
  }

  for (const o of g.obstacles) o.x -= g.speed * dt
  g.obstacles = g.obstacles.filter(o => o.x + o.w >= 0)

  g.spawn += dt
  if (g.spawn >= g.nextSpawn) {
    g.obstacles.push(obstacle(width + 10, random))
    g.spawn = 0
    // Never closer than a jump takes (0.6 s).
    g.nextSpawn = Math.max(0.7, (0.9 + random() * 1.5) * START_SPEED / g.speed)
  }

  g.speed = Math.min(MAX_SPEED, g.speed + 5 * dt)
  g.scoreTime += dt
  if (g.scoreTime >= 0.1) { g.score++; g.scoreTime = 0 }

  if (!g.ghost && g.obstacles.some(o => hits(g, o))) {
    g.state = "over"
    g.high = Math.max(g.high, g.score)
  }
}
