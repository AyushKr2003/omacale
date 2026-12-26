#!/usr/bin/env python3
"""Draws the README's pictures: python3 docs/readme/build.py

Needs chromium, ImageMagick and the Material Symbols Rounded font. The words
that matter stay as text in README.md; these are its frame, tabs and marks,
in the Thought theme's colours and Omacale's own fonts and shapes.
"""
import math, pathlib, random, subprocess, tempfile

HERE = pathlib.Path(__file__).resolve().parent
FONTS = HERE.parent.parent / "assets/fonts"
P = dict(base="#050913", card="#0c1322", high="#141d30", line="#26334e", text="#e4edf8", dim="#8fa0bd",
         primary="#b2c8ec", container="#33486a", tertiary="#d9cafb", red="#ff8794", green="#93dbc1", yellow="#e8cf9c")


def cookie(n, depth=.08, r=50, turn=0):
    """A scalloped Material shape as an SVG path in a 100x100 box."""
    pts = []
    for i in range(361):
        a = math.radians(i)
        q = r * (1 - depth + depth * math.cos(n * a + turn))
        pts.append(f"{50 + q * math.sin(a):.2f},{50 - q * math.cos(a):.2f}")
    return "M" + "L".join(pts) + "Z"


SHAPES = dict(cookie12=cookie(12, .05), cookie9=cookie(9, .06), cookie7=cookie(7, .08), cookie6=cookie(6, .09),
              clover=cookie(4, .14, turn=math.pi), sunny=cookie(8, .10), gem=cookie(6, .045), circle=cookie(1, 0))


def shape(name, size, fill, inner="", stroke="none"):
    return (f'<div class=shape style="width:{size}px;height:{size}px"><svg viewBox="-1 -1 102 102">'
            f'<path d="{SHAPES[name]}" fill="{fill}" stroke="{stroke}" stroke-width="1"/></svg><div class=in>{inner}</div></div>')


def icon(name, size, colour):
    return f'<i style="font-size:{size}px;color:{colour}">{name}</i>'


CSS = f"""
@font-face{{font-family:G;src:url({FONTS.as_uri()}/GoogleSansFlex.ttf);font-weight:100 1000}}
@font-face{{font-family:R;src:url({FONTS.as_uri()}/Rubik.ttf);font-weight:300 900}}
@font-face{{font-family:T;src:url({FONTS.as_uri()}/TitanOne.ttf)}}
*{{box-sizing:border-box;margin:0}} html,body{{background:transparent;overflow:hidden}}
body{{font-family:G;color:{P['text']};-webkit-font-smoothing:antialiased}}
i{{font-family:'Material Symbols Rounded';font-style:normal;font-variation-settings:'FILL' 1;line-height:1;display:block}}
.shape{{position:relative;flex:none}} .shape>svg{{position:absolute;inset:0;width:100%;height:100%}}
.shape .in{{position:absolute;inset:0;display:flex;align-items:center;justify-content:center}}
.abs{{position:absolute}}
"""


def render(name, w, h, body, scale=2):
    with tempfile.TemporaryDirectory() as t:
        page, png = pathlib.Path(t, "p.html"), pathlib.Path(t, "p.png")
        page.write_text(f"<!doctype html><meta charset=utf8><style>{CSS}</style><div style='position:relative;width:{w}px;height:{h}px'>{body}</div>")
        # Chromium's window has a least width, so draw wide and crop.
        subprocess.run(["chromium", "--headless", f"--user-data-dir={t}/c", "--allow-file-access-from-files", "--hide-scrollbars",
                        "--default-background-color=00000000", f"--force-device-scale-factor={scale}", "--virtual-time-budget=3000",
                        f"--window-size={max(w, 600)},{h + 200}", f"--screenshot={png}", page.as_uri()],
                       check=True, capture_output=True, timeout=60)
        subprocess.run(["magick", str(png), "-crop", f"{w*scale}x{h*scale}+0+0", "+repage", "-quality", "90",
                        "-define", "webp:alpha-quality=100", str(HERE / f"{name}.webp")], check=True)
    print(name)


def bars(n, height, seed, colour, gap=4):
    r = random.Random(seed)
    peaks = [(r.uniform(0, n), r.uniform(.45, 1), r.uniform(2, 5)) for _ in range(max(3, n // 9))]
    out = ""
    for i in range(n):
        v = max([a * math.exp(-((i - c) / s) ** 2) for c, a, s in peaks] + [0]) * .85 + r.uniform(.05, .16)
        out += f'<div style="flex:1;height:{min(1, v) * height:.0f}px;border-radius:5px 5px 0 0;background:linear-gradient({colour},{colour}22)"></div>'
    return f'<div style="display:flex;align-items:flex-end;gap:{gap}px;height:{height}px;width:100%">{out}</div>'


def moon(size):
    return (f'<svg width={size} height={size} viewBox="0 0 24 24"><defs><linearGradient id=m x1=0 y1=0 x2=1 y2=1><stop stop-color="#fff"/>'
            f'<stop offset=1 stop-color="{P["primary"]}"/></linearGradient></defs><path fill="url(#m)" d="M20.5 15.2A9 9 0 1 1 9.6 3.3a7.4 7.4 0 0 0 10.9 11.9Z"/></svg>')


def hero():
    w, h = 880, 420
    dot = f'<div style="width:7px;height:7px;border-radius:9px;background:{P["dim"]}"></div>'
    side = (f'<div class=abs style="left:0;top:0;bottom:0;width:46px;display:flex;flex-direction:column;align-items:center;justify-content:space-between;padding:14px 0">'
            f'<div style="display:flex;flex-direction:column;align-items:center;gap:12px">{moon(22)}'
            f'<div style="background:{P["high"]};border-radius:20px;width:30px;padding:10px 0;display:flex;flex-direction:column;align-items:center;gap:13px">'
            f'{dot}{shape("cookie9", 20, P["primary"])}{dot}{dot}</div></div>'
            f'<div style="background:{P["high"]};border-radius:20px;width:30px;padding:10px 0;display:flex;flex-direction:column;align-items:center;gap:11px">'
            + "".join(icon(n, 16, P["primary"]) for n in ("notifications", "volume_up", "wifi", "bluetooth")) + '</div></div>')
    ticks = "".join(f'<line x1=50 y1=8 x2=50 y2={13 if k % 3 == 0 else 10.5} stroke="{P["dim"]}" stroke-width=".9" transform="rotate({k*30} 50 50)"/>' for k in range(12))
    clock = (f'<svg width=230 height=230 viewBox="-1 -1 102 102"><path d="{SHAPES["cookie12"]}" fill="#0d1628" fill-opacity=".92" stroke="#3b4f74" stroke-width=".7"/>{ticks}'
             f'<text x=50 y=47 text-anchor=middle font-family=T font-size=27 fill="#47597b">10</text><text x=50 y=73 text-anchor=middle font-family=T font-size=27 fill="#47597b">09</text>'
             f'<g stroke-linecap=round><line x1=50 y1=50 x2=33 y2=38.5 stroke="{P["primary"]}" stroke-width=4 /><line x1=50 y1=50 x2=76 y2=29 stroke="{P["tertiary"]}" stroke-width=2.4 />'
             f'<line x1=50 y1=50 x2=56 y2=84 stroke="{P["text"]}" stroke-width=.8 /></g><circle cx=50 cy=50 r=2.6 fill="{P["tertiary"]}"/></svg>')
    ring = lambda v, c: (f'<svg width=54 height=54 viewBox="0 0 36 36" style="transform:rotate(-90deg)"><circle cx=18 cy=18 r=14 fill=none stroke="{P["line"]}" stroke-width=3 />'
                         f'<circle cx=18 cy=18 r=14 fill=none stroke="{c}" stroke-width=3 stroke-linecap=round stroke-dasharray="{v*.88} 88"/></svg>')
    chip = lambda s, v, c, n: shape(s, 88, "#0d1628", f'<div style="position:relative;display:flex">{ring(v, c)}<div class=abs style="inset:0;display:flex;align-items:center;justify-content:center">{icon(n, 20, c)}</div></div>', "#3b4f74")
    notch = (f'<div class=abs style="left:50%;top:0;transform:translateX(-50%);background:{P["base"]};border-radius:0 0 18px 18px;padding:7px 18px 9px;display:flex;gap:10px;align-items:center;font-weight:600;font-size:14px">'
             f'{shape("cookie7", 18, P["tertiary"])}omacale.bar<div style="display:flex;align-items:center;gap:2.5px">'
             + "".join(f'<div style="width:3px;height:{k}px;border-radius:3px;background:{P["primary"]}"></div>' for k in (7, 14, 10, 17, 8, 13, 6)) + '</div></div>')
    lyric = lambda t, s, c, wt: f'<div style="font-size:{s}px;font-weight:{wt};color:{c};line-height:1.55">{t}</div>'
    render("hero", w, h, f"""
    <div class=abs style="inset:0;border-radius:28px;background:{P['base']};overflow:hidden">{side}
     <div class=abs style="left:46px;top:9px;right:9px;bottom:9px;border-radius:24px;overflow:hidden;background:radial-gradient(520px 340px at 78% 34%,#1b4a92 0,#0d2657 42%,transparent 75%),linear-gradient(160deg,#050c1e,#071230)">
      <div class=abs style="left:0;right:0;bottom:0;padding:0 10px;opacity:.55">{bars(64, 120, 11, P['primary'])}</div>{notch}
      <div class=abs style="left:44px;top:82px"><div style="font-size:92px;font-weight:750;letter-spacing:-3px;line-height:1">Omacale</div>
       <div style="margin-top:26px">{lyric('A desktop shell for Omarchy', 18, '#6f84a8', 500)}
        {lyric('Caelestia is the look, <span style="color:'+P['primary']+';opacity:.62">Omarchy is the engine</span>', 23, '#fff', 650)}
        {lyric('One bar plugin. No daemon, no build step', 18, '#6f84a8', 500)}</div></div>
      <div class=abs style="right:46px;top:46px">{clock}</div>
      <div class=abs style="right:222px;top:288px">{chip('gem', 34, P['primary'], 'memory')}</div>
      <div class=abs style="right:126px;top:300px">{chip('cookie7', 62, P['tertiary'], 'timer')}</div>
      <div class=abs style="right:30px;top:288px">{chip('cookie9', 81, P['green'], 'battery_full')}</div>
     </div></div>""")


TABS = [("features", "widgets", "Features"), ("install", "download", "Install"), ("usage", "keyboard", "Usage"),
        ("privacy", "shield", "Privacy"), ("omarchy", "handshake", "Omarchy"), ("credits", "favorite", "Credits")]


def tabs():
    for key, ic, label in TABS:
        render(f"tab-{key}", 132, 64, f'<div style="width:132px;height:64px;border-radius:20px;background:{P["card"]};border:1px solid {P["line"]};display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;font-weight:600;font-size:14px">{icon(ic, 22, P["primary"])}{label}</div>')


MARKS = [("features", "sunny", "widgets", "primary"), ("install", "cookie7", "download", "tertiary"), ("usage", "clover", "keyboard", "green"),
         ("privacy", "gem", "shield", "yellow"), ("omarchy", "cookie9", "handshake", "primary"), ("development", "cookie6", "code", "tertiary"), ("credits", "cookie12", "favorite", "red")]


def marks():
    for key, s, ic, c in MARKS:
        render(f"mark-{key}", 40, 40, shape(s, 40, P[c], icon(ic, 21, "#101a2c")))


CARDS = [("look", "cookie7", "palette", "red", "Look", "Tune the whole shell live,<br>one theme at a time"),
         ("bar", "sunny", "dock_to_bottom", "green", "Bar and launcher", "On any edge of any screen,<br>with a notch for what's playing"),
         ("dashboard", "clover", "dashboard", "primary", "Dashboard and panels", "Music, weather, notes<br>and study time in one drawer"),
         ("desktop", "cookie9", "wallpaper", "tertiary", "Desktop", "Widgets, clocks and lyrics<br>on the wallpaper itself"),
         ("system", "gem", "lock", "yellow", "System", "Displays, the lock screen,<br>and volume and brightness")]


def cards():
    for key, s, ic, c, title, sub in CARDS:
        img = (HERE / f"src/{key}.webp").as_uri()
        render(f"card-{key}", 880, 260, f"""
        <div class=abs style="inset:0;border-radius:28px;background:{P['card']};border:1px solid {P['line']};overflow:hidden">
         <div class=abs style="left:-60px;bottom:-110px;width:360px;height:260px;border-radius:50%;background:{P[c]};opacity:.10;filter:blur(50px)"></div>
         <div class=abs style="left:34px;top:34px">{shape(s, 62, P[c], icon(ic, 32, '#101a2c'))}</div>
         <div class=abs style="left:34px;top:116px"><div style="font-size:31px;font-weight:720;letter-spacing:-.6px;line-height:1.15;white-space:nowrap">{title}</div>
          <div style="font-size:18.5px;color:{P['dim']};margin-top:9px;line-height:1.4">{sub}</div></div>
         <div class=abs style="right:12px;top:12px;bottom:12px;width:446px;border-radius:20px;background:url({img}) center top/cover"></div>
        </div>""")


def footer():
    render("footer", 880, 90, f'<div class=abs style="inset:0;border-radius:28px;overflow:hidden;background:{P["base"]};padding:0 16px;display:flex;align-items:flex-end">{bars(84, 74, 5, P["primary"])}</div>')


if __name__ == "__main__":
    hero(); tabs(); marks(); cards(); footer()
