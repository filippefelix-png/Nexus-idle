extends Control
## Minimapa: rota, Kael, inimigos, loot e chefe.

var hero_pos := Vector2.ZERO
var enemies: Array = []
var loot: Array = []
var route: Array = []
var big := false

func _ready() -> void:
    custom_minimum_size = Vector2(168, 168)
    mouse_filter = MOUSE_FILTER_IGNORE

func _to_map(p: Vector2) -> Vector2:
    # Mundo x[-36,36], z[14,-140] -> retangulo do controle
    var nx := clampf((p.x + 36.0) / 72.0, 0.0, 1.0)
    var nz := clampf((14.0 - p.y) / 154.0, 0.0, 1.0)
    return Vector2(nx * size.x, nz * size.y)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.09, 0.88))
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.72, 0.56, 0.22), false, 2.0)
    var prev := Vector2.ZERO
    var first := true
    for p in route:
        var mp := _to_map(p)
        if not first:
            draw_line(prev, mp, Color(0.9, 0.78, 0.4, 0.8), 2.0)
        prev = mp
        first = false
    for p in loot:
        draw_circle(_to_map(p), 3.5 if big else 2.5, Color(1, 0.8, 0.25))
    for p in enemies:
        draw_circle(_to_map(p), 3.5 if big else 2.5, Color(0.95, 0.25, 0.2))
    draw_circle(_to_map(hero_pos), 5.0 if big else 4.0, Color(0.4, 0.95, 1))
    draw_arc(_to_map(hero_pos), 7.0 if big else 6.0, 0, TAU, 24, Color.WHITE, 1.5)
