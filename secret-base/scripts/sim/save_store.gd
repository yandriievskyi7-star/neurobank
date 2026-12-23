class_name SaveStore
extends RefCounted
## Локальные сохранения: user://saves/*.json. Новый файл сначала проверяется, прежний остаётся как .bak.

const DIR := "user://saves"
const SLOTS: Array[String] = ["deep", "auto", "quick", "slot1", "slot2", "slot3"]

## Почему последнее чтение не удалось: "" / "empty" / "broken" / "newer".
static var error := ""
## Сколько секунд прошло с записи, которую прочли последней.
static var away := 0.0


static func path(slot: String) -> String:
	return "%s/%s.json" % [DIR, slot]


static func save(slot: String, sim: Simulation) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var data := sim.to_dict()
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)
	data["unix"] = Time.get_unix_time_from_system()
	# full_precision: иначе состояние после загрузки чуть разойдётся с исходным.
	return write_text(path(slot), JSON.stringify(data, "\t", true, true))


## Запись, после которой на диске всегда есть целый файл: новый или прежний.
static func write_text(file: String, text: String) -> bool:
	var tmp := file + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	# Полный диск обрезает файл молча, поэтому читаем обратно.
	if not ok or FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return false
	var bak := file + ".bak"
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(bak)
		if DirAccess.rename_absolute(file, bak) != OK:
			return false
	if DirAccess.rename_absolute(tmp, file) == OK:
		return true
	DirAccess.rename_absolute(bak, file)
	return false


static func load_slot(slot: String) -> Simulation:
	var d := read(slot)
	away = maxf(0.0, Time.get_unix_time_from_system() - float(d["unix"])) if d.get("unix") is float else 0.0
	return Simulation.from_dict(d) if not d.is_empty() else null


## Краткие сведения для меню; пустой словарь — загрузить нечего, причина в error.
static func info(slot: String) -> Dictionary:
	var d := read(slot)
	if d.is_empty():
		return {}
	return {"level": int(d["level"]), "time": float(d["time"]), "saved_at": str(d.get("saved_at", "")), "suspicion": float(d["intel"]["suspicion"]), "over": d["over"]}


static func read(slot: String) -> Dictionary:
	var d := _parse(path(slot))
	if d.is_empty() and error in ["broken", "empty"] and FileAccess.file_exists(path(slot) + ".bak"):
		var why := error
		d = _parse(path(slot) + ".bak")
		if d.is_empty():
			error = why
	return d


static func _parse(file: String) -> Dictionary:
	error = "empty"
	if not FileAccess.file_exists(file):
		return {}
	error = "broken"
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not (d.get("version") is float or d.get("version") is int):
		return {}
	if int(d["version"]) > Simulation.VERSION:
		error = "newer"
		return {}
	d = _migrate(d)
	var why := Simulation.validate(d)
	if why != "":
		push_warning("Сохранение %s: %s" % [file, why])
		return {}
	error = ""
	return d


## Перенос старых версий по одной ступени.
static func _migrate(d: Dictionary) -> Dictionary:
	# Версия 1: только свободная игра, итогов партии ещё не считали.
	if int(d["version"]) < 2:
		var sus: Variant = d["intel"].get("suspicion", 0.0) if d.get("intel") is Dictionary else 0.0
		d["level"] = 0
		d["rules"] = {}
		d["stats"] = {"peak": sus, "pile": 0.0, "quiet": 0.0, "dummies": 0, "tarps": 0, "lawyers": int(d.get("lawyer_n", 0)), "checks": 0, "seen": {}}
	# Журнал хранит ключи перевода: раньше суммы были в рублях.
	if d.get("log") is Array:
		for e in d["log"]:
			if e is Dictionary and e.get("text") is String:
				e["text"] = (e["text"] as String).replace("тыс. ₽", "тыс. $")
	return d
