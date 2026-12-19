extends RefCounted
## Fabrica pixel art 2D: sprites animados, props, luz 2D, sombras, particulas.
## Arte original gerada por tools/gen_pixel_art.py (assets/pixel/*.png).

# Caminhos (strings), NUNCA preload de PNG: se o PNG faltar (ex.: clone do
# GitHub sem binarios), preload quebra a compilacao deste script inteiro e
# todo acesso externo falha ("Could not resolve external class member").
# O carregamento e preguicoso, com cache e placeholder: ver tex() abaixo.
const PATHS := {
    "kael": "res://assets/pixel/kael.png", "esqueleto": "res://assets/pixel/esqueleto.png",
    "arqueiro": "res://assets/pixel/arqueiro.png", "cultista": "res://assets/pixel/cultista.png",
    "xama": "res://assets/pixel/xama.png", "brutamontes": "res://assets/pixel/brutamontes.png",
    "lobo": "res://assets/pixel/lobo.png", "guardiao": "res://assets/pixel/guardiao.png",
    "pinheiro": "res://assets/pixel/pinheiro.png", "arvore_morta": "res://assets/pixel/arvore_morta.png",
    "rocha": "res://assets/pixel/rocha.png", "tocha": "res://assets/pixel/tocha.png",
    "fogueira": "res://assets/pixel/fogueira.png", "tenda": "res://assets/pixel/tenda.png",
    "barril": "res://assets/pixel/barril.png", "caixa": "res://assets/pixel/caixa.png",
    "tumulo": "res://assets/pixel/tumulo.png", "estandarte": "res://assets/pixel/estandarte.png",
    "portal": "res://assets/pixel/portal.png", "muralha": "res://assets/pixel/muralha.png",
    "torre": "res://assets/pixel/torre.png", "bau": "res://assets/pixel/bau.png",
    "cogumelo": "res://assets/pixel/cogumelo.png", "grama": "res://assets/pixel/grama.png",
    "cerca": "res://assets/pixel/cerca.png", "ossos": "res://assets/pixel/ossos.png",
    "npc": "res://assets/pixel/npc.png", "icones": "res://assets/pixel/icones.png",
    "luz": "res://assets/pixel/luz.png", "orbe": "res://assets/pixel/orbe.png",
    "chao": "res://assets/pixel/chao_mundo.png",
}
# Arte gerada por IA (assets/ia_raw) recortada por tools/cut_ia_art.py:
# frames 128px, exibidos ~86px (padrao do print alvo).
const FRAME_SIZE := {
    "lobo": Vector2(160, 128), "guardiao": Vector2(192, 160),
}
const SCALE := {
    "kael": 0.70, "esqueleto": 0.66, "arqueiro": 0.66, "cultista": 0.66,
    "xama": 0.68, "brutamontes": 0.82, "lobo": 0.62, "guardiao": 0.95,
}
const PROP_H := {
    "pinheiro": 118.0, "arvore_morta": 112.0, "rocha": 46.0, "tocha": 66.0,
    "fogueira": 54.0, "tenda": 86.0, "barril": 44.0, "caixa": 46.0,
    "tumulo": 56.0, "estandarte": 84.0, "portal": 118.0, "muralha": 88.0,
    "torre": 138.0, "bau": 46.0, "cogumelo": 38.0, "cerca": 46.0,
    "npc": 78.0, "grama": 26.0, "ossos": 22.0,
}
const ICON_PATHS := [
    "res://assets/pixel/icones_r0.png", "res://assets/pixel/icones_r1.png",
    "res://assets/pixel/icones_r2.png", "res://assets/pixel/icones_r3.png",
    "res://assets/pixel/icones_r4.png",
]
# Dimensoes reais dos PNG: o placeholder usa o mesmo tamanho, entao frames de
# ator (4 quadros), grade de icones (64px), chao e escala dos props nao mudam
# quando a arte falta -- o jogo abre e roda igual, so com retangulos coloridos.
const SIZES := {
    "kael": Vector2i(512, 128), "esqueleto": Vector2i(512, 128),
    "arqueiro": Vector2i(512, 128), "cultista": Vector2i(512, 128),
    "xama": Vector2i(512, 128), "brutamontes": Vector2i(512, 128),
    "lobo": Vector2i(640, 128), "guardiao": Vector2i(768, 160),
    "pinheiro": Vector2i(129, 220), "arvore_morta": Vector2i(163, 220),
    "rocha": Vector2i(200, 155), "tocha": Vector2i(67, 220),
    "fogueira": Vector2i(184, 220), "tenda": Vector2i(200, 163),
    "barril": Vector2i(170, 220), "caixa": Vector2i(200, 214),
    "tumulo": Vector2i(180, 220), "estandarte": Vector2i(116, 220),
    "portal": Vector2i(197, 220), "muralha": Vector2i(200, 191),
    "torre": Vector2i(146, 220), "bau": Vector2i(200, 197),
    "cogumelo": Vector2i(200, 207), "grama": Vector2i(108, 81),
    "cerca": Vector2i(200, 201), "ossos": Vector2i(74, 68),
    "npc": Vector2i(109, 128), "icones": Vector2i(1024, 64),
    "luz": Vector2i(128, 128), "orbe": Vector2i(16, 16),
    "chao": Vector2i(2304, 4928),
}
const ICON_SIZE := Vector2i(1024, 64)

static var _cache: Dictionary = {}

static func tex(kind: String) -> Texture2D:
    # Carregamento preguicoso com cache. PNG presente -> textura real.
    # PNG ausente -> placeholder gerado em codigo (sem erro, sem travar).
    if _cache.has(kind):
        return _cache[kind]
    var path: String = PATHS.get(kind, "")
    var size: Vector2i = SIZES.get(kind, Vector2i(64, 64))
    var texture := _load_or_placeholder(path, size, kind)
    _cache[kind] = texture
    return texture

static func icon_tex(rarity_tier: int) -> Texture2D:
    var tier := clampi(rarity_tier, 0, ICON_PATHS.size() - 1)
    var key := "icones_r%d" % tier
    if _cache.has(key):
        return _cache[key]
    var texture := _load_or_placeholder(ICON_PATHS[tier], ICON_SIZE, key)
    _cache[key] = texture
    return texture

static func _load_or_placeholder(path: String, size: Vector2i, kind: String) -> Texture2D:
    # ResourceLoader.exists() retorna true mesmo sem o PNG (o .import basta),
    # e load() nesse caso cospe ERROR e devolve null. Por isso, rodando pelo
    # editor, so tentamos carregar se o arquivo-fonte existir de verdade.
    # Num build exportado nao ha PNG-fonte no PCK: ai confiamos no loader.
    var can_try := path != "" and (FileAccess.file_exists(path)
        or (not OS.has_feature("editor") and ResourceLoader.exists(path)))
    if can_try:
        var loaded := ResourceLoader.load(path, "Texture2D") as Texture2D
        if loaded != null:
            return loaded
    return _placeholder(size, kind)

static func _placeholder(size: Vector2i, kind: String) -> Texture2D:
    var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
    if kind == "luz" or kind == "orbe":
        # Gradiente radial: luz/orbe continuam funcionando como brilho suave.
        var center := Vector2(size) * 0.5
        var radius := float(mini(size.x, size.y)) * 0.5
        for y in size.y:
            for x in size.x:
                var d := clampf(Vector2(x, y).distance_to(center) / radius, 0.0, 1.0)
                img.set_pixel(x, y, Color(1, 1, 1, (1.0 - d) * (1.0 - d)))
        return ImageTexture.create_from_image(img)
    if kind == "chao":
        img.fill(Color(0.10, 0.14, 0.10, 1))
        var road_w := size.x / 6
        img.fill_rect(Rect2i((size.x - road_w) / 2, 0, road_w, size.y),
            Color(0.23, 0.19, 0.15, 1))
        return ImageTexture.create_from_image(img)
    # Cor distinta por tipo, com moldura escura: da pra jogar e distinguir tudo.
    var hue := float(absi(kind.hash()) % 360) / 360.0
    var base := Color.from_hsv(hue, 0.55, 0.75, 0.92)
    img.fill(base)
    var dark := Color.from_hsv(hue, 0.65, 0.35, 1)
    var bw := clampi(mini(size.x, size.y) / 16, 2, 8)
    img.fill_rect(Rect2i(0, 0, size.x, bw), dark)
    img.fill_rect(Rect2i(0, size.y - bw, size.x, bw), dark)
    img.fill_rect(Rect2i(0, 0, bw, size.y), dark)
    img.fill_rect(Rect2i(size.x - bw, 0, bw, size.y), dark)
    if kind.begins_with("icones"):
        # Grade de icones: separa as celulas de 64px.
        for cx in range(64, size.x, 64):
            img.fill_rect(Rect2i(cx - 1, 0, 2, size.y), dark)
    return ImageTexture.create_from_image(img)

static func actor(kind: String) -> Node2D:
    var root := Node2D.new()
    root.name = kind
    # Sombra eliptica no chao
    var shadow := Polygon2D.new()
    var pts := PackedVector2Array()
    var rx := 44.0 if kind == "guardiao" else 26.0
    for i in 20:
        var a := TAU * float(i) / 20.0
        pts.append(Vector2(cos(a) * rx, sin(a) * rx * 0.34))
    shadow.polygon = pts
    shadow.color = Color(0, 0, 0, 0.42)
    shadow.position = Vector2(0, -2)
    root.add_child(shadow)
    var spr := AnimatedSprite2D.new()
    spr.name = "Sprite"
    spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var fs: Vector2 = FRAME_SIZE.get(kind, Vector2(128, 128))
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    var sheet: Texture2D = tex(kind)
    for anim in ["idle", "walk", "attack"]:
        frames.add_animation(anim)
        frames.set_animation_speed(anim, 7.0)
        frames.set_animation_loop(anim, anim != "attack")
    var idx := {"idle": [0, 0], "walk": [1, 2], "attack": [3, 0]}
    for anim in idx.keys():
        for fi in idx[anim]:
            var at := AtlasTexture.new()
            at.atlas = sheet
            at.region = Rect2(float(fi) * fs.x, 0, fs.x, fs.y)
            frames.add_frame(anim, at)
    spr.sprite_frames = frames
    var s: float = SCALE.get(kind, 1.5)
    spr.scale = Vector2(s, s)
    spr.offset = Vector2(0, -fs.y * 0.5 + 3.0)
    spr.play("idle")
    root.add_child(spr)
    return root

static func prop(kind: String, scale_f: float = 1.0) -> Sprite2D:
    var spr := Sprite2D.new()
    spr.texture = tex(kind)
    spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var target_h: float = PROP_H.get(kind, 64.0) * scale_f
    var k := target_h / float(spr.texture.get_height())
    spr.scale = Vector2(k, k)
    spr.offset = Vector2(0, -spr.texture.get_height() * 0.5 + 2.0)
    return spr

static func light(color: Color, energy: float, scale_f: float) -> PointLight2D:
    var l := PointLight2D.new()
    l.texture = tex("luz")
    l.color = color
    l.energy = energy
    l.texture_scale = scale_f
    l.blend_mode = Light2D.BLEND_MODE_ADD
    return l

static func particles(color: Color, amount: int, speed: float, lifetime: float = 0.7, gravity_y: float = 160.0) -> GPUParticles2D:
    var p := GPUParticles2D.new()
    p.amount = amount
    p.lifetime = lifetime
    p.one_shot = true
    p.explosiveness = 0.92
    p.texture = tex("orbe")
    var m := ParticleProcessMaterial.new()
    m.direction = Vector3(0, -1, 0)
    m.spread = 180.0
    m.initial_velocity_min = speed * 0.45
    m.initial_velocity_max = speed
    m.gravity = Vector3(0, gravity_y, 0)
    m.damping_min = 60.0
    m.damping_max = 140.0
    m.scale_min = 0.14
    m.scale_max = 0.34
    m.hue_variation_min = -0.03
    m.hue_variation_max = 0.03
    m.angular_velocity_min = -160.0
    m.angular_velocity_max = 160.0
    var curve := Curve.new()
    curve.add_point(Vector2(0.0, 0.45))
    curve.add_point(Vector2(0.35, 1.0))
    curve.add_point(Vector2(1.0, 0.05))
    var ct := CurveTexture.new()
    ct.curve = curve
    m.scale_curve = ct
    m.color = color
    var grad := Gradient.new()
    grad.set_color(0, Color(color.r, color.g, color.b, 1.0))
    grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
    var gt := GradientTexture1D.new()
    gt.gradient = grad
    m.color_ramp = gt
    p.process_material = m
    return p

static func label(text: String, size: int, color: Color) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.95))
    l.add_theme_constant_override("outline_size", 6)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.size = Vector2(220, 44)
    l.position = Vector2(-110, -86)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l

static func item_icon(slot_index: int, rarity_tier: int = 2) -> AtlasTexture:
    # Do mais fraco (comum fosco) ao lendario (dourado brilhante).
    var at := AtlasTexture.new()
    at.atlas = icon_tex(rarity_tier)
    at.region = Rect2(float(slot_index) * 64.0, 0, 64, 64)
    return at

static func particles_dir(color: Color, amount: int, dir_px: Vector2, speed: float,
        lifetime: float = 0.55, spread_deg: float = 26.0, gravity_y: float = 60.0) -> GPUParticles2D:
    # Particulas miradas: jato na direcao do alvo, com variacao de velocidade/cor.
    var p := particles(color, amount, speed, lifetime, gravity_y)
    var m := p.process_material as ParticleProcessMaterial
    var d := dir_px.normalized() if dir_px.length() > 0.01 else Vector2.RIGHT
    m.direction = Vector3(d.x, d.y, 0)
    m.spread = spread_deg
    m.initial_velocity_min = speed * 0.55
    m.initial_velocity_max = speed * 1.25
    m.hue_variation_min = -0.04
    m.hue_variation_max = 0.04
    return p

static func particles_trail(color: Color, amount: int = 22) -> GPUParticles2D:
    # Rastro continuo (projetil / investida): emite atras, some suave.
    var p := particles(color, amount, 26.0, 0.45, -6.0)
    p.one_shot = false
    p.explosiveness = 0.0
    p.local_coords = false
    var m := p.process_material as ParticleProcessMaterial
    m.spread = 180.0
    m.damping_min = 90.0
    m.damping_max = 190.0
    m.scale_min = 0.16
    m.scale_max = 0.4
    return p
