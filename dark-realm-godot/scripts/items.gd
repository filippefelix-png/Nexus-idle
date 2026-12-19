extends RefCounted
## Geracao de itens, raridades, afixos e comparacao. Logica pura (testavel).

const SLOTS := ["arma", "escudo", "capacete", "armadura", "luvas", "botas", "cinto", "amuleto", "anel", "reliquia"]
const SLOT_LABEL := {
    "arma": "Arma principal", "escudo": "Escudo", "capacete": "Capacete",
    "armadura": "Armadura", "luvas": "Luvas", "botas": "Botas", "cinto": "Cinto",
    "amuleto": "Amuleto", "anel": "Anel", "reliquia": "Reliquia",
}
const RARITIES := ["comum", "incomum", "raro", "epico", "lendario"]
const RARITY_LABEL := {"comum": "Comum", "incomum": "Incomum", "raro": "Raro", "epico": "Epico", "lendario": "Lendario"}
const RARITY_COLOR := {
    "comum": Color(0.85, 0.85, 0.85), "incomum": Color(0.35, 0.95, 0.45),
    "raro": Color(0.35, 0.6, 1.0), "epico": Color(0.75, 0.4, 1.0),
    "lendario": Color(1.0, 0.62, 0.15),
}
# Taxas do Dark Realm web: Epico ~0.75%, Lendario ~0.07% por abate comum; chefe 2% lendario.
const DROP_TABLE := {"comum": 0.62, "incomum": 0.25, "raro": 0.1218, "epico": 0.0075, "lendario": 0.0007}
const BASE_NAMES := {
    "arma": ["Espada de Brasas", "Lamina do Eclipse", "Espada Runica", "Fio do Abismo"],
    "escudo": ["Escudo do Guardiao", "Broquel de Cinzas", "Muralha Menor"],
    "capacete": ["Elmo do Veu", "Capacete de Guerra", "Coroa de Ferro"],
    "armadura": ["Armadura de Placas", "Cota do Peregrino", "Peitoral Sombrio"],
    "luvas": ["Manoplas de Couro", "Luvas do Cacador"],
    "botas": ["Botas da Estrada", "Grevas de Ferro"],
    "cinto": ["Cinto de Couro", "Faixa do Devoto"],
    "amuleto": ["Amuleto de Cinzas", "Olho do Abismo"],
    "anel": ["Anel de Bronze", "Anel do Pacto"],
    "reliquia": ["Reliquia Quebrada", "Fragmento do Portal"],
}
const AFFIXES := ["do Fogo", "do Gelo", "da Furia", "do Guardiao", "do Vampiro", "da Tempestade", "do Sabio", "do Colosso"]

static func roll_rarity(rng: RandomNumberGenerator, source: String) -> String:
    var table := DROP_TABLE.duplicate()
    if source == "elite":
        table = {"comum": 0.30, "incomum": 0.38, "raro": 0.27, "epico": 0.045, "lendario": 0.005}
    elif source == "chefe":
        table = {"comum": 0.05, "incomum": 0.25, "raro": 0.50, "epico": 0.18, "lendario": 0.02}
    var roll := rng.randf()
    var acc := 0.0
    for r in RARITIES:
        acc += float(table[r])
        if roll <= acc:
            return r
    return "comum"

static func roll_item(rng: RandomNumberGenerator, level: int, source: String) -> Dictionary:
    var rarity := roll_rarity(rng, source)
    var slot: String = SLOTS[rng.randi_range(0, SLOTS.size() - 1)]
    return make_item(rng, level, slot, rarity)

static func make_item(rng: RandomNumberGenerator, level: int, slot: String, rarity: String) -> Dictionary:
    var tier := RARITIES.find(rarity)
    var mult := 1.0 + float(tier) * 0.55
    var base := 4.0 + float(level) * 1.6
    var stats := {"forca": 0, "agilidade": 0, "vitalidade": 0, "espirito": 0, "dano": 0, "defesa": 0, "critico": 0}
    if slot == "arma":
        stats["dano"] = int(base * 1.8 * mult * rng.randf_range(0.85, 1.2))
    elif slot in ["escudo", "armadura", "capacete"]:
        stats["defesa"] = int(base * 1.1 * mult * rng.randf_range(0.85, 1.2))
    var keys := ["forca", "agilidade", "vitalidade", "espirito"]
    var affix_count: int = tier
    var affixes: Array = []
    for i in affix_count:
        var k: String = keys[rng.randi_range(0, keys.size() - 1)]
        stats[k] = int(stats[k]) + int((2.0 + float(level) * 0.5) * mult * rng.randf_range(0.7, 1.3))
        var a: String = AFFIXES[rng.randi_range(0, AFFIXES.size() - 1)]
        if not affixes.has(a):
            affixes.append(a)
    if tier >= 2:
        stats["critico"] = rng.randi_range(1, 3 + tier * 2)
    var names: Array = BASE_NAMES[slot]
    var item_name: String = names[rng.randi_range(0, names.size() - 1)]
    if affixes.size() > 0:
        item_name += " " + String(affixes[0])
    var item := {
        "id": str(Time.get_unix_time_from_system()) + "_" + str(rng.randi_range(100000, 999999)),
        "name": item_name, "slot": slot, "rarity": rarity, "level": level,
        "stats": stats, "affixes": affixes,
    }
    item["power"] = item_power(item)
    return item

static func item_power(item: Dictionary) -> int:
    var s: Dictionary = item.get("stats", {})
    var p := 0.0
    p += float(s.get("dano", 0)) * 2.2
    p += float(s.get("defesa", 0)) * 1.6
    p += float(s.get("forca", 0) + s.get("agilidade", 0) + s.get("vitalidade", 0) + s.get("espirito", 0)) * 1.4
    p += float(s.get("critico", 0)) * 2.0
    return int(round(p))

static func is_upgrade(candidate: Dictionary, equipped: Dictionary) -> bool:
    if equipped.is_empty():
        return true
    return int(candidate.get("power", 0)) > int(equipped.get("power", 0))

static func describe(item: Dictionary) -> String:
    if item.is_empty():
        return "(vazio)"
    var lines: Array = []
    lines.append(String(item["name"]))
    lines.append("%s - %s - Poder %d" % [RARITY_LABEL[item["rarity"]], SLOT_LABEL[item["slot"]], int(item["power"])])
    var s: Dictionary = item["stats"]
    var labels := {"dano": "Dano", "defesa": "Defesa", "forca": "Forca", "agilidade": "Agilidade", "vitalidade": "Vitalidade", "espirito": "Espirito", "critico": "Critico %"}
    for k in labels.keys():
        if int(s.get(k, 0)) != 0:
            lines.append("+%d %s" % [int(s[k]), labels[k]])
    var out := ""
    for line in lines:
        out += ("" if out == "" else "\n") + String(line)
    return out
