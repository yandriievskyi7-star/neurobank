class_name ForestRules
extends Rules
## Лес: полог прячет базу с воздуха, но любая стройка наверху его рубит.
## Параметры уровня: fall [с дня, по день, до %], fire (сухое лето), trail и look (тропа лесника и во сколько раз пристальнее он смотрит), haul (т/день за уровень логистики).

## Сколько полога уходит на один уровень постройки, %.
const FELL := {
	"sto": 7.0, "sawmill": 7.0, "tunnel": 6.0, "logistics": 6.0, "garage": 5.0, "snowplow": 4.0,
	"exchanger": 4.0, "generator": 3.0, "camo": 2.0,
}
const HIDDEN: Array[String] = ["entrance", "spoil", "tracks"]
const GROW := 1.0 # %/день
const NURSERY := 4.0
const CUT: Array[float] = [0.0, 4.0, 7.0]
const CUT_PRICE := 6.0 # тыс. $ за процент полога
const BREAK_COST := 20.0
const BREAK_CUT := 12.0
const TRAIL_COST := 15.0
const TRAILS: Array[String] = ["spoil", "entrance", "clearing"]
const TRAIL_NAMES: Array[String] = ["мимо отвала", "мимо входа", "мимо делянки"]

var canopy := 100.0
var cutting := true
var cut_income := 0.0
var risk := 0.0
var fires := 0
var firebreaks := 0
var trail := 0
var trail_cd := 0.0
var reroutes := 0
var felled := {} # уровни, которые уже вырублены
var fall_told := false


func fields() -> Array[String]:
	return ["canopy", "cutting", "cut_income", "risk", "fires", "firebreaks", "trail", "trail_cd", "reroutes", "felled", "fall_told"]


func setup(sim: Simulation) -> void:
	canopy = float(sim.level["params"].get("canopy", 100.0))
	for id in sim.levels:
		felled[id] = sim.levels[id]


func evidence() -> Array[String]:
	return ["clearing"]


func step(sim: Simulation, dt: float) -> void:
	var p: Dictionary = sim.level["params"]
	var day := dt / Catalog.DAY
	for id: String in FELL:
		var n: int = sim.level_of(id) - int(felled.get(id, 0))
		if n > 0:
			canopy -= FELL[id] * n
			felled[id] = sim.level_of(id)
	var now := sim.time / Catalog.DAY
	var falling: bool = p.has("fall") and now >= p["fall"][0] and now < p["fall"][1]
	if falling:
		if not fall_told:
			fall_told = true
			sim.log_event("warn", "Начался листопад: полог редеет")
		if canopy > p["fall"][2]:
			canopy -= float(p["fall"][3]) * (1.0 - 0.35 * sim.level_of("nursery")) * day
	else:
		canopy += (GROW + NURSERY * sim.level_of("nursery")) * day
	cut_income = 0.0
	if cutting and sim.level_of("sawmill") > 0 and canopy > 5.0:
		canopy -= CUT[sim.level_of("sawmill")] * day
		cut_income = CUT[sim.level_of("sawmill")] * CUT_PRICE
	canopy = clampf(canopy, 0.0, 100.0)
	trail_cd = maxf(0.0, trail_cd - dt)
	if p.has("haul"):
		sim.economy.pile = maxf(0.0, sim.economy.pile - float(p["haul"]) * sim.level_of("logistics") * day)
	if p.get("fire", false):
		_step_fire(sim, day)


func _step_fire(sim: Simulation, day: float) -> void:
	risk += (12.0 + (25.0 if sim.intel.evidence["heat"] > 0.3 else 0.0)) * day
	if risk < 100.0:
		return
	risk = 0.0
	fires += 1
	canopy = maxf(0.0, canopy - 35.0)
	sim.intel.bump(sim, "fire", 10.0, "Лесной пожар: к горе едут пожарные и пресса")


func measure(sim: Simulation, ev: Dictionary) -> void:
	ev["clearing"] = clampf((100.0 - canopy - 15.0 - 12.0 * sim.level_of("sawmill")) / 40.0, 0.0, 1.0)


## Сверху улики прикрыты кронами. Лесник ходит по земле: ни полог, ни брезент ему не мешают.
func seen(sim: Simulation, type: String, key: String, v: float) -> float:
	if type == "ranger":
		if key == "spoil" and sim.intel.tarp > 0.0:
			v /= 0.3 # под брезент он заглянет
		if not sim.level["params"].get("trail", false):
			return v
		var on: bool = key == TRAILS[trail] or key == "tracks" and trail == 1
		return v * float(sim.level["params"]["look"]) if on else 0.0
	return v * (1.0 - 0.6 * canopy / 100.0) if key in HIDDEN else v


func income(_sim: Simulation) -> float:
	return cut_income


func conditions(sim: Simulation) -> Array:
	var need := int(sim.level["params"].get("goal", 0))
	return [{"text": "Полог не ниже %d%%", "args": [need], "ok": canopy >= need}] if need > 0 else []


func gauges(sim: Simulation) -> Array:
	var out := [{"name": "Полог леса", "value": canopy / 100.0, "good": true, "note": "Чем гуще лес, тем меньше видно с воздуха."}]
	if sim.level["params"].get("fire", false):
		out.append({"name": "Риск пожара", "value": risk / 100.0, "good": false, "note": "Растёт каждый день, при тёплой вентиляции втрое быстрее. Сбивает просека."})
	return out


func actions(sim: Simulation) -> Array:
	var out: Array = []
	var p: Dictionary = sim.level["params"]
	if sim.level_of("sawmill") > 0:
		out.append({"id": "cut", "name": "Рубка леса", "state": "идёт рубка" if cutting else "остановлена", "args": [], "ok": true, "on": cutting,
			"tip": "Лесопилка продаёт полог: деньги сейчас, вырубка потом"})
	if p.get("trail", false):
		var cost := sim.economy.money >= TRAIL_COST
		out.append({"id": "trail", "name": "Тропа лесника", "state": TRAIL_NAMES[trail], "args": [], "ok": cost and trail_cd <= 0.0 and not sim.intel.is_active("ranger"), "on": false,
			"tip": "Переложить тропу за 15 тыс. $: лесник увидит только то, мимо чего идёт"})
	if p.get("fire", false):
		out.append({"id": "break", "name": "Просека", "state": "%d тыс.", "args": [int(BREAK_COST)], "ok": sim.economy.money >= BREAK_COST and risk > 5.0, "on": false,
			"tip": "Сбрасывает риск пожара, но стоит 12% полога"})
	return out


func act(sim: Simulation, id: String) -> bool:
	for a: Dictionary in actions(sim):
		if a["id"] == id and not a["ok"]:
			return false
	match id:
		"cut":
			cutting = not cutting
			sim.log_event("info", "Лесопилка снова рубит" if cutting else "Рубка остановлена")
		"trail":
			sim.economy.money -= TRAIL_COST
			trail = (trail + 1) % TRAILS.size()
			trail_cd = 4.0
			reroutes += 1
			sim.log_event("info", "Тропа переложена: %s", [TRAIL_NAMES[trail]])
		"break":
			sim.economy.money -= BREAK_COST
			canopy = maxf(0.0, canopy - BREAK_CUT)
			risk = 0.0
			firebreaks += 1
			sim.log_event("info", "Просека готова: пожару здесь не пройти")
		_:
			return false
	return true


func stat(sim: Simulation, key: String) -> float:
	match key:
		"canopy": return canopy
		"nursery": return sim.level_of("nursery")
		"reroutes": return reroutes
		"fires": return fires
		"firebreaks": return firebreaks
	return 0.0
