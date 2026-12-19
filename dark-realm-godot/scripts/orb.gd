extends Control
## Orbe de vida/mana estilo ARPG: liquido sobe/desce, pulsa quando baixo.

var value := 100.0
var max_value := 100.0
var orb_color := Color(0.75, 0.08, 0.12)
var label_text := ""

func _ready() -> void:
    custom_minimum_size = Vector2(112, 112)
    mouse_filter = MOUSE_FILTER_IGNORE

func set_values(v: float, m: float) -> void:
    value = v
    max_value = maxf(m, 1.0)
    label_text = "%d/%d" % [int(ceil(v)), int(m)]
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    var radius := minf(size.x, size.y) * 0.46
    draw_circle(center, radius + 5.0, Color(0.55, 0.42, 0.16))
    draw_circle(center, radius + 2.0, Color(0.12, 0.1, 0.08))
    draw_circle(center, radius, Color(0.08, 0.05, 0.06))
    var frac := clampf(value / max_value, 0.0, 1.0)
    var pulse := 1.0
    if frac < 0.3:
        pulse = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 140.0)
    # Liquido: fatias horizontais dentro do circulo
    var steps := 28
    for i in steps:
        var t := float(i) / float(steps)
        if t > frac:
            break
        var y := center.y + radius - (t * 2.0 * radius)
        var dy := (y - center.y) / radius
        var half := radius * sqrt(maxf(0.0, 1.0 - dy * dy))
        var c := orb_color * pulse
        c.a = 0.92
        draw_line(Vector2(center.x - half, y), Vector2(center.x + half, y), c, 2.0 * radius / float(steps) + 1.0)
    draw_circle(center + Vector2(-radius * 0.34, -radius * 0.38), radius * 0.2, Color(1, 1, 1, 0.28))
    draw_arc(center, radius, 0, TAU, 48, Color(0.85, 0.68, 0.28), 3.0)
    var font := get_theme_default_font()
    draw_string(font, center + Vector2(-radius, 5), label_text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 15, Color.WHITE)
