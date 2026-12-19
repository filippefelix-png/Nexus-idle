extends RefCounted
## Save local JSON + ganho offline (50%, teto 8h, minimo 5min). Sem servidor:
## autenticacao/mercado global exigem backend real (ver docs/ONLINE.md).

const SAVE_PATH := "user://dark_realm_save.json"

static func save_game(data: Dictionary, path: String = SAVE_PATH) -> bool:
    var copy := data.duplicate(true)
    copy["saved_at"] = int(Time.get_unix_time_from_system())
    copy["version"] = 1
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(copy))
    f.close()
    return true

static func load_game(path: String = SAVE_PATH) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return {}
    var parsed = JSON.parse_string(f.get_as_text())
    f.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return {}
    return parsed

static func offline_gains(saved_at: int, now: int, level: int) -> Dictionary:
    var elapsed := now - saved_at
    if elapsed < 300:
        return {}
    var capped := mini(elapsed, 8 * 3600)
    var minutes := float(capped) / 60.0
    return {
        "segundos": capped,
        "xp": int(minutes * (6.0 + float(level) * 2.0) * 0.5),
        "ouro": int(minutes * (4.0 + float(level)) * 0.5),
    }

static func delete_save(path: String = SAVE_PATH) -> void:
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)
