extends Node2D
## Mundo pixel art top-down: chao pintado, props com Y-sort, luzes 2D.
## Coordenadas logicas (unidades): x[-36,36], z[14,-140]; pixel = (x*32, z*32).

const Factory := preload("res://scripts/pixel_factory.gd")
const U := 32.0

static func to_px(p: Vector2) -> Vector2:
    return Vector2(p.x * U, p.y * U)

var flicker: Array = []
var portal_light: PointLight2D
var elapsed := 0.0

func _process(delta: float) -> void:
    elapsed += delta
    for entry in flicker:
        var l: PointLight2D = entry[0]
        var base: float = entry[1]
        l.energy = base * (0.88 + 0.12 * sin(elapsed * 11.0 + float(entry[2])))
    if portal_light:
        portal_light.energy = 1.25 + 0.3 * sin(elapsed * 2.4)

func _add(parent: Node2D, kind: String, x: float, z: float, s: float = 1.0, flip: bool = false) -> Sprite2D:
    var spr := Factory.prop(kind, s)
    spr.position = to_px(Vector2(x, z))
    spr.flip_h = flip
    parent.add_child(spr)
    return spr

func _torch(parent: Node2D, x: float, z: float) -> void:
    _add(parent, "tocha", x, z, 1.15)
    var l := Factory.light(Color(1, 0.62, 0.3), 1.15, 2.6)
    l.position = to_px(Vector2(x, z)) + Vector2(0, -52)
    parent.add_child(l)
    flicker.append([l, 1.15, x * 3.1 + z])

func build(ground_parent: Node2D, props_parent: Node2D) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = 19122026
    var ground := Sprite2D.new()
    ground.texture = Factory.tex("chao")
    ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    ground.position = Vector2(0, -62.0 * U)
    ground.z_index = -100
    ground_parent.add_child(ground)
    # --- Acampamento das Cinzas (z 14..-12) ---
    for i in 5:
        _add(props_parent, "muralha", -12.0 + float(i) * 6.0, 9.5, 2.0)
    _add(props_parent, "torre", -15.5, 8.0, 1.9)
    _add(props_parent, "torre", 15.5, 8.0, 1.9, true)
    _add(props_parent, "fogueira", 0, 0.5, 1.7)
    var fire := Factory.light(Color(1, 0.6, 0.28), 1.7, 4.2)
    fire.position = to_px(Vector2(0, 0.5)) + Vector2(0, -40)
    props_parent.add_child(fire)
    flicker.append([fire, 1.7, 0.0])
    var embers := Factory.particles(Color(1, 0.62, 0.25), 26, 55.0, 1.6, -34.0)
    embers.one_shot = false
    embers.explosiveness = 0.0
    embers.position = to_px(Vector2(0, 0.5)) + Vector2(0, -26)
    props_parent.add_child(embers)
    embers.emitting = true
    _add(props_parent, "tenda", -8.5, 2.5, 1.8)
    _add(props_parent, "tenda", 8.5, 2.0, 1.7, true)
    _add(props_parent, "tenda", -11, -4, 1.5)
    _add(props_parent, "bau", 3.4, 1.6, 1.3)
    _add(props_parent, "estandarte", -4.6, 5.5, 1.5)
    _add(props_parent, "estandarte", 4.6, 5.5, 1.5, true)
    _add(props_parent, "npc", -6.4, 0.8, 1.45)
    _add(props_parent, "npc", 6.8, -1.2, 1.45, true)
    _add(props_parent, "npc", 2.2, -3.4, 1.4)
    for i in 8:
        _add(props_parent, "barril" if i % 2 == 0 else "caixa", rng.randf_range(-13, 13), rng.randf_range(-6, 6), 1.25)
    for i in 7:
        _add(props_parent, "cerca", -18.0 + float(i) * 3.6, -8.5, 1.5)
        if i != 3:
            _add(props_parent, "cerca", 3.6 + float(i) * 3.6, -8.5, 1.5)
    _torch(props_parent, -3.2, -7.5)
    _torch(props_parent, 3.2, -7.5)
    _torch(props_parent, -12, 5)
    _torch(props_parent, 12, 5)
    # --- Estrada / Floresta / Ruinas: vegetacao e props por faixa ---
    for i in 540:
        var z := rng.randf_range(-138, -10)
        var x := rng.randf_range(-33, 33)
        if absf(x) < 5.2:
            x = signf(x if x != 0.0 else 1.0) * rng.randf_range(5.2, 33)
        var kind := "pinheiro"
        var roll := rng.randf()
        if z < -48 and roll < 0.42:
            kind = "arvore_morta"
        elif roll < 0.58:
            kind = "rocha"
        elif roll < 0.72:
            kind = "grama"
        elif roll < 0.8:
            kind = "tumulo"
        elif roll < 0.87:
            kind = "ossos"
        elif roll < 0.94:
            kind = "cogumelo"
        _add(props_parent, kind, x, z, rng.randf_range(1.15, 1.9), rng.randf() < 0.5)
    for i in 130:
        var z2 := rng.randf_range(-138, 8)
        var x2 := rng.randf_range(-34, 34)
        if absf(x2) < 4.4:
            continue
        _add(props_parent, "grama", x2, z2, rng.randf_range(1.0, 1.6), rng.randf() < 0.5)
    for z in [-16.0, -30.0, -44.0, -58.0, -72.0, -86.0, -100.0, -114.0]:
        _torch(props_parent, -4.6, z)
        _torch(props_parent, 4.6, z)
    # Ruinas: pilares/muralhas quebradas + portal
    _add(props_parent, "muralha", -9, -118, 1.7)
    _add(props_parent, "muralha", 9, -118, 1.7, true)
    _add(props_parent, "torre", -13, -126, 1.6)
    _add(props_parent, "torre", 13, -126, 1.6, true)
    _add(props_parent, "portal", 0, -133, 2.1)
    portal_light = Factory.light(Color(0.62, 0.4, 1), 1.3, 4.6)
    portal_light.position = to_px(Vector2(0, -133)) + Vector2(0, -80)
    props_parent.add_child(portal_light)
    var motes := Factory.particles(Color(0.75, 0.55, 1), 30, 42.0, 2.2, -22.0)
    motes.one_shot = false
    motes.explosiveness = 0.0
    motes.position = to_px(Vector2(0, -133)) + Vector2(0, -70)
    props_parent.add_child(motes)
    motes.emitting = true
    # Vaga-lumes na floresta
    for i in 5:
        var ff := Factory.particles(Color(0.75, 1, 0.55), 14, 26.0, 2.6, -6.0)
        ff.one_shot = false
        ff.explosiveness = 0.0
        ff.position = to_px(Vector2(rng.randf_range(-18, 18), rng.randf_range(-92, -50)))
        props_parent.add_child(ff)
        ff.emitting = true
    var route: Array = []
    for z in [3.5, -10.0, -24.0, -38.0, -52.0, -66.0, -80.0, -94.0, -108.0, -120.0]:
        route.append(Vector2(sin(z * 0.35) * 2.2, z))
    return {
        "camp": Vector2(0, 3.5),
        "route": route,
        "regions": [
            {"nome": "Acampamento das Cinzas", "z_max": 14.0},
            {"nome": "Estrada Sombria", "z_max": -12.0},
            {"nome": "Floresta Morta", "z_max": -48.0},
            {"nome": "Ruinas do Portal", "z_max": -92.0},
        ],
    }
