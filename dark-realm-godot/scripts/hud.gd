extends CanvasLayer
## HUD estilo print: orbes nos cantos, barra de skills embaixo, minimapa/objetivos discretos.
## Paineis: V inventario, C atributos, G estrategia, H teclas, Tab mapa grande.
## Abrir painel NAO pausa o idle (Kael segue cacando), como no Dark Realm web.

const Orb := preload("res://scripts/orb.gd")
const Minimap := preload("res://scripts/minimap.gd")
const Items := preload("res://scripts/items.gd")
const PixelFactory := preload("res://scripts/pixel_factory.gd")

var game: Node = null
var hp_orb: Control
var mana_orb: Control
var info_label: Label
var objective_label: Label
var gold_label: Label
var target_label: Label
var xp_bar: ProgressBar
var log_label: Label
var minimap: Control
var skill_labels: Array = []
var potion_label: Label
var panels := {}
var inv_grid: GridContainer
var equip_box: VBoxContainer
var detail_label: Label
var attr_label: Label
var strategy_label: Label
var big_map: Control
var selected_index := -1
var log_lines: Array = []
var _inv_sig := ""

func _style(bg: Color, border: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(2)
    s.set_corner_radius_all(8)
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

func _label(text: String, size: int = 16, color: Color = Color(0.92, 0.88, 0.78)) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    l.add_theme_constant_override("shadow_offset_x", 1)
    l.add_theme_constant_override("shadow_offset_y", 1)
    return l

func _button(text: String) -> Button:
    var b := Button.new()
    b.text = text
    b.add_theme_stylebox_override("normal", _style(Color(0.13, 0.12, 0.16, 0.95), Color(0.62, 0.48, 0.2)))
    b.add_theme_stylebox_override("hover", _style(Color(0.24, 0.2, 0.26, 0.98), Color(0.9, 0.72, 0.3)))
    b.add_theme_color_override("font_color", Color(0.94, 0.9, 0.8))
    return b

func _ready() -> void:
    hp_orb = Orb.new()
    hp_orb.orb_color = Color(0.78, 0.08, 0.12)
    hp_orb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    hp_orb.position = Vector2(18, -138)
    hp_orb.size = Vector2(118, 118)
    add_child(hp_orb)
    mana_orb = Orb.new()
    mana_orb.orb_color = Color(0.1, 0.3, 0.9)
    mana_orb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    mana_orb.position = Vector2(-136, -138)
    mana_orb.size = Vector2(118, 118)
    add_child(mana_orb)
    info_label = _label("Kael", 20, Color(1, 0.9, 0.62))
    info_label.position = Vector2(18, 12)
    add_child(info_label)
    objective_label = _label("", 15)
    objective_label.position = Vector2(18, 42)
    add_child(objective_label)
    target_label = _label("", 17, Color(1, 0.55, 0.45))
    target_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    target_label.position = Vector2(-180, 12)
    target_label.size = Vector2(360, 28)
    target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(target_label)
    minimap = Minimap.new()
    minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    minimap.position = Vector2(-186, 12)
    minimap.size = Vector2(168, 168)
    add_child(minimap)
    gold_label = _label("", 16, Color(1, 0.84, 0.35))
    gold_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    gold_label.position = Vector2(-186, 186)
    gold_label.size = Vector2(168, 24)
    gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    add_child(gold_label)
    log_label = _label("", 14, Color(0.85, 0.86, 0.9))
    log_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    log_label.position = Vector2(148, -152)
    log_label.size = Vector2(430, 104)
    log_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    add_child(log_label)
    # Barra inferior de skills
    var bar := HBoxContainer.new()
    bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    bar.position = Vector2(-300, -104)
    bar.size = Vector2(600, 82)
    bar.alignment = BoxContainer.ALIGNMENT_CENTER
    bar.add_theme_constant_override("separation", 10)
    add_child(bar)
    var skill_names := ["Corte de\nBrasas", "Veu de\nGelo", "Laminas\ndo Ceu", "Pulso do\nAbismo"]
    for i in 4:
        var slot := PanelContainer.new()
        slot.custom_minimum_size = Vector2(96, 78)
        slot.add_theme_stylebox_override("panel", _style(Color(0.1, 0.09, 0.14, 0.92), Color(0.72, 0.56, 0.22)))
        var l := _label(skill_names[i], 15, Color(1, 0.92, 0.7))
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        slot.add_child(l)
        bar.add_child(slot)
        skill_labels.append(l)
    potion_label = _label("", 15, Color(1, 0.6, 0.55))
    potion_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    potion_label.position = Vector2(-300, -128)
    potion_label.size = Vector2(600, 22)
    potion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(potion_label)
    xp_bar = ProgressBar.new()
    xp_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    xp_bar.position = Vector2(0, -14)
    xp_bar.size = Vector2(1280, 12)
    xp_bar.show_percentage = false
    xp_bar.add_theme_stylebox_override("background", _style(Color(0.08, 0.07, 0.1, 0.9), Color(0.4, 0.32, 0.14)))
    xp_bar.add_theme_stylebox_override("fill", _style(Color(0.62, 0.3, 0.95), Color(0.62, 0.3, 0.95)))
    add_child(xp_bar)
    _build_panels()

func _make_panel(name_key: String, title: String) -> VBoxContainer:
    var panel := PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-410, -280)
    panel.size = Vector2(820, 560)
    panel.add_theme_stylebox_override("panel", _style(Color(0.07, 0.07, 0.11, 0.97), Color(0.78, 0.6, 0.24)))
    panel.visible = false
    add_child(panel)
    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 10)
    panel.add_child(vbox)
    var header := HBoxContainer.new()
    var t := _label(title, 24, Color(1, 0.9, 0.6))
    t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(t)
    var close_btn := _button("Fechar (Esc)")
    close_btn.pressed.connect(func() -> void: panel.visible = false)
    header.add_child(close_btn)
    vbox.add_child(header)
    panels[name_key] = panel
    return vbox

func _build_panels() -> void:
    # Inventario
    var inv := _make_panel("inventario", "Inventario e Equipamentos (V)")
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    inv.add_child(row)
    equip_box = VBoxContainer.new()
    equip_box.custom_minimum_size = Vector2(230, 0)
    row.add_child(equip_box)
    var mid := VBoxContainer.new()
    mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(mid)
    mid.add_child(_label("Mochila (clique p/ equipar)", 16, Color(1, 0.9, 0.62)))
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    mid.add_child(scroll)
    inv_grid = GridContainer.new()
    inv_grid.columns = 5
    inv_grid.add_theme_constant_override("h_separation", 6)
    inv_grid.add_theme_constant_override("v_separation", 6)
    scroll.add_child(inv_grid)
    var actions := HBoxContainer.new()
    var sell_btn := _button("Vender fracos")
    sell_btn.pressed.connect(func() -> void:
        if game:
            game.sell_weak())
    actions.add_child(sell_btn)
    var sort_btn := _button("Organizar")
    sort_btn.pressed.connect(func() -> void:
        if game:
            game.sort_inventory())
    actions.add_child(sort_btn)
    mid.add_child(actions)
    detail_label = _label("Passe o mouse / clique num item.", 15)
    detail_label.custom_minimum_size = Vector2(210, 0)
    detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    row.add_child(detail_label)
    # Atributos
    var attr := _make_panel("atributos", "Atributos (C)")
    attr_label = _label("", 18)
    attr.add_child(attr_label)
    for key in ["forca", "agilidade", "vitalidade", "espirito"]:
        var b := _button("+1 " + key.capitalize())
        var k: String = key
        b.pressed.connect(func() -> void:
            if game:
                game.spend_attr(k))
        attr.add_child(b)
    # Estrategia
    var strat := _make_panel("estrategia", "Estrategia do Idle (G)")
    strategy_label = _label("", 18)
    strat.add_child(strategy_label)
    var temp_btn := _button("Trocar temperamento (Defensivo/Equilibrado/Agressivo)")
    temp_btn.pressed.connect(func() -> void:
        if game:
            game.cycle_temperament())
    strat.add_child(temp_btn)
    var auto_btn := _button("Auto-equipar upgrades: ligar/desligar")
    auto_btn.pressed.connect(func() -> void:
        if game:
            game.toggle_auto_equip())
    strat.add_child(auto_btn)
    var save_btn := _button("Salvar agora")
    save_btn.pressed.connect(func() -> void:
        if game:
            game.save_now(true))
    strat.add_child(save_btn)
    var reset_btn := _button("Apagar save e recomecar")
    reset_btn.pressed.connect(func() -> void:
        if game:
            game.reset_save())
    strat.add_child(reset_btn)
    # Ajuda / teclas
    var help := _make_panel("ajuda", "Teclas (H)")
    help.add_child(_label("O Dark Realm e 100% idle: Kael anda, caca, usa habilidades,\ncoleta loot e enfrenta o chefe sozinho. Voce comanda a estrategia.\n\nV - Inventario e equipamentos\nC - Atributos (gastar pontos)\nG - Estrategia (temperamento, auto-equipar, save)\nTab ou M - Mapa grande\nH - Esta lista\nEsc - Fechar painel\nScroll do mouse - Zoom da camera\n\nSem botoes de combate manual, sem grupos/guildas/coop.\nProgressao individual; mercado global exige servidor (docs/ONLINE.md).", 17))
    # Mapa grande
    var map_panel := _make_panel("mapa", "Mapa do Reino (Tab)")
    big_map = Minimap.new()
    big_map.big = true
    big_map.custom_minimum_size = Vector2(760, 430)
    big_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
    map_panel.add_child(big_map)

func toggle_panel(name_key: String) -> void:
    var target: PanelContainer = panels[name_key]
    var opening := not target.visible
    for k in panels.keys():
        panels[k].visible = false
    target.visible = opening
    if opening and name_key == "inventario":
        refresh_inventory(true)

func close_panels() -> void:
    for k in panels.keys():
        panels[k].visible = false

func log_msg(text: String) -> void:
    log_lines.append(text)
    while log_lines.size() > 6:
        log_lines.pop_front()
    var joined := ""
    for line in log_lines:
        joined += ("" if joined == "" else "\n") + String(line)
    log_label.text = joined

func refresh(state: Dictionary) -> void:
    hp_orb.set_values(float(state["hp"]), float(state["max_hp"]))
    mana_orb.set_values(float(state["mana"]), float(state["max_mana"]))
    info_label.text = "Kael  Nv %d   %s" % [int(state["level"]), String(state["region"])]
    objective_label.text = String(state["objective"])
    gold_label.text = "Ouro: %d" % int(state["gold"])
    target_label.text = String(state["target"])
    xp_bar.max_value = float(state["xp_needed"])
    xp_bar.value = float(state["xp"])
    potion_label.text = "Pocoes de vida: %d    Temperamento: %s    Abates: %d" % [int(state["potions"]), String(state["temperament"]), int(state["kills"])]
    var cds: Array = state["cooldowns"]
    var names := ["Corte de\nBrasas", "Veu de\nGelo", "Laminas\ndo Ceu", "Pulso do\nAbismo"]
    for i in 4:
        var cd := float(cds[i])
        skill_labels[i].text = names[i] + ("\n%.1fs" % cd if cd > 0.05 else "\nPRONTA")
    minimap.hero_pos = state["hero_map"]
    minimap.enemies = state["enemies_map"]
    minimap.loot = state["loot_map"]
    minimap.route = state["route_map"]
    minimap.queue_redraw()
    if panels["mapa"].visible:
        big_map.hero_pos = state["hero_map"]
        big_map.enemies = state["enemies_map"]
        big_map.loot = state["loot_map"]
        big_map.route = state["route_map"]
        big_map.queue_redraw()
    if panels["atributos"].visible:
        attr_label.text = String(state["attr_text"])
    if panels["estrategia"].visible:
        strategy_label.text = String(state["strategy_text"])
    if panels["inventario"].visible:
        refresh_inventory()

func refresh_inventory(force: bool = false) -> void:
    if game == null:
        return
    var sig := str(game.inventory.size()) + "|" + str(game.gold)
    for slot in Items.SLOTS:
        sig += "|" + String(game.equipment.get(slot, {}).get("id", ""))
    for item in game.inventory:
        sig += "|" + String(item.get("id", ""))
    if not force and sig == _inv_sig:
        return
    _inv_sig = sig
    for child in equip_box.get_children():
        equip_box.remove_child(child)
        child.free()
    equip_box.add_child(_label("Equipado", 17, Color(1, 0.9, 0.62)))
    for slot in Items.SLOTS:
        var item: Dictionary = game.equipment.get(slot, {})
        var text := "%s: %s" % [Items.SLOT_LABEL[slot], String(item.get("name", "-"))]
        var l := _label(text, 14, Items.RARITY_COLOR[item["rarity"]] if not item.is_empty() else Color(0.6, 0.6, 0.62))
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        equip_box.add_child(l)
    for child in inv_grid.get_children():
        inv_grid.remove_child(child)
        child.free()
    var inv: Array = game.inventory
    for i in inv.size():
        var item: Dictionary = inv[i]
        var b := _button("%s\nP%d" % [String(Items.SLOT_LABEL[item["slot"]]).substr(0, 9), int(item["power"])])
        b.custom_minimum_size = Vector2(74, 62)
        b.icon = PixelFactory.item_icon(Items.SLOTS.find(item["slot"]), Items.RARITIES.find(item["rarity"]))
        b.expand_icon = false
        b.add_theme_constant_override("icon_max_width", 30)
        b.add_theme_color_override("font_color", Items.RARITY_COLOR[item["rarity"]])
        var idx: int = i
        b.pressed.connect(func() -> void:
            selected_index = idx
            if game:
                game.equip_from_inventory(idx))
        b.mouse_entered.connect(func() -> void:
            var equipped: Dictionary = game.equipment.get(item["slot"], {})
            detail_label.text = Items.describe(item) + "\n\nEquipado agora:\n" + Items.describe(equipped))
        inv_grid.add_child(b)
    if inv.is_empty():
        inv_grid.add_child(_label("(mochila vazia)", 14))
