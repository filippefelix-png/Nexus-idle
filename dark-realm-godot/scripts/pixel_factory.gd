extends RefCounted
## Fabrica pixel art 2D: sprites animados, props, luz 2D, sombras, particulas.
## Arte original gerada por tools/gen_pixel_art.py (assets/pixel/*.png).

const TEX := {
    "kael": preload("res://assets/pixel/kael.png"),
    "esqueleto": preload("res://assets/pixel/esqueleto.png"),
    "arqueiro": preload("res://assets/pixel/arqueiro.png"),
    "cultista": preload("res://assets/pixel/cultista.png"),
    "xama": preload("res://assets/pixel/xama.png"),
    "brutamontes": preload("res://assets/pixel/brutamontes.png"),
    "lobo": preload("res://assets/pixel/lobo.png"),
    "guardiao": preload("res://assets/pixel/guardiao.png"),
    "pinheiro": preload("res://assets/pixel/pinheiro.png"),
    "arvore_morta": preload("res://assets/pixel/arvore_morta.png"),
    "rocha": preload("res://assets/pixel/rocha.png"),
    "tocha": preload("res://assets/pixel/tocha.png"),
    "fogueira": preload("res://assets/pixel/fogueira.png"),
    "tenda": preload("res://assets/pixel/tenda.png"),
    "barril": preload("res://assets/pixel/barril.png"),
    "caixa": preload("res://assets/pixel/caixa.png"),
    "tumulo": preload("res://assets/pixel/tumulo.png"),
    "estandarte": preload("res://assets/pixel/estandarte.png"),
    "portal": preload("res://assets/pixel/portal.png"),
    "muralha": preload("res://assets/pixel/muralha.png"),
    "torre": preload("res://assets/pixel/torre.png"),
    "bau": preload("res://assets/pixel/bau.png"),
    "cogumelo": preload("res://assets/pixel/cogumelo.png"),
    "grama": preload("res://assets/pixel/grama.png"),
    "cerca": preload("res://assets/pixel/cerca.png"),
    "ossos": preload("res://assets/pixel/ossos.png"),
    "npc": preload("res://assets/pixel/npc.png"),
    "icones": preload("res://assets/pixel/icones.png"),
    "luz": preload("res://assets/pixel/luz.png"),
    "orbe": preload("res://assets/pixel/orbe.png"),
    "chao": preload("res://assets/pixel/chao_mundo.png"),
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
const ICON_TEX := [
    preload("res://assets/pixel/icones_r0.png"), preload("res://assets/pixel/icones_r1.png"),
    preload("res://assets/pixel/icones_r2.png"), preload("res://assets/pixel/icones_r3.png"),
    preload("res://assets/pixel/icones_r4.png"),
]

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
    var tex: Texture2D = TEX[kind]
    for anim in ["idle", "walk", "attack"]:
        frames.add_animation(anim)
        frames.set_animation_speed(anim, 7.0)
        frames.set_animation_loop(anim, anim != "attack")
    var idx := {"idle": [0, 0], "walk": [1, 2], "attack": [3, 0]}
    for anim in idx.keys():
        for fi in idx[anim]:
            var at := AtlasTexture.new()
            at.atlas = tex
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
    spr.texture = TEX[kind]
    spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var target_h: float = PROP_H.get(kind, 64.0) * scale_f
    var k := target_h / float(spr.texture.get_height())
    spr.scale = Vector2(k, k)
    spr.offset = Vector2(0, -spr.texture.get_height() * 0.5 + 2.0)
    return spr

static func light(color: Color, energy: float, scale_f: float) -> PointLight2D:
    var l := PointLight2D.new()
    l.texture = TEX["luz"]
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
    p.texture = TEX["orbe"]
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
    at.atlas = ICON_TEX[clampi(rarity_tier, 0, 4)]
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
