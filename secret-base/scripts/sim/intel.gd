class_name Intel
extends RefCounted
## Разведка: улики, шкала подозрения, спутники, дроны, проверки.

const INFO := {
	"spoil": {"name": "Отвалы породы", "why": "Гора породы у скалы без понятного источника.", "fix": "Дробилка, официальный тоннель, брезент перед съёмкой."},
	"traffic": {"name": "Баланс транспорта", "why": "Въехало заметно больше машин, чем выехало.", "fix": "Пустые фуры наружу, гараж, склад, логистика."},
	"heat": {"name": "Тепло вентиляции", "why": "Тёплая струя и дым над пустой горой.", "fix": "Теплообменник, режим тишины перед пролётом."},
	"jam": {"name": "Пробки", "why": "Затор у скалы привлекает патрули.", "fix": "Тоннель, снегоуборщики, не сажать борт при проверке."},
	"entrance": {"name": "Вход в скале", "why": "Портал штольни виден с воздуха.", "fix": "Маскировка входа."},
	"tracks": {"name": "Следы на снегу", "why": "Колея ведёт прямо в скалу.", "fix": "Снегоуборочная техника, режим тишины."},
	"grid": {"name": "Скачки в сети", "why": "Пустая гора потребляет как завод.", "fix": "Генераторная."},
	"lift": {"name": "Подъёмник при проверке", "why": "Инспектор увидел, как фура уходит под пол.", "fix": "Режим тишины на время проверки, ложный пол."},
	"clearing": {"name": "Вырубка", "why": "Посреди леса растёт проплешина, а лесхоз о ней не знает.", "fix": "Остановить рубку, питомник, меньше строек наверху."},
	"fire": {"name": "Лесной пожар", "why": "На пожар съехались все, кто умеет фотографировать.", "fix": "Просека, холодная вентиляция."},
	"accident": {"name": "Скорая у скалы", "why": "Пострадавшего рабочего вывозили на виду у всех.", "fix": "Медблок."},
	"hum": {"name": "Гул под горой", "why": "Большая база слышна: буры, люди, машины.", "fix": "Радиоузел и охрана с людьми, режим тишины перед проверкой."},
	"landing": {"name": "Борт на трассе", "why": "Посадку на шоссе засняли.", "fix": "Принимать борт только без проверок."},
}
const EVIDENCE: Array[String] = ["spoil", "traffic", "heat", "jam", "entrance", "tracks", "grid"]

## Фоновый прирост подозрения при улике 100%, %/мин.
const PASSIVE := {"spoil": 9.0, "traffic": 8.0, "heat": 6.0, "jam": 3.0, "entrance": 2.1, "tracks": 5.0, "grid": 4.0, "clearing": 5.0, "hum": 9.0}

const EVENTS := {
	"satellite": {"name": "Спутниковая съёмка", "begin": "Спутниковая съёмка началась", "dur": 14.0, "clean": "Снимки чистые", "weights": {"spoil": 17.0, "heat": 14.0, "entrance": 4.9, "tracks": 9.0, "clearing": 16.0, "hum": 8.0}},
	"drone": {"name": "Облёт дроном", "begin": "Облёт дроном начался", "dur": 18.0, "clean": "Дрон ничего не нашёл", "weights": {"heat": 11.0, "entrance": 7.0, "tracks": 8.0, "spoil": 6.0, "clearing": 8.0, "hum": 16.0}},
	"inspection": {"name": "Проверка гаража", "begin": "Проверка гаража началась", "dur": 18.0, "clean": "Инспектор уехал ни с чем", "weights": {"traffic": 18.0, "jam": 8.0, "grid": 6.0, "lift": 16.0, "hum": 18.0}},
	"ranger": {"name": "Обход лесника", "begin": "Обход лесника начался", "dur": 20.0, "clean": "Лесник доволен", "weights": {"clearing": 22.0, "spoil": 8.0, "tracks": 6.0, "entrance": 6.0}},
}
const DECAY := 3.0 # естественный спад, %/мин
const FINAL_WARN := 9.0
const FINAL_WARN_CMD := 6.0
const CLEAN_BELOW := 4.0
const CLEAN_BONUS := 6.0

var suspicion := 5.0
var evidence := {"spoil": 0.0, "traffic": 0.0, "heat": 0.0, "jam": 0.0, "entrance": 1.0, "tracks": 0.0, "grid": 0.0}
var keys: Array[String] = EVIDENCE.duplicate() # улики этого уровня
var by_cause := {} # накопленный вклад причин для разбора
var heat := 0.0
var event := {} # {type, phase: warn/active, t, dur, acc}
var next_event := 0.0
var last_type := ""
var tarp := 0.0
var final_queue: Array = []
var final_audit := false
var trend := 0.0


func is_active(type: String) -> bool:
	return not event.is_empty() and event["type"] == type and event["phase"] == "active"


func watched() -> bool:
	return not event.is_empty() and event["phase"] == "active"


func step(sim: Simulation, dt: float) -> void:
	tarp = maxf(0.0, tarp - dt)
	_measure(sim, dt)
	var before := suspicion
	var press := sim.rules.pressure()
	for k in keys:
		_add(k, evidence[k] * PASSIVE[k] * press * sim.bal["passive"] * dt / Catalog.DAY * float(sim.level["ev_k"].get(k, 1.0)))
	suspicion = maxf(0.0, suspicion - DECAY * dt / Catalog.DAY)
	_step_event(sim, dt)
	trend = lerpf(trend, (suspicion - before) / dt * Catalog.DAY, minf(1.0, dt * 0.8))


func _measure(sim: Simulation, dt: float) -> void:
	var eco := sim.economy
	var spoil := clampf((eco.pile - eco.pile_tolerance(sim)) / 90.0, 0.0, 1.0)
	evidence["spoil"] = spoil * (0.3 if tarp > 0.0 else 1.0)
	evidence["traffic"] = clampf((sim.traffic.imbalance() - sim.traffic.tolerance(sim)) / 10.0, 0.0, 1.0)
	heat = lerpf(heat, _heat_target(sim), minf(1.0, dt * sim.bal["heat_rate"]))
	evidence["heat"] = clampf((heat - 10.0) / 45.0, 0.0, 1.0)
	evidence["jam"] = clampf((sim.traffic.load_factor - 0.85) / 0.5, 0.0, 1.0)
	evidence["entrance"] = [1.0, 0.35, 0.05][sim.level_of("camo")]
	var act := clampf(sim.traffic.activity / 2.0, 0.0, 1.0)
	evidence["tracks"] = sim.snow * act * [1.0, 0.3, 0.05][sim.level_of("snowplow")]
	evidence["grid"] = clampf((sim.power_demand() - sim.power_capacity()) / 12.0, 0.0, 1.0)
	sim.rules.measure(sim, evidence)


## Что проверяющий видит из улики прямо сейчас.
func seen(sim: Simulation, type: String, k: String) -> float:
	return sim.rules.seen(sim, type, k, _lift_visible(sim) if k == "lift" else float(evidence.get(k, 0.0)))


func _heat_target(sim: Simulation) -> float:
	var g := sim.level_of("generator")
	if g == 0:
		return 4.0
	var h := 18.0 + 1.6 * minf(sim.power_demand(), sim.power_capacity())
	h *= [1.0, 0.45, 0.2, 0.07][sim.level_of("exchanger")]
	h = sim.rules.heat(sim, h)
	return h * (0.3 if sim.quiet else 1.0)


func _add(cause: String, amount: float) -> void:
	if amount <= 0.0:
		return
	suspicion += amount
	by_cause[cause] = float(by_cause.get(cause, 0.0)) + amount


## Разовый скачок подозрения с записью в журнал.
func bump(sim: Simulation, cause: String, amount: float, text: String) -> void:
	_add(cause, amount)
	sim.log_event("bad", "%s (+%d%%)", [text, roundi(amount)])


func _step_event(sim: Simulation, dt: float) -> void:
	if event.is_empty():
		if final_audit:
			if final_queue.is_empty():
				sim.finish(true)
			else:
				_start(sim, final_queue.pop_front(), FINAL_WARN + (FINAL_WARN_CMD if sim.level_of("command") > 0 else 0.0))
			return
		next_event -= dt
		if next_event <= 0.0:
			_start(sim, _pick(sim), sim.bal["warn"] + (sim.bal["warn_cmd"] if sim.level_of("command") > 0 else 0.0))
		return
	event["t"] -= dt
	if event["phase"] == "active":
		var w: Dictionary = EVENTS[event["type"]]["weights"]
		for k in w:
			var v := seen(sim, event["type"], k)
			if v > 0.0:
				sim.stats["seen"][k] = clampf(v, float(sim.stats["seen"].get(k, 0.0)), 1.0)
			event["acc"][k] = float(event["acc"].get(k, 0.0)) + v * dt / float(event["dur"])
	if event["t"] <= 0.0:
		if event["phase"] == "warn":
			event["phase"] = "active"
			event["dur"] = EVENTS[event["type"]]["dur"]
			event["t"] = event["dur"]
			sim.log_event("warn", EVENTS[event["type"]]["begin"])
			sim.intel_changed.emit()
		else:
			_resolve(sim)


func _lift_visible(sim: Simulation) -> float:
	var g := sim.level_of("garage")
	if g == 0 or sim.quiet:
		return 0.0
	return minf(1.0, 0.25 + sim.traffic.activity * 0.4) * (0.5 if g > 1 else 1.0)


func _pick(sim: Simulation) -> String:
	var kinds: Array = sim.level["pool"].duplicate()
	# Проверять гараж есть смысл, когда есть что проверять.
	if kinds.size() > 1 and sim.level_of("garage") == 0 and sim.level_of("sto") == 0:
		kinds.erase("inspection")
	if kinds.size() > 1:
		kinds.erase(last_type)
	return kinds[sim.rng.randi() % kinds.size()]


func _start(sim: Simulation, type: String, warn: float) -> void:
	last_type = type
	event = {"type": type, "phase": "warn", "t": warn, "dur": warn, "acc": {}}
	sim.log_event("warn", "Предупреждение: %s через %d с", [EVENTS[type]["name"].to_lower(), roundi(warn)])
	sim.intel_changed.emit()


func _resolve(sim: Simulation) -> void:
	var type: String = event["type"]
	var w: Dictionary = EVENTS[type]["weights"]
	var hard := 1.0 + minf(sim.bal["hard_max"], sim.time / Catalog.DAY * sim.bal["hard_day"])
	var total := 0.0
	var worst := ""
	var worst_v := 0.0
	for k in w:
		var v: float = float(event["acc"].get(k, 0.0)) * w[k] * hard * sim.rules.pressure() * sim.bal["weight"] * float(sim.level["ev_k"].get(k, 1.0))
		_add(k, v)
		total += v
		if v > worst_v:
			worst_v = v
			worst = k
	if total < CLEAN_BELOW:
		suspicion = maxf(0.0, suspicion - CLEAN_BONUS)
		sim.log_event("good", "%s (−6%%)", [EVENTS[type]["clean"]])
	else:
		sim.log_event("bad", "%s: главная улика — %s (+%d%%)", [EVENTS[type]["name"], INFO[worst]["name"].to_lower(), roundi(total)])
	event = {}
	sim.stats["checks"] += 1
	var day := sim.time / Catalog.DAY
	next_event = (sim.rng.randf_range(sim.bal["gap_min"], sim.bal["gap_max"]) - minf(10.0, day * 0.4)) * sim.bal["gap"] * sim.rules.gap()
	sim.intel_changed.emit()


func begin_final(sim: Simulation) -> void:
	final_audit = true
	final_queue = sim.level["final"].duplicate()
	if final_queue.is_empty():
		final_queue = ["satellite", "inspection", "drone", "satellite", "inspection"].slice(0, int(sim.bal["final_n"]))
	sim.log_event("warn", "Всё готово. Началась генеральная проверка, инспекций подряд: %d", [final_queue.size()])
	sim.intel_changed.emit()


## Причины по убыванию вклада: [[id, доля 0..1], ...].
func causes() -> Array:
	var total := 0.0
	for k in by_cause:
		total += by_cause[k]
	var out: Array = []
	for k in by_cause:
		out.append([k, by_cause[k] / maxf(total, 0.001)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


func to_dict() -> Dictionary:
	return {
		"suspicion": suspicion, "by_cause": by_cause.duplicate(), "heat": heat, "event": event.duplicate(true),
		"evidence": evidence.duplicate(), "next_event": next_event, "last_type": last_type, "tarp": tarp,
		"final": final_audit, "final_queue": final_queue.duplicate(),
	}


static func validate(d: Dictionary) -> String:
	for k in ["suspicion", "heat", "next_event", "tarp"]:
		if not Simulation._num(d.get(k)):
			return k
	if d["suspicion"] < 0.0 or d["suspicion"] > 100.0:
		return "suspicion"
	for k in ["by_cause", "event"]:
		if not d.get(k) is Dictionary:
			return k
	for k in d["by_cause"]:
		if not INFO.has(k) or not Simulation._num(d["by_cause"][k]):
			return "by_cause"
	if not d.get("evidence", {}) is Dictionary:
		return "evidence"
	for k in d.get("evidence", {}):
		if not PASSIVE.has(k) or not Simulation._num(d["evidence"][k]):
			return "evidence"
	if not d.get("last_type") is String or not d.get("final") is bool or not d.get("final_queue") is Array:
		return "final"
	for t in d["final_queue"]:
		if not EVENTS.has(t):
			return "final_queue"
	var e: Dictionary = d["event"]
	if not e.is_empty():
		if not EVENTS.has(e.get("type")) or not e.get("phase") in ["warn", "active"] or not e.get("acc") is Dictionary:
			return "event"
		if not Simulation._num(e.get("t")) or not Simulation._num(e.get("dur")) or e["dur"] <= 0.0:
			return "event.dur"
		for k in e["acc"]:
			if not Simulation._num(e["acc"][k]):
				return "event.acc"
	return ""


func from_dict(d: Dictionary) -> void:
	suspicion = float(d["suspicion"])
	by_cause = d["by_cause"]
	for k in d.get("evidence", {}):
		if evidence.has(k):
			evidence[k] = float(d["evidence"][k])
	heat = float(d["heat"])
	event = d["event"]
	next_event = float(d["next_event"])
	last_type = d["last_type"]
	tarp = float(d["tarp"])
	final_audit = d["final"]
	final_queue = d["final_queue"]
