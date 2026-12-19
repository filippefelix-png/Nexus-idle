extends SceneTree
## Testes automatizados de logica (sem cena). Rodar:
##   godot --headless --path . --script res://tests/test_runner.gd
## Sai com codigo 0 se tudo passar, 1 se algo falhar.

const Items := preload("res://scripts/items.gd")
const Prog := preload("res://scripts/progression.gd")
const SaveSys := preload("res://scripts/save_system.gd")

var failures := 0
var total := 0

func check(name: String, cond: bool) -> void:
    total += 1
    if cond:
        print("PASS ", name)
    else:
        failures += 1
        printerr("FAIL ", name)

func _init() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 42
    # Curva de XP crescente
    check("xp crescente", Prog.xp_needed(2) > Prog.xp_needed(1) and Prog.xp_needed(10) > Prog.xp_needed(5))
    check("xp nivel 1 = 80", Prog.xp_needed(1) == 80)
    # Atributos derivados sobem com equipamento
    var attrs := {"forca": 5, "agilidade": 5, "vitalidade": 5, "espirito": 5}
    var sem := Prog.derived(1, attrs, {})
    var arma := Items.make_item(rng, 5, "arma", "raro")
    var com := Prog.derived(1, attrs, {"arma": arma})
    check("equipamento aumenta dano", int(com["dano"]) > int(sem["dano"]))
    check("vida/mana positivas", int(sem["max_hp"]) > 0 and int(sem["max_mana"]) > 0)
    # Itens: slots/raridades validos e poder coerente
    var ok_items := true
    for i in 200:
        var item := Items.roll_item(rng, 6, "comum")
        if not Items.SLOTS.has(item["slot"]) or not Items.RARITIES.has(item["rarity"]):
            ok_items = false
        if int(item["power"]) != Items.item_power(item):
            ok_items = false
    check("200 itens validos", ok_items)
    # Taxas: lendario comum bem raro; chefe bem mais generoso
    var lend_comum := 0
    var lend_chefe := 0
    var n := 20000
    for i in n:
        if Items.roll_rarity(rng, "comum") == "lendario":
            lend_comum += 1
        if Items.roll_rarity(rng, "chefe") == "lendario":
            lend_chefe += 1
    check("lendario comum < 0.5%% (%d/%d)" % [lend_comum, n], float(lend_comum) / n < 0.005)
    check("lendario chefe ~2%% (%d/%d)" % [lend_chefe, n], float(lend_chefe) / n > 0.008 and float(lend_chefe) / n < 0.04)
    # Upgrade
    var fraco := Items.make_item(rng, 1, "arma", "comum")
    var forte := Items.make_item(rng, 12, "arma", "epico")
    check("upgrade detectado", Items.is_upgrade(forte, fraco) and Items.is_upgrade(fraco, {}))
    # Inimigos escalam
    var e1 := Prog.enemy_stats("esqueleto", 1)
    var e8 := Prog.enemy_stats("esqueleto", 8)
    check("inimigo escala com nivel", int(e8["hp"]) > int(e1["hp"]) and int(e8["xp"]) > int(e1["xp"]))
    var boss := Prog.enemy_stats("guardiao", 7)
    check("chefe muito mais forte", int(boss["hp"]) > int(e8["hp"]) * 3)
    # Save roundtrip + offline
    var path := "user://dark_realm_test_save.json"
    check("salvar", SaveSys.save_game({"level": 7, "gold": 123}, path))
    var loaded := SaveSys.load_game(path)
    check("carregar", int(loaded.get("level", 0)) == 7 and int(loaded.get("gold", 0)) == 123)
    SaveSys.delete_save(path)
    check("offline curto = nada", SaveSys.offline_gains(1000, 1100, 5).is_empty())
    var gains := SaveSys.offline_gains(0, 100 * 3600, 5)
    check("offline teto 8h", int(gains.get("segundos", 0)) == 8 * 3600 and int(gains.get("xp", 0)) > 0)
    print("RESULTADO: %d/%d testes passaram" % [total - failures, total])
    quit(1 if failures > 0 else 0)
