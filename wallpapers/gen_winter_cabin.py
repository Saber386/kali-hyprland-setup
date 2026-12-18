import math, random, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1920, 1200
S = 2                      # supersample for the static scene
rnd = random.Random(7)
rng = np.random.default_rng(7)

def lerp(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

# ---------- sky ----------
def sky():
    stops = [(0.00, (12, 16, 44)), (0.35, (30, 34, 82)), (0.60, (84, 64, 120)), (0.78, (176, 112, 134)), (1.0, (244, 170, 124))]
    h = H * S
    ys = np.linspace(0, 1, h)
    out = np.zeros((h, W * S, 3), np.float32)
    for i, y in enumerate(ys):
        for j in range(len(stops) - 1):
            if stops[j][0] <= y <= stops[j + 1][0]:
                t = (y - stops[j][0]) / (stops[j + 1][0] - stops[j][0])
                out[i, :, :] = lerp(stops[j][1], stops[j + 1][1], t)
                break
    return Image.fromarray(out.astype(np.uint8), "RGB").convert("RGBA")

img = sky()
d = ImageDraw.Draw(img)

# stars
for _ in range(260):
    x, y = rnd.uniform(0, W), rnd.uniform(0, H * 0.5) ** 1.0
    y = rnd.uniform(0, H * 0.48)
    a = int(rnd.uniform(90, 255) * (1 - y / (H * 0.55)))
    r = rnd.choice([1, 1, 1.5, 2]) * S / 2
    d.ellipse([x * S - r, y * S - r, x * S + r, y * S + r], fill=(255, 250, 235, max(a, 40)))

# moon + halo
def glow(layer_size, cx, cy, r, color, strength):
    g = Image.new("RGBA", layer_size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color + (strength,))
    return g.filter(ImageFilter.GaussianBlur(r * 0.8))
mx, my = 1480 * S, 230 * S
img = Image.alpha_composite(img, glow(img.size, mx, my, 110 * S, (255, 240, 210), 120))
d = ImageDraw.Draw(img)
d.ellipse([mx - 46 * S, my - 46 * S, mx + 46 * S, my + 46 * S], fill=(255, 247, 226, 255))
d.ellipse([mx - 20 * S, my - 20 * S, mx + 8 * S, my + 6 * S], fill=(240, 228, 205, 255))
d.ellipse([mx + 8 * S, my + 12 * S, mx + 30 * S, my + 32 * S], fill=(242, 232, 210, 255))

# ---------- helpers ----------
def ridge(base, amps, seed):
    r = random.Random(seed)
    comps = [(a, f, r.uniform(0, 6.28)) for a, f in amps]
    return lambda x: base + sum(a * math.sin(f * x + p) for a, f, p in comps)

def layer_poly(img, fn, color, snow=None, step=6):
    d = ImageDraw.Draw(img)
    pts = [(x * S, fn(x) * S) for x in range(-20, W + 21, step)]
    d.polygon(pts + [(W * S + 40, H * S + 40), (-40, H * S + 40)], fill=color)
    return pts

def haze(img, color, y0, y1, a0, a1):
    h = Image.new("RGBA", img.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(h)
    for y in range(int(y0 * S), int(y1 * S), 2):
        t = (y - y0 * S) / ((y1 - y0) * S)
        hd.rectangle([0, y, img.size[0], y + 2], fill=color + (int(a0 + (a1 - a0) * t),))
    return Image.alpha_composite(img, h)

# ---------- mountains ----------
m1 = ridge(640, [(55, 0.0045), (26, 0.011), (10, 0.03)], 3)
img_m = Image.new("RGBA", img.size, (0, 0, 0, 0))
pts = layer_poly(img_m, m1, (92, 86, 140, 255))
img = Image.alpha_composite(img, img_m)

m2 = ridge(720, [(38, 0.006), (18, 0.014), (7, 0.04)], 11)
img_m2 = Image.new("RGBA", img.size, (0, 0, 0, 0))
layer_poly(img_m2, m2, (62, 64, 112, 255))
img = Image.alpha_composite(img, img_m2)
img = haze(img, (200, 150, 170), 640, 820, 0, 70)

# ---------- pines ----------
def pine(d, cx, base, h, w, col, snow_col, tiers=7):
    # trunk
    d.rectangle([cx - w * 0.05, base - h * 0.08, cx + w * 0.05, base + h * 0.02], fill=col)
    for i in range(tiers):
        t0 = i / tiers
        ty = base - h * 0.06 - h * 0.94 * (t0 * 0.92)
        th = h * 0.94 / tiers * 2.15
        tw = w * (1 - t0 * 0.88) * 0.5
        top = (cx, ty - th)
        bl, br = (cx - tw, ty), (cx + tw, ty)
        d.polygon([top, bl, br], fill=col)
        if snow_col:
            # snow resting on the upper slopes
            sh = th * 0.55
            sw = tw * 0.55
            d.polygon([top, (cx - sw - tw * 0.06, top[1] + sh), (cx - sw * 0.2, top[1] + sh * 0.82),
                       (cx + sw * 0.35, top[1] + sh * 1.05), (cx + sw + tw * 0.06, top[1] + sh)], fill=snow_col)

def forest(img, col, snow_col, y_base_fn, xs, hr, wr, blur=0):
    L = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(L)
    for x in xs:
        h = rnd.uniform(*hr) * S
        pine(ld, x * S, y_base_fn(x) * S, h, h * rnd.uniform(*wr), col, snow_col)
    if blur: L = L.filter(ImageFilter.GaussianBlur(blur * S))
    return Image.alpha_composite(img, L)

# far ground band + far forest
g_far = ridge(790, [(14, 0.007), (6, 0.02)], 5)
img_gf = Image.new("RGBA", img.size, (0, 0, 0, 0))
layer_poly(img_gf, g_far, (112, 112, 162, 255))
img = forest(img, (46, 52, 98, 255), (150, 152, 198, 255), g_far, list(range(-20, W + 40, 34)), (90, 150), (0.38, 0.5), blur=0.8)
img = Image.alpha_composite(img, img_gf)
img = haze(img, (190, 150, 190), 700, 880, 0, 55)

# mid ground
g_mid = ridge(880, [(22, 0.0045), (9, 0.013)], 17)
img = forest(img, (28, 36, 74, 255), (176, 184, 224, 255), g_mid, [x for x in range(-30, W + 40, 52) if not (470 < x < 1000)], (130, 220), (0.38, 0.48), blur=0.4)
img_gm = Image.new("RGBA", img.size, (0, 0, 0, 0))
layer_poly(img_gm, g_mid, (148, 160, 206, 255))
img = Image.alpha_composite(img, img_gm)

# ---------- cabin ----------
def R(d, box, fill): d.rectangle([c * S for c in box], fill=fill)
def P(d, pts, fill): d.polygon([(x * S, y * S) for x, y in pts], fill=fill)

cx0, gy = 560, 900   # cabin left, ground line
cab = Image.new("RGBA", img.size, (0, 0, 0, 0))
cd = ImageDraw.Draw(cab)
# body
R(cd, (cx0, gy - 150, cx0 + 330, gy), (66, 40, 38, 255))
for yy in range(gy - 150, gy, 15):
    R(cd, (cx0, yy, cx0 + 330, yy + 2), (44, 26, 28, 255))
    cd.ellipse([(cx0 - 7) * S, yy * S, (cx0 + 7) * S, (yy + 14) * S], fill=(82, 50, 44, 255))
    cd.ellipse([(cx0 + 323) * S, yy * S, (cx0 + 337) * S, (yy + 14) * S], fill=(82, 50, 44, 255))
# chimney
R(cd, (cx0 + 235, gy - 255, cx0 + 285, gy - 170), (78, 62, 76, 255))
R(cd, (cx0 + 229, gy - 262, cx0 + 291, gy - 246), (200, 206, 232, 255))
# roof
P(cd, [(cx0 - 38, gy - 140), (cx0 + 165, gy - 255), (cx0 + 368, gy - 140)], (52, 34, 40, 255))
# thick roof snow with fluffy eave
roof_snow = [(cx0 - 46, gy - 138), (cx0 + 165, gy - 266), (cx0 + 376, gy - 138)]
P(cd, roof_snow, (222, 230, 250, 255))
P(cd, [(cx0 - 30, gy - 142), (cx0 + 165, gy - 252), (cx0 + 360, gy - 142)], (236, 242, 255, 255))
for k in range(-46, 377, 22):
    ry = gy - 142 + rnd.uniform(-4, 6)
    cd.ellipse([(cx0 + k - 14) * S, (ry - 6) * S, (cx0 + k + 14) * S, (ry + 14) * S], fill=(232, 238, 255, 255))
# door
R(cd, (cx0 + 140, gy - 95, cx0 + 192, gy), (92, 52, 40, 255))
R(cd, (cx0 + 146, gy - 89, cx0 + 186, gy), (255, 176, 84, 255))
R(cd, (cx0 + 164, gy - 89, cx0 + 168, gy), (80, 46, 36, 255))
cd.ellipse([(cx0 + 176) * S, (gy - 46) * S, (cx0 + 182) * S, (gy - 40) * S], fill=(60, 36, 30, 255))
# windows
def window(x, y, w, h):
    R(cd, (x - 6, y - 6, x + w + 6, y + h + 6), (46, 28, 30, 255))
    R(cd, (x, y, x + w, y + h), (255, 196, 96, 255))
    R(cd, (x, y + h * 0.5, x + w, y + h), (255, 160, 70, 255))
    R(cd, (x + w / 2 - 2, y, x + w / 2 + 2, y + h), (60, 36, 32, 255))
    R(cd, (x, y + h / 2 - 2, x + w, y + h / 2 + 2), (60, 36, 32, 255))
    R(cd, (x - 9, y + h + 6, x + w + 9, y + h + 12), (222, 230, 250, 255))   # snow sill
window(cx0 + 30, gy - 112, 70, 58)
window(cx0 + 232, gy - 112, 70, 58)
# attic window
cd.ellipse([(cx0 + 143) * S, (gy - 214) * S, (cx0 + 187) * S, (gy - 170) * S], fill=(255, 190, 90, 255))
cd.line([((cx0 + 165) * S, (gy - 214) * S), ((cx0 + 165) * S, (gy - 170) * S)], fill=(60, 36, 32, 255), width=3 * S)
# snow drift at foundation

# warm light spill on the snow in front of the cabin
spill = Image.new("RGBA", img.size, (0, 0, 0, 0))
sd = ImageDraw.Draw(spill)
sd.ellipse([(cx0 - 20) * S, (gy - 5) * S, (cx0 + 350) * S, (gy + 70) * S], fill=(255, 170, 80, 120))
spill = spill.filter(ImageFilter.GaussianBlur(26 * S))
img = Image.alpha_composite(img, spill)
img = Image.alpha_composite(img, cab)

# window bloom
bloom = Image.new("RGBA", img.size, (0, 0, 0, 0))
bd = ImageDraw.Draw(bloom)
for (bx, by, bw, bh) in [(cx0 + 30, gy - 112, 70, 58), (cx0 + 232, gy - 112, 70, 58), (cx0 + 140, gy - 95, 52, 95), (cx0 + 143, gy - 214, 44, 44)]:
    bd.rectangle([bx * S, by * S, (bx + bw) * S, (by + bh) * S], fill=(255, 168, 70, 230))
bloom_big = bloom.filter(ImageFilter.GaussianBlur(34 * S))
bloom_small = bloom.filter(ImageFilter.GaussianBlur(10 * S))
img = Image.alpha_composite(img, bloom_big)
img = Image.alpha_composite(img, bloom_small)

# ---------- lamp post ----------
lx, ly = 1180, 940
lp = Image.new("RGBA", img.size, (0, 0, 0, 0))
ld = ImageDraw.Draw(lp)
R(ld, (lx - 3, ly - 190, lx + 3, ly), (34, 30, 44, 255))
R(ld, (lx - 12, ly - 6, lx + 12, ly + 4), (34, 30, 44, 255))
R(ld, (lx - 13, ly - 226, lx + 13, ly - 192), (255, 212, 130, 255))
P(ld, [(lx - 18, ly - 226), (lx, ly - 244), (lx + 18, ly - 226)], (34, 30, 44, 255))
P(ld, [(lx - 16, ly - 228), (lx, ly - 241), (lx + 16, ly - 228)], (232, 238, 255, 255))
lcone = Image.new("RGBA", img.size, (0, 0, 0, 0))
lc = ImageDraw.Draw(lcone)
lc.ellipse([(lx - 150) * S, (ly - 12) * S, (lx + 150) * S, (ly + 40) * S], fill=(255, 190, 100, 110))
img = Image.alpha_composite(img, lcone.filter(ImageFilter.GaussianBlur(22 * S)))
img = Image.alpha_composite(img, lp)
lb = Image.new("RGBA", img.size, (0, 0, 0, 0))
ImageDraw.Draw(lb).ellipse([(lx - 14) * S, (ly - 228) * S, (lx + 14) * S, (ly - 190) * S], fill=(255, 190, 100, 255))
img = Image.alpha_composite(img, lb.filter(ImageFilter.GaussianBlur(40 * S)))
img = Image.alpha_composite(img, lb.filter(ImageFilter.GaussianBlur(10 * S)))

# ---------- foreground snow + big pines ----------
g_fg = ridge(1000, [(26, 0.0035), (10, 0.011), (4, 0.03)], 23)
img = forest(img, (14, 20, 46, 255), (205, 214, 242, 255), lambda x: g_fg(x) + 8, [60, 150, 1700, 1810, 1880], (460, 640), (0.42, 0.5), blur=0.2)
img = forest(img, (22, 28, 58, 255), (196, 206, 238, 255), g_fg, [980, 1320, 1480], (240, 330), (0.4, 0.48))
fg = Image.new("RGBA", img.size, (0, 0, 0, 0))
pts = layer_poly(fg, g_fg, (214, 224, 248, 255))
# subtle shading of drifts
sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
shd = ImageDraw.Draw(sh)
for k in range(0, 1200, 7):
    t = k / 1200
    shd.rectangle([0, int((g_fg(0) + 30 + k * 0.45) * S), W * S, int((g_fg(0) + 30 + k * 0.45 + 7) * S)], fill=(110, 130, 190, int(70 * t)))
sh = Image.composite(sh, Image.new("RGBA", img.size, (0, 0, 0, 0)), fg.split()[3])
fg = Image.alpha_composite(fg, sh)
# fg warm tint from lights
img = Image.alpha_composite(img, fg)
# re-add warm spill over foreground slope near the lamp
img = Image.alpha_composite(img, lcone.filter(ImageFilter.GaussianBlur(22 * S)))

# footpath from door
path = Image.new("RGBA", img.size, (0, 0, 0, 0))
pd = ImageDraw.Draw(path)
pd.polygon([((cx0 + 150) * S, (gy + 2) * S), ((cx0 + 182) * S, (gy + 2) * S), ((cx0 + 300) * S, (H) * S), ((cx0 - 40) * S, (H) * S)], fill=(255, 196, 120, 16))
img = Image.alpha_composite(img, path.filter(ImageFilter.GaussianBlur(40 * S)))

# ---------- downsample, grade, vignette, grain ----------
base = img.convert("RGB").resize((W, H), Image.LANCZOS)
arr = np.asarray(base).astype(np.float32)
yy, xx = np.mgrid[0:H, 0:W]
v = ((xx - W / 2) / (W * 0.62)) ** 2 + ((yy - H * 0.52) / (H * 0.66)) ** 2
arr *= (1 - np.clip(v * 0.45, 0, 0.5))[..., None]
arr += rng.normal(0, 1.6, arr.shape[:2])[..., None]
base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
base.save(sys.argv[1] + "/cozy-snow-cabin.jpg", quality=95)

# ---------- animated snow + chimney smoke ----------
FPS, N = 24, 600
M = 40
P_ = H + 2 * M

def sprite(r, soft):
    n = int(r * 2 + 4)
    c = (n - 1) / 2
    yy, xx = np.mgrid[0:n, 0:n]
    dd = np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / r
    a = np.clip((1 - dd) / max(soft, 1e-3), 0, 1)
    a = a * a * (3 - 2 * a)
    return Image.fromarray((a * 255).astype(np.uint8), "L")

sprites = {}
def spr(r, soft):
    key = (round(r * 2) / 2, soft)
    if key not in sprites: sprites[key] = sprite(*key)
    return sprites[key]

flakes = []
def mk(n, rr, k, alpha, soft, sway):
    for _ in range(n):
        flakes.append(dict(x=rnd.uniform(0, W), y=rnd.uniform(0, P_), r=rnd.uniform(*rr), k=k,
                           a=int(rnd.uniform(*alpha)), soft=soft, A=rnd.uniform(*sway), f=rnd.choice([2, 3, 4, 5]), ph=rnd.uniform(0, 6.28)))
mk(520, (1.0, 1.9), 1, (110, 190), 0.9, (8, 20))
mk(260, (2.0, 3.4), 2, (150, 230), 0.8, (14, 34))
mk(60, (5.0, 9.0), 3, (80, 150), 0.55, (24, 50))

puffs = [dict(ph=i / 7) for i in range(7)]
sx0, sy0 = cx0 + 260, gy - 268

ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
                       "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "21", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
                       sys.argv[1] + "/cozy-snow-cabin.mp4"], stdin=subprocess.PIPE)
for n in range(N):
    t = n / N
    fr = base.copy().convert("RGBA")
    # smoke
    sm = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for p in puffs:
        q = (t * 2 + p["ph"]) % 1.0
        r = 8 + 34 * q
        x = sx0 + 10 * math.sin(2 * math.pi * (q * 1.2)) + q * 46
        y = sy0 - q * 210
        a = int(120 * math.sin(math.pi * min(q * 1.4, 1)) * (1 - q) ** 0.7)
        s = spr(r, 1.0)
        col = Image.new("RGBA", s.size, (206, 200, 226, 0))
        col.putalpha(s.point(lambda v, a=a: v * a // 255))
        sm.alpha_composite(col, (int(x - s.size[0] / 2), int(y - s.size[1] / 2)))
    fr = Image.alpha_composite(fr, sm)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for f in flakes:
        y = (f["y"] + f["k"] * P_ * t) % P_ - M
        x = f["x"] + f["A"] * math.sin(2 * math.pi * f["f"] * t + f["ph"]) + 18 * math.sin(2 * math.pi * t)
        s = spr(f["r"], f["soft"])
        px, py = int(x % W - s.size[0] / 2), int(y - s.size[1] / 2)
        a = f["a"]
        m = s if a >= 255 else s.point(lambda v, a=a: v * a // 255)
        layer.paste((238, 244, 255, 255), (px, py), m) if False else None
        fr.paste((238, 244, 255), (px, py), m)
    ff.stdin.write(fr.convert("RGB").tobytes())
    if n % 60 == 0: print("frame", n, flush=True)
ff.stdin.close(); ff.wait()
print("done")
