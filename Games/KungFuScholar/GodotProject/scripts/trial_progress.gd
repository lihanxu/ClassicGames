extends RefCounted

# Only stage names and authored IDs cross the scene boundary. Never save node paths.
const VERSION := 1
var file: String
var data := {"muted": false, "routes": {}}
var warning := ""
var locked := false
var _primary_ok := false

func open(tree: SceneTree):
    var automated := DisplayServer.get_name() == "headless" or tree.root.has_node("KFSAuto")
    if automated and not tree.has_meta("test_profile"):
        var temporary := "user://test_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]
        tree.set_meta("test_profile", temporary)
        tree.root.tree_exiting.connect(_clean_test.bind(temporary), CONNECT_ONE_SHOT)
    read(tree.get_meta("test_profile") if automated else "user://scholar.json")

static func _clean_test(temporary: String):
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(temporary + suffix):
            DirAccess.remove_absolute(temporary + suffix)

func read(path: String):
    file = path
    # A crash between the two renames can leave a complete, newer temp file.
    for candidate in [file, file + ".tmp", file + ".bak"]:
        if not FileAccess.file_exists(candidate):
            continue
        var loaded := _decode(candidate)
        if locked:
            warning = "存档版本不同，本次游玩不覆盖原存档"
            return
        if not loaded.is_empty():
            data = loaded
            _primary_ok = candidate == file
            if not _primary_ok:
                warning = "已从上一次备份恢复"
            return
        if candidate != file + ".tmp":
            warning = "存档无法读取，本次游玩不覆盖原存档"
    locked = not warning.is_empty()

func _decode(path: String) -> Dictionary:
    var parser := JSON.new()
    if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
        return {}
    var envelope: Dictionary = parser.data
    if envelope.has("version") and envelope.version != VERSION:
        locked = true
        return {}
    var body = envelope.get("payload")
    if not body is String or body.sha256_text() != envelope.get("digest") or not envelope.has("version"):
        return {}
    if parser.parse(body) != OK or not parser.data is Dictionary:
        return {}
    var value: Dictionary = parser.data
    if not value.get("muted") is bool or not value.get("routes") is Dictionary:
        return {}
    if not value.get("music", true) is bool or not value.get("wind", true) is bool:
        return {}
    if value.has("river") and not _valid_river(value.river):
        return {}
    for entry in value.routes.values():
        if not entry is Dictionary or not entry.get("run") is Dictionary or not entry.get("poems") is Array:
            return {}
        if not entry.get("paper") is bool or not entry.get("best") is float or not entry.get("medals") is float:
            return {}
        if entry.medals < 0 or entry.medals > 3 or entry.best < 0:
            return {}
        if entry.has("leaves") and not _counter(entry.leaves, 3):
            return {}
        if entry.has("mountain_version") and not _counter(entry.mountain_version,2):
            return {}
        if entry.has("previous_best") and (not entry.previous_best is float or not is_finite(entry.previous_best) or entry.previous_best < 0):
            return {}
        for title in entry.poems:
            if not title is String:
                return {}
        var run: Dictionary = entry.run
        if run.is_empty():
            continue
        if not run.get("seals") is Array or not run.get("paper") is bool or not run.get("charged") is bool:
            return {}
        if run.has("legacy") and not run.legacy is bool:
            return {}
        if run.has("lamps") and not _counter(run.lamps, 4):
            return {}
        if run.has("leaves") and not _counter(run.leaves, 3):
            return {}
        for found in run.seals:
            if not found is bool:
                return {}
        for key in ["stage", "route", "poem"]:
            if not run.get(key) is String:
                return {}
        for key in ["time", "health", "hurt", "attempts"]:
            if not run.get(key) is float or run[key] < 0 or not is_finite(run[key]):
                return {}
    return value

static func _valid_river(state: Variant) -> bool:
    if not state is Dictionary:
        return false
    if not _counter(state.get("medals"),3) or not state.get("best") is float or not is_finite(state.best) or state.best < 0:
        return false
    if state.has("album") and not _counter(state.album,15):
        return false
    if not state.has("zone"):
        return true
    for key in ["zone","arts","pages","paper","hits","falls","flag","dew","chain","hearts"]:
        if not _counter(state.get(key), 999999):
            return false
    if state.zone > 6 or state.arts > 3 or state.paper > 7 or state.dew > 7 or state.hearts < 1 or state.hearts > 5:
        return false
    var map := preload("res://scripts/river_map.gd").room(int(state.zone))
    if state.flag > map.get("flags",[]).size() or (state.zone >= 4 and state.arts != 3):
        return false
    if not state.get("taken") is Array or state.taken.size() > 150:
        return false
    for key in state.taken:
        if not key is String or key.length() > 15:
            return false
    return state.get("elapsed") is float and is_finite(state.elapsed) and state.elapsed >= 0

static func _counter(value: Variant, limit: int) -> bool:
    return value is float and value >= 0 and value <= limit and value == floor(value)

func route(id: StringName) -> Dictionary:
    var key := str(id)
    if not data.routes.has(key):
        data.routes[key] = {"best": 0, "medals": 0, "paper": false, "poems": [], "run": {}}
    return data.routes[key]

func save() -> bool:
    if locked:
        return false
    var body := JSON.stringify(data)
    var temp := file + ".tmp"
    var handle := FileAccess.open(temp, FileAccess.WRITE)
    if not handle:
        return false
    handle.store_string(JSON.stringify({"version": VERSION, "payload": body, "digest": body.sha256_text()}))
    handle.close()
    if _decode(temp).is_empty():
        return false
    var dir := DirAccess.open(file.get_base_dir())
    if _primary_ok:
        if dir.rename(file.get_file(), file.get_file() + ".bak") != OK:
            return false
        _primary_ok = false
    if dir.rename(temp.get_file(), file.get_file()) != OK:
        return false
    _primary_ok = true
    return true
