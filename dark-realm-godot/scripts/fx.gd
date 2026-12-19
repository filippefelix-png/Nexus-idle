extends Node2D
## Efeitos 2D dinamicos desenhados (sem 3D pesado):
## anel runico, nova, cone mirado, arco de corte direcional, feixe com
## telegrafo, estilhacos, onda viajante, carga (antecipacao) e streaks.
## Tudo com easing (ease-out / ease-in-out), antecipacao e variacao por seed,
## para nada parecer robotico ou repetido igual.

var kind := "ring"
var color := Color.WHITE
var radius := 60.0
var t := 0.0
var dur := 0.5
var dir := Vector2.RIGHT
var seed_val := 1
var travel := 0.0  # distancia que a onda viajante percorre (px)
var _var: Array = []  # variacoes deterministicas [angulo_extra, comprimento, largura]

func setup(p_kind: String, p_color: Color, p_radius: float, p_dur: float = 0.5,
		p_dir: Vector2 = Vector2.RIGHT, p_seed: int = 1) -> void:
	kind = p_kind
	color = p_color
	radius = p_radius
	dur = p_dur
	dir = p_dir.normalized() if p_dir.length() > 0.01 else Vector2.RIGHT
	seed_val = p_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 2654435761 % 2147483647 + 97
	_var.clear()
	for i in 28:
		_var.append([rng.randf_range(-0.16, 0.16), rng.randf_range(0.55, 1.15), rng.randf_range(1.5, 4.5)])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat

static func ease_out_cubic(x: float) -> float:
	var u := 1.0 - clampf(x, 0.0, 1.0)
	return 1.0 - u * u * u

static func ease_out_back(x: float) -> float:
	var u := clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * u * u * u + 1.2 * u * u

static func ease_in_out(x: float) -> float:
	var u := clampf(x, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

func _process(delta: float) -> void:
	t += delta
	if dur < 9000.0 and t >= dur:
		queue_free()
		return
	if kind == "wave" and travel > 0.0:
		# Onda viajante: sai rapido e desacelera (ease-out), nao anda em linha reta robotica.
		var f := clampf(t / dur, 0.0, 1.0)
		position += dir * travel * (ease_out_cubic(minf(f + delta / dur, 1.0)) - ease_out_cubic(f))
	queue_redraw()

func _col(alpha: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(alpha, 0.0, 1.0))

func _ellipse_arc(r: float, a0: float, a1: float, col: Color, width: float, squash: float = 0.62) -> void:
	var pts := PackedVector2Array()
	var steps := 40
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / float(steps))
		pts.append(Vector2(cos(a) * r, sin(a) * r * squash))
	draw_polyline(pts, col, width, true)

func _ellipse_disc(r: float, col: Color, squash: float = 0.62) -> void:
	var pts := PackedVector2Array()
	for i in 36:
		var a := TAU * float(i) / 36.0
		pts.append(Vector2(cos(a) * r, sin(a) * r * squash))
	draw_colored_polygon(pts, col)

func _draw() -> void:
	if dur > 9000.0:
		_draw_persistent_ring()
		return
	var f := clampf(t / dur, 0.0, 1.0)
	var e := ease_out_cubic(f)
	var alpha := 1.0 - ease_in_out(clampf((f - 0.35) / 0.65, 0.0, 1.0))
	match kind:
		"ring":
			_draw_ring(f, e, alpha, false)
		"nova":
			_draw_ring(f, e, alpha, true)
		"cone":
			_draw_cone(f, e, alpha)
		"slash":
			_draw_slash(f, e, alpha)
		"beam":
			_draw_beam(f, alpha)
		"telegraph":
			_draw_telegraph(f, alpha)
		"shards":
			_draw_shards(f, e, alpha)
		"wave":
			_draw_wave(f, e, alpha)
		"charge":
			_draw_charge(f, alpha)
		"streaks":
			_draw_streaks(f, e, alpha)
		_:
			_draw_ring(f, e, alpha, false)

func _draw_persistent_ring() -> void:
	# Anel de leitura (heroi/elite/chefe): pulsa suave, gira devagar.
	var pulse := 0.5 + 0.5 * sin(t * 2.4 + float(seed_val % 7))
	var r := radius * 0.42 * (1.0 + 0.045 * pulse)
	_ellipse_disc(r, _col(0.10 + 0.06 * pulse))
	_ellipse_arc(r, 0.0, TAU, _col(0.55 + 0.3 * pulse), 3.0)
	for i in 8:
		var a := t * 0.55 + TAU * float(i) / 8.0
		var p := Vector2(cos(a) * r, sin(a) * r * 0.62)
		draw_circle(p, 2.6, _col(0.75))

func _draw_ring(f: float, e: float, alpha: float, nova: bool) -> void:
	# Antecipacao curta (contrai) e depois expande com ease-out.
	var wind := 1.0
	if f < 0.14:
		wind = lerpf(0.55, 0.34, ease_in_out(f / 0.14))
	var r := radius * (wind + (1.08 - wind) * e) if f >= 0.14 else radius * wind
	_ellipse_disc(r, _col(0.20 * alpha))
	_ellipse_arc(r, 0.0, TAU, _col(0.95 * alpha), 6.0 - 3.0 * f)
	_ellipse_arc(r * 0.8, 0.0, TAU, Color(1, 1, 1, 0.55 * alpha), 2.5)
	_ellipse_arc(r * 1.14, 0.0, TAU, _col(0.35 * alpha), 2.0)
	# Runas/segmentos girando com variacao.
	var rot := float(seed_val % 13) + f * 1.7
	for i in 14:
		var v: Array = _var[i]
		var a := rot + TAU * float(i) / 14.0 + float(v[0])
		var p1 := Vector2(cos(a) * r * 0.9, sin(a) * r * 0.9 * 0.62)
		var p2 := Vector2(cos(a) * r * (1.02 + 0.1 * float(v[1])), sin(a) * r * (1.02 + 0.1 * float(v[1])) * 0.62)
		draw_line(p1, p2, _col(0.85 * alpha), float(v[2]), true)
	if nova:
		# Raios/spokes saindo do centro, comprimentos variados.
		for i in 16:
			var v2: Array = _var[14 + (i % 14)]
			var a2 := rot * 0.6 + TAU * float(i) / 16.0 + float(v2[0]) * 2.0
			var len_r := r * float(v2[1]) * 1.25
			var from := Vector2(cos(a2) * r * 0.18, sin(a2) * r * 0.18 * 0.62 - 6.0)
			var to := Vector2(cos(a2) * len_r, sin(a2) * len_r * 0.62 - 6.0)
			draw_line(from, to, _col(0.7 * alpha), float(v2[2]), true)
		draw_circle(Vector2(0, -8), radius * 0.22 * (1.0 - f * 0.6), Color(1, 1, 1, 0.75 * alpha))

func _draw_cone(f: float, e: float, alpha: float) -> void:
	# Leque mirado na direcao do alvo: abre varrendo, nao aparece pronto.
	var base := dir.angle()
	var sweep := lerpf(0.25, 1.85, ease_out_back(clampf(f * 1.5, 0.0, 1.0)))
	var r := radius * (0.3 + 0.85 * e)
	var pts := PackedVector2Array()
	pts.append(Vector2(0, -18))
	for i in 25:
		var a := base - sweep * 0.5 + sweep * float(i) / 24.0
		var wob := 1.0 + 0.08 * sin(float(i) * 1.7 + float(seed_val % 9) + f * 9.0)
		pts.append(Vector2(cos(a) * r * wob, sin(a) * r * wob * 0.78 - 18.0))
	draw_colored_polygon(pts, _col(0.30 * alpha))
	_ellipse_arc(r, base - sweep * 0.5, base + sweep * 0.5, _col(0.95 * alpha), 6.0 - 3.0 * f, 0.78)
	# Linhas de velocidade dentro do cone, miradas.
	for i in 10:
		var v: Array = _var[i]
		var a2 := base + float(v[0]) * 4.2
		var d0 := r * 0.25
		var d1 := r * float(v[1])
		draw_line(Vector2(cos(a2) * d0, sin(a2) * d0 * 0.78 - 18.0),
			Vector2(cos(a2) * d1, sin(a2) * d1 * 0.78 - 18.0),
			Color(1, 0.92, 0.75, 0.75 * alpha), float(v[2]), true)

func _draw_slash(f: float, e: float, alpha: float) -> void:
	# Arco de corte centrado na direcao do alvo, com afterimages.
	var base := dir.angle()
	var span := 2.15
	var center := base + lerpf(-span * 0.62, span * 0.34, ease_in_out(f))
	for ghost in 3:
		var gf := clampf(f - float(ghost) * 0.09, 0.0, 1.0)
		var gc := base + lerpf(-span * 0.62, span * 0.34, ease_in_out(gf))
		var ga := alpha * (0.95 if ghost == 0 else 0.38 / float(ghost))
		var rr := radius * (0.82 + 0.3 * e) * (1.0 - float(ghost) * 0.05)
		_ellipse_arc(rr, gc - span * 0.5, gc + span * 0.5, _col(ga), 8.0 - float(ghost) * 2.0 - 3.0 * f, 0.8)
		_ellipse_arc(rr * 0.88, gc - span * 0.46, gc + span * 0.46, Color(1, 1, 1, ga * 0.75), 3.0, 0.8)
	# Faiscas na ponta do arco.
	for i in 7:
		var v: Array = _var[i]
		var a := center + span * 0.5 + float(v[0])
		var p := Vector2(cos(a) * radius, sin(a) * radius * 0.8 - 20.0)
		draw_line(p, p + Vector2(cos(a), sin(a) * 0.8) * 26.0 * float(v[1]),
			Color(1, 0.9, 0.6, alpha), float(v[2]), true)

func _draw_telegraph(f: float, alpha: float) -> void:
	# Circulo de aviso que encolhe ate o impacto.
	var r := radius * lerpf(1.25, 0.92, ease_in_out(f))
	_ellipse_disc(r, _col(0.16 + 0.2 * f))
	_ellipse_arc(r, 0.0, TAU, _col(0.9), 3.5)
	_ellipse_arc(radius * 0.92, 0.0, TAU, Color(1, 1, 1, 0.35), 1.8)
	for i in 4:
		var a := TAU * float(i) / 4.0 + f * 1.2
		draw_line(Vector2(cos(a) * r * 0.7, sin(a) * r * 0.7 * 0.62),
			Vector2(cos(a) * r, sin(a) * r * 0.62), _col(0.9), 3.0, true)

func _draw_beam(f: float, alpha: float) -> void:
	if f < 0.34:
		# Antecipacao: telegrafo no chao + fio de luz descendo.
		_draw_telegraph(f / 0.34, 1.0)
		var w0 := 2.0 + 3.0 * (f / 0.34)
		draw_rect(Rect2(-w0, -300, w0 * 2.0, 300), _col(0.35))
		return
	var g := (f - 0.34) / 0.66
	var ga := 1.0 - ease_in_out(g)
	var w := radius * (0.55 + 0.75 * ease_out_back(clampf(g * 2.2, 0.0, 1.0))) * (1.0 - g * 0.45)
	# Coluna com bordas tremulando (variacao por seed/tempo).
	var pts := PackedVector2Array()
	for i in 9:
		var yy := -300.0 + 300.0 * float(i) / 8.0
		var wob := sin(float(i) * 2.1 + t * 34.0 + float(seed_val % 11)) * w * 0.16
		pts.append(Vector2(-w + wob, yy))
	for i in range(8, -1, -1):
		var yy2 := -300.0 + 300.0 * float(i) / 8.0
		var wob2 := cos(float(i) * 1.9 + t * 29.0 + float(seed_val % 7)) * w * 0.16
		pts.append(Vector2(w + wob2, yy2))
	draw_colored_polygon(pts, _col(0.5 * ga))
	draw_rect(Rect2(-w * 0.42, -300, w * 0.84, 300), Color(1, 1, 1, 0.85 * ga))
	_ellipse_disc(radius * (1.5 + 0.7 * ease_out_cubic(g)), _col(0.4 * ga))
	_ellipse_arc(radius * (1.3 + 1.1 * ease_out_cubic(g)), 0.0, TAU, _col(0.9 * ga), 5.0)
	# Fragmentos subindo ao redor do impacto.
	for i in 10:
		var v: Array = _var[i]
		var a := TAU * float(i) / 10.0 + float(v[0]) * 3.0
		var rr := radius * (0.8 + float(v[1]) * g * 1.4)
		var p := Vector2(cos(a) * rr, sin(a) * rr * 0.62 - g * 46.0 * float(v[1]))
		draw_circle(p, 3.2 * (1.0 - g * 0.5), Color(1, 0.93, 0.7, ga))

func _draw_shards(f: float, e: float, alpha: float) -> void:
	# Estilhacos (gelo): cristais que brotam do chao com tamanhos variados.
	for i in 18:
		var v: Array = _var[i]
		var a := TAU * float(i) / 18.0 + float(v[0]) * 2.4
		var rr := radius * (0.25 + 0.72 * float(v[1])) * (0.4 + 0.6 * e)
		var base_p := Vector2(cos(a) * rr, sin(a) * rr * 0.62)
		var h := (26.0 + 52.0 * float(v[1])) * ease_out_back(clampf(f * 1.8 - float(i % 5) * 0.05, 0.0, 1.0)) * (1.0 - f * 0.35)
		var lean := Vector2(cos(a), sin(a) * 0.62) * 10.0
		var wid := 5.0 + float(v[2]) * 1.6
		var tri := PackedVector2Array([base_p + Vector2(-wid, 0), base_p + Vector2(wid, 0), base_p + lean + Vector2(0, -h)])
		draw_colored_polygon(tri, _col(0.55 * alpha))
		draw_line(base_p, base_p + lean + Vector2(0, -h), Color(1, 1, 1, 0.8 * alpha), 2.0, true)

func _draw_wave(f: float, e: float, alpha: float) -> void:
	# Crescente de energia viajando na direcao do alvo.
	var base := dir.angle()
	var span := lerpf(0.7, 2.0, ease_out_back(clampf(f * 1.6, 0.0, 1.0)))
	for layer in 3:
		var rr := radius * (1.0 - float(layer) * 0.22) * (0.75 + 0.4 * e)
		var la := alpha * (0.95 - float(layer) * 0.28)
		_ellipse_arc(rr, base - span * 0.5, base + span * 0.5, _col(la), 9.0 - float(layer) * 2.5, 0.82)
	# Rastro atras da onda.
	for i in 8:
		var v: Array = _var[i]
		var back := dir * (-radius * (0.4 + float(v[1]) * 0.9) * f)
		var side := Vector2(-dir.y, dir.x) * float(v[0]) * radius * 2.4
		draw_circle(back + side + Vector2(0, -16), 3.4 * (1.0 - f * 0.6), _col(0.7 * alpha))

func _draw_charge(f: float, alpha: float) -> void:
	# Antecipacao: energia converge para o heroi antes de soltar a skill.
	var pull := ease_in_out(f)
	for i in 14:
		var v: Array = _var[i]
		var a := TAU * float(i) / 14.0 + float(v[0]) * 2.0 + f * 2.6
		var rr := radius * float(v[1]) * (1.15 - 0.95 * pull)
		var p := Vector2(cos(a) * rr, sin(a) * rr * 0.72 - 30.0)
		var toward := (Vector2(0, -30) - p).normalized()
		draw_line(p, p + toward * (14.0 + 26.0 * pull), _col(0.85), float(v[2]), true)
		draw_circle(p, 2.8, Color(1, 1, 1, 0.8))
	var core := 7.0 + 15.0 * pull + sin(t * 40.0) * 2.0
	draw_circle(Vector2(0, -30), core, _col(0.55))
	draw_circle(Vector2(0, -30), core * 0.55, Color(1, 1, 1, 0.9))

func _draw_streaks(f: float, e: float, alpha: float) -> void:
	# Linhas radiais de impacto com comprimentos variados.
	for i in 16:
		var v: Array = _var[i]
		var a := TAU * float(i) / 16.0 + float(v[0]) * 2.2
		var d0 := radius * (0.25 + 0.75 * e)
		var d1 := d0 + radius * 0.55 * float(v[1]) * (1.0 - f * 0.5)
		draw_line(Vector2(cos(a) * d0, sin(a) * d0 * 0.72 - 14.0),
			Vector2(cos(a) * d1, sin(a) * d1 * 0.72 - 14.0),
			_col(0.9 * alpha), float(v[2]), true)
