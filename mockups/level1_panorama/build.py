"""Сборка панорамы уровня 1 «Лес» (shinobi-mamuer).

Рендерит панораму из настоящих ассетов проекта и печатает координаты секций.
Запуск: python build.py   ->   panorama.png (6000x840)
"""

import os
import random
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
random.seed(11)

TS = Image.open(os.path.join(ROOT, 'oak_woods_v1.0', 'oak_woods_tileset.png')).convert('RGBA')
BG1 = Image.open(os.path.join(ROOT, 'oak_woods_v1.0', 'background', 'background_layer_1.png')).convert('RGBA')
BG2 = Image.open(os.path.join(ROOT, 'oak_woods_v1.0', 'background', 'background_layer_2.png')).convert('RGBA')
BG3 = Image.open(os.path.join(ROOT, 'oak_woods_v1.0', 'background', 'background_layer_3.png')).convert('RGBA')

def dec(name):
    return Image.open(os.path.join(ROOT, 'oak_woods_v1.0', 'decorations', name)).convert('RGBA')

# ---- мир (1x) ------------------------------------------------------------
W, H = 3000, 420
GROUND = 320       # линия земли
PLATEAU = 236      # поднятый ярус
BODY = (30, 19, 17)

canvas = Image.new('RGBA', (W, H), (0, 0, 0, 255))
d = ImageDraw.Draw(canvas)

# ---- фоны: bg1 растянут на всю высоту (он непрозрачный), сверху bg2/bg3 ----
def tile_x(img, top, scale, mirror_alt=False):
    im = img.resize((int(img.width * scale), int(img.height * scale)), Image.NEAREST)
    i = 0
    for x in range(0, W, im.width):
        piece = im.transpose(Image.FLIP_LEFT_RIGHT) if (mirror_alt and i % 2) else im
        canvas.alpha_composite(piece, (x, top))
        i += 1

tile_x(BG1, 0, H / BG1.height)
tile_x(BG3, GROUND + 24 - int(180 * 1.95), 1.95, mirror_alt=True)

# вечернее небо: затемнение сверху, луна, звёзды
dusk = Image.new('RGBA', (W, H), (0, 0, 0, 0))
dk = ImageDraw.Draw(dusk)
for y in range(0, GROUND - 60):
    t = 1.0 - y / (GROUND - 60)
    dk.rectangle([0, y, W, y + 1], fill=(26, 22, 58, int(150 * t ** 1.3)))
canvas.alpha_composite(dusk)

def glow_l(cx, cy, r, color, power):
    g = Image.new('L', (r * 2, r * 2), 0)
    gd = ImageDraw.Draw(g)
    for i in range(r, 0, -2):
        gd.ellipse([r - i, r - i, r + i, r + i], fill=int(power * (1 - i / r) ** 1.6))
    g = g.filter(ImageFilter.GaussianBlur(6))
    tint = Image.new('RGBA', g.size, color + (255,))
    tint.putalpha(g)
    canvas.alpha_composite(tint, (int(cx - r), int(cy - r)))

glow_l(560, 58, 58, (232, 228, 240), 95)
d.ellipse([560 - 20, 58 - 20, 560 + 20, 58 + 20], fill=(246, 242, 236, 255))
d.ellipse([560 - 6, 58 - 14, 560 + 8, 58 - 2], fill=(214, 208, 224, 255))
d.ellipse([560 + 4, 58 + 6, 560 + 15, 58 + 15], fill=(214, 208, 224, 255))
for _ in range(90):
    sx, sy = random.randint(0, W - 1), random.randint(4, GROUND - 120)
    a = random.randint(90, 210)
    d.point((sx, sy), fill=(235, 232, 250, a))

# ---- земля ---------------------------------------------------------------
STRIP_MID = TS.crop((152, 312, 328, 360))
PILLAR = TS.crop((216, 144, 264, 264))
ROCK_BIG = TS.crop((0, 0, 96, 96))

def ground(x0, x1, surf):
    d.rectangle([x0, surf + 14, x1, H], fill=BODY + (255,))
    top = STRIP_MID.crop((0, 0, STRIP_MID.width, 18))
    x, flip = x0, False
    while x < x1:
        piece = top
        w = piece.width
        if x + w > x1:
            piece = piece.crop((0, 0, max(5, x1 - x), piece.height))
            w = piece.width
        im = piece.transpose(Image.FLIP_LEFT_RIGHT) if flip else piece
        canvas.alpha_composite(im, (x, surf))
        x += w
        flip = not flip
    deep = Image.new('RGBA', (x1 - x0, H - surf), (0, 0, 0, 0))
    dd = ImageDraw.Draw(deep)
    for i in range(deep.height):
        t = i / max(deep.height - 1, 1)
        dd.rectangle([0, i, deep.width, i + 1], fill=(6, 4, 6, int(225 * t ** 0.9)))
    canvas.alpha_composite(deep, (x0, surf))
    x, flip = x0, False
    while x < x1:
        piece = STRIP_MID
        w = piece.width
        if x + w > x1:
            piece = piece.crop((0, 0, max(5, x1 - x), piece.height))
            w = piece.width
        im = piece.transpose(Image.FLIP_LEFT_RIGHT) if flip else piece
        canvas.alpha_composite(im, (x, surf))
        x += w
        flip = not flip

def cliff(x, surf, side=1):
    im = PILLAR if side > 0 else PILLAR.transpose(Image.FLIP_LEFT_RIGHT)
    canvas.alpha_composite(im, (x - (im.width if side < 0 else 0), surf + 4))

GAP1 = (450, 730)
GAP2 = (1175, 1295)

ground(0, GAP1[0], GROUND)
ground(GAP1[1], GAP2[0], GROUND)
ground(GAP2[1], 1675, PLATEAU)
ground(1675, W, GROUND)

cliff(GAP1[0], GROUND, +1)
cliff(GAP1[1], GROUND, -1)
cliff(GAP2[0], GROUND, +1)
cliff(GAP2[1], PLATEAU, -1)

# провалы: тёмная пустота
for a, b in (GAP1, GAP2):
    d.rectangle([a, GROUND, b, H], fill=(10, 7, 15, 255))
    haze = Image.new('RGBA', (b - a, 70), (0, 0, 0, 0))
    hd = ImageDraw.Draw(haze)
    for i in range(70):
        hd.rectangle([0, i, b - a, i + 1], fill=(120, 112, 160, int(36 * (i / 69) ** 2)))
    canvas.alpha_composite(haze, (a, H - 70))

# ---- платформы -----------------------------------------------------------
PL = [TS.crop((120, 168, 192, 192)), TS.crop((120, 216, 192, 240)), TS.crop((120, 264, 192, 288))]

def platform(x, y, pieces, variant):
    src = PL[variant % 3]
    for i in range(pieces):
        canvas.alpha_composite(src, (x + i * (src.width - 8), y))

platform(830, 210, 3, 0)
platform(980, 140, 2, 2)
platform(1370, 168, 2, 1)
platform(1830, 176, 3, 1)
platform(2210, 150, 2, 0)
platform(2600, 200, 2, 2)

# ---- декор ---------------------------------------------------------------
def put(img, cx, base, scale=1.0, flip=False):
    im = img
    if scale != 1.0:
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.NEAREST)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    canvas.alpha_composite(im, (int(cx - im.width / 2), int(base - im.height)))

for name, x, surf, s in [
    ('grass_1.png', 60, GROUND, 2), ('grass_2.png', 150, GROUND, 2),
    ('grass_3.png', 245, GROUND, 2), ('rock_1.png', 330, GROUND, 2),
    ('grass_1.png', 520, GROUND, 2), ('rock_3.png', 760, GROUND, 2),
    ('grass_2.png', 860, GROUND, 2), ('rock_2.png', 1140, GROUND, 2),
    ('grass_3.png', 1320, PLATEAU, 2), ('rock_1.png', 1460, PLATEAU, 2),
    ('grass_1.png', 1600, PLATEAU, 2), ('rock_2.png', 1730, GROUND, 2),
    ('grass_2.png', 1900, GROUND, 2), ('rock_3.png', 2040, GROUND, 2),
    ('grass_3.png', 2260, GROUND, 2), ('rock_1.png', 2420, GROUND, 2),
    ('grass_1.png', 2560, GROUND, 2), ('rock_2.png', 2760, GROUND, 2),
    ('grass_2.png', 2910, GROUND, 2),
]:
    put(dec(name), x, surf + 1, s)

put(dec('sign.png'), 300, GROUND + 1, 1.14)
put(dec('fence_1.png'), 1380, PLATEAU + 2, 1.25)
put(dec('fence_2.png'), 1560, PLATEAU + 2, 1.1, flip=True)
put(dec('shop.png'), 2790, GROUND + 2, 1.3)
put(dec('sign.png'), 2560, GROUND + 1, 1.0)

# ---- персонажи -----------------------------------------------------------
def sprite(path, box, x, feet, scale, flip=False):
    im = Image.open(os.path.join(ROOT, path)).convert('RGBA').crop(box)
    im = im.resize((int(im.width * scale), int(im.height * scale)), Image.NEAREST)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im, (int(x - im.width / 2), int(feet - im.height))

def shadow(cx, feet, w):
    sh = Image.new('RGBA', (int(w * 2), int(w * 0.7)), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.ellipse([0, 0, sh.width - 1, sh.height - 1], fill=(12, 8, 10, 120))
    sh = sh.filter(ImageFilter.GaussianBlur(2))
    canvas.alpha_composite(sh, (int(cx - w), int(feet - sh.height // 2)))

GG = ('Sprites/IDLE_MINATO.png', (0, 0, 96, 96))
ANBU = ('Mobs Sprites/WALK_ANBU.png', (0, 0, 96, 96))

for (path, box), x, feet, s, flip in [
    (GG, 62, GROUND + 2, 0.466, False),
    (ANBU, 900, GROUND + 2, 0.466, True),
    (ANBU, 870, 210 + 2, 0.466, False),
    (ANBU, 1010, 140 + 2, 0.466, True),
    (ANBU, 1470, PLATEAU + 2, 0.466, True),
    (ANBU, 2110, GROUND + 2, 0.75, True),
]:
    shadow(x, feet, 12 * s / 0.466)
    im, pos = sprite(path, box, x, feet, s, flip)
    canvas.alpha_composite(im, pos)

# ---- свет, туман, листва -------------------------------------------------
def glow(cx, cy, r, color, power):
    g = Image.new('L', (r * 2, r * 2), 0)
    gd = ImageDraw.Draw(g)
    for i in range(r, 0, -2):
        gd.ellipse([r - i, r - i, r + i, r + i], fill=int(power * (1 - i / r) ** 1.6))
    g = g.filter(ImageFilter.GaussianBlur(5))
    tint = Image.new('RGBA', g.size, color + (255,))
    tint.putalpha(g)
    canvas.alpha_composite(tint, (int(cx - r), int(cy - r)))

for cx, surf in ((430, GROUND), (1310, PLATEAU)):
    glow(cx, surf - 30, 42, (255, 178, 92), 85)
    put(dec('lamp.png'), cx, surf + 1, 1.0)
glow(2110, GROUND - 46, 64, (255, 110, 70), 40)

fog = Image.new('RGBA', (W, 90), (0, 0, 0, 0))
fd = ImageDraw.Draw(fog)
for y in range(90):
    fd.rectangle([0, y, W, y + 1], fill=(170, 160, 200, int(34 * (1 - y / 90) ** 1.4)))
canvas.alpha_composite(fog, (0, GROUND - 74))

for _ in range(130):
    x = random.randint(0, W - 1)
    y = random.randint(20, GROUND - 40)
    c = random.choice([(214, 118, 52), (166, 92, 60), (228, 150, 70)])
    d.point((x, y), fill=c + (200,))

# мягкие лучи света
rays = Image.new('RGBA', (W, H), (0, 0, 0, 0))
rd = ImageDraw.Draw(rays)
for bx in (250, 1150, 2050):
    rd.polygon([(bx, 0), (bx + 90, 0), (bx + 320, GROUND), (bx + 200, GROUND)], fill=(255, 240, 210, 12))
rays = rays.filter(ImageFilter.GaussianBlur(18))
canvas.alpha_composite(rays)

# лёгкая виньетка снизу
vig = Image.new('RGBA', (W, 120), (0, 0, 0, 0))
vd = ImageDraw.Draw(vig)
for y in range(120):
    vd.rectangle([0, y, W, y + 1], fill=(6, 4, 6, int(70 * (y / 120) ** 1.5)))
canvas.alpha_composite(vig, (0, H - 120))

# ---- финал ---------------------------------------------------------------
out = canvas.resize((W * 2, H * 2), Image.NEAREST)
out.convert('RGB').save(os.path.join(HERE, 'panorama.png'), optimize=True)
print('panorama.png', out.size)

for key, name, a, b in [
    ('glade', 'Опушка', 0, 450), ('gap1', 'Провал', 450, 730),
    ('thicket', 'Заросли', 730, 1175), ('gap2', 'Второй провал', 1175, 1295),
    ('terrace', 'Ярус', 1295, 1675), ('arena', 'Арена', 1675, 2450),
    ('gate', 'Ворота', 2450, 3000)]:
    print('%-8s %-14s %5d..%-5d -> %5d..%-5d' % (key, name, a, b, a * 2, b * 2))
