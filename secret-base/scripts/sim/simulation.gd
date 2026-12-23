class_name Simulation
extends RefCounted
## Ядро игры без ссылок на сцену: фиксированный шаг, сериализуется в JSON.

signal logged(entry: Dictionary)
signal build_started(id: String)
signal build_finished(id: String)
signal truck_moved(kind: String) # in / out / dummy
signal plane_called
signal accident
signal intel_changed
signal finished(win: bool)

const STEP := 0.1
const VERSION := 2 # 2: уровень кампании, правила места, итоги партии

const DUMMY_COST := 12.0
const TARP_COST := 8.0
const TARP_TIME := 45.0
const RUNWAY_TIME := 24.0
const RUNWAY_COOLDOWN := 75.0
const LAWYER_DROP := 8.0
const LAWYER_COOLDOWN := 60.0

var level: Dictionary # данные уровня, см. LevelDef; id 0 — свободная игра
var rules: Rules
var bal: Dictionary
var stats := {"peak": 0.0, "pile": 0.0, "quiet": 0.0, "dummies": 0, "tarps": 0, "lawyers": 0, "checks": 0, "seen": {}} # для звёзд
var rng := RandomNumberGenerator.new()
var time := 0.0
var levels := {}
var builds: Array = [] # {id, t, dur, rock, trucks, sent}
var economy := Economy.new()
var traffic := Traffic.new()
var intel := Intel.new()
var log: Array = []
var quiet := false
var snow := 0.0
var snowing := 0.0 # сколько ещё идёт снег, с
var next_snow := 200.0
var runway_time := 0.0
var runway_cd := 0.0
var dummy_cd := 0.0
var lawyer_cd := 0.0
var lawyer_n := 0
var landing_seen := false # за одну посадку наказывают один раз
var next_accident := 150.0
var over := false
var won := false
var _acc := 0.0


func _init(seed_value: int = 0, profile := "", level_id := 0) -> void:
	level = LevelDef.by_id(level_id)
	bal = Balance.profile(profile if profile != "" else level["profile"])
	for k: String in level["bal"]:
		bal[k] = float(level["bal"][k])
	rules = Rules.make(level["rules"])
	for k in rules.evidence():
		intel.keys.append(k)
		intel.evidence[k] = 0.0
	intel.suspicion = level["start_suspicion"]
	economy.money = bal["start_money"]
	intel.next_event = bal["first"]
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	for id in level["items"]:
		levels[id] = int(level["start_levels"].get(id, 0))
	if level["snow"] is Dictionary: # на перевале зима с первой секунды
		snow = 1.0
		next_snow = float(level["snow"]["off"])
	rules.setup(self)
	if not level["endless"]:
		log_event("info", "Проходка штольни закончена. Начните с легального дохода и маскировки входа")


## Продвинуть симуляцию на dt секунд игрового времени.
func advance(dt: float) -> void:
	_acc += dt
	while _acc >= STEP and not over:
		_acc -= STEP
		_tick(STEP)


func _tick(dt: float) -> void:
	time += dt
	runway_cd = maxf(0.0, runway_cd - dt)
	dummy_cd = maxf(0.0, dummy_cd - dt)
	lawyer_cd = maxf(0.0, lawyer_cd - dt)
	runway_time = maxf(0.0, runway_time - dt)
	_step_weather(dt)
	_step_builds(dt)
	economy.step(self, dt)
	traffic.step(self, dt)
	rules.step(self, dt)
	intel.step(self, dt)
	if runway_time > 0.0 and not landing_seen and intel.watched():
		landing_seen = true
		intel.bump(self, "landing", 18.0, "Посадку на трассу засняли во время проверки")
	_step_accident(dt)
	stats["peak"] = maxf(stats["peak"], intel.suspicion)
	stats["pile"] = maxf(stats["pile"], economy.pile)
	if quiet:
		stats["quiet"] += dt
	if not over and intel.suspicion >= 100.0:
		intel.suspicion = 100.0
		if not rules.caught(self):
			finish(false)
	elif not over and not intel.final_audit and goal():
		intel.begin_final(self)


func _step_weather(dt: float) -> void:
	if level["snow"] is Dictionary:
		# Перевал: снег лежит всегда, метель приходит по часам.
		snow = minf(1.0, snow + dt / 14.0)
		var was := snowing > 0.0
		var phase := fmod(time, float(level["snow"]["on"]) + float(level["snow"]["off"]))
		snowing = maxf(0.0, phase - float(level["snow"]["off"]))
		if snowing > 0.0:
			snowing = float(level["snow"]["on"]) + float(level["snow"]["off"]) - phase
			if not was:
				log_event("info", "Метель: колею заметает, самое время возить")
		next_snow = 0.0 if snowing > 0.0 else float(level["snow"]["off"]) - phase
		return
	if not level["snow"]:
		return
	if snowing > 0.0:
		snowing -= dt
		snow = minf(1.0, snow + dt / 14.0)
		if snowing <= 0.0:
			next_snow = rng.randf_range(150.0, 260.0)
	else:
		snow = maxf(0.0, snow - dt / 60.0)
		next_snow -= dt
		if next_snow <= 0.0:
			snowing = rng.randf_range(50.0, 85.0)
			log_event("info", "Пошёл снег: колея у скалы станет заметной")


func _step_builds(dt: float) -> void:
	var speed := build_speed()
	for b in builds.duplicate():
		if quiet and Catalog.item(b["id"])["hidden"]:
			continue
		var before: float = b["t"] / b["dur"]
		b["t"] = minf(b["dur"], b["t"] + dt * speed)
		var p: float = b["t"] / b["dur"]
		economy.pile += b["rock"] * (p - before)
		while int(b["sent"]) < int(b["trucks"]) and p * b["trucks"] >= int(b["sent"]) + 0.5:
			b["sent"] = int(b["sent"]) + 1
			traffic.hidden_in(self)
		if p >= 1.0:
			builds.erase(b)
			levels[b["id"]] += 1
			log_event("good", "Готово: %s, ур. %d", [Catalog.item(b["id"])["name"], levels[b["id"]]])
			build_finished.emit(b["id"])


func _step_accident(dt: float) -> void:
	var digging := false
	for b in builds:
		digging = digging or (Catalog.item(b["id"])["hidden"] and not quiet)
	if not digging:
		return
	next_accident -= dt
	if next_accident > 0.0:
		return
	next_accident = rng.randf_range(110.0, 200.0) * (2.0 if level_of("medbay") > 1 else 1.0)
	match level_of("medbay"):
		0:
			economy.money = maxf(0.0, economy.money - 10.0)
			intel.bump(self, "accident", 7.0, "Травма в забое: скорую видели у скалы")
			accident.emit()
		1:
			economy.money = maxf(0.0, economy.money - 5.0)
			log_event("info", "Травма в забое: медблок справился")
		_:
			log_event("info", "Мелкая травма: медблок справился")


func level_of(id: String) -> int:
	return levels[id] if levels.has(id) else rules.level(id)


func is_building(id: String) -> bool:
	return not build_of(id).is_empty()


func build_of(id: String) -> Dictionary:
	for b in builds:
		if b["id"] == id:
			return b
	return {}


func build_slots() -> int:
	return 2 + level_of("barracks")


func build_speed() -> float:
	var s := 1.0 + 0.1 * level_of("barracks") + 0.1 * level_of("canteen")
	if power_demand() > power_capacity():
		s *= 0.65
	return s


func power_demand() -> float:
	var total := 0.0
	for id in levels:
		total += Catalog.sum_field(id, levels[id], "power")
	return total + rules.power().x


func power_capacity() -> float:
	var own := rules.power().y
	return bal["grid_free"] + (own if own >= 0.0 else [0.0, 12.0, 26.0, 44.0][level_of("generator")])


func readiness() -> float:
	var n := 0
	var all := 0
	for id in level["need"]:
		all += int(level["need"][id])
		n += mini(level_of(id), int(level["need"][id]))
	return float(n) / maxi(all, 1)


## Построено всё нужное и выполнены условия места.
func goal() -> bool:
	if level["endless"]:
		return false
	return readiness() >= 1.0 and rules.conditions(self).all(func(c: Dictionary) -> bool: return c["ok"])


## Предел уровня объекта на этом уровне кампании.
func max_level(id: String) -> int:
	return mini(Catalog.max_level(id), int(level["max_levels"].get(id, 9)))


## Показатель партии для звёзд и подсказок.
func stat(key: String) -> float:
	if key.begins_with("seen."):
		return float(stats["seen"].get(key.trim_prefix("seen."), 0.0)) * 100.0
	match key:
		"end": return intel.suspicion
		"days": return time / Catalog.DAY
	return float(stats[key]) if stats.has(key) else rules.stat(self, key)


func can_use(action: String) -> bool:
	return action in level["actions"]


## Пустая строка — строить можно, иначе причина отказа.
func block_reason(id: String) -> String:
	if over:
		return "Игра окончена"
	if is_building(id):
		return "Уже строится"
	if level_of(id) >= max_level(id):
		return "Максимальный уровень"
	for r in Catalog.item(id)["requires"]:
		if level_of(r) == 0:
			return "Сначала: %s" % Catalog.item(r)["name"]
	if builds.size() >= build_slots():
		return "Все бригады заняты (%d)" % build_slots()
	if economy.money < cost_of(id, level_of(id) + 1):
		return "Не хватает денег"
	return ""


## Цена уровня с учётом множителя партии.
func cost_of(id: String, lvl: int) -> float:
	return roundf(float(Catalog.level(id, lvl)["cost"]) * bal["cost"])


func start_build(id: String) -> bool:
	if block_reason(id) != "":
		return false
	var lv := Catalog.level(id, level_of(id) + 1)
	economy.money -= cost_of(id, level_of(id) + 1)
	builds.append({
		"id": id, "t": 0.0, "dur": float(lv["time"]), "rock": float(lv["rock"]),
		"trucks": int(lv["trucks"]), "sent": 0,
	})
	log_event("info", "Стройка: %s, ур. %d", [Catalog.item(id)["name"], level_of(id) + 1])
	build_started.emit(id)
	return true


func set_quiet(on: bool) -> void:
	if quiet == on or over:
		return
	quiet = on
	log_event("info", "Режим тишины: проходка и подъёмник остановлены" if on else "Режим тишины снят")


func can_dummy() -> bool:
	return not over and can_use("dummy") and dummy_cd <= 0.0 and economy.money >= DUMMY_COST and traffic.imbalance() > 0.5


func send_dummies() -> bool:
	if not can_dummy():
		return false
	economy.money -= DUMMY_COST
	dummy_cd = 12.0
	stats["dummies"] += 1
	traffic.add_out(3)
	log_event("info", "Три пустые фуры выехали мимо поста")
	truck_moved.emit("dummy")
	return true


func lawyer_cost() -> float:
	return roundf(bal["law_cost"] * pow(bal["law_growth"], lawyer_n))


func can_lawyer() -> bool:
	return not over and can_use("lawyer") and lawyer_cd <= 0.0 and not intel.watched() and intel.suspicion >= 1.0 and economy.money >= lawyer_cost()


## Деньги в обмен на спокойствие: каждый следующий раз дороже.
func hire_lawyer() -> bool:
	if not can_lawyer():
		return false
	economy.money -= lawyer_cost()
	lawyer_n += 1
	stats["lawyers"] += 1
	lawyer_cd = LAWYER_COOLDOWN
	intel.suspicion = maxf(0.0, intel.suspicion - LAWYER_DROP)
	log_event("good", "Юрист снял часть вопросов (−%d%%)", [int(LAWYER_DROP)])
	return true


func can_tarp() -> bool:
	return not over and can_use("tarp") and intel.tarp <= 0.0 and economy.money >= TARP_COST


func cover_spoil() -> bool:
	if not can_tarp():
		return false
	economy.money -= TARP_COST
	intel.tarp = TARP_TIME
	stats["tarps"] += 1
	log_event("info", "Отвалы накрыты брезентом на %d с", [int(TARP_TIME)])
	return true


func can_land() -> bool:
	return not over and level_of("runway") > 0 and runway_cd <= 0.0 and not quiet and not builds.is_empty()


## Борт садится на трассу: ускоряет стройки, но перекрывает шоссе.
func call_plane() -> bool:
	if not can_land():
		return false
	runway_cd = RUNWAY_COOLDOWN
	runway_time = RUNWAY_TIME
	landing_seen = false
	var share := 0.3 if level_of("hangar") < 2 else 0.45
	for b in builds:
		var add: float = minf(b["dur"] * share, b["dur"] - b["t"] - 0.2)
		if add > 0.0:
			economy.pile += b["rock"] * add / b["dur"]
			b["t"] += add
			b["sent"] = maxi(int(b["sent"]), int(floorf(b["trucks"] * b["t"] / b["dur"])))
	log_event("info", "Борт принят: стройки ускорены на %d%%", [int(share * 100)])
	plane_called.emit()
	return true


func finish(win: bool) -> void:
	if over:
		return
	over = true
	won = win
	finished.emit(win)


## Текст — шаблон, значения в args: так журнал читается на любом языке.
func log_event(kind: String, text: String, args: Array = []) -> void:
	var e := {"t": time, "kind": kind, "text": text, "args": args}
	log.append(e)
	if log.size() > 120:
		log.pop_front()
	logged.emit(e)


func clock_text() -> String:
	return stamp(time)


static func stamp(t: float) -> String:
	var day := int(t / Catalog.DAY) + 1
	var minutes := int(fmod(t, Catalog.DAY) / Catalog.DAY * 1440.0)
	return Loc.t("День %d, %02d:%02d") % [day, minutes / 60, minutes % 60]


func to_dict() -> Dictionary:
	return {
		"version": VERSION, "level": level["id"], "rules": rules.to_dict(), "stats": stats.duplicate(true), "rng_seed": str(rng.seed), "rng_state": str(rng.state), "time": time,
		"levels": levels.duplicate(), "builds": builds.duplicate(true), "log": log.duplicate(true),
		"quiet": quiet, "snow": snow, "snowing": snowing, "next_snow": next_snow,
		"runway_time": runway_time, "runway_cd": runway_cd, "dummy_cd": dummy_cd, "lawyer_cd": lawyer_cd, "lawyer_n": lawyer_n, "landing_seen": landing_seen,
		"next_accident": next_accident, "over": over, "won": won,
		"economy": economy.to_dict(), "traffic": traffic.to_dict(), "intel": intel.to_dict(),
	}


## Пустая строка — файл целый, иначе что именно не так.
static func validate(d: Dictionary) -> String:
	for k in ["time", "snow", "snowing", "next_snow", "runway_time", "runway_cd", "dummy_cd", "next_accident"]:
		if not _num(d.get(k)):
			return k
	if not _num(d.get("level")) or LevelDef.by_id(int(d["level"])).is_empty():
		return "level"
	for k in ["levels", "intel", "economy", "traffic", "rules", "stats"]:
		if not d.get(k) is Dictionary:
			return k
	for k in ["builds", "log"]:
		if not d.get(k) is Array:
			return k
	for k in ["quiet", "over", "won"]:
		if not d.get(k) is bool:
			return k
	if not d.has_all(["rng_seed", "rng_state"]):
		return "rng"
	for id in d["levels"]:
		if not _num(d["levels"][id]):
			return "levels.%s" % id
	for b in d["builds"]:
		if not b is Dictionary or not b.get("id") is String:
			return "builds"
		for k in ["t", "dur", "rock", "trucks", "sent"]:
			if not _num(b.get(k)):
				return "builds." + k
		if b["dur"] <= 0.0 or b["t"] < 0.0 or b["t"] > b["dur"]:
			return "builds.dur"
	for e in d["log"]:
		if not e is Dictionary or not _num(e.get("t")) or not e.get("kind") is String or not e.get("text") is String or not e.get("args", []) is Array:
			return "log"
	for k in ["peak", "pile", "quiet", "dummies", "tarps", "lawyers", "checks"]:
		if not _num(d["stats"].get(k)):
			return "stats." + k
	if not d["stats"].get("seen") is Dictionary or not d["stats"]["seen"].values().all(_num):
		return "stats.seen"
	var place := Rules.make(LevelDef.by_id(int(d["level"]))["rules"]).validate(d["rules"])
	if place != "":
		return "rules." + place
	for part: Array in [["intel", Intel.validate(d["intel"])], ["economy", Economy.validate(d["economy"])], ["traffic", Traffic.validate(d["traffic"])]]:
		if part[1] != "":
			return "%s.%s" % part
	return ""


static func _num(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v)


static func from_dict(d: Dictionary) -> Simulation:
	var s := Simulation.new(1, "", int(d["level"]))
	s.rules.from_dict(d["rules"])
	s.stats = d["stats"]
	s.rng.seed = str(d["rng_seed"]).to_int()
	s.rng.state = str(d["rng_state"]).to_int()
	s.time = float(d["time"])
	for id in d["levels"]:
		if s.levels.has(id):
			s.levels[id] = clampi(int(d["levels"][id]), 0, s.max_level(id))
	s.builds = d["builds"].filter(func(b: Dictionary) -> bool: return s.levels.has(b["id"]))
	s.log = d["log"]
	s.quiet = d["quiet"]
	s.snow = float(d["snow"])
	s.snowing = float(d["snowing"])
	s.next_snow = float(d["next_snow"])
	s.runway_time = float(d["runway_time"])
	s.runway_cd = float(d["runway_cd"])
	s.dummy_cd = float(d["dummy_cd"])
	s.lawyer_cd = float(d.get("lawyer_cd", 0.0))
	s.lawyer_n = int(d.get("lawyer_n", 0))
	s.landing_seen = bool(d.get("landing_seen", false))
	s.next_accident = float(d["next_accident"])
	s.over = d["over"]
	s.won = d["won"]
	s.economy.from_dict(d["economy"])
	s.traffic.from_dict(d["traffic"])
	s.intel.from_dict(d["intel"])
	s.rules.loaded(s)
	return s
