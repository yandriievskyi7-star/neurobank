class_name SaveStore
extends RefCounted
## Локальные сохранения: user://saves/*.json. Запись через временный файл, чтобы сбой не портил слот.

const DIR := "user://saves"
const SLOTS: Array[String] = ["auto", "slot1", "slot2", "slot3"]


static func path(slot: String) -> String:
	return "%s/%s.json" % [DIR, slot]


static func save(slot: String, sim: Simulation) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var data := sim.to_dict()
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var tmp := path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	# full_precision: иначе состояние после загрузки чуть разойдётся с исходным.
	f.store_string(JSON.stringify(data, "\t", true, true))
	f.close()
	return DirAccess.rename_absolute(tmp, path(slot)) == OK


static func load_slot(slot: String) -> Simulation:
	var d := _read(slot)
	return Simulation.from_dict(d) if not d.is_empty() else null


## Краткие сведения для меню; пустой словарь — слот пуст или повреждён.
static func info(slot: String) -> Dictionary:
	var d := _read(slot)
	if d.is_empty():
		return {}
	return {"time": float(d["time"]), "saved_at": d.get("saved_at", ""), "suspicion": float(d["intel"]["suspicion"]), "over": d["over"]}


static func _read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path(slot))) != OK or not json.data is Dictionary:
		push_warning("Сохранение %s повреждено" % slot)
		return {}
	var d: Dictionary = json.data
	if int(d.get("version", 0)) != Simulation.VERSION or not d.has_all(["time", "levels", "builds", "intel", "economy", "traffic"]):
		push_warning("Сохранение %s другой версии" % slot)
		return {}
	return d
