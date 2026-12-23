class_name Traffic
extends RefCounted
## Скрытые рейсы, баланс «въехало/выехало» и загрузка шоссе.

const STAY := 14.0 # сколько фура разгружается внутри, с

var trucks_in := 0
var trucks_out := 0
var drift := 0.0 # то, что посты уже «забыли»
var load_factor := 0.4
var supply_acc := 0.0
var out_acc := 0.0
var pending: Array[float] = []
var activity := 0.0 # недавние скрытые рейсы: свежие следы


func imbalance() -> float:
	return maxf(0.0, trucks_in - trucks_out - drift - pending.size() * 0.5)


func tolerance(sim: Simulation) -> float:
	var logi: int = [0, 2, 5][sim.level_of("logistics")]
	return sim.bal["truck_tol"] + 3.0 * sim.level_of("garage") + logi + sim.level_of("sto")


## Доля фур, которые постам видны выезжающими обратно.
func return_ratio(sim: Simulation) -> float:
	return minf(0.95, sim.bal["truck_back"] + 0.15 * mini(1, sim.level_of("tunnel")) + 0.12 * sim.level_of("garage"))


func capacity(sim: Simulation) -> float:
	return [sim.bal["road_cap"], maxf(1.0, sim.bal["road_cap"]), 1.25][sim.level_of("tunnel")]


func step(sim: Simulation, dt: float) -> void:
	var day := dt / Catalog.DAY
	activity = maxf(0.0, activity - dt / 40.0)
	drift = minf(drift + sim.bal["truck_forget"] * day, maxf(0.0, trucks_in - trucks_out))
	if not sim.quiet:
		supply_acc += _supply_rate(sim) * day
		while supply_acc >= 1.0:
			supply_acc -= 1.0
			hidden_in(sim)
	for i in range(pending.size() - 1, -1, -1):
		pending[i] -= dt
		if pending[i] <= 0.0 and not sim.quiet:
			pending.remove_at(i)
			out_acc += return_ratio(sim)
			if out_acc >= 1.0:
				out_acc -= 1.0
				trucks_out += 1
				sim.truck_moved.emit("out")
	load_factor = _load(sim) / capacity(sim)


## Рейсы снабжения персонала, шт./мин.
func _supply_rate(sim: Simulation) -> float:
	var rooms := 0
	for id in ["hangar", "warehouse", "barracks", "canteen", "medbay", "generator", "command"]:
		rooms += sim.level_of(id)
	var rate := rooms * 0.45
	rate *= [1.0, 0.6, 0.35][sim.level_of("warehouse")]
	if sim.level_of("canteen") > 0:
		rate *= 0.75
	return rate


func _load(sim: Simulation) -> float:
	var l := 0.40 + 0.05 * sim.level_of("sto") + 0.05 * sim.level_of("logistics")
	l += 0.05 * sim.economy.active.size() + 0.08 * activity
	if sim.snow > 0.3:
		l += [0.22, 0.1, 0.0][sim.level_of("snowplow")]
	if sim.runway_time > 0.0:
		l += 0.45
	return l


func hidden_in(sim: Simulation) -> void:
	trucks_in += 1
	pending.append(STAY)
	activity = minf(3.0, activity + 1.0)
	sim.truck_moved.emit("in")


## Законно выезжающие машины (пустые фуры, транзит) выравнивают счётчик.
func add_out(n: int) -> void:
	trucks_out = mini(trucks_out + n, trucks_in)
	drift = minf(drift, trucks_in - trucks_out)


func to_dict() -> Dictionary:
	return {
		"in": trucks_in, "out": trucks_out, "drift": drift, "supply": supply_acc,
		"out_acc": out_acc, "pending": Array(pending), "activity": activity, "load": load_factor,
	}


static func validate(d: Dictionary) -> String:
	for k in ["in", "out", "drift", "supply", "out_acc", "activity"]:
		if not Simulation._num(d.get(k)):
			return k
	if not Simulation._num(d.get("load", 0.0)):
		return "load"
	if not d.get("pending") is Array or not d["pending"].all(Simulation._num):
		return "pending"
	return ""


func from_dict(d: Dictionary) -> void:
	trucks_in = int(d["in"])
	trucks_out = int(d["out"])
	drift = float(d["drift"])
	supply_acc = float(d["supply"])
	out_acc = float(d["out_acc"])
	activity = float(d["activity"])
	load_factor = float(d.get("load", load_factor))
	pending.clear()
	for p in d["pending"]:
		pending.append(float(p))
