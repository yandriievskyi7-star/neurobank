class_name LevelDef
extends RefCounted
## Уровень кампании — данные из data/levels/NN.json. Чего в файле нет, берётся из свободной игры (id 0).

const COUNT := 12 # сколько уровней готово
const CHAPTERS := [
	{"name": "Гора", "from": 1, "to": 6, "biome": "mountain"},
	{"name": "Лес", "from": 7, "to": 12, "biome": "forest"},
	{"name": "Река", "from": 13, "to": 18, "biome": "river"},
	{"name": "Болото", "from": 19, "to": 23, "biome": "swamp"},
	{"name": "Побережье", "from": 24, "to": 29, "biome": "coast"},
	{"name": "Пустыня", "from": 30, "to": 34, "biome": "desert"},
	{"name": "Город", "from": 35, "to": 40, "biome": "city"},
	{"name": "Арктика", "from": 41, "to": 45, "biome": "arctic"},
	{"name": "Вулкан", "from": 46, "to": 49, "biome": "volcano"},
	{"name": "Финал", "from": 50, "to": 50, "biome": "mountain"},
]
const DEFAULTS := {
	"id": 0, "chapter": 0, "biome": "mountain", "rules": "", "params": {}, "profile": "normal",
	"name": "Свободная игра", "brief": "", "seed": 30, "shape": {},
	"bal": {}, # поверх профиля сложности
	"start_levels": {}, "start_suspicion": 5.0,
	"items": [], # пусто — все объекты Catalog.ORDER
	"max_levels": {}, # 0 — объекта на уровне нет
	"need": {}, # пусто — по одному уровню каждого из Catalog.REQUIRED
	"evidence": [], # какие улики показывать; пусто — все
	"actions": ["quiet", "dummy", "tarp", "lawyer", "plane"],
	"pool": ["satellite", "drone", "inspection"], "final": [],
	"snow": true, # false — снега нет, {"on": с, "off": с} — метель по расписанию
	"ev_k": {}, # множитель улики: фон и вес в проверках
	"stars": [], "hints": [],
	"endless": false, # победы нет: партия идёт, пока игроку интересно
}
const DEEP := -1 # «Глубина»: длинная игра на одной базе
## Условие звезды: слова для игрока. Число подставляется, «min» — не меньше, иначе не больше.
const STAT_TEXT := {
	"peak": "Подозрение ни разу не выше %d%%",
	"end": "Подозрение в конце не выше %d%%",
	"pile": "Отвал не больше %d т",
	"dummies": "Пустых фур не больше %d раз",
	"tarps": "Брезент не больше %d раз",
	"canopy": "Полог в конце не ниже %d%%",
	"nursery": "Без питомника",
	"reroutes": "Перекладок тропы не больше %d",
	"fires": "Без пожаров",
	"firebreaks": "Просек не больше %d",
}
const SEEN_TEXT := "%s: на проверках не выше %d%%"

static var _cache := {}


static func by_id(id: int) -> Dictionary:
	if not _cache.has(id):
		if id < DEEP:
			return {}
		var d := DEFAULTS.duplicate(true)
		if id == DEEP:
			d.merge({"id": id, "rules": "deep", "name": "Глубина", "endless": true, "profile": "easy", "bal": {"start_money": 160.0, "passive": 0.45, "first": 260.0},
				"items": ["sto", "crusher", "tunnel", "camo", "garage", "exchanger", "snowplow", "logistics", "runway"]}, true)
			_cache[id] = d
			return d
		if id > 0:
			var file := "res://data/levels/%02d.json" % id
			if not ResourceLoader.exists(file):
				return {}
			d.merge((load(file) as JSON).data, true)
			d["id"] = id
			d["chapter"] = chapter_of(id) + 1
		if d["items"].is_empty():
			d["items"] = Catalog.ORDER.filter(func(i: String) -> bool: return d["max_levels"].get(i, 1) > 0)
		if d["need"].is_empty():
			for i in Catalog.REQUIRED:
				d["need"][i] = 1
		_cache[id] = d
	return _cache[id]


static func chapter_of(id: int) -> int:
	for i in CHAPTERS.size():
		if id >= CHAPTERS[i]["from"] and id <= CHAPTERS[i]["to"]:
			return i
	return -1


static func is_exam(id: int) -> bool:
	return id > 0 and CHAPTERS[chapter_of(id)]["to"] == id


## Слова условия звезды на текущем языке.
static func star_text(cond: Dictionary) -> String:
	var stat: String = cond["stat"]
	var n := int(cond.get("max", cond.get("min", 0)))
	if stat.begins_with("seen."):
		return Loc.t(SEEN_TEXT) % [Loc.t(Intel.INFO[stat.trim_prefix("seen.")]["name"]), n]
	var text := Loc.t(STAT_TEXT[stat])
	return text % n if "%d" in text else text


static func star_ok(sim: Simulation, cond: Dictionary) -> bool:
	var v := sim.stat(cond["stat"])
	return v >= float(cond["min"]) - 0.5 if cond.has("min") else v <= float(cond["max"]) + 0.5


## Звёзды за победу: одна всегда, вторая и третья по условиям; третья требует и второй.
static func stars(sim: Simulation) -> int:
	if not sim.won:
		return 0
	var n := 1
	for list: Array in sim.level["stars"]:
		if not list.all(func(c: Dictionary) -> bool: return star_ok(sim, c)):
			break
		n += 1
	return n


## Подсказка, до которой игрок ещё не дошёл; пустая строка — подсказывать нечего.
static func hint(sim: Simulation) -> String:
	for h: Dictionary in sim.level["hints"]:
		if not _hint_done(sim, h["until"]):
			return h["text"]
	return ""


static func _hint_done(sim: Simulation, until: Dictionary) -> bool:
	for k: String in until:
		var v: Variant = until[k]
		match k:
			"started":
				if sim.level_of(v) == 0 and not sim.is_building(v):
					return false
			"built":
				if sim.level_of(v) == 0:
					return false
			"day":
				if sim.time < float(v) * Catalog.DAY:
					return false
			"final":
				if not sim.intel.final_audit:
					return false
			"checks":
				if sim.stats["checks"] < int(v):
					return false
			_:
				if sim.stat(k) < float(v):
					return false
	return true
