class_name Campaign
extends RefCounted
## Прогресс кампании: звёзды и лучшие дни. Лежит отдельно от сохранений партий.

const FILE := "user://campaign.json"
const VERSION := 1
const SKIP_AFTER := 3 # поражений до права пропустить уровень

static var file := FILE # тесты пишут в свой файл
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = {"version": VERSION, "stars": {}, "days": {}, "fails": {}, "skipped": {}}
		for path: String in [file, file + ".bak"]:
			var json := JSON.new()
			if FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK and _valid(json.data):
				_data.merge(json.data, true)
				break
	return _data


static func _valid(d: Variant) -> bool:
	if not d is Dictionary or not Simulation._num(d.get("version")) or int(d["version"]) > VERSION:
		return false
	for k in ["stars", "days", "fails", "skipped"]:
		if not d.get(k) is Dictionary or not d[k].values().all(Simulation._num):
			return false
	return true


## Не «reload»: так называется встроенный метод самого скрипта, и вызвался бы он.
static func forget() -> void:
	_data = {}


static func stars(id: int) -> int:
	return clampi(int(data()["stars"].get(str(id), 0)), 0, 3)


static func total() -> int:
	var n := 0
	for id in range(1, LevelDef.COUNT + 1):
		n += stars(id)
	return n


static func fails(id: int) -> int:
	return int(data()["fails"].get(str(id), 0))


static func skipped(id: int) -> bool:
	return data()["skipped"].has(str(id))


## Первый уровень главы открывает экзамен прошлой или все её уровни, кроме одного.
static func unlocked(id: int) -> bool:
	if id < 1 or id > LevelDef.COUNT:
		return false
	if id == 1:
		return true
	var ch: Dictionary = LevelDef.CHAPTERS[LevelDef.chapter_of(id)]
	if id != ch["from"]:
		return stars(id - 1) > 0 or skipped(id - 1)
	var prev: Dictionary = LevelDef.CHAPTERS[LevelDef.chapter_of(id) - 1]
	var done := 0
	for i in range(prev["from"], prev["to"] + 1):
		done += int(stars(i) > 0)
	return stars(prev["to"]) > 0 or done >= int(prev["to"]) - int(prev["from"])


## После трёх поражений можно пропустить один уровень на главу; экзамен пропустить нельзя.
static func can_skip(id: int) -> bool:
	if stars(id) > 0 or skipped(id) or LevelDef.is_exam(id) or fails(id) < SKIP_AFTER:
		return false
	var ch: Dictionary = LevelDef.CHAPTERS[LevelDef.chapter_of(id)]
	for i in range(ch["from"], ch["to"] + 1):
		if skipped(i):
			return false
	return true


static func skip(id: int) -> void:
	if can_skip(id):
		data()["skipped"][str(id)] = 1
		_write()


## Итог партии. Возвращает false, если записать не удалось.
static func record(sim: Simulation) -> bool:
	var id := str(sim.level["id"])
	if id == "0":
		return true
	var d := data()
	if sim.won:
		d["stars"][id] = maxi(stars(id.to_int()), LevelDef.stars(sim))
		var days := snappedf(sim.time / Catalog.DAY, 0.1)
		d["days"][id] = minf(days, float(d["days"].get(id, days)))
	else:
		d["fails"][id] = fails(id.to_int()) + 1
	return _write()


## Первый непройденный из открытых; если пройдено всё — последний.
static func next_level() -> int:
	for id in range(1, LevelDef.COUNT + 1):
		if unlocked(id) and stars(id) == 0 and not skipped(id):
			return id
	return LevelDef.COUNT


static func _write() -> bool:
	return SaveStore.write_text(file, JSON.stringify(data(), "\t"))
