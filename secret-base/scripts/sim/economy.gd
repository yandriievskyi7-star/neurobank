class_name Economy
extends RefCounted
## Деньги, порода, щебень и контракты.

const GRAVEL_PRICE := 0.45
const CRUSH_RATE: Array[float] = [3.0, 22.0, 45.0, 80.0] # т/мин; без дробилки — редкие самосвалы
const PILE_TOLERANCE := 20.0

var money := 0.0 # стартовые деньги задаёт профиль партии
var pile := 8.0 # порода в отвале, т
var gravel_rate := 0.0 # текущая переработка, т/мин
var offers: Array = []
var active: Array = []
var next_offer := 12.0
var next_id := 1


## Легальный доход, тыс. $/мин.
func legal_income(sim: Simulation) -> float:
	var total: float = sim.bal["base_income"]
	for id in sim.levels:
		total += Catalog.sum_field(id, sim.levels[id], "income") * sim.bal["income"]
	if sim.level_of("crusher") > 0:
		total += gravel_rate * GRAVEL_PRICE
	total += sim.rules.income(sim)
	if sim.quiet:
		total *= sim.bal["quiet_income"]
	return total * (0.85 if sim.intel.evidence["jam"] > 0.5 else 1.0)


## Содержание базы. Не съедает весь легальный доход, иначе игра зашла бы в тупик.
func upkeep(sim: Simulation) -> float:
	var total := 0.0
	for id in sim.levels:
		total += Catalog.sum_field(id, sim.levels[id], "upkeep")
	if sim.quiet:
		total *= 0.7
	return minf(total, legal_income(sim) * 0.8)


func net_income(sim: Simulation) -> float:
	return legal_income(sim) - upkeep(sim) - sim.rules.wages(sim)


func pile_tolerance(sim: Simulation) -> float:
	var t := PILE_TOLERANCE + 25.0 * sim.level_of("crusher")
	if sim.level_of("tunnel") > 0 or sim.is_building("tunnel"):
		t += 40.0
	return t


func step(sim: Simulation, dt: float) -> void:
	var day := dt / Catalog.DAY
	money += net_income(sim) * day
	var rate: float = CRUSH_RATE[sim.level_of("crusher")]
	var crushed := minf(pile, rate * day)
	pile -= crushed
	gravel_rate = lerpf(gravel_rate, crushed / maxf(day, 0.00001), minf(1.0, dt))
	_step_contracts(sim, dt, crushed)


func _step_contracts(sim: Simulation, dt: float, crushed: float) -> void:
	next_offer -= dt
	if next_offer <= 0.0:
		next_offer = sim.rng.randf_range(sim.bal["offer_min"], sim.bal["offer_max"])
		_make_offer(sim)
	for o in offers.duplicate():
		o["expires"] -= dt
		if o["expires"] <= 0.0:
			offers.erase(o)
	# Щебень: сначала отвал, плюс немного с легального забоя дробилки.
	var gravel := crushed + 12.0 * sim.level_of("crusher") * dt / Catalog.DAY
	for c in active.duplicate():
		c["left"] -= dt
		if c["type"] == "gravel":
			var take: float = minf(gravel, c["need"] - c["done"])
			c["done"] += take
			gravel -= take
			if c["done"] >= c["need"] - 0.001:
				_finish(sim, c, true)
			elif c["left"] <= 0.0:
				_finish(sim, c, false)
		elif c["left"] <= 0.0:
			_finish(sim, c, true)


func _finish(sim: Simulation, c: Dictionary, ok: bool) -> void:
	active.erase(c)
	if ok:
		money += c["reward"]
		if c["type"] == "transit":
			sim.traffic.add_out(3)
		sim.log_event("good", "Контракт выполнен: %s (+%d тыс. $)", [c["title"], roundi(c["reward"])])
	else:
		var fine: float = c["reward"] * 0.25
		money = maxf(0.0, money - fine)
		sim.log_event("warn", "Контракт сорван: %s (−%d тыс. $)", [c["title"], roundi(fine)])


func _make_offer(sim: Simulation) -> void:
	if offers.size() >= 3:
		return
	var kinds: Array[String] = ["shoulder"]
	if sim.level_of("sto") > 0:
		kinds.append("service")
	if sim.level_of("crusher") > 0:
		kinds.append("gravel")
	if sim.level_of("tunnel") > 0:
		kinds.append("transit")
	if sim.level_of("snowplow") > 0 and sim.snow > 0.3:
		kinds.append("snow")
	var kind: String = kinds[sim.rng.randi() % kinds.size()]
	var o := {"id": next_id, "type": kind, "expires": 75.0, "need": 0.0, "done": 0.0}
	next_id += 1
	match kind:
		"shoulder":
			o.merge({"title": "Ремонт обочин", "dur": 60.0, "reward": float(sim.rng.randi_range(16, 26))})
		"service":
			o.merge({"title": "Сервис автопарка", "dur": 80.0, "reward": float(sim.rng.randi_range(28, 48))})
		"gravel":
			var need := float(sim.rng.randi_range(3, 8) * 10)
			need = clampf(need, 10.0, maxf(10.0, floorf((pile + 24.0 * sim.level_of("crusher")) / 10.0) * 10.0))
			o.merge({"title": "Щебень, %d т" % int(need), "dur": 150.0, "need": need, "reward": roundf(need * 0.95)}, true)
		"transit":
			o.merge({"title": "Транзитная колонна", "dur": 70.0, "reward": float(sim.rng.randi_range(40, 70))})
		"snow":
			o.merge({"title": "Расчистка перевала", "dur": 45.0, "reward": float(sim.rng.randi_range(26, 40))})
	o["reward"] = roundf(o["reward"] * sim.bal["contract"])
	offers.append(o)
	sim.log_event("info", "Новый контракт: %s (%d тыс. $)", [o["title"], roundi(o["reward"])])


## Успеет ли дробилка с нынешним отвалом: сколько щебня выйдет за оставшийся срок.
func gravel_possible(sim: Simulation, c: Dictionary) -> bool:
	var days: float = float(c.get("left", c["dur"])) / Catalog.DAY
	var lv := sim.level_of("crusher")
	return minf(pile, CRUSH_RATE[lv] * days) + 12.0 * lv * days >= c["need"] - c["done"]


func accept(sim: Simulation, id: int) -> bool:
	if active.size() >= 2:
		return false
	for o in offers:
		if int(o["id"]) == id:
			offers.erase(o)
			o["left"] = o["dur"]
			active.append(o)
			sim.log_event("info", "Контракт взят: %s", [o["title"]])
			return true
	return false


func to_dict() -> Dictionary:
	return {
		"money": money, "pile": pile, "gravel_rate": gravel_rate, "offers": offers.duplicate(true),
		"active": active.duplicate(true), "next_offer": next_offer, "next_id": next_id,
	}


static func validate(d: Dictionary) -> String:
	for k in ["money", "pile", "gravel_rate", "next_offer", "next_id"]:
		if not Simulation._num(d.get(k)):
			return k
	for list in ["offers", "active"]:
		if not d.get(list) is Array:
			return list
		for c in d[list]:
			if not c is Dictionary or not c.get("type") is String or not c.get("title") is String:
				return list
			for k in ["id", "expires", "need", "done", "dur", "reward"] + (["left"] if list == "active" else []):
				if not Simulation._num(c.get(k)):
					return "%s.%s" % [list, k]
			if c["dur"] <= 0.0:
				return list + ".dur"
	return ""


func from_dict(d: Dictionary) -> void:
	money = float(d["money"])
	pile = float(d["pile"])
	gravel_rate = float(d["gravel_rate"])
	offers = d["offers"]
	active = d["active"]
	next_offer = float(d["next_offer"])
	next_id = int(d["next_id"])
