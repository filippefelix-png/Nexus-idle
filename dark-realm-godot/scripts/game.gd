extends Node2D
## DARK REALM - Godot 4.8, pixel art 2D top-down, ARPG 100% idle.
## Kael explora/caca/usa habilidades/coleta sozinho. Jogador: estrategia,
## atributos, inventario, equipamentos. Sem coop/grupos/guildas.
## Logica/formulas/save preservados da versao 3D; apresentacao 100% 2D.

const Factory := preload("res://scripts/pixel_factory.gd")
const WorldScript := preload("res://scripts/world2d.gd")
const FX := preload("res://scripts/fx.gd")
const Items := preload("res://scripts/items.gd")
const Prog := preload("res://scripts/progression.gd")
const SaveSys := preload("res://scripts/save_system.gd")
const U := 32.0

var rng := RandomNumberGenerator.new()
var hud: CanvasLayer
var camera: Camera2D
var world_info := {}
var kael: Node2D
var kael_sprite: AnimatedSprite2D
var hero_pos := Vector2(0, 3.5)  # (x, z) logico; z negativo = norte
var hero_facing := Vector2(0, -1)
var hero_moving := false
var attack_anim := 0.0
var attack_cd := 0.0
var skill_cds := [0.0, 0.0, 0.0, 0.0]
var skill_costs := [12.0, 16.0, 20.0, 18.0]
var enemies: Array = []
var loot_drops: Array = []
var projectiles: Array = []
var floaters: Array = []
var waypoint_index := 0
var route_dir := 1
var boss_alive := false
var boss_respawn := 0.0
var pack_timers := {}
var zoom := 1.35
var save_timer := 0.0
var elapsed := 0.0
var shake := 0.0
var shake_dir := Vector2.ZERO
var hero_vel := Vector2.ZERO
var hero_lunge := Vector2.ZERO
var hero_bob := 0.0
var hero_squash := 0.0
var hero_squash_vel := 0.0
var fx_seed := 7
var hitstop_active := false

# Estado persistente (mesmo formato de save da versao 3D)
var level := 1
var xp := 0
var gold := 0
var kills := 0
var attr_points := 0
var attrs := {"forca": 5, "agilidade": 5, "vitalidade": 5, "espirito": 5}
var hp := 145.0
var mana := 80.0
var potions := 5
var temperament := "Equilibrado"
var auto_equip := true
var inventory: Array = []
var equipment := {}

func derived() -> Dictionary:
    return Prog.derived(level, attrs, equipment)

func px(p: Vector2) -> Vector2:
    return Vector2(p.x * U, p.y * U)

func _ready() -> void:
    rng.randomize()
    hud = $HUD
    hud.game = self
    camera = $Camera2D
    world_info = $World.build($Ground, $Props)
    kael = Factory.actor("kael")
    kael_sprite = kael.get_node("Sprite")
    var hero_light := Factory.light(Color(1, 0.82, 0.6), 0.85, 3.0)
    hero_light.position = Vector2(0, -44)
    kael.add_child(hero_light)
    var ring := FX.new()
    ring.setup("ring", Color(1, 0.8, 0.35), 88.0, 99999.0)
    ring.name = "HeroRing"
    kael.add_child(ring)
    $Actors.add_child(kael)
    for slot in Items.SLOTS:
        equipment[slot] = {}
    _load()
    _spawn_all_packs()
    _spawn_boss()
    kael.position = px(hero_pos)
    camera.position = kael.position
    hud.log_msg("Kael saiu do Acampamento das Cinzas. Idle ligado: ele caca sozinho.")
    hud.log_msg("V inventario - C atributos - G estrategia - H teclas")

func _region_name() -> String:
    if hero_pos.y > -12.0:
        return "Acampamento das Cinzas"
    if hero_pos.y > -48.0:
        return "Estrada Sombria"
    if hero_pos.y > -92.0:
        return "Floresta Morta"
    return "Ruinas do Portal"

func _pack_defs() -> Array:
    return [
        {"id": "estrada1", "pos": Vector2(2, -18), "kinds": ["esqueleto", "esqueleto", "lobo"], "level": 1},
        {"id": "estrada2", "pos": Vector2(-3, -34), "kinds": ["lobo", "lobo", "arqueiro"], "level": 2},
        {"id": "floresta1", "pos": Vector2(3, -56), "kinds": ["cultista", "esqueleto", "xama"], "level": 3},
        {"id": "floresta2", "pos": Vector2(-3, -76), "kinds": ["lobo", "brutamontes", "arqueiro"], "level": 4},
        {"id": "ruinas1", "pos": Vector2(2, -100), "kinds": ["cultista", "xama", "brutamontes"], "level": 5},
        {"id": "ruinas2", "pos": Vector2(-2, -114), "kinds": ["esqueleto", "esqueleto", "cultista", "arqueiro"], "level": 6},
    ]

func _spawn_all_packs() -> void:
    for pack in _pack_defs():
        _spawn_pack(pack)

func _spawn_pack(pack: Dictionary) -> void:
    var base: Vector2 = pack["pos"]
    var kinds: Array = pack["kinds"]
    for i in kinds.size():
        var offset := Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-3.5, 3.5))
        var elite := rng.randf() < 0.08
        _spawn_enemy(String(kinds[i]), base + offset, int(pack["level"]) + int(level / 4), elite, String(pack["id"]))

func _spawn_boss() -> void:
    if boss_alive:
        return
    boss_alive = true
    _spawn_enemy("guardiao", Vector2(0, -124), 7 + int(level / 3), false, "chefe")

func _spawn_enemy(kind: String, pos: Vector2, enemy_level: int, elite: bool, pack_id: String) -> void:
    var stats := Prog.enemy_stats(kind, enemy_level)
    if elite:
        stats["hp"] = int(float(stats["hp"]) * 2.6)
        stats["dano"] = int(float(stats["dano"]) * 1.45)
        stats["xp"] = int(float(stats["xp"]) * 3.0)
        stats["ouro"] = int(float(stats["ouro"]) * 3.0)
        stats["nome"] = String(stats["nome"]) + " Elite"
    var node := Factory.actor(kind)
    node.position = px(pos)
    if elite:
        node.scale = Vector2(1.22, 1.22)
    var spr: AnimatedSprite2D = node.get_node("Sprite")
    if elite or kind == "guardiao":
        var ring := FX.new()
        ring.setup("ring", Color(1, 0.55, 0.15) if elite else Color(1, 0.3, 0.12), 120.0 if kind == "guardiao" else 88.0, 99999.0)
        node.add_child(ring)
    var label := Factory.label("", 15, Color(1, 0.75, 0.4) if elite or kind == "guardiao" else Color(0.95, 0.92, 0.85))
    label.position = Vector2(-110, -128 if kind == "guardiao" else -104)
    node.add_child(label)
    var bar_bg := ColorRect.new()
    bar_bg.color = Color(0.05, 0.04, 0.08, 0.85)
    bar_bg.size = Vector2(52, 6)
    bar_bg.position = Vector2(-26, -82 if kind == "guardiao" else -62)
    bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    node.add_child(bar_bg)
    var bar := ColorRect.new()
    bar.color = Color(0.85, 0.22, 0.2)
    bar.size = Vector2(50, 4)
    bar.position = bar_bg.position + Vector2(1, 1)
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    node.add_child(bar)
    $Actors.add_child(node)
    enemies.append({
        "node": node, "sprite": spr, "label": label, "bar": bar, "kind": kind, "nome": stats["nome"],
        "pos": pos, "hp": float(stats["hp"]), "max_hp": float(stats["hp"]), "dano": float(stats["dano"]),
        "xp": int(stats["xp"]), "ouro": int(stats["ouro"]), "vel": float(stats["vel"]),
        "alcance": float(stats["alcance"]), "level": enemy_level, "elite": elite,
        "pack": pack_id, "attack_cd": rng.randf_range(0.2, 0.9), "slow": 0.0,
        "heal_cd": 2.0, "charge_cd": 4.0, "charging": 0.0, "phase": 1, "flash": 0.0,
        "vel_vec": Vector2.ZERO, "knock": Vector2.ZERO, "seed": rng.randi_range(1, 99999),
        "windup": 0.0, "windup_kind": "", "base_scale": node.scale,
    })

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            zoom = clampf(zoom + 0.08, 0.55, 1.9)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            zoom = clampf(zoom - 0.08, 0.55, 1.9)
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_V:
                hud.toggle_panel("inventario")
            KEY_C:
                hud.toggle_panel("atributos")
            KEY_G:
                hud.toggle_panel("estrategia")
            KEY_H:
                hud.toggle_panel("ajuda")
            KEY_TAB, KEY_M:
                hud.toggle_panel("mapa")
                get_viewport().set_input_as_handled()
            KEY_ESCAPE:
                hud.close_panels()

func _process(delta: float) -> void:
    elapsed += delta
    var d := derived()
    hp = minf(hp + delta * 0.7, float(d["max_hp"]))
    mana = minf(mana + delta * float(d["regen_mana"]), float(d["max_mana"]))
    attack_cd = maxf(attack_cd - delta, 0.0)
    attack_anim = maxf(attack_anim - delta * 3.2, 0.0)
    for i in 4:
        skill_cds[i] = maxf(skill_cds[i] - delta, 0.0)
    hero_moving = false
    _update_pilot(delta, d)
    _update_enemies(delta)
    _update_projectiles(delta)
    _update_loot(delta)
    _update_floaters(delta)
    _update_respawns(delta)
    if not hero_moving:
        # Atrito natural: desliza e para, nao trava de repente.
        hero_pos += hero_vel * delta
        hero_vel = hero_vel.lerp(Vector2.ZERO, clampf(1.0 - exp(-delta * 8.0), 0.0, 1.0))
    hero_pos += hero_lunge * delta
    hero_lunge = hero_lunge.lerp(Vector2.ZERO, clampf(1.0 - exp(-delta * 9.0), 0.0, 1.0))
    hero_pos.x = clampf(hero_pos.x, -21.0, 21.0)
    hero_pos.y = clampf(hero_pos.y, -132.0, 7.0)
    # Mola squash & stretch (antecipacao comprime, golpe estica, volta com overshoot).
    hero_squash_vel += (-110.0 * hero_squash - 11.0 * hero_squash_vel) * delta
    hero_squash += hero_squash_vel * delta
    if hero_moving:
        hero_bob += delta * (6.0 + hero_vel.length() * 1.6)
    kael.position = px(hero_pos)
    kael_sprite.flip_h = hero_facing.x < -0.05
    kael_sprite.position.y = -absf(sin(hero_bob)) * (4.5 if hero_moving else 1.2)
    kael_sprite.rotation = clampf(hero_vel.x * 0.012, -0.09, 0.09)
    var sq := clampf(hero_squash, -1.2, 1.2)
    kael_sprite.scale = Vector2(0.70 * (1.0 - sq * 0.10), 0.70 * (1.0 + sq * 0.13))
    var want := "idle"
    if attack_anim > 0.55:
        want = "attack"
    elif hero_moving:
        want = "walk"
    if kael_sprite.animation != want:
        kael_sprite.play(want)
    shake = maxf(shake - delta * 2.8, 0.0)
    shake_dir = shake_dir.lerp(Vector2.ZERO, clampf(1.0 - exp(-delta * 7.0), 0.0, 1.0))
    camera.zoom = Vector2(zoom, zoom)
    # Camera antecipa o movimento (lookahead na direcao do heroi).
    var look := kael.position + Vector2(0, -30) + hero_facing * 34.0 + hero_vel * U * 0.32
    camera.position = camera.position.lerp(look, clampf(1.0 - exp(-delta * 3.2), 0.0, 1.0))
    if shake > 0.01:
        var jitter := Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
        camera.offset = (shake_dir + jitter) * shake * 46.0
        camera.rotation = rng.randf_range(-shake, shake) * 0.012
    else:
        camera.offset = Vector2.ZERO
        camera.rotation = 0.0
    save_timer += delta
    if save_timer >= 15.0:
        save_timer = 0.0
        save_now(false)
    _refresh_hud(d)

func _temperament_cfg() -> Dictionary:
    match temperament:
        "Defensivo":
            return {"aggro": 17.0, "potion_frac": 0.55, "skill_mana": 0.35}
        "Agressivo":
            return {"aggro": 34.0, "potion_frac": 0.22, "skill_mana": 0.1}
        _:
            return {"aggro": 25.0, "potion_frac": 0.38, "skill_mana": 0.2}

func _pick_target() -> Dictionary:
    var cfg := _temperament_cfg()
    var best := {}
    var best_score := 1e9
    for e in enemies:
        if float(e["hp"]) <= 0.0:
            continue
        var dist := hero_pos.distance_to(e["pos"])
        if dist > float(cfg["aggro"]) and String(e["kind"]) != "guardiao":
            continue
        if String(e["kind"]) == "guardiao" and dist > 42.0:
            continue
        var score: float = dist
        if String(e["kind"]) == "xama":
            score -= 14.0
        if bool(e["elite"]):
            score -= 6.0
        if score < best_score:
            best_score = score
            best = e
    return best

func _move_hero_toward(target: Vector2, delta: float, speed: float) -> float:
    var to := target - hero_pos
    var dist := to.length()
    if dist > 0.05:
        var dir := to / dist
        # Vira gradualmente (slerp de angulo), acelera e freia com easing.
        var turn := clampf(1.0 - exp(-delta * 9.0), 0.0, 1.0)
        hero_facing = hero_facing.lerp(dir, turn).normalized()
        var arrive := clampf(dist / 2.6, 0.28, 1.0)  # desacelera ao chegar
        var desired := dir * speed * arrive
        hero_vel = hero_vel.lerp(desired, clampf(1.0 - exp(-delta * 6.5), 0.0, 1.0))
        hero_pos += hero_vel * delta
        hero_moving = hero_vel.length() > 0.35
        hero_pos.x = clampf(hero_pos.x, -21.0, 21.0)
        hero_pos.y = clampf(hero_pos.y, -132.0, 7.0)
    return dist

func _aim_at(target_pos: Vector2, delta: float) -> Vector2:
    var dir := (target_pos - hero_pos).normalized()
    if dir.length() > 0.01:
        hero_facing = hero_facing.lerp(dir, clampf(1.0 - exp(-delta * 12.0), 0.0, 1.0)).normalized()
    return hero_facing

func _update_pilot(delta: float, d: Dictionary) -> void:
    var cfg := _temperament_cfg()
    if hp < float(d["max_hp"]) * float(cfg["potion_frac"]) and potions > 0:
        potions -= 1
        hp = minf(hp + float(d["max_hp"]) * 0.45, float(d["max_hp"]))
        hud.log_msg("Kael usou pocao de vida. Restam %d." % potions)
        _burst(hero_pos, Color(0.4, 1, 0.45), 18)
        _fx("ring", hero_pos, Color(0.4, 1, 0.45), 2.2 * U, 0.55)
        _flash_light(hero_pos, Color(0.4, 1, 0.45), 1.2, 1.6)
    if hp < float(d["max_hp"]) * 0.25 and potions <= 0:
        var camp: Vector2 = world_info["camp"]
        if _move_hero_toward(camp, delta, float(d["velocidade"])) < 3.2:
            hp = minf(hp + delta * float(d["max_hp"]) * 0.22, float(d["max_hp"]))
            potions = 5
            if hp > float(d["max_hp"]) * 0.9:
                hud.log_msg("Kael descansou na fogueira e reabasteceu pocoes.")
        return
    var nearest_loot := {}
    var loot_dist := 16.0
    for drop in loot_drops:
        var dist := hero_pos.distance_to(drop["pos"])
        if dist < loot_dist:
            loot_dist = dist
            nearest_loot = drop
    var target := _pick_target()
    if not nearest_loot.is_empty() and (target.is_empty() or loot_dist < 5.0):
        if _move_hero_toward(nearest_loot["pos"], delta, float(d["velocidade"])) < 1.5:
            _collect_loot(nearest_loot)
        return
    if not target.is_empty():
        var tpos: Vector2 = target["pos"]
        var dist := hero_pos.distance_to(tpos)
        _aim_at(tpos, delta)
        _try_skills(d, target)
        if dist > 2.15:
            _move_hero_toward(tpos, delta, float(d["velocidade"]))
        elif attack_cd <= 0.0:
            attack_cd = rng.randf_range(0.68, 0.88)  # ritmo com variacao
            attack_anim = 1.0
            hero_squash = -0.85  # antecipacao: comprime antes de bater
            hero_squash_vel = 7.5
            hero_lunge += hero_facing * 3.4
            _spawn_ghost(Color(1, 0.75, 0.45, 0.4))
            var crit := rng.randf() * 100.0 < float(d["critico"])
            var dmg := float(d["dano"]) * rng.randf_range(0.85, 1.18) * (1.9 if crit else 1.0)
            var aim := hero_facing
            _slash(aim)
            _burst_dir(hero_pos + aim * 1.6, Color(1, 0.62, 0.25), 10, aim)
            _damage_enemy(target, dmg, crit, aim)
        return
    var route: Array = world_info["route"]
    var wp: Vector2 = route[waypoint_index]
    if _move_hero_toward(wp, delta, float(d["velocidade"])) < 2.4:
        waypoint_index += route_dir
        if waypoint_index >= route.size():
            waypoint_index = route.size() - 2
            route_dir = -1
        elif waypoint_index < 0:
            waypoint_index = 1
            route_dir = 1

func _enemies_near(radius: float) -> Array:
    var out: Array = []
    for e in enemies:
        if float(e["hp"]) > 0.0 and hero_pos.distance_to(e["pos"]) <= radius:
            out.append(e)
    return out

func _try_skills(d: Dictionary, target: Dictionary) -> void:
    var cfg := _temperament_cfg()
    if mana < float(d["max_mana"]) * float(cfg["skill_mana"]):
        return
    var near := _enemies_near(7.5)
    var tpos: Vector2 = target["pos"]
    var aim := (tpos - hero_pos).normalized()
    if aim.length() < 0.01:
        aim = hero_facing
    # Veu de Gelo: carga convergente -> anel + estilhacos + lentidao.
    if near.size() >= 3 and skill_cds[1] <= 0.0 and mana >= skill_costs[1]:
        _cast(1)
        hero_squash = -0.7
        hero_squash_vel = 5.0
        _fx("charge", hero_pos, Color(0.5, 0.85, 1), 150.0, 0.22, aim)
        var victims := near.duplicate()
        var dmg_gelo := float(d["dano"]) * 0.75
        get_tree().create_timer(0.16).timeout.connect(func() -> void:
            _fx("ring", hero_pos, Color(0.45, 0.8, 1), 7.5 * U, 0.6, aim)
            _fx("shards", hero_pos, Color(0.62, 0.9, 1), 7.0 * U, 0.7, aim)
            _flash_light(hero_pos, Color(0.5, 0.85, 1), 1.7, 4.2)
            _burst(hero_pos, Color(0.62, 0.9, 1), 40)
            for e in victims:
                if float(e["hp"]) > 0.0:
                    e["slow"] = 3.2
                    var away: Vector2 = (e["pos"] - hero_pos).normalized()
                    e["knock"] = away * 2.2
                    _burst(e["pos"], Color(0.62, 0.9, 1), 14)
                    _damage_enemy(e, dmg_gelo, false, away))
        hud.log_msg("Veu de Gelo!")
        return
    # Pulso do Abismo: nova com knockback real, shake direcional e hitstop.
    if _enemies_near(4.6).size() >= 3 and skill_cds[3] <= 0.0 and mana >= skill_costs[3]:
        _cast(3)
        hero_squash = -1.0
        hero_squash_vel = 9.0
        _fx("charge", hero_pos, Color(0.72, 0.42, 1), 170.0, 0.24, aim)
        var victims2 := _enemies_near(5.2)
        var dmg_pulso := float(d["dano"]) * 1.05
        get_tree().create_timer(0.18).timeout.connect(func() -> void:
            _fx("nova", hero_pos, Color(0.65, 0.35, 1), 5.4 * U, 0.62, aim)
            _fx("streaks", hero_pos, Color(0.8, 0.55, 1), 5.0 * U, 0.5, aim)
            _flash_light(hero_pos, Color(0.65, 0.35, 1), 2.0, 3.6)
            _burst(hero_pos, Color(0.72, 0.42, 1), 52)
            _add_shake(0.34, aim)
            _hitstop(0.05, 0.3)
            for e in victims2:
                if float(e["hp"]) > 0.0:
                    var dir: Vector2 = (e["pos"] - hero_pos).normalized()
                    e["knock"] = dir * rng.randf_range(7.5, 10.5)
                    _damage_enemy(e, dmg_pulso, false, dir))
        hud.log_msg("Pulso do Abismo!")
        return
    # Laminas do Ceu: feixes escalonados com telegrafo, um apos o outro.
    if (bool(target["elite"]) or String(target["kind"]) == "guardiao" or near.size() >= 2) and skill_cds[2] <= 0.0 and mana >= skill_costs[2]:
        _cast(2)
        hero_squash = -0.6
        hero_squash_vel = 4.5
        var sorted := near.duplicate()
        sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["hp"]) > float(b["hp"]))
        var count := mini(5, sorted.size())
        for i in count:
            var e: Dictionary = sorted[i]
            var dmg_lamina := float(d["dano"]) * rng.randf_range(1.2, 1.5)
            var crit_lamina := rng.randf() < 0.25
            var delay := float(i) * rng.randf_range(0.07, 0.12)
            get_tree().create_timer(delay).timeout.connect(func() -> void:
                if float(e["hp"]) <= 0.0:
                    return
                _beam(e["pos"], Color(1, 0.88, 0.42))
                _burst(e["pos"], Color(1, 0.9, 0.45), 22)
                _fx("streaks", e["pos"], Color(1, 0.88, 0.42), 2.2 * U, 0.45)
                _flash_light(e["pos"], Color(1, 0.88, 0.42), 1.5, 2.2)
                _add_shake(0.1, aim)
                var epos: Vector2 = e["pos"]
                get_tree().create_timer(0.24).timeout.connect(func() -> void:
                    _damage_enemy(e, dmg_lamina, crit_lamina, (epos - hero_pos).normalized())))
        hud.log_msg("Laminas do Ceu!")
        return
    # Corte de Brasas: cone + onda viajante MIRADOS na direcao do alvo.
    if _enemies_near(4.4).size() >= 1 and skill_cds[0] <= 0.0 and mana >= skill_costs[0]:
        _cast(0)
        attack_anim = 1.0
        hero_squash = -0.95
        hero_squash_vel = 8.5
        hero_lunge += aim * 5.2
        _spawn_ghost(Color(1, 0.6, 0.3, 0.45))
        _fx("charge", hero_pos, Color(1, 0.55, 0.18), 120.0, 0.16, aim)
        var victims3: Array = []
        for e in _enemies_near(4.8):
            var to_e: Vector2 = e["pos"] - hero_pos
            if to_e.length() < 1.7 or to_e.normalized().dot(aim) > 0.12:
                victims3.append(e)
        if victims3.is_empty():
            victims3.append(target)
        var dmg_corte := float(d["dano"]) * 1.25
        get_tree().create_timer(0.12).timeout.connect(func() -> void:
            _fx("cone", hero_pos, Color(1, 0.5, 0.15), 4.6 * U, 0.42, aim)
            _slash(aim)
            var wave := _fx("wave", hero_pos + aim * 1.2, Color(1, 0.58, 0.2), 2.5 * U, 0.5, aim)
            wave.travel = 4.4 * U
            _burst_dir(hero_pos + aim * 1.8, Color(1, 0.58, 0.2), 34, aim)
            _flash_light(hero_pos + aim * 2.0, Color(1, 0.55, 0.18), 1.6, 2.8)
            _add_shake(0.13, aim)
            for e in victims3:
                if float(e["hp"]) > 0.0:
                    e["knock"] = aim * rng.randf_range(2.6, 4.2)
                    _damage_enemy(e, dmg_corte * rng.randf_range(0.9, 1.15), rng.randf() < 0.2, aim))
        hud.log_msg("Corte de Brasas!")

func _cast(index: int) -> void:
    mana -= skill_costs[index]
    skill_cds[index] = [5.0, 11.0, 13.0, 15.0][index]

func _damage_enemy(e: Dictionary, dmg: float, crit: bool, dir: Vector2 = Vector2.ZERO) -> void:
    if float(e["hp"]) <= 0.0:
        return
    e["hp"] = float(e["hp"]) - dmg
    e["flash"] = 0.16 if crit else 0.12
    var epos: Vector2 = e["pos"]
    var hit_dir := dir.normalized() if dir.length() > 0.01 else (epos - hero_pos).normalized()
    e["knock"] = e["knock"] + hit_dir * (2.4 if crit else 1.1)
    _floater(epos + Vector2(rng.randf_range(-0.5, 0.5), 0), str(int(round(dmg))) + ("!" if crit else ""), Color(1, 0.85, 0.3) if crit else Color.WHITE, crit)
    _burst_dir(epos, Color(1, 0.45, 0.2), 22 if crit else 10, hit_dir)
    if crit:
        _add_shake(0.12, hit_dir)
        _hitstop(0.035, 0.4)
        _fx("streaks", epos, Color(1, 0.8, 0.35), 1.6 * U, 0.35, hit_dir)
    if String(e["kind"]) == "guardiao":
        var frac := float(e["hp"]) / float(e["max_hp"])
        if frac < 0.66 and int(e["phase"]) == 1:
            e["phase"] = 2
            hud.log_msg("Guardiao de Pedra invoca esqueletos!")
            _fx("nova", epos, Color(1, 0.45, 0.15), 4.5 * U, 0.65)
            _add_shake(0.3, (hero_pos - epos).normalized())
            for i in 3:
                _spawn_enemy("esqueleto", epos + Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3)), int(e["level"]), false, "chefe")
        elif frac < 0.33 and int(e["phase"]) == 2:
            e["phase"] = 3
            e["dano"] = float(e["dano"]) * 1.4
            e["vel"] = float(e["vel"]) * 1.35
            hud.log_msg("Guardiao de Pedra enfureceu!")
            _fx("charge", epos, Color(1, 0.3, 0.1), 220.0, 0.5)
            _fx("nova", epos, Color(1, 0.3, 0.1), 5.5 * U, 0.7)
            _burst(epos, Color(1, 0.4, 0.15), 60)
            _add_shake(0.42, (hero_pos - epos).normalized())
    if float(e["hp"]) <= 0.0:
        _kill_enemy(e)

func _kill_enemy(e: Dictionary) -> void:
    kills += 1
    gold += int(e["ouro"])
    _gain_xp(int(e["xp"]))
    var epos: Vector2 = e["pos"]
    _floater(epos, "+%d XP  +%d ouro" % [int(e["xp"]), int(e["ouro"])], Color(0.8, 0.65, 1))
    _burst(epos, Color(0.85, 0.8, 0.7), 34)
    _fx("streaks", epos, Color(0.95, 0.85, 0.65), 2.0 * U, 0.45)
    _ring(epos, Color(0.9, 0.82, 0.62), 1.7)
    var source := "comum"
    if String(e["kind"]) == "guardiao":
        source = "chefe"
        boss_alive = false
        boss_respawn = 90.0
        hud.log_msg("Guardiao de Pedra derrotado!")
    elif bool(e["elite"]):
        source = "elite"
    var drop_chance := 0.42
    if source != "comum":
        drop_chance = 1.0
    if rng.randf() < drop_chance:
        _drop_loot(Items.roll_item(rng, maxi(level, int(e["level"])), source), epos)
    if rng.randf() < 0.12:
        potions += 1
    e["node"].queue_free()
    enemies.erase(e)

func _gain_xp(amount: int) -> void:
    xp += amount
    while xp >= Prog.xp_needed(level):
        xp -= Prog.xp_needed(level)
        level += 1
        attr_points += 3
        var d := derived()
        hp = float(d["max_hp"])
        mana = float(d["max_mana"])
        hud.log_msg("Nivel %d! +3 pontos de atributo (tecla C)." % level)
        _fx("nova", hero_pos, Color(1, 0.85, 0.3), 4.8 * U, 0.75)
        _beam(hero_pos, Color(1, 0.85, 0.3))
        _fx("charge", hero_pos, Color(1, 0.85, 0.3), 190.0, 0.45)
        _burst(hero_pos, Color(1, 0.85, 0.3), 56)
        _flash_light(hero_pos, Color(1, 0.85, 0.3), 2.0, 3.4)
        hero_squash = -0.8
        hero_squash_vel = 8.0

func _drop_loot(item: Dictionary, pos: Vector2) -> void:
    var holder := Node2D.new()
    holder.position = px(pos)
    $Loot.add_child(holder)
    var color: Color = Items.RARITY_COLOR[item["rarity"]]
    var beam := Polygon2D.new()
    beam.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(4, -110), Vector2(-4, -110)])
    beam.color = Color(color.r, color.g, color.b, 0.4)
    holder.add_child(beam)
    var icon := Sprite2D.new()
    icon.texture = Factory.item_icon(Items.SLOTS.find(item["slot"]), Items.RARITIES.find(item["rarity"]))
    icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    icon.scale = Vector2(0.62, 0.62)
    icon.position = Vector2(0, -14)
    icon.modulate = Color(1, 1, 1).lerp(color, 0.18)
    holder.add_child(icon)
    var label := Factory.label(String(item["name"]), 15, color)
    label.position = Vector2(-110, -132)
    holder.add_child(label)
    var sparkle := Factory.particles(color, 16, 34.0, 1.4, -18.0)
    sparkle.one_shot = false
    sparkle.explosiveness = 0.0
    sparkle.position = Vector2(0, -10)
    holder.add_child(sparkle)
    sparkle.emitting = true
    if String(item["rarity"]) in ["epico", "lendario", "raro"]:
        var loot_light := Factory.light(color, 1.15, 2.4)
        loot_light.position = Vector2(0, -22)
        holder.add_child(loot_light)
    loot_drops.append({"node": holder, "item": item, "pos": pos, "t": rng.randf_range(0.0, TAU),
        "beam": beam, "icon": icon, "color": color})
    if String(item["rarity"]) in ["epico", "lendario"]:
        hud.log_msg("DROP %s: %s" % [String(Items.RARITY_LABEL[item["rarity"]]).to_upper(), String(item["name"])])

func _collect_loot(drop: Dictionary) -> void:
    var item: Dictionary = drop["item"]
    loot_drops.erase(drop)
    drop["node"].queue_free()
    var equipped: Dictionary = equipment.get(item["slot"], {})
    if auto_equip and Items.is_upgrade(item, equipped):
        if not equipped.is_empty():
            inventory.append(equipped)
        equipment[item["slot"]] = item
        hud.log_msg("Equipou: %s (Poder %d)" % [String(item["name"]), int(item["power"])])
        _tint_cape()
    else:
        inventory.append(item)
        hud.log_msg("Coletou: %s" % String(item["name"]))
    while inventory.size() > 60:
        var weakest := 0
        for i in inventory.size():
            if int(inventory[i]["power"]) < int(inventory[weakest]["power"]):
                weakest = i
        gold += maxi(1, int(inventory[weakest]["power"]) / 4)
        inventory.remove_at(weakest)

func _tint_cape() -> void:
    # Capa/tabardo do Kael reflete a melhor raridade equipada (modulate sutil).
    var best := "comum"
    for slot in equipment.keys():
        var item: Dictionary = equipment[slot]
        if not item.is_empty() and Items.RARITIES.find(item["rarity"]) > Items.RARITIES.find(best):
            best = String(item["rarity"])
    var c: Color = Items.RARITY_COLOR[best]
    kael_sprite.modulate = Color(1, 1, 1).lerp(c, 0.16)

func _update_enemies(delta: float) -> void:
    var d := derived()
    for e in enemies.duplicate():
        if float(e["hp"]) <= 0.0:
            continue
        var node: Node2D = e["node"]
        var spr: AnimatedSprite2D = e["sprite"]
        var label: Label = e["label"]
        var bar: ColorRect = e["bar"]
        label.text = "%s Nv%d\n%d/%d" % [String(e["nome"]), int(e["level"]), int(ceil(float(e["hp"]))), int(e["max_hp"])]
        bar.size.x = 50.0 * clampf(float(e["hp"]) / float(e["max_hp"]), 0.0, 1.0)
        e["attack_cd"] = maxf(float(e["attack_cd"]) - delta, 0.0)
        e["slow"] = maxf(float(e["slow"]) - delta, 0.0)
        e["heal_cd"] = maxf(float(e["heal_cd"]) - delta, 0.0)
        e["charge_cd"] = maxf(float(e["charge_cd"]) - delta, 0.0)
        e["flash"] = maxf(float(e["flash"]) - delta, 0.0)
        spr.modulate = Color(2.2, 1.4, 1.2) if float(e["flash"]) > 0.0 else (Color(0.65, 0.8, 1.3) if float(e["slow"]) > 0.0 else Color.WHITE)
        var epos: Vector2 = e["pos"]
        var dist := epos.distance_to(hero_pos)
        var speed := float(e["vel"]) * (0.45 if float(e["slow"]) > 0.0 else 1.0)
        var kind := String(e["kind"])
        if kind == "xama" and float(e["heal_cd"]) <= 0.0:
            e["heal_cd"] = 3.5
            for ally in enemies:
                if ally != e and float(ally["hp"]) > 0.0 and epos.distance_to(ally["pos"]) < 11.0:
                    ally["hp"] = minf(float(ally["hp"]) + float(ally["max_hp"]) * 0.14, float(ally["max_hp"]))
                    _burst(ally["pos"], Color(0.3, 1, 0.65), 14)
                    _fx("ring", ally["pos"], Color(0.3, 1, 0.65), 1.8 * U, 0.55)
                    _fx("charge", ally["pos"], Color(0.3, 1, 0.65), 90.0, 0.4)
        var moving := false
        var desired := Vector2.ZERO
        var base_scale: Vector2 = e.get("base_scale", Vector2.ONE)
        if dist <= 30.0 or kind == "guardiao":
            var to_hero := hero_pos - epos
            var dir := to_hero.normalized() if to_hero.length() > 0.05 else Vector2.ZERO
            if absf(dir.x) > 0.18:
                spr.flip_h = dir.x < 0.0
            var alcance := float(e["alcance"])
            if float(e["windup"]) > 0.0:
                # Antecipacao: para, comprime e telegrafa antes de agir.
                e["windup"] = float(e["windup"]) - delta
                if float(e["windup"]) <= 0.0:
                    var wk := String(e["windup_kind"])
                    e["windup_kind"] = ""
                    if spr.animation != "attack":
                        spr.play("attack")
                    if wk == "shoot":
                        var lead := hero_pos + hero_vel * clampf(dist / 15.0, 0.0, 1.2) * 0.55
                        _shoot(epos, lead, float(e["dano"]), Color(0.7, 0.35, 1) if kind != "arqueiro" else Color(0.95, 0.85, 0.6))
                    elif wk == "charge":
                        e["charging"] = 0.55
                        e["charge_dir"] = dir
                        _burst_dir(epos, Color(0.9, 0.7, 0.5), 18, -dir)
                    elif wk == "melee" and dist < alcance + 1.0:
                        var dmg := maxf(1.0, float(e["dano"]) * rng.randf_range(0.85, 1.15) - float(d["defesa"]) * 0.45)
                        hp -= dmg
                        _floater(hero_pos, "-%d" % int(round(dmg)), Color(1, 0.4, 0.35))
                        _burst_dir(hero_pos, Color(1, 0.4, 0.3), 12, dir)
                        _add_shake(0.08, dir)
                        if hp <= 0.0:
                            e["pos"] = epos
                            node.position = px(epos)
                            _hero_died()
                            return
            elif kind == "brutamontes" and float(e["charging"]) > 0.0:
                e["charging"] = float(e["charging"]) - delta
                var cdir: Vector2 = e.get("charge_dir", dir)
                desired = cdir * 11.5
                moving = true
                e["ghost_t"] = float(e.get("ghost_t", 0.0)) - delta
                if float(e["ghost_t"]) <= 0.0:
                    e["ghost_t"] = 0.06
                    _spawn_actor_ghost(spr, node, Color(1, 0.55, 0.3, 0.35))
                    _burst_dir(epos, Color(0.75, 0.62, 0.45), 6, -cdir)
            elif kind == "brutamontes" and dist > 4.0 and dist < 11.0 and float(e["charge_cd"]) <= 0.0:
                e["charge_cd"] = rng.randf_range(5.0, 7.0)
                e["windup"] = 0.38
                e["windup_kind"] = "charge"
                hud.log_msg("Brutamontes investe!")
                _fx("cone", epos, Color(1, 0.45, 0.2), 8.0 * U, 0.38, dir)
                _fx("charge", epos, Color(1, 0.5, 0.25), 130.0, 0.36, dir)
            elif kind in ["arqueiro", "cultista", "xama"]:
                if dist < alcance * 0.62:
                    desired = -dir * speed
                    moving = true
                elif dist > alcance:
                    desired = dir * speed
                    moving = true
                elif float(e["attack_cd"]) <= 0.0:
                    e["attack_cd"] = rng.randf_range(1.45, 1.95)
                    e["windup"] = 0.3
                    e["windup_kind"] = "shoot"
                    _fx("charge", epos, Color(0.75, 0.45, 1) if kind != "arqueiro" else Color(0.95, 0.85, 0.6), 80.0, 0.3, dir)
            elif dist > alcance:
                desired = dir * speed
                moving = true
            elif float(e["attack_cd"]) <= 0.0:
                e["attack_cd"] = rng.randf_range(0.95, 1.35)
                e["windup"] = 0.2
                e["windup_kind"] = "melee"
        # Variacao organica: balanco lateral + separacao entre monstros.
        if moving and desired.length() > 0.1:
            var perp := Vector2(-desired.y, desired.x).normalized()
            desired += perp * sin(elapsed * 1.35 + float(int(e["seed"]) % 17)) * speed * 0.22
            for other in enemies:
                if other != e and float(other["hp"]) > 0.0:
                    var away: Vector2 = epos - other["pos"]
                    var ad := away.length()
                    if ad > 0.01 and ad < 1.25:
                        desired += away.normalized() * (1.25 - ad) * 2.4
        # Velocidade suavizada (acelera/freia) + knockback que decai.
        var accel := 10.0 if float(e["charging"]) > 0.0 else 5.5
        e["vel_vec"] = e["vel_vec"].lerp(desired, clampf(1.0 - exp(-delta * accel), 0.0, 1.0))
        e["knock"] = e["knock"].lerp(Vector2.ZERO, clampf(1.0 - exp(-delta * 5.5), 0.0, 1.0))
        epos += (e["vel_vec"] + e["knock"]) * delta
        epos.x = clampf(epos.x, -24.0, 24.0)
        epos.y = clampf(epos.y, -136.0, 8.0)
        e["pos"] = epos
        node.position = px(epos)
        var vel_now: Vector2 = e["vel_vec"]
        spr.position.y = -absf(sin(elapsed * 7.0 + float(int(e["seed"]) % 23))) * (3.5 if vel_now.length() > 0.5 else 1.0)
        spr.rotation = clampf(vel_now.x * 0.014, -0.08, 0.08)
        var flash_f := float(e["flash"])
        var wind_squash := 0.16 if float(e["windup"]) > 0.0 else 0.0
        node.scale = Vector2(base_scale.x * (1.0 + flash_f * 1.3 + wind_squash),
            base_scale.y * (1.0 - flash_f * 0.8 - wind_squash))
        var want := "walk" if vel_now.length() > 0.45 else "idle"
        if spr.animation != "attack" and spr.animation != want:
            spr.play(want)
        elif spr.animation == "attack" and not spr.is_playing():
            spr.play(want)

func _hero_died() -> void:
    hud.log_msg("Kael caiu e despertou no Acampamento das Cinzas.")
    hero_pos = world_info["camp"]
    var d := derived()
    hp = float(d["max_hp"])
    mana = float(d["max_mana"])
    potions = maxi(potions, 3)
    waypoint_index = 0
    route_dir = 1
    _fx("nova", hero_pos, Color(1, 0.85, 0.3), 4.2 * U, 0.7)
    _beam(hero_pos, Color(1, 0.85, 0.3))
    hero_vel = Vector2.ZERO
    hero_lunge = Vector2.ZERO

func _shoot(from: Vector2, to: Vector2, dano: float, color: Color) -> void:
    var node := Sprite2D.new()
    node.texture = Factory.tex("orbe")
    node.modulate = color
    node.scale = Vector2(1.6, 1.6)
    node.position = px(from) + Vector2(0, -42)
    var trail := Factory.particles_trail(color, 26)
    node.add_child(trail)
    trail.emitting = true
    $Actors.add_child(node)
    var vel0 := (to - from).normalized() * 11.0
    projectiles.append({"node": node, "pos": from, "vel": vel0, "dano": dano, "t": 0.0,
        "seed": rng.randf_range(0.0, TAU), "color": color})
    _burst_dir(from, color, 8, vel0.normalized())

func _update_projectiles(delta: float) -> void:
    var d := derived()
    for p in projectiles.duplicate():
        p["t"] = float(p["t"]) + delta
        # Acelera apos o disparo e balanca de leve: trajetoria viva, nao reta robotica.
        var vel: Vector2 = p["vel"]
        vel = vel.normalized() * minf(vel.length() + delta * 26.0, 19.0)
        p["vel"] = vel
        var perp := Vector2(-vel.y, vel.x).normalized()
        var wobble := sin(float(p["t"]) * 11.0 + float(p["seed"])) * 0.55
        p["pos"] = p["pos"] + (vel + perp * wobble) * delta
        p["node"].position = px(p["pos"]) + Vector2(0, -42 + sin(float(p["t"]) * 9.0 + float(p["seed"])) * 3.0)
        p["node"].rotation += delta * 13.0
        var pulse_s := 1.6 + sin(float(p["t"]) * 16.0) * 0.28
        p["node"].scale = Vector2(pulse_s, pulse_s)
        if p["pos"].distance_to(hero_pos) < 0.85:
            var dmg := maxf(1.0, float(p["dano"]) - float(d["defesa"]) * 0.4)
            hp -= dmg
            _floater(hero_pos, "-%d" % int(round(dmg)), Color(1, 0.4, 0.35))
            _burst_dir(hero_pos, p["color"], 16, vel.normalized())
            _fx("streaks", hero_pos, p["color"], 1.5 * U, 0.35, vel.normalized())
            _add_shake(0.09, vel.normalized())
            p["node"].queue_free()
            projectiles.erase(p)
            if hp <= 0.0:
                _hero_died()
        elif float(p["t"]) > 3.0:
            p["node"].queue_free()
            projectiles.erase(p)

func _update_loot(delta: float) -> void:
    for drop in loot_drops:
        drop["t"] = float(drop["t"]) + delta
        var lt := float(drop["t"])
        drop["node"].position = px(drop["pos"]) + Vector2(0, sin(lt * 3.0) * 4.5)
        var beam_c: Color = drop["color"]
        drop["beam"].color = Color(beam_c.r, beam_c.g, beam_c.b, 0.32 + 0.16 * (0.5 + 0.5 * sin(lt * 4.2)))
        var icon_s := 1.5 + sin(lt * 4.2) * 0.14
        drop["icon"].scale = Vector2(icon_s, icon_s)
        drop["icon"].rotation = sin(lt * 2.1) * 0.09

func _update_respawns(delta: float) -> void:
    if not boss_alive:
        boss_respawn -= delta
        if boss_respawn <= 0.0:
            _spawn_boss()
            hud.log_msg("O Guardiao de Pedra retornou as Ruinas do Portal.")
    for pack in _pack_defs():
        var id := String(pack["id"])
        var alive := 0
        for e in enemies:
            if String(e["pack"]) == id and float(e["hp"]) > 0.0:
                alive += 1
        if alive == 0:
            pack_timers[id] = float(pack_timers.get(id, 14.0)) - delta
            if float(pack_timers[id]) <= 0.0 and hero_pos.distance_to(pack["pos"]) > 20.0:
                pack_timers[id] = 14.0
                _spawn_pack(pack)
        else:
            pack_timers[id] = 14.0

func _next_seed() -> int:
    fx_seed = (fx_seed * 1103515245 + 12345) % 2147483647
    return fx_seed

func _fx(kind: String, pos: Vector2, color: Color, radius_px: float, dur: float, dir: Vector2 = Vector2.RIGHT) -> Node2D:
    var fx := FX.new()
    fx.setup(kind, color, radius_px, dur, dir, _next_seed())
    fx.position = px(pos)
    $FX.add_child(fx)
    return fx

func _flash_light(pos: Vector2, color: Color, energy: float, scale_f: float) -> void:
    var flash := Factory.light(color, energy, scale_f)
    flash.position = px(pos) + Vector2(0, -30)
    $FX.add_child(flash)
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(flash, "energy", 0.0, 0.42)
    tween.tween_callback(flash.queue_free)

func _add_shake(amount: float, dir: Vector2 = Vector2.ZERO) -> void:
    shake = maxf(shake, amount)
    if dir.length() > 0.01:
        shake_dir = (shake_dir + dir.normalized() * amount * 2.2).limit_length(1.0)

func _hitstop(duration: float, time_scale: float) -> void:
    if hitstop_active:
        return
    hitstop_active = true
    Engine.time_scale = time_scale
    get_tree().create_timer(duration, true, false, true).timeout.connect(func() -> void:
        Engine.time_scale = 1.0
        hitstop_active = false)

func _spawn_ghost(tint: Color) -> void:
    # Rastro fantasma do Kael no avanco (lunge/investida).
    var ghost := Sprite2D.new()
    ghost.texture = kael_sprite.sprite_frames.get_frame_texture(kael_sprite.animation, kael_sprite.frame)
    ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    ghost.flip_h = kael_sprite.flip_h
    ghost.scale = kael_sprite.scale
    ghost.offset = kael_sprite.offset
    ghost.position = kael.position + kael_sprite.position
    ghost.modulate = tint
    var mat := CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    ghost.material = mat
    $FX.add_child(ghost)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(ghost, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(ghost, "scale", ghost.scale * 1.12, 0.34)
    tween.chain().tween_callback(ghost.queue_free)

func _spawn_actor_ghost(spr: AnimatedSprite2D, node: Node2D, tint: Color) -> void:
    var ghost := Sprite2D.new()
    ghost.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
    ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    ghost.flip_h = spr.flip_h
    ghost.scale = spr.scale * node.scale
    ghost.offset = spr.offset
    ghost.position = node.position + spr.position
    ghost.modulate = tint
    var mat := CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    ghost.material = mat
    $FX.add_child(ghost)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(ghost, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.chain().tween_callback(ghost.queue_free)

func _burst(pos: Vector2, color: Color, amount: int) -> void:
    var p := Factory.particles(color, amount, 185.0)
    p.position = px(pos) + Vector2(0, -36)
    $FX.add_child(p)
    p.emitting = true
    get_tree().create_timer(1.15).timeout.connect(p.queue_free)

func _burst_dir(pos: Vector2, color: Color, amount: int, dir: Vector2) -> void:
    var p := Factory.particles_dir(color, amount, Vector2(dir.x, dir.y * 0.78), 260.0, 0.5, 30.0, 90.0)
    p.position = px(pos) + Vector2(0, -36)
    $FX.add_child(p)
    p.emitting = true
    get_tree().create_timer(0.9).timeout.connect(p.queue_free)

func _ring(pos: Vector2, color: Color, radius_units: float) -> void:
    _fx("ring", pos, color, radius_units * U, 0.55)
    _flash_light(pos, color, 1.5, radius_units * 0.55)
    _burst(pos, color, 26)

func _beam(pos: Vector2, color: Color) -> void:
    _fx("beam", pos, color, 24.0, 0.72)

func _slash(dir: Vector2 = Vector2.RIGHT) -> void:
    var fx := _fx("slash", hero_pos, Color(1, 0.62, 0.22), 74.0, 0.34, dir)
    fx.position = px(hero_pos) + Vector2(0, -20)

func _floater(pos: Vector2, text: String, color: Color, big: bool = false) -> void:
    var label := Factory.label(text, 24 if big else 19, color)
    label.pivot_offset = Vector2(110, 22)
    label.position = px(pos) + Vector2(-110, -96)
    $FX.add_child(label)
    floaters.append({"node": label, "t": 0.0, "vx": rng.randf_range(-26.0, 26.0), "big": big})

func _update_floaters(delta: float) -> void:
    for f in floaters.duplicate():
        f["t"] = float(f["t"]) + delta
        var ft := float(f["t"])
        f["node"].position.y -= delta * (78.0 if ft < 0.22 else 38.0)
        f["node"].position.x += float(f.get("vx", 0.0)) * delta
        var pop := FX.ease_out_back(clampf(ft / 0.18, 0.0, 1.0))
        var base_s := 1.25 if bool(f.get("big", false)) else 1.0
        f["node"].scale = Vector2.ONE * base_s * maxf(pop, 0.01)
        f["node"].modulate.a = clampf(1.15 - ft, 0.0, 1.0)
        if float(f["t"]) > 1.05:
            f["node"].queue_free()
            floaters.erase(f)

# --- Acoes do jogador (estrategia/inventario/atributos) ---
func equip_from_inventory(index: int) -> void:
    if index < 0 or index >= inventory.size():
        return
    var item: Dictionary = inventory[index]
    inventory.remove_at(index)
    var old: Dictionary = equipment.get(item["slot"], {})
    if not old.is_empty():
        inventory.append(old)
    equipment[item["slot"]] = item
    hud.log_msg("Equipou: %s" % String(item["name"]))
    _tint_cape()
    hud.refresh_inventory(true)

func sell_weak() -> void:
    var sold := 0
    var kept: Array = []
    for item in inventory:
        var equipped: Dictionary = equipment.get(item["slot"], {})
        if not equipped.is_empty() and int(item["power"]) < int(equipped["power"]):
            gold += maxi(1, int(item["power"]) / 3)
            sold += 1
        else:
            kept.append(item)
    inventory = kept
    hud.log_msg("Vendeu %d itens fracos." % sold)
    hud.refresh_inventory(true)

func sort_inventory() -> void:
    inventory.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["power"]) > int(b["power"]))
    hud.refresh_inventory(true)

func spend_attr(key: String) -> void:
    if attr_points <= 0:
        hud.log_msg("Sem pontos de atributo. Suba de nivel cacando.")
        return
    attr_points -= 1
    attrs[key] = int(attrs[key]) + 1
    hud.log_msg("+1 %s (restam %d pontos)" % [key, attr_points])

func cycle_temperament() -> void:
    var order := ["Defensivo", "Equilibrado", "Agressivo"]
    temperament = order[(order.find(temperament) + 1) % order.size()]
    hud.log_msg("Temperamento: %s" % temperament)

func toggle_auto_equip() -> void:
    auto_equip = not auto_equip
    hud.log_msg("Auto-equipar: %s" % ("ligado" if auto_equip else "desligado"))

func reset_save() -> void:
    SaveSys.delete_save()
    level = 1
    xp = 0
    gold = 0
    kills = 0
    attr_points = 0
    attrs = {"forca": 5, "agilidade": 5, "vitalidade": 5, "espirito": 5}
    potions = 5
    inventory.clear()
    for slot in Items.SLOTS:
        equipment[slot] = {}
    hero_pos = world_info["camp"]
    var d := derived()
    hp = float(d["max_hp"])
    mana = float(d["max_mana"])
    hud.log_msg("Save apagado. Nova jornada de Kael.")

func save_now(announce: bool) -> void:
    var data := {
        "level": level, "xp": xp, "gold": gold, "kills": kills,
        "attr_points": attr_points, "attrs": attrs, "potions": potions,
        "temperament": temperament, "auto_equip": auto_equip,
        "inventory": inventory, "equipment": equipment,
        "hero_pos": [hero_pos.x, hero_pos.y], "waypoint": waypoint_index,
    }
    if SaveSys.save_game(data) and announce:
        hud.log_msg("Progresso salvo (local).")

func _load() -> void:
    var data := SaveSys.load_game()
    if data.is_empty():
        var d := derived()
        hp = float(d["max_hp"])
        mana = float(d["max_mana"])
        equipment["arma"] = Items.make_item(rng, 1, "arma", "incomum")
        equipment["armadura"] = Items.make_item(rng, 1, "armadura", "comum")
        return
    level = int(data.get("level", 1))
    xp = int(data.get("xp", 0))
    gold = int(data.get("gold", 0))
    kills = int(data.get("kills", 0))
    attr_points = int(data.get("attr_points", 0))
    attrs = data.get("attrs", attrs)
    potions = int(data.get("potions", 5))
    temperament = String(data.get("temperament", "Equilibrado"))
    auto_equip = bool(data.get("auto_equip", true))
    inventory = data.get("inventory", [])
    var saved_eq: Dictionary = data.get("equipment", {})
    for slot in Items.SLOTS:
        equipment[slot] = saved_eq.get(slot, {})
    var pos: Array = data.get("hero_pos", [0, 3.5])
    hero_pos = Vector2(float(pos[0]), float(pos[1]))
    waypoint_index = clampi(int(data.get("waypoint", 0)), 0, 5)
    var d := derived()
    hp = float(d["max_hp"])
    mana = float(d["max_mana"])
    var gains := SaveSys.offline_gains(int(data.get("saved_at", 0)), int(Time.get_unix_time_from_system()), level)
    if not gains.is_empty():
        gold += int(gains["ouro"])
        _gain_xp(int(gains["xp"]))
        hud.log_msg("Enquanto voce estava fora: +%d XP, +%d ouro (offline 50%%)." % [int(gains["xp"]), int(gains["ouro"])])
    _tint_cape()

func _refresh_hud(d: Dictionary) -> void:
    var target := _pick_target()
    var target_text := ""
    if not target.is_empty():
        target_text = "%s Nv%d  %d/%d" % [String(target["nome"]), int(target["level"]), int(ceil(float(target["hp"]))), int(target["max_hp"])]
    var enemies_map: Array = []
    for e in enemies:
        enemies_map.append(e["pos"])
    var loot_map: Array = []
    for drop in loot_drops:
        loot_map.append(drop["pos"])
    var route_map: Array = [Vector2(0, 3.5)]
    for wp in world_info["route"]:
        route_map.append(wp)
    var objective := "Explorar e cacar pelo trajeto (ida e volta)"
    if boss_alive and hero_pos.y < -92.0:
        objective = "Derrotar o Guardiao de Pedra"
    elif not boss_alive:
        objective = "Farmar o trajeto ate o Guardiao retornar"
    hud.refresh({
        "hp": hp, "max_hp": d["max_hp"], "mana": mana, "max_mana": d["max_mana"],
        "level": level, "region": _region_name(), "objective": objective,
        "gold": gold, "target": target_text, "xp": xp, "xp_needed": Prog.xp_needed(level),
        "potions": potions, "temperament": temperament, "kills": kills,
        "cooldowns": skill_cds, "hero_map": hero_pos,
        "enemies_map": enemies_map, "loot_map": loot_map, "route_map": route_map,
        "attr_text": "Pontos disponiveis: %d\n\nForca %d - Agilidade %d\nVitalidade %d - Espirito %d\n\nVida %d - Mana %d\nDano %d - Defesa %d - Critico %.1f%%" % [
            attr_points, int(d["forca"]), int(d["agilidade"]), int(d["vitalidade"]), int(d["espirito"]),
            int(d["max_hp"]), int(d["max_mana"]), int(d["dano"]), int(d["defesa"]), float(d["critico"])],
        "strategy_text": "Temperamento: %s\nAuto-equipar upgrades: %s\nAbates: %d - Ouro: %d\nSave local automatico a cada 15s.\nOffline: 50%% do ritmo, teto 8h." % [
            temperament, "ligado" if auto_equip else "desligado", kills, gold],
    })
