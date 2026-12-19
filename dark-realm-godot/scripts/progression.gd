extends RefCounted
## Formulas centrais de progressao. Logica pura (testavel).

static func xp_needed(level: int) -> int:
    return int(round(80.0 * pow(float(max(level, 1)), 1.45)))

static func derived(level: int, attrs: Dictionary, equipment: Dictionary) -> Dictionary:
    var bonus := {"forca": 0, "agilidade": 0, "vitalidade": 0, "espirito": 0, "dano": 0, "defesa": 0, "critico": 0}
    for slot in equipment.keys():
        var item: Dictionary = equipment[slot]
        if item.is_empty():
            continue
        var s: Dictionary = item.get("stats", {})
        for k in bonus.keys():
            bonus[k] = int(bonus[k]) + int(s.get(k, 0))
    var forca := int(attrs.get("forca", 5)) + int(bonus["forca"])
    var agilidade := int(attrs.get("agilidade", 5)) + int(bonus["agilidade"])
    var vitalidade := int(attrs.get("vitalidade", 5)) + int(bonus["vitalidade"])
    var espirito := int(attrs.get("espirito", 5)) + int(bonus["espirito"])
    return {
        "forca": forca, "agilidade": agilidade, "vitalidade": vitalidade, "espirito": espirito,
        "max_hp": 100 + level * 14 + vitalidade * 9,
        "max_mana": 50 + level * 5 + espirito * 6,
        "dano": 8 + level * 2 + forca * 2 + int(bonus["dano"]),
        "defesa": 2 + level + int(bonus["defesa"]) + int(vitalidade * 0.4),
        "critico": clampf(5.0 + float(agilidade) * 0.25 + float(bonus["critico"]), 0.0, 75.0),
        "velocidade": 5.2 + minf(float(agilidade) * 0.02, 1.4),
        "regen_mana": 2.0 + float(espirito) * 0.12,
    }

static func enemy_stats(kind: String, level: int) -> Dictionary:
    var table := {
        "esqueleto": {"nome": "Esqueleto", "hp": 42, "dano": 7, "xp": 16, "ouro": 6, "vel": 2.6, "alcance": 1.7},
        "lobo": {"nome": "Lobo das Cinzas", "hp": 34, "dano": 9, "xp": 18, "ouro": 4, "vel": 4.2, "alcance": 1.5},
        "cultista": {"nome": "Cultista", "hp": 38, "dano": 11, "xp": 22, "ouro": 11, "vel": 2.8, "alcance": 6.5},
        "arqueiro": {"nome": "Arqueiro Esqueleto", "hp": 32, "dano": 10, "xp": 24, "ouro": 9, "vel": 3.2, "alcance": 9.0},
        "xama": {"nome": "Xama do Veu", "hp": 46, "dano": 8, "xp": 34, "ouro": 18, "vel": 2.7, "alcance": 7.0},
        "brutamontes": {"nome": "Brutamontes", "hp": 130, "dano": 18, "xp": 48, "ouro": 26, "vel": 2.4, "alcance": 2.1},
        "guardiao": {"nome": "Guardiao de Pedra", "hp": 720, "dano": 30, "xp": 320, "ouro": 260, "vel": 2.1, "alcance": 2.8},
    }
    var b: Dictionary = table.get(kind, table["esqueleto"]).duplicate()
    var scale := 1.0 + float(max(level - 1, 0)) * 0.22
    b["hp"] = int(float(b["hp"]) * scale)
    b["dano"] = int(float(b["dano"]) * (1.0 + float(max(level - 1, 0)) * 0.14))
    b["xp"] = int(float(b["xp"]) * scale)
    b["ouro"] = int(float(b["ouro"]) * scale)
    b["kind"] = kind
    b["level"] = level
    return b
