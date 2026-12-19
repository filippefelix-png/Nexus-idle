#!/usr/bin/env python3
"""Recorta as folhas de arte pixel geradas por IA (assets/ia_raw/*.webp):
chroma-key magenta -> transparente, trim, frames de animacao derivados
(idle/walk/attack com inclinacao/squash naturais), icones, props e chao.
Direcao visual: print alvo ARPG dark fantasy (heroi capa carmesim, floresta
morta, tochas, loot dourado). Arte original gerada, sem copiar jogo algum.
"""
import glob, os
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
RAW = os.path.join(ROOT, "assets/ia_raw")
OUT = os.path.join(ROOT, "assets/pixel")

def sheet(kind):
    hits = [f for f in glob.glob(os.path.join(RAW, "*.webp")) if kind in os.path.basename(f)]
    assert hits, kind
    return Image.open(sorted(hits)[0]).convert("RGB")

def chroma(im):
    a = np.asarray(im).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # magenta: r e b altos, g baixo
    key = (r > 150) & (b > 150) & (g < 110) & (np.minimum(r, b) - g > 80)
    alpha = np.where(key, 0, 255).astype(np.uint8)
    # despill: tira franja magenta das bordas
    out = np.asarray(im).astype(np.float32)
    spill = np.minimum(out[..., 0], out[..., 2]) - out[..., 1]
    m = (spill > 30) & (alpha > 0)
    out[..., 0] = np.where(m, out[..., 0] - spill * 0.55, out[..., 0])
    out[..., 2] = np.where(m, out[..., 2] - spill * 0.55, out[..., 2])
    rgba = np.dstack([np.clip(out, 0, 255).astype(np.uint8), alpha])
    img = Image.fromarray(rgba, "RGBA")
    # erode alpha 1px para matar halo
    al = img.split()[3].filter(ImageFilter.MinFilter(3))
    img.putalpha(al)
    return img

def cells(im, cols, rows):
    w, h = im.size
    return [im.crop((c * w // cols, r * h // rows, (c + 1) * w // cols, (r + 1) * h // rows))
            for r in range(rows) for c in range(cols)]

def trim(im, pad=4):
    bbox = im.split()[3].getbbox()
    if not bbox:
        return im
    x0, y0, x1, y1 = bbox
    return im.crop((max(0, x0 - pad), max(0, y0 - pad),
                    min(im.width, x1 + pad), min(im.height, y1 + pad)))

def fit(im, max_w, max_h):
    s = min(max_w / im.width, max_h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)

def save(im, name):
    im.save(os.path.join(OUT, name))
    print(name, im.size)

# ---------- personagens: strip 4 frames (idle, walk1, walk2, attack) ----------
chars = cells(chroma(sheet("sprite-sheet-ex")), 3, 3)
names = ["kael", "esqueleto", "arqueiro", "cultista", "xama", "brutamontes",
         "lobo", "guardiao", "npc"]
for name, cell in zip(names, chars):
    spr = trim(cell)
    if name == "npc":
        save(fit(spr, 110, 128), "npc.png")
        continue
    fw, fh = (192, 160) if name == "guardiao" else (160, 128) if name == "lobo" else (128, 128)
    base = fit(spr, fw - 14, fh - 8)
    frames = []
    # idle / walk (balanco+inclinacao) / walk2 / attack (inclinacao p/ frente + squash)
    variants = [(0.0, 1.0, 1.0, 0), (-2.6, 0.985, 1.015, -3), (2.6, 1.015, 0.985, 0), (5.5, 1.06, 0.94, 2)]
    for ang, sx, sy, dy in variants:
        f = base.resize((round(base.width * sx), round(base.height * sy)), Image.LANCZOS)
        f = f.rotate(ang, resample=Image.BICUBIC, expand=True)
        canvas = Image.new("RGBA", (fw, fh))
        canvas.alpha_composite(f, ((fw - f.width) // 2, fh - f.height - 2 + dy))
        frames.append(canvas)
    strip = Image.new("RGBA", (fw * 4, fh))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * fw, 0))
    save(strip, name + ".png")

# ---------- props ----------
props = cells(chroma(sheet("prop-sprite-she")), 4, 4)
pnames = ["pinheiro", "arvore_morta", "rocha", "tocha",
          "fogueira", "tenda", "barril", "caixa",
          "tumulo", "estandarte", "portal", "muralha",
          "torre", "bau", "cogumelo", "cerca"]
for name, cell in zip(pnames, props):
    save(fit(trim(cell), 200, 220), name + ".png")

# ---------- icones de item (16) + variantes de raridade ----------
icons = cells(chroma(sheet("item-icon-sprite")), 4, 4)
strip = Image.new("RGBA", (64 * 16, 64))
for i, cell in enumerate(icons):
    ic = fit(trim(cell, 2), 60, 60)
    strip.alpha_composite(ic, (i * 64 + (64 - ic.width) // 2, (64 - ic.height) // 2))
save(strip, "icones.png")
# do mais fraco ao lendario: comum fosco/acinzentado -> lendario dourado brilhante
tiers = [(0.55, 0.45, (0.82, 0.82, 0.85)), (0.8, 0.85, (0.75, 1.0, 0.8)),
         (1.0, 1.05, (0.8, 0.9, 1.15)), (1.12, 1.2, (1.05, 0.85, 1.25)),
         (1.25, 1.35, (1.3, 1.05, 0.6))]
for t, (bright, color, tint) in enumerate(tiers):
    out = Image.new("RGBA", strip.size)
    for i in range(16):
        ic = strip.crop((i * 64, 0, (i + 1) * 64, 64))
        rgb = ImageEnhance.Color(ic.convert("RGB")).enhance(color)
        rgb = ImageEnhance.Brightness(rgb).enhance(bright)
        arr = np.asarray(rgb).astype(np.float32) * np.array(tint, np.float32)
        ic2 = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).convert("RGBA")
        ic2.putalpha(ic.split()[3])
        if t >= 3:  # halo epico/lendario
            glow = ic2.filter(ImageFilter.GaussianBlur(4))
            base = Image.new("RGBA", (64, 64))
            base.alpha_composite(glow)
            base.alpha_composite(ic2)
            ic2 = base
        out.alpha_composite(ic2, (i * 64, 0))
    save(out, f"icones_r{t}.png")

# ---------- chao do mundo a partir dos tiles gerados ----------
g = sheet("ground")
gw, gh = g.size
tiles = {"grama": g.crop((0, 0, gw // 2, gh // 2)),
         "estrada": g.crop((gw // 2, 0, gw, gh // 2)),
         "praca": g.crop((0, gh // 2, gw // 2, gh)),
         "morto": g.crop((gw // 2, gh // 2, gw, gh))}
W, H = 2304, 4928  # x[-36,36], z[15,-139] a 32px/unidade; topo=ruinas, base=acampamento

def tile_fill(tile, w, h, scale=512):
    t = tile.resize((scale, scale), Image.LANCZOS)
    # espelha para costura invisivel
    big = Image.new("RGB", (scale * 2, scale * 2))
    big.paste(t, (0, 0)); big.paste(t.transpose(Image.FLIP_LEFT_RIGHT), (scale, 0))
    big.paste(t.transpose(Image.FLIP_TOP_BOTTOM), (0, scale))
    big.paste(t.transpose(Image.ROTATE_180), (scale, scale))
    out = Image.new("RGB", (w, h))
    for y in range(0, h, scale * 2):
        for x in range(0, w, scale * 2):
            out.paste(big, (x, y))
    return out

def blend_band(base, over, y0, y1):
    mask = Image.new("L", (W, H), 0)
    grad = np.zeros((y1 - y0, W), np.uint8)
    for i in range(y1 - y0):
        grad[i, :] = int(255 * i / max(1, y1 - y0 - 1))
    mask.paste(Image.fromarray(grad), (0, y0))
    mask.paste(Image.new("L", (W, H - y1), 255), (0, y1))
    return Image.composite(over, base, mask)

chao = tile_fill(tiles["morto"], W, H)                       # ruinas/floresta morta (topo)
chao = blend_band(chao, tile_fill(tiles["grama"], W, H), 1500, 2100)   # floresta/estrada
chao = blend_band(chao, tile_fill(tiles["praca"], W, H), 3950, 4350)   # acampamento (base)
# estrada de terra no centro com bordas suaves
road = tile_fill(tiles["estrada"], W, H, 384)
rx = np.arange(W, dtype=np.float32)
alpha = np.clip(1.0 - np.maximum(0, np.abs(rx - W / 2) - 120) / 90.0, 0, 1)
mask = Image.fromarray(np.tile((alpha * 255).astype(np.uint8), (H, 1)))
chao = Image.composite(road, chao, mask)
chao = ImageEnhance.Brightness(chao).enhance(0.82)
save(chao.convert("RGBA"), "chao_mundo.png")
print("OK")
