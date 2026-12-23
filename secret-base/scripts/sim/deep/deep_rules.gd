class_name DeepRules
extends Rules
## «Глубина»: одна база на много часов. Породу копают где угодно, в пустотах строят залы,
## в залах работают люди, наука открывает новое, внизу ждёт сюжет.
## Поверхность, проверки и подозрение остаются от обычной игры и служат прикрытием.

signal changed(what: String) # grid, rooms, staff — чтобы сцена перестроила нужное
signal dug_out(f: int, c: int, find: String)
signal told(quest: int) # началось новое задание
signal asked(id: String) # событие ждёт выбора
signal act_begun(act: int)


const SHAFT := 4 # столбец ствола
const TICK := 1.0 # залы и люди считаются раз в секунду
const CRYS_KEEP := 50.0 # столько кристаллов камеры не трогают: они нужны стройке
const LVL: Array[float] = [0.0, 1.0, 1.7, 2.8, 4.4, 7.0]
const COST: Array[float] = [0.0, 1.0, 1.9, 3.8, 7.5, 15.0] # материалы на уровень
const PRICE: Array[float] = [0.0, 1.0, 2.6, 8.0, 30.0, 110.0] # деньги на уровень
const EFF := {
	"quarters": [0, 4, 6, 9, 13, 18], "power": [0, 14, 24, 38, 58, 90], "store": [0, 150, 400, 900, 1900, 3800],
	"rest": [0, 6, 9, 12, 15, 20], "pump": [0, 3, 6, 10, 15, 22], "vent": [0, 3, 5, 7, 9, 12],
	"command": [0, 1, 2, 2, 3, 4], "school": [0, 25, 45, 70, 100, 140], "hangar": [0, 8, 12, 16, 20, 25],
}
## Соседи на одном горизонте: +12% выпуска за каждого.
const NEAR := {
	"kitchen": ["quarters", "farm"], "workshop": ["store", "smelter"], "lab": ["archive", "prism"], "farm": ["pump", "kitchen"],
	"smelter": ["mine", "power"], "plant": ["workshop", "hangar"], "radio": ["command", "guard"], "archive": ["lab", "radio"],
	"medbay": ["quarters"], "guard": ["command"], "mine": ["store", "smelter"], "prism": ["lab", "echo"], "echo": ["prism"], "reactor": ["pump"],
}
const NOISY := ["power", "smelter", "mine", "plant", "pump", "reactor"] # рядом с казармой портят сон
const PLAN_MAX := 12
const FREE_AIR := 6 # горизонтов дышат без вентиляции
const OPEN_MAX := 8.0 * 60.0 # минут отсутствия, которые засчитываются

var number := 30 # какой по счёту объект
var dug: Array[int] = []
var known: Array[int] = []
var find: Array[String] = []
var faces: Array = [] # {f, c, t, dur}
var plan: Array = [] # номера участков, которые копать следующими
var rooms: Array = [] # {id, kind, f, c, w, lvl, t, dur} — пока t < dur, идёт стройка
var staff: Array = [] # {id, n, sk, lvl, xp, tr, room, mood, hurt, trip, known}
var applicants: Array = []
var trips: Array = [] # предложения: {i, need, dur, k}
var away: Array = [] # {i, need, t, dur, k, ids}
var orders: Array = [] # {k, n, pay, sci, t}
var stock := {"mat": 60.0, "food": 60.0, "sci": 0.0, "ore": 0.0, "alloy": 0.0, "crys": 0.0}
var made := {"mat": 0.0, "food": 0.0, "sci": 0.0, "ore": 0.0, "alloy": 0.0, "crys": 0.0, "money": 0.0}
var techs: Array = []
var notes := 0
var quest := 0
var since := {} # сколько было сделано к началу задания
var flags := {}
var pending: Array = [] # события, которые ждут ответа
var used: Array = [] # уже случившиеся события
var trips_done := 0
var raids := 0
var ending := ""

var next_id := 1
var next_event := 200.0
var next_people := 0.0
var next_trip := 0.0
var next_order := 60.0
var cheer := 0.0 # настроение от событий, затухает
var lock := 0.0 # облава: залы стоят
var watch := 0.0 # сколько накопила охрана на поиск чужих
var hungry := false
var unpaid := false
var water := 0
var acc := 0.0 # доля такта
var beat := 0

# Пересчитывается каждый такт, в сохранение не идёт.
var rates := {}
var works := {} # id зала -> доля от полной силы, для подписи
var mw_use := 0.0
var mw_make := 0.0
var pay := 0.0
var plant_income := 0.0
var _teams := {} # id зала -> кто сейчас работает
var _air := 0
var _spots := {} # участок -> зал
var _levels := {} # чем залы глубины отвечают ядру
var _hum := 0.0
var _k := {} # сумма прибавок исследований
var _sim: WeakRef


func setup(sim: Simulation) -> void:
	_sim = weakref(sim)
	number = int(sim.level["params"].get("number", 30))
	var n := DeepData.FLOORS * DeepData.COLS
	dug.resize(n)
	known.resize(n)
	find.resize(n)
	_fill(sim.rng)
	dug[_i(0, SHAFT)] = 1
	for c in [SHAFT - 1, SHAFT + 1]:
		dug[_i(0, c)] = 1
	_look_around()
	_recount()
	_people(sim)
	refresh(sim)


static func _i(f: int, c: int) -> int:
	return f * DeepData.COLS + c


func inside(f: int, c: int) -> bool:
	return f >= 0 and f < DeepData.FLOORS and c >= 0 and c < DeepData.COLS


func depth() -> int:
	var d := 0
	while d < DeepData.FLOORS and dug[_i(d, SHAFT)] == 1:
		d += 1
	return d


func chapter() -> int:
	return int(DeepStory.QUESTS[mini(quest, DeepStory.QUESTS.size() - 1)]["act"])


func k(name: String) -> float:
	return float(_k.get(name, 0.0))


func has(tech: String) -> bool:
	return tech == "" or tech in techs


## Что лежит в породе. Записи расставлены по пластам, чтобы хватило на сюжет.
func _fill(rng: RandomNumberGenerator) -> void:
	for f in DeepData.FLOORS:
		var l := DeepData.layer(f)
		for c in DeepData.COLS:
			if c == SHAFT or f == 0:
				continue
			var r := rng.randf()
			var i := _i(f, c)
			var ore := 0.0 if f < 4 else 0.10 if l < 2 else 0.17
			var wet: float = [0.0, 0.17, 0.08, 0.05, 0.04, 0.0][l]
			var cave := 0.07
			var gas: float = [0.0, 0.03, 0.08, 0.05, 0.08, 0.03][l]
			var cache: float = [0.06, 0.05, 0.05, 0.12, 0.06, 0.06][l]
			var crys: float = [0.0, 0.0, 0.02, 0.05, 0.16, 0.26][l]
			for p: Array in [["ore", ore], ["water", wet], ["cave", cave], ["gas", gas], ["cache", cache], ["crys", crys]]:
				r -= p[1]
				if r < 0.0:
					find[i] = p[0]
					break
	# Записей по пластам: 0, 4, 4, 7, 6, 4 — чуть больше, чем просит сюжет.
	var plan := [0, 4, 4, 7, 6, 4]
	for l in plan.size():
		var free: Array = []
		for f in range(maxi(1, l * 5), l * 5 + 5):
			for c in DeepData.COLS:
				if c != SHAFT:
					free.append(_i(f, c))
		for n in plan[l]:
			var at: int = free.pop_at(rng.randi() % free.size())
			find[at] = "note"
	# Рудник нужен по сюжету, поэтому жилы на нужных глубинах есть всегда.
	for from in [5, 10]:
		var spots: Array = range(_i(from, 0), _i(from + 5, 0)).filter(func(i: int) -> bool: return i % DeepData.COLS != SHAFT and find[i] != "note")
		var have := spots.filter(func(i: int) -> bool: return find[i] == "ore").size()
		while have < 2:
			var at: int = spots[rng.randi() % spots.size()]
			if find[at] != "ore":
				find[at] = "ore"
				have += 1
	# Первый горизонт приучает смотреть на породу: тайник рядом со стволом.
	find[_i(1, SHAFT + 1)] = "cache"


func _look_around() -> void:
	var r := 1 + int(k("sight"))
	for f in DeepData.FLOORS:
		for c in DeepData.COLS:
			if dug[_i(f, c)] == 0:
				continue
			for df in range(-r, r + 1):
				for dc in range(-r, r + 1):
					if absi(df) + absi(dc) <= r and inside(f + df, c + dc):
						known[_i(f + df, c + dc)] = 1


func _recount() -> void:
	_k = {}
	for t in techs:
		var add: Dictionary = DeepData.TECH[t].get("k", {})
		for n in add:
			_k[n] = float(_k.get(n, 0.0)) + float(add[n])


# --- Проходка ---

func max_faces() -> int:
	return 1 + int(k("faces"))


func face_at(f: int, c: int) -> Dictionary:
	for x in faces:
		if x["f"] == f and x["c"] == c:
			return x
	return {}


func is_open(f: int, c: int) -> bool:
	return inside(f, c) and dug[_i(f, c)] == 1


## Пусто — копать можно.
func dig_reason(sim: Simulation, f: int, c: int) -> String:
	if not inside(f, c):
		return "Дальше порода не держит"
	if dug[_i(f, c)] == 1:
		return "Уже выкопано"
	if not face_at(f, c).is_empty():
		return "Здесь уже копают"
	if c == SHAFT:
		if f != depth():
			return "Ствол углубляют по одному горизонту"
	elif not (is_open(f, c - 1) or is_open(f, c + 1)):
		return "Сюда нет прохода: копайте от ствола вбок"
	var tech: String = DeepData.LAYERS[DeepData.layer(f)]["tech"]
	if not has(tech):
		return Loc.t("Нужно исследование: %s") % Loc.t(DeepData.TECH[tech]["name"])
	if faces.size() >= max_faces():
		return Loc.t("Все бригады заняты (%d)") % max_faces()
	var p := dig_cost(f, c)
	if sim.economy.money < p["money"]:
		return Loc.t("Не хватает %d тыс.") % ceili(p["money"] - sim.economy.money)
	return _lack(p)


func dig_cost(f: int, c: int) -> Dictionary:
	var h: float = DeepData.LAYERS[DeepData.layer(f)]["hard"]
	var big := 2.4 if c == SHAFT else 1.0
	var p := {"money": roundf(5.0 * h * h * h * (1.0 + 0.1 * f) * big)}
	if DeepData.layer(f) > 0:
		p["mat"] = roundf(7.0 * h * h * big)
	if DeepData.layer(f) > 2:
		p["alloy"] = roundf(1.2 * h * big)
	return p


func dig_time(f: int, c: int) -> float:
	var h: float = DeepData.LAYERS[DeepData.layer(f)]["hard"]
	var t := 15.0 * h * h * (1.0 + 0.03 * f) * (2.2 if c == SHAFT else 1.0) * (1.0 + 0.2 * (number - 30))
	return t * (0.3 if find[_i(f, c)] == "cave" else 1.0)


func dig(sim: Simulation, f: int, c: int) -> bool:
	if dig_reason(sim, f, c) != "":
		return false
	_pay(sim, dig_cost(f, c))
	faces.append({"f": f, "c": c, "t": 0.0, "dur": dig_time(f, c)})
	changed.emit("grid")
	return true


## Участок в очередь или из неё. Очередь разбирается сама, как только освободится бригада.
func toggle_plan(f: int, c: int) -> void:
	var i := _i(f, c)
	if i in plan:
		plan.erase(i)
	elif plan_reason(f, c) == "":
		plan.append(i)
	changed.emit("grid")


func plan_reason(f: int, c: int) -> String:
	if not inside(f, c) or is_open(f, c) or not face_at(f, c).is_empty():
		return "Здесь копать нечего"
	if _i(f, c) in plan:
		return ""
	var tech: String = DeepData.LAYERS[DeepData.layer(f)]["tech"]
	if not has(tech):
		return Loc.t("Нужно исследование: %s") % Loc.t(DeepData.TECH[tech]["name"])
	if plan.size() >= PLAN_MAX:
		return "Очередь полна"
	# Проход к участку уже есть или стоит в очереди раньше.
	var ways := [[f - 1, c]] if c == SHAFT else [[f, c - 1], [f, c + 1]]
	for w: Array in ways:
		if is_open(w[0], w[1]) or inside(w[0], w[1]) and (_i(w[0], w[1]) in plan or not face_at(w[0], w[1]).is_empty()):
			return ""
	return "Сюда нет прохода: копайте от ствола вбок"


func _step_plan(sim: Simulation) -> void:
	for i: int in plan.duplicate():
		if faces.size() >= max_faces():
			return
		var f := i / DeepData.COLS
		var c := i % DeepData.COLS
		if is_open(f, c) or not face_at(f, c).is_empty():
			plan.erase(i)
		elif dig(sim, f, c):
			plan.erase(i)


## Скорость одного забоя: бригада Глеба плюс приписанные к проходке.
func dig_speed(sim: Simulation) -> float:
	var s := 1.0
	for m in crew(-1):
		s += 0.45 * strength(m, "dig", depth() - 1, 1)
	s *= 1.0 + k("dig")
	if sim.quiet or lock > 0.0:
		return 0.0
	return s / sqrt(float(maxi(1, faces.size())))


func _step_dig(sim: Simulation, dt: float) -> void:
	if faces.is_empty():
		return
	var v := dig_speed(sim)
	for x in faces.duplicate():
		var was: float = x["t"]
		x["t"] = minf(x["dur"], x["t"] + dt * v)
		sim.economy.pile += 9.0 * (x["t"] - was) / x["dur"] * (2.0 if x["c"] == SHAFT else 1.0)
		if x["t"] >= x["dur"]:
			faces.erase(x)
			_open(sim, x["f"], x["c"])


func _open(sim: Simulation, f: int, c: int) -> void:
	var i := _i(f, c)
	dug[i] = 1
	_look_around()
	var what := find[i] if c != SHAFT else ""
	var l := DeepData.layer(f)
	match what:
		"ore": _found(sim, {"ore": 20.0 * (l + 1)}, "Вскрыта рудная жила: %s")
		"cache": _found(sim, {"money": 45.0 * pow(l + 1, 1.6), "mat": 30.0 * pow(l + 1, 1.5)}, "Тайник: %s")
		"cave":
			if l >= 2:
				_found(sim, {"crys": 1.0 + l}, "Пустота. На дне лежало: %s")
			else:
				_found(sim, {"sci": 12.0 * (l + 1)}, "Пустота. Вера всё измерила: %s")
		"crys": _found(sim, {"crys": 2.0 + 2.0 * l}, "Кристаллы: %s")
		"water":
			water += 1 + l / 2
			sim.log_event("warn", "Вскрыли воду. Насосам теперь откачивать %d", [water])
		"gas":
			if room_count("vent") > 0:
				_found(sim, {"sci": 15.0 * l}, "Газ ушёл в вентиляцию, пробу взяли: %s")
			else:
				sim.log_event("bad", "Газ в забое")
				_hurt(sim, 1)
		"note":
			notes += 1
			_found(sim, {"sci": 25.0 * pow(l + 1, 1.7)}, "Найдена запись Объекта-29: %s")
	if c == SHAFT:
		sim.log_event("good", "Ствол прошёл на −%d м", [DeepData.metres(f)])
		if f % 5 == 0:
			sim.log_event("info", "Новый пласт: %s", [DeepData.LAYERS[l]["name"]])
	dug_out.emit(f, c, what)
	changed.emit("grid")


func _found(sim: Simulation, gain: Dictionary, text: String) -> void:
	var g := {}
	for n in gain:
		g[n] = roundf(gain[n])
	give(sim, g)
	sim.log_event("good", text, [g])


## Перечень «Материалы +20, Наука +5» на языке игрока. В журнал уходит сам словарь: язык могут сменить.
static func gain_text(g: Dictionary) -> String:
	var out: PackedStringArray = []
	for n in g:
		if not Simulation._num(g[n]): # журнал из испорченного файла
			continue
		if n == "calm":
			out.append(Loc.t("подозрение −%d%%") % int(g[n]))
			continue
		var v := roundi(g[n])
		out.append("%s %s%s" % [Loc.t(DeepData.STOCK_NAMES.get(n, str(n))), "+" if v > 0 else "−", Loc.num(absf(v))])
	return ", ".join(out)


# --- Запасы ---

func cap() -> float:
	var total := 160.0
	for r in rooms:
		if r["kind"] == "store" and ready(r):
			total += EFF["store"][r["lvl"]]
	return total


func give(sim: Simulation, g: Dictionary) -> void:
	for n in g:
		if n == "money":
			sim.economy.money = maxf(0.0, sim.economy.money + g[n])
			if g[n] > 0.0:
				made["money"] += g[n]
		elif n == "calm":
			sim.intel.suspicion = maxf(0.0, sim.intel.suspicion - g[n])
		else:
			# Подарки могут лечь сверх полки, но производство поверх неё не идёт.
			stock[n] = maxf(0.0, stock[n] + g[n])
			if g[n] > 0.0:
				made[n] += g[n]


func _lack(p: Dictionary) -> String:
	for n in p:
		if n != "money" and stock[n] < p[n]:
			return Loc.t("Не хватает: %s %d") % [Loc.low(Loc.t(DeepData.STOCK_NAMES[n])), ceili(p[n] - stock[n])]
	return ""


## Подвоз с большой земли: быстро, дорого и на виду у постов.
func supply_size() -> float:
	return 60.0 * [1, 2, 4, 7, 12, 20][chapter()]


func supply_cost(n: String) -> float:
	return roundf(supply_size() * {"mat": 2.4, "food": 1.0}[n])


func buy(sim: Simulation, n: String) -> bool:
	if sim.economy.money < supply_cost(n) or stock[n] >= cap() or sim.quiet:
		return false
	sim.economy.money -= supply_cost(n)
	stock[n] += supply_size()
	sim.traffic.hidden_in(sim)
	sim.traffic.hidden_in(sim)
	return true


## Продажа излишков: втрое дешевле заказа, зато сразу. Выручает, когда деньги кончились, а склад полон.
const SELL := {"mat": 0.5, "food": 0.35, "ore": 0.5, "alloy": 1.2, "crys": 4.0}
const SELL_SUS := 2.0


func sell_size(n: String) -> float:
	return roundf(supply_size() * {"alloy": 0.25, "crys": 0.1}.get(n, 1.0))


func sell_price(n: String) -> float:
	return roundf(sell_size(n) * SELL[n])


func sell(sim: Simulation, n: String) -> bool:
	if stock[n] < sell_size(n) or sim.quiet:
		return false
	stock[n] -= sell_size(n)
	sim.economy.money += sell_price(n)
	sim.intel.suspicion = minf(95.0, sim.intel.suspicion + SELL_SUS)
	return true


func _pay(sim: Simulation, p: Dictionary) -> void:
	for n in p:
		if n == "money":
			sim.economy.money -= p[n]
		else:
			stock[n] -= p[n]


# --- Залы ---

func ready(r: Dictionary) -> bool:
	return r["lvl"] > 0


func building(r: Dictionary) -> bool:
	return r["t"] < r["dur"]


func room_by(id: int) -> Dictionary:
	for r in rooms:
		if r["id"] == id:
			return r
	return {}


func room_at(f: int, c: int) -> Dictionary:
	return _spots.get(f * DeepData.COLS + c, {})


## Кто какой участок занимает. Обновляется, когда зал ставят, разбирают или загружают.
func _map_rooms() -> void:
	_spots.clear()
	for r in rooms:
		for n in r["w"]:
			_spots[_i(r["f"], r["c"] + n)] = r


func room_count(kind: String, lvl := 1) -> int:
	var n := 0
	for r in rooms:
		if r["kind"] == kind and r["lvl"] >= lvl:
			n += 1
	return n


func max_sites() -> int:
	return 1 + int(k("sites"))


func sites() -> int:
	return rooms.filter(building).size()


## Столбец, с которого зал встанет, если щёлкнули по участку c; -1 — места нет.
func spot(kind: String, f: int, c: int) -> int:
	var w: int = DeepData.ROOMS[kind]["w"]
	for start in range(c, c - w, -1):
		var ok := true
		for x in range(start, start + w):
			if x == SHAFT or not is_open(f, x) or not room_at(f, x).is_empty():
				ok = false
		if ok:
			return start
	return -1


func room_cost(kind: String, lvl: int) -> Dictionary:
	var d: Dictionary = DeepData.ROOMS[kind]
	var m := COST[lvl] * (1.0 - k("cheap"))
	if lvl == 1:
		m *= pow(1.2, room_count(kind))
	var p := {"money": roundf(d["cost"] * m * PRICE[lvl] / COST[lvl])}
	var mat := roundf(maxf(float(d["mat"]), 30.0 * d["w"] if lvl > 1 else 0.0) * m)
	if mat > 0.0:
		p["mat"] = mat
	var alloy: float = d.get("alloy", 0) * m
	if lvl > 2:
		alloy += 14.0 * d["w"] * COST[lvl] / 4.0
	if alloy > 0.0:
		p["alloy"] = roundf(alloy)
	var crys: float = d.get("crys", 0) * m
	if lvl > 4:
		crys += 8.0 * d["w"]
	if crys > 0.0:
		p["crys"] = roundf(crys)
	return p


func room_time(kind: String, lvl: int) -> float:
	return DeepData.ROOMS[kind]["time"] * [0.0, 1.0, 1.5, 2.4, 3.8, 6.0][lvl]


func room_reason(sim: Simulation, kind: String, f: int, c: int) -> String:
	var d: Dictionary = DeepData.ROOMS[kind]
	if not has(d.get("tech", "")):
		return Loc.t("Нужно исследование: %s") % Loc.t(DeepData.TECH[d["tech"]]["name"])
	if d.get("one", false) and rooms.any(func(r: Dictionary) -> bool: return r["kind"] == kind):
		return "Такой зал на базе один"
	var at := spot(kind, f, c)
	if at < 0:
		return Loc.t("Нужно пустых участков подряд: %d") % d["w"]
	if d.has("on") and find[_i(f, at)] != d["on"]:
		return "Ставится только на рудную жилу"
	return _site_reason(sim, room_cost(kind, 1))


func _site_reason(sim: Simulation, p: Dictionary) -> String:
	if sites() >= max_sites():
		return Loc.t("Монтажники заняты (%d)") % max_sites()
	if sim.economy.money < p["money"]:
		return Loc.t("Не хватает %d тыс.") % ceili(p["money"] - sim.economy.money)
	return _lack(p)


func place(sim: Simulation, kind: String, f: int, c: int) -> bool:
	if room_reason(sim, kind, f, c) != "":
		return false
	_pay(sim, room_cost(kind, 1))
	rooms.append({"id": next_id, "kind": kind, "f": f, "c": spot(kind, f, c), "w": DeepData.ROOMS[kind]["w"], "lvl": 0, "t": 0.0, "dur": room_time(kind, 1)})
	next_id += 1
	_map_rooms()
	_haul(sim, DeepData.ROOMS[kind]["w"])
	changed.emit("rooms")
	return true


func upgrade_reason(sim: Simulation, r: Dictionary) -> String:
	if building(r):
		return "Уже строится"
	if r["lvl"] >= DeepData.ROOMS[r["kind"]]["max"]:
		return "Максимальный уровень"
	return _site_reason(sim, room_cost(r["kind"], r["lvl"] + 1))


func upgrade(sim: Simulation, r: Dictionary) -> bool:
	if upgrade_reason(sim, r) != "":
		return false
	_pay(sim, room_cost(r["kind"], r["lvl"] + 1))
	r["t"] = 0.0
	r["dur"] = room_time(r["kind"], r["lvl"] + 1)
	_haul(sim, r["lvl"])
	changed.emit("rooms")
	return true


## Разобрать зал: половина денег и материалов назад.
func scrap(sim: Simulation, r: Dictionary) -> void:
	for l in range(1, r["lvl"] + 1):
		var p := room_cost(r["kind"], l)
		sim.economy.money += p["money"] * 0.4
		stock["mat"] += p.get("mat", 0.0) * 0.5
		stock["alloy"] += p.get("alloy", 0.0) * 0.5
	for m in crew(r["id"]):
		m["room"] = 0
	rooms.erase(r)
	_map_rooms()
	changed.emit("rooms")
	refresh(sim)


func _haul(sim: Simulation, n: int) -> void:
	for i in ceili(n * 0.5):
		sim.traffic.hidden_in(sim)


func _step_sites(sim: Simulation, dt: float) -> void:
	if sim.quiet or lock > 0.0:
		return
	for r in rooms:
		if not building(r):
			continue
		r["t"] += dt
		if r["t"] >= r["dur"]:
			r["t"] = r["dur"]
			r["lvl"] += 1
			sim.log_event("good", "Готово: %s, ур. %d", [DeepData.ROOMS[r["kind"]]["name"], r["lvl"]])
			changed.emit("rooms")
			refresh(sim)


func slots(r: Dictionary) -> int:
	if DeepData.ROOMS[r["kind"]]["crew"] == "" or not ready(r):
		return 0
	return r["w"] + r["lvl"] / 2


## Соседи, которые помогают этому залу.
func helpers(r: Dictionary) -> Array:
	var out: Array = []
	for o in rooms:
		if o["f"] == r["f"] and (o["c"] + o["w"] == r["c"] or r["c"] + r["w"] == o["c"]) and ready(o) and o["kind"] in NEAR.get(r["kind"], []):
			out.append(o)
	return out


func has_air(f: int) -> bool:
	return f < air()


func air() -> int:
	var n := FREE_AIR
	for r in rooms:
		if r["kind"] == "vent" and ready(r):
			n += EFF["vent"][r["lvl"]]
	return n


func pumping() -> int:
	return _sum("pump")


func _sum(kind: String) -> int:
	var n := 0
	for r in rooms:
		if r["kind"] == kind and ready(r):
			n += EFF[kind][r["lvl"]]
	return n


func beds() -> int:
	var n := 3
	for r in rooms:
		if r["kind"] == "quarters" and ready(r):
			n += EFF["quarters"][r["lvl"]] + int(k("beds"))
	return n


# --- Люди ---

func crew(room: int) -> Array:
	return staff.filter(func(m: Dictionary) -> bool: return m["room"] == room and m["trip"] == 0 and m["hurt"] <= 0.0)


func assigned(room: int) -> Array:
	return staff.filter(func(m: Dictionary) -> bool: return m["room"] == room)


func trait_of(m: Dictionary) -> Dictionary:
	return DeepData.TRAITS.get(m["tr"], {})


## Сколько стоит человек в деле: 1.0 — средний опытный работник.
func strength(m: Dictionary, skill: String, f: int, mates: int) -> float:
	var t := trait_of(m)
	var v: float = (0.4 + 0.12 * float(m["sk"][skill])) * (0.5 + m["mood"] / 100.0)
	v *= 1.0 + float(t.get("work", 0.0)) + float(t.get("deep", 0.0)) * f
	if t.has("solo") and mates <= 1:
		v *= 1.0 + t["solo"]
	if t.has("dark") and f >= 10:
		v *= 0.5
	return v


func dig_slots() -> int:
	return 2 + 2 * max_faces()


func assign(sim: Simulation, m: Dictionary, room: int) -> bool:
	if room == m["room"]:
		return false
	if room == -1:
		if assigned(-1).size() >= dig_slots():
			return false
	elif room > 0:
		var r := room_by(room)
		if r.is_empty() or assigned(room).size() >= slots(r):
			return false
	m["room"] = room
	refresh(sim)
	changed.emit("staff")
	return true


## Насколько залу сейчас нужны руки: чего не хватает базе, то и важнее.
func _worth(sim: Simulation, r: Dictionary) -> float:
	var kind: String = r["kind"]
	var out: Dictionary = DeepData.ROOMS[kind]["out"] if DeepData.ROOMS[kind].has("out") else {}
	for n: String in DeepData.ROOMS[kind].get("use", {}):
		if stock.has(n) and n != "crys" and stock[n] <= 5.0 and rates[n] <= 0.0:
			return 0.15 # нет сырья
	var v := 1.0
	match kind:
		"kitchen", "farm":
			v = 2.6 if rates["food"] < 3.0 else 1.0 if rates["food"] < 0.25 * staff.size() else 0.3
		"plant":
			v = 2.0 if sim.economy.net_income(sim) < 30.0 + 4.0 * staff.size() else 1.2
		"reactor":
			v = 3.0 if mw_make < mw_use * 1.1 else 0.4
		"medbay":
			v = 0.5
		"workshop":
			v = 1.6 if rates["mat"] < 10.0 + 10.0 * chapter() else 1.0
	for n: String in out:
		if n in ["mat", "ore", "alloy", "crys"] and stock[n] >= cap() * 0.9:
			v *= 0.3
	# В пустом зале один человек меняет больше, чем третий в полном.
	return v * (1.3 if assigned(r["id"]).is_empty() else 1.0)


## Снять всех с мест и расставить заново под то, чего базе не хватает.
func reshuffle(sim: Simulation) -> void:
	for m in staff:
		if can_go(m):
			m["room"] = 0
	refresh(sim)
	autofill(sim)


## Расставить свободных: кто где сильнее и где нужнее.
func autofill(sim: Simulation) -> int:
	var n := 0
	while true:
		var best := 0.0
		var who := {}
		var where := 0
		var places: Array = []
		for r in rooms:
			if assigned(r["id"]).size() < slots(r):
				places.append([r["id"], DeepData.ROOMS[r["kind"]]["crew"], _worth(sim, r)])
		if assigned(-1).size() < dig_slots():
			places.append([-1, "dig", 0.8])
		for m in staff:
			if m["room"] != 0:
				continue
			for p in places:
				var v: float = (1.0 + m["sk"][p[1]]) * p[2]
				if v > best:
					best = v
					who = m
					where = p[0]
		if who.is_empty() or not assign(sim, who, where):
			return n
		n += 1
	return n


func hire_cost(a: Dictionary) -> float:
	var top := 0
	for s in a["sk"]:
		top = maxi(top, a["sk"][s])
	return roundf((8.0 + 1.5 * top * top) * (1.0 + 0.08 * staff.size()))


func hire_reason(sim: Simulation, a: Dictionary) -> String:
	if staff.size() >= beds():
		return "Нет свободных мест. Нужна казарма"
	if sim.economy.money < hire_cost(a):
		return Loc.t("Не хватает %d тыс.") % ceili(hire_cost(a) - sim.economy.money)
	return ""


func hire(sim: Simulation, i: int) -> bool:
	if i < 0 or i >= applicants.size() or hire_reason(sim, applicants[i]) != "":
		return false
	var a: Dictionary = applicants.pop_at(i)
	sim.economy.money -= hire_cost(a)
	_join(sim, a)
	return true


func _join(sim: Simulation, a: Dictionary) -> void:
	staff.append(a)
	sim.log_event("good", "Новый человек на базе: %s", [a["n"]])
	changed.emit("staff")
	refresh(sim)


func fire(sim: Simulation, m: Dictionary) -> void:
	staff.erase(m)
	sim.log_event("info", "%s покидает базу", [m["n"]])
	changed.emit("staff")
	refresh(sim)


func person(rng: RandomNumberGenerator, lvl := 1, name := "") -> Dictionary:
	var sk := {}
	for s in DeepData.SKILLS:
		sk[s] = rng.randi_range(1, 3)
	var main: String = DeepData.SKILLS.keys()[rng.randi() % DeepData.SKILLS.size()]
	sk[main] = rng.randi_range(4, 6) + lvl - 1
	var pool := DeepData.TRAITS.keys()
	if chapter() == 0:
		pool.erase("spy")
	var tr: String = pool[rng.randi() % pool.size()]
	if name == "":
		name = "%s %s" % [DeepData.NAMES[rng.randi() % DeepData.NAMES.size()], DeepData.SURNAMES[rng.randi() % DeepData.SURNAMES.size()]]
	next_id += 1
	return {"id": next_id - 1, "n": name, "sk": sk, "main": main, "lvl": lvl, "xp": 0.0, "tr": tr, "room": 0, "mood": 60.0, "hurt": 0.0, "trip": 0, "known": not DeepData.TRAITS[tr].has("secret")}


func _people(sim: Simulation) -> void:
	next_people = 100.0
	applicants.clear()
	for i in 3 + mini(2, chapter() / 2):
		applicants.append(person(sim.rng, 1 + sim.rng.randi_range(0, chapter())))


func _hurt(sim: Simulation, n: int) -> void:
	for i in n:
		var pool := staff.filter(func(m: Dictionary) -> bool: return m["hurt"] <= 0.0 and not trait_of(m).has("safe"))
		if pool.is_empty():
			return
		var m: Dictionary = pool[sim.rng.randi() % pool.size()]
		m["hurt"] = 150.0
		if room_count("medbay") == 0:
			sim.intel.bump(sim, "accident", 5.0, "Скорую видели у скалы")
		sim.log_event("warn", "%s: травма, работать пока не может", [m["n"]])
	changed.emit("staff")


# --- Такт ---

func step(sim: Simulation, dt: float) -> void:
	lock = maxf(0.0, lock - dt)
	_step_dig(sim, dt)
	_step_sites(sim, dt)
	acc += dt
	if acc >= TICK:
		acc -= TICK
		refresh(sim)
		_produce(sim, TICK)
		_live(sim, TICK)
		_clocks(sim, TICK)
		_step_plan(sim)
		beat += 1
		if beat % 2 == 0:
			_check_quest(sim)


## Пересчёт мощностей и выпуска в минуту.
func refresh(sim: Simulation) -> void:
	mw_use = 0.0
	mw_make = 0.0
	rates = {"mat": 0.0, "food": 0.0, "sci": 0.0, "ore": 0.0, "alloy": 0.0, "crys": 0.0, "money": 0.0, "calm": k("calm"), "heal": 0.0, "watch": 0.0, "rock": 0.0}
	works = {}
	_teams = {}
	for m in staff:
		if m["trip"] == 0 and m["hurt"] <= 0.0:
			(_teams.get_or_add(m["room"], []) as Array).append(m)
	_air = air()
	for id in ["generator", "command", "medbay", "warehouse", "barracks", "canteen", "hangar"]:
		_levels[id] = _level(id)
	_hum = clampf((noise() - hush()) / (30.0 + 0.5 * noise()), 0.0, 1.0)
	for r in rooms:
		if ready(r):
			mw_use += DeepData.ROOMS[r["kind"]]["power"] * [0.0, 1.0, 1.4, 1.9, 2.6, 3.5][r["lvl"]]
			if r["kind"] == "power":
				mw_make += EFF["power"][r["lvl"]] * (1.0 + k("mw"))
	for r in rooms:
		if r["kind"] == "reactor" and ready(r):
			mw_make += 45.0 * LVL[r["lvl"]] * _force(r)
	var full := sim.power_capacity()
	var lit := clampf(full / maxf(sim.power_demand(), 0.1), 0.3, 1.0)
	var wet := 0.75 if water > pumping() else 1.0
	for r in rooms:
		var d: Dictionary = DeepData.ROOMS[r["kind"]]
		if not ready(r) or not d.has("out") or r["kind"] == "reactor":
			continue
		var v: float = _force(r) * LVL[r["lvl"]] * lit * wet
		works[r["id"]] = v
		if lock > 0.0 or building(r):
			v = 0.0
		if sim.quiet and r["kind"] in NOISY:
			v = 0.0
		# Нет сырья — зал стоит, но остального не портит.
		var use: Dictionary = d.get("use", {})
		for n in use:
			if n == "rock":
				if sim.economy.pile < 1.0:
					v *= 0.55
			elif n == "crys":
				if stock[n] <= CRYS_KEEP:
					v *= 0.4
			elif stock[n] <= 0.0:
				v = 0.0
		if v > 0.0:
			for n in use:
				if n != "crys" or stock[n] > CRYS_KEEP:
					rates[n] -= use[n] * v
		for n in d["out"]:
			var add: float = d["out"][n] * v * (1.0 + k("work")) * (1.0 + 0.1 * (number - 30))
			match n:
				"notes": rates["sci"] += add * notes
				"mat": rates["mat"] += add * (1.0 + k("mat"))
				"money": rates["money"] += add * (1.0 + k("money"))
				"calm": rates["calm"] += add / sqrt(LVL[r["lvl"]])
				_: rates[n] += add
	plant_income = rates["money"]
	pay = 0.0
	for m in staff:
		pay += (0.8 + 0.4 * m["lvl"]) * (1.0 + float(trait_of(m).get("pay", 0.0)))
		rates["food"] -= (1.0 + k("eat")) * (1.0 + float(trait_of(m).get("eat", 0.0)))


## Труд смены с учётом соседей, воздуха и глубины.
func _force(r: Dictionary) -> float:
	var skill: String = DeepData.ROOMS[r["kind"]]["crew"]
	var team: Array = _teams.get(r["id"], [])
	if team.is_empty():
		return 0.0
	var v := 0.0
	var mates := 1.0
	for m in team:
		v += strength(m, skill, r["f"], team.size())
		mates += float(trait_of(m).get("mates", 0.0))
	v *= mates * (1.0 + 0.12 * helpers(r).size())
	return v * (1.0 if r["f"] < _air else 0.5)


func _produce(sim: Simulation, dt: float) -> void:
	var day := dt / Catalog.DAY
	var top := cap()
	for n: String in stock:
		var add: float = rates[n] * day
		if n == "sci":
			stock[n] += add
			made[n] += add
		elif add > 0.0:
			if stock[n] < top:
				stock[n] = minf(top, stock[n] + add)
				made[n] += add
		else:
			stock[n] = maxf(0.0, stock[n] + add)
	made["money"] += rates["money"] * day
	sim.economy.pile = maxf(0.0, sim.economy.pile + rates["rock"] * day)
	sim.intel.suspicion = maxf(0.0, sim.intel.suspicion - calm() * day)
	hungry = stock["food"] <= 0.0 and rates["food"] < 0.0
	unpaid = sim.economy.money <= 0.0 and sim.economy.net_income(sim) < 0.0
	sim.economy.money = maxf(0.0, sim.economy.money)


## Настроение, к которому люди идут при нынешней жизни: [[причина, прибавка], ...].
func mood_parts() -> Array:
	var out: Array = [["Обычный день под горой", 55]]
	var joy := _sum("rest") * 10.0 / maxf(10.0, staff.size())
	for m in staff:
		joy += float(trait_of(m).get("all", 0))
	if joy > 0.0:
		out.append(["Отдых и компания", roundi(minf(joy, 30.0))])
	if k("mood") > 0.0:
		out.append(["Привычки базы", int(k("mood"))])
	if hungry:
		out.append(["Голод", -35])
	if unpaid:
		out.append(["Нечем платить", -25])
	if staff.size() > beds():
		out.append(["Спят по очереди", -15])
	if water > pumping():
		out.append(["Вода по колено", -10])
	var loud := 0
	for r in rooms:
		if r["kind"] == "quarters" and ready(r):
			for o in rooms:
				if ready(o) and o["kind"] in NOISY and o["f"] == r["f"] and (o["c"] + o["w"] == r["c"] or r["c"] + r["w"] == o["c"]):
					loud += 1
	if loud > 0:
		out.append(["Шум рядом с казармой", -5 * mini(loud, 3)])
	if absf(cheer) >= 1.0:
		out.append(["Последние события", roundi(cheer)])
	return out


func mood_target() -> float:
	var v := 0.0
	for p in mood_parts():
		v += p[1]
	return clampf(v, 0.0, 100.0)


func _live(sim: Simulation, dt: float) -> void:
	cheer = move_toward(cheer, 0.0, dt / 14.0)
	var goal := mood_target()
	var study := 1.0 + _sum("school") / 100.0
	var heal: float = 1.0 + rates["heal"] * 1.5
	for m in staff.duplicate():
		var t := trait_of(m)
		var want := goal
		if m["room"] > 0 and _air < DeepData.FLOORS and room_by(m["room"]).get("f", 0) >= _air:
			want -= 15.0
		m["mood"] = move_toward(m["mood"], clampf(want, 0.0, 100.0), dt * 0.35)
		if m["hurt"] > 0.0:
			m["hurt"] -= dt * heal
			if m["hurt"] <= 0.0:
				m["hurt"] = 0.0
				sim.log_event("info", "%s снова в строю", [m["n"]])
				changed.emit("staff")
			continue
		if (m["room"] != 0 or m["trip"] > 0) and m["lvl"] < 15:
			m["xp"] += dt * study * (1.0 + float(t.get("xp", 0.0)))
			if m["xp"] >= need_xp(m):
				m["xp"] = 0.0
				m["lvl"] += 1
				m["sk"][_job(m)] += 1
				sim.log_event("good", "%s: опыт вырос, ур. %d", [m["n"], m["lvl"]])
		sim.intel.suspicion += float(t.get("sus", 0.0)) * (-0.6 if m["tr"] == "spy" and flags.has("spy_ours") else 1.0) * dt / Catalog.DAY
		if m["mood"] < 12.0 and sim.rng.randf() < dt / 120.0:
			sim.log_event("bad", "%s не выдерживает и уходит", [m["n"]])
			sim.intel.bump(sim, "traffic", 4.0, "Бывший работник говорит лишнее")
			staff.erase(m)
			changed.emit("staff")


static func need_xp(m: Dictionary) -> float:
	return 100.0 * pow(m["lvl"], 1.35)


func _job(m: Dictionary) -> String:
	if m["room"] > 0:
		var r := room_by(m["room"])
		if not r.is_empty() and DeepData.ROOMS[r["kind"]]["crew"] != "":
			return DeepData.ROOMS[r["kind"]]["crew"]
	return "dig" if m["room"] == -1 else m["main"]


func _clocks(sim: Simulation, dt: float) -> void:
	next_people -= dt
	if next_people <= 0.0:
		_people(sim)
	_step_trips(sim, dt)
	_step_orders(sim, dt)
	if room_count("guard") > 0 and staff.any(func(m: Dictionary) -> bool: return not m["known"]):
		watch += rates["watch"] * dt / Catalog.DAY
		if watch >= 6.0:
			watch = 0.0
			for m in staff:
				if not m["known"]:
					m["known"] = true
					_ask("spy_found")
					break
	if not pending.is_empty():
		return
	next_event -= dt
	if next_event <= 0.0 and lock <= 0.0:
		next_event = sim.rng.randf_range(210.0, 330.0)
		var pool := _event_pool()
		if pool.is_empty():
			used = used.filter(func(e: String) -> bool: return DeepStory.EVENTS[e].get("story", false) or DeepStory.EVENTS[e].has("need"))
			pool = _event_pool()
		if not pool.is_empty():
			_ask(pool[sim.rng.randi() % pool.size()])


func _event_pool() -> Array:
	return DeepStory.EVENTS.keys().filter(func(e: String) -> bool:
		var d: Dictionary = DeepStory.EVENTS[e]
		return not d.get("story", false) and not e in used and chapter() >= int(d.get("act", 0)) and (not d.has("need") or flags.has(d["need"])) and staff.size() >= 2)


func _ask(id: String) -> void:
	pending.append(id)
	if not id in used:
		used.append(id)
	asked.emit(id)


## Ответ на событие. Возвращает текст последствия.
func choose(sim: Simulation, id: String, n: int) -> Dictionary:
	if not id in pending:
		return {}
	pending.erase(id)
	var o: Dictionary = DeepStory.EVENTS[id]["opts"][n]
	# Со временем цены в событиях растут вместе с базой.
	var scale := 1.0 if DeepStory.EVENTS[id].get("story", false) else 1.0 + 0.6 * maxi(0, chapter() - int(DeepStory.EVENTS[id].get("act", 0)))
	var g := {}
	for key in o.get("gain", {}):
		g[key] = roundf(o["gain"][key] * scale)
	give(sim, g)
	sim.intel.suspicion = clampf(sim.intel.suspicion + float(o.get("sus", 0)), 0.0, 95.0)
	cheer = clampf(cheer + float(o.get("mood", 0)), -30.0, 30.0)
	for m in staff:
		m["mood"] = clampf(m["mood"] + float(o.get("mood", 0)), 0.0, 100.0)
	if o.has("hire"):
		var h: Dictionary = o["hire"]
		var p := person(sim.rng, int(h.get("lvl", 1 + chapter())), h.get("n", ""))
		if h.has("main"):
			p["main"] = h["main"]
			p["sk"][h["main"]] = 6 + int(h["lvl"])
			p["tr"] = h["tr"]
			p["known"] = true
		_join(sim, p)
	if o.has("hurt"):
		_hurt(sim, o["hurt"])
	if o.has("leave"):
		if o["leave"] is String: # уходит разоблачённый
			for m in staff.duplicate():
				if m["tr"] == o["leave"] and m["known"]:
					fire(sim, m)
		elif not staff.is_empty():
			fire(sim, staff[sim.rng.randi() % staff.size()])
	if o.has("flag"):
		flags[o["flag"]] = 1
	flags["did_" + id] = 1
	if id == "door":
		ending = o["flag"]
	refresh(sim)
	return {"text": o["r"], "gain": g, "sus": int(o.get("sus", 0)), "mood": int(o.get("mood", 0))}


# --- Вылазки и заказы ---

func max_trips() -> int:
	var n := 0
	for r in rooms:
		if r["kind"] == "command" and ready(r):
			n += EFF["command"][r["lvl"]]
	return n


func _step_trips(sim: Simulation, dt: float) -> void:
	for a in away.duplicate():
		a["t"] += dt
		if a["t"] >= a["dur"]:
			away.erase(a)
			_return(sim, a)
	if max_trips() == 0:
		return
	next_trip -= dt
	if next_trip <= 0.0 or trips.is_empty():
		next_trip = 200.0
		trips.clear()
		var pool := range(DeepData.TRIPS.size()).filter(func(i: int) -> bool: return DeepData.TRIPS[i]["act"] <= chapter())
		pool = pool.slice(maxi(0, pool.size() - 9))
		for n in 3:
			if pool.is_empty():
				break
			var i: int = pool.pop_at(sim.rng.randi() % pool.size())
			trips.append({"i": i, "need": 7 + 4 * chapter() + sim.rng.randi_range(-2, 4), "dur": sim.rng.randf_range(70.0, 110.0) + 20.0 * chapter(), "k": sim.rng.randf_range(0.8, 1.3) * (1.0 + 0.7 * maxi(0, chapter() - DeepData.TRIPS[i]["act"]))})


func trip_chance(o: Dictionary, team: Array) -> float:
	var skill: String = DeepData.TRIPS[o["i"]]["skill"]
	var sum := 0.0
	for m in team:
		sum += m["sk"][skill]
	return clampf(0.75 * sum / float(o["need"]) + k("luck") + _sum("hangar") / 100.0, 0.05, 0.97) if not team.is_empty() else 0.0


func trip_gain(o: Dictionary) -> Dictionary:
	var g := {}
	for n in DeepData.TRIPS[o["i"]]["gain"]:
		g[n] = roundf(DeepData.TRIPS[o["i"]]["gain"][n] * o["k"]) if n != "calm" else DeepData.TRIPS[o["i"]]["gain"][n]
	return g


func can_go(m: Dictionary) -> bool:
	return m["trip"] == 0 and m["hurt"] <= 0.0


func send(sim: Simulation, o: Dictionary, team: Array) -> bool:
	if not o in trips or team.is_empty() or team.size() > 4 or away.size() >= max_trips() or not team.all(can_go):
		return false
	trips.erase(o)
	var a := o.duplicate()
	a["t"] = 0.0
	a["dur"] = o["dur"] * (0.7 if room_count("hangar") > 0 else 1.0)
	a["ok"] = trip_chance(o, team)
	a["ids"] = team.map(func(m: Dictionary) -> int: return m["id"])
	for m in team:
		m["trip"] = next_id
	a["id"] = next_id
	next_id += 1
	away.append(a)
	sim.log_event("info", "Группа ушла: %s", [DeepData.TRIPS[o["i"]]["name"]])
	refresh(sim)
	changed.emit("staff")
	return true


func _return(sim: Simulation, a: Dictionary) -> void:
	var team := staff.filter(func(m: Dictionary) -> bool: return m["id"] in a["ids"])
	for m in team:
		m["trip"] = 0
		m["xp"] += 60.0
	if sim.rng.randf() < a["ok"]:
		trips_done += 1
		var g := trip_gain(a)
		give(sim, g)
		sim.log_event("good", "Вылазка удалась. %s", [g])
	else:
		sim.intel.bump(sim, "traffic", 5.0, "Вылазка сорвалась, группу видели")
		if not team.is_empty() and sim.rng.randf() < 0.6:
			var m: Dictionary = team[sim.rng.randi() % team.size()]
			if not trait_of(m).has("safe"):
				m["hurt"] = 120.0
	changed.emit("staff")


func _step_orders(sim: Simulation, dt: float) -> void:
	for o in orders.duplicate():
		o["t"] -= dt
		if o["t"] <= 0.0:
			orders.erase(o)
	next_order -= dt
	if next_order > 0.0 or chapter() < 1:
		return
	next_order = sim.rng.randf_range(120.0, 200.0)
	if orders.size() >= 3:
		return
	var kinds: Array = ["mat", "food"]
	if made["alloy"] > 0.0:
		kinds += ["alloy", "alloy", "ore"]
	if made["crys"] > 40.0:
		kinds.append("crys")
	var n: String = kinds[sim.rng.randi() % kinds.size()]
	# Просят примерно то, что база делает минут за шесть.
	var many := maxf({"mat": 40.0, "food": 40.0, "ore": 40.0, "alloy": 15.0, "crys": 4.0}[n], _gross(n) * sim.rng.randf_range(3.0, 7.0))
	many = roundf(minf(many, cap() * 0.8) / 5.0) * 5.0 if n != "crys" else roundf(minf(many, stock["crys"] * 0.5 + 4.0))
	var price: float = {"mat": 1.5, "food": 1.0, "ore": 1.6, "alloy": 3.6, "crys": 11.0}[n]
	orders.append({"k": n, "n": many, "pay": roundf(many * price * sim.rng.randf_range(0.9, 1.5)), "t": 420.0})
	sim.log_event("info", "Новый заказ: %s, %d", [DeepData.STOCK_NAMES[n], int(many)])


func _gross(n: String) -> float:
	var v := 0.0
	for r in rooms:
		var out: Dictionary = DeepData.ROOMS[r["kind"]].get("out", {})
		if out.has(n):
			v += out[n] * float(works.get(r["id"], 0.0))
	return v


func deliver(sim: Simulation, o: Dictionary) -> bool:
	if not o in orders or stock[o["k"]] < o["n"]:
		return false
	orders.erase(o)
	stock[o["k"]] -= o["n"]
	give(sim, {"money": o["pay"]})
	flags["orders"] = int(flags.get("orders", 0)) + 1
	sim.log_event("good", "Заказ сдан: +%d тыс. $", [int(o["pay"])])
	return true


# --- Исследования ---

func tech_reason(id: String) -> String:
	var t: Dictionary = DeepData.TECH[id]
	if has(id):
		return "Изучено"
	for n in t["need"]:
		if not has(n):
			return Loc.t("Сначала: %s") % Loc.t(DeepData.TECH[n]["name"])
	if chapter() < int(t.get("act", 0)):
		return Loc.t("Откроется в главе «%s»") % Loc.t(DeepStory.ACTS[t["act"]])
	if stock["sci"] < t["cost"]:
		return Loc.t("Не хватает: %s %d") % [Loc.low(Loc.t("Наука")), ceili(t["cost"] - stock["sci"])]
	return ""


func learn(sim: Simulation, id: String) -> bool:
	if tech_reason(id) != "":
		return false
	stock["sci"] -= DeepData.TECH[id]["cost"]
	techs.append(id)
	_recount()
	if DeepData.TECH[id].get("k", {}).has("sight"):
		_look_around()
		changed.emit("grid")
	sim.log_event("good", "Изучено: %s", [DeepData.TECH[id]["name"]])
	refresh(sim)
	return true


# --- Сюжет ---

## Прогресс задания: [[текст, есть, нужно], ...].
func goal_parts(sim: Simulation, q: Dictionary) -> Array:
	var out: Array = []
	var g: Dictionary = q["goal"]
	for key: String in g:
		match key:
			"dug": out.append([Loc.t("Выкопать участков"), dug.count(1) - depth() - 2, g[key]])
			"depth": out.append([Loc.t("Углубить ствол до −%d м") % DeepData.metres(g[key] - 1), depth(), g[key]])
			"room": out.append([Loc.t("Построить: %s") % Loc.t(DeepData.ROOMS[g[key]]["name"]), room_count(g[key]), int(g.get("n", 1))])
			"surf": out.append([Loc.t("Построить наверху: %s") % Loc.t(Catalog.item(g[key])["name"]), sim.level_of(g[key]), 1])
			"staff": out.append([Loc.t("Людей на базе"), staff.size(), g[key]])
			"techs": out.append([Loc.t("Провести исследований"), techs.size(), g[key]])
			"trips": out.append([Loc.t("Удачных вылазок"), trips_done, g[key]])
			"notes": out.append([Loc.t("Найти записей"), notes, g[key]])
			"go": out.append([Loc.t("Удачных вылазок с начала задания"), trips_done - int(since.get("trips", 0)), g[key]])
			"up": out.append([Loc.t("Залов уровня %d и выше") % g["lvl"], rooms.filter(func(r: Dictionary) -> bool: return r["lvl"] >= g["lvl"]).size(), g[key]])
			"mood": out.append([Loc.t("Настроение на базе, %"), roundi(mood_target()), g[key]])
			"make":
				for n in g[key]:
					out.append([Loc.t("Получить: %s") % Loc.low(Loc.t(DeepData.STOCK_NAMES[n])), int(made[n] - since.get(n, 0.0)), g[key][n]])
			"choice": out.append([Loc.t("Ответить"), 1 if flags.has("did_" + g[key]) else 0, 1])
			"made":
				for n in g[key]:
					out.append([Loc.t("Получить всего: %s") % Loc.low(Loc.t(DeepData.STOCK_NAMES[n])), int(made[n]), g[key][n]])
	return out


func _check_quest(sim: Simulation) -> void:
	if quest >= DeepStory.QUESTS.size():
		return
	var q: Dictionary = DeepStory.QUESTS[quest]
	if q["goal"].has("choice") and not flags.has("did_" + q["goal"]["choice"]) and not q["goal"]["choice"] in pending:
		_ask(q["goal"]["choice"])
	for p in goal_parts(sim, q):
		if p[1] < p[2]:
			return
	var was := chapter()
	give(sim, q["gain"])
	sim.log_event("good", "Задание выполнено: %s", [q["title"]])
	quest += 1
	since = made.duplicate()
	since["trips"] = trips_done
	if quest < DeepStory.QUESTS.size():
		told.emit(quest)
		if chapter() != was:
			act_begun.emit(chapter())


# --- Связь с ядром ---

## Залы глубины отвечают за те же вещи, что и залы обычной игры.
func level(id: String) -> int:
	return _levels.get(id, 0)


func _level(id: String) -> int:
	var pair: Array = {"generator": ["power", 3], "command": ["command", 1], "medbay": ["medbay", 2], "warehouse": ["store", 2],
		"barracks": ["quarters", 2], "canteen": ["kitchen", 2], "hangar": ["hangar", 2]}.get(id, [])
	if pair.is_empty():
		return 0
	var best := 0
	for r in rooms:
		if r["kind"] == pair[0]:
			best = maxi(best, r["lvl"])
	return mini(best, pair[1])


func power() -> Vector2:
	return Vector2(mw_use, mw_make)


func income(_sim: Simulation) -> float:
	return plant_income


func wages(_sim: Simulation) -> float:
	return pay


func heat(sim: Simulation, h: float) -> float:
	# Большая база греет сильнее, но не бесконечно: иначе теплообменник терял бы смысл.
	return h if h < 50.0 else 50.0 + 12.0 * log(h / 50.0)


func evidence() -> Array[String]:
	return ["hum"]


## Чем больше база, тем слышнее. Глушат радиоузлы и охрана, на время проверки — режим тишины.
func noise() -> float:
	var v := 3.0 * faces.size() + 0.35 * staff.size() + 0.5 * depth()
	for r in rooms:
		if ready(r):
			v += (1.6 if r["kind"] in NOISY else 0.5) * r["lvl"]
	return v


func hush() -> float:
	var v := 14.0
	for r in rooms:
		if ready(r) and _teams.has(r["id"]):
			if r["kind"] == "radio":
				v += 9.0 * LVL[r["lvl"]]
			elif r["kind"] in ["command", "guard"]:
				v += 4.0 * LVL[r["lvl"]]
	return v


func measure(sim: Simulation, ev: Dictionary) -> void:
	ev["hum"] = _hum * (0.3 if sim.quiet else 1.0)
	if k("ghost") > 0.0:
		for n in ev:
			ev[n] *= 1.0 - k("ghost")


func gap() -> float:
	return 1.0 + k("gap")


## Один радиоузел прячет хорошо, пятый уже почти ничего не добавляет: совсем забыть о проверках нельзя.
func calm() -> float:
	return minf(rates["calm"], 2.5) + 0.3 * maxf(0.0, rates["calm"] - 2.5)


## Насколько внимательно смотрят на гору: в начале прощают почти всё.
func pressure() -> float:
	return [0.45, 0.75, 1.0, 1.1, 1.25, 1.4][chapter()]


## Сто процентов подозрения — облава, а не конец.
func caught(sim: Simulation) -> bool:
	raids += 1
	var part := 0.4 * (1.0 - k("raid")) / (1.0 + 0.3 * _guards())
	for n in ["mat", "food", "ore", "alloy", "crys"]:
		stock[n] *= 1.0 - part
	sim.economy.money *= 1.0 - part
	sim.intel.suspicion = 35.0
	sim.intel.event = {}
	sim.intel.next_event = 160.0
	lock = 40.0
	cheer = maxf(-30.0, cheer - 12.0)
	sim.log_event("bad", "Облава! Вынесли %d%% запасов, залы встали", [roundi(part * 100.0)])
	_ask("raid")
	return true


func _guards() -> int:
	var n := 0
	for r in rooms:
		if r["kind"] == "guard":
			n += r["lvl"]
	return n


## Сколько наработано, пока игра была закрыта.
func away_gain(sim: Simulation, seconds: float) -> Dictionary:
	var minutes := minf(seconds / 60.0, OPEN_MAX)
	if minutes < 10.0 or staff.is_empty():
		return {}
	refresh(sim)
	var g := {"money": roundf(maxf(0.0, sim.economy.net_income(sim)) * minutes * 0.08)}
	for n: String in ["mat", "food", "sci", "ore", "alloy"]:
		var v := roundf(maxf(0.0, rates[n]) * minutes * 0.08)
		if n != "sci":
			v = minf(v, maxf(0.0, floorf(cap() - stock[n])))
		if v >= 1.0:
			g[n] = v
	give(sim, g)
	sim.intel.suspicion = maxf(0.0, sim.intel.suspicion - minf(20.0, minutes / 12.0))
	return g


## Что сейчас мешает базе: [[текст, серьёзность], ...].
func troubles(sim: Simulation) -> Array:
	var out: Array = []
	if lock > 0.0:
		out.append([Loc.t("Облава: залы стоят ещё %d с") % ceili(lock), "bad"])
	if hungry:
		out.append([Loc.t("Еда кончилась"), "bad"])
	elif rates["food"] < -0.5 and stock["food"] < -rates["food"] * 2.0:
		out.append([Loc.t("Еды на %d с") % int(stock["food"] / -rates["food"] * 60.0), "warn"])
	if unpaid:
		out.append([Loc.t("Нечем платить людям"), "bad"])
	if sim.economy.money < 15.0 and SELL.keys().any(func(n: String) -> bool: return stock[n] > maxf(cap() * 0.5, sell_size(n))):
		out.append([Loc.t("Деньги кончаются, а запасы есть: продайте излишки в «Делах»"), "info"])
	if sim.power_demand() > sim.power_capacity() + 0.5:
		out.append([Loc.t("Не хватает энергии: %d МВт") % ceili(sim.power_demand() - sim.power_capacity()), "bad"])
	if water > pumping():
		out.append([Loc.t("Вода прибывает: нужно откачки %d, есть %d") % [water, pumping()], "warn"])
	for r in rooms:
		if ready(r) and not has_air(r["f"]):
			out.append([Loc.t("Внизу нечем дышать: воздуха хватает до −%d м") % DeepData.metres(air() - 1), "warn"])
			break
	var idle := staff.filter(func(m: Dictionary) -> bool: return m["room"] == 0 and m["trip"] == 0).size()
	if idle > 0:
		out.append([Loc.t("Без дела: %d") % idle, "info"])
	if faces.is_empty() and depth() < DeepData.FLOORS:
		out.append([Loc.t("Бригада проходчиков ждёт"), "info"])
	return out


func stat(_sim: Simulation, key: String) -> float:
	match key:
		"depth": return depth()
		"staff": return staff.size()
	return 0.0


# --- Сохранение ---

const NUMS := ["number", "notes", "quest", "trips_done", "raids", "next_id", "next_event", "next_people", "next_trip", "next_order", "cheer", "lock", "watch", "water", "acc", "beat"]
const LISTS := ["dug", "known", "find", "faces", "plan", "rooms", "staff", "applicants", "trips", "away", "orders", "techs", "pending", "used"]
const DICTS := ["stock", "made", "flags", "since"]


func to_dict() -> Dictionary:
	var d := {"ending": ending}
	for n in NUMS:
		d[n] = get(n)
	for n in LISTS + DICTS:
		d[n] = get(n).duplicate(true)
	return d


## После загрузки выпуск и зарплаты нужны сразу, до первого такта.
func loaded(sim: Simulation) -> void:
	refresh(sim)


func validate(d: Dictionary) -> String:
	for n in NUMS:
		if not Simulation._num(d.get(n)):
			return n
	for n in LISTS:
		if not d.get(n) is Array:
			return n
	for n in DICTS:
		if not d.get(n) is Dictionary or not d[n].values().all(Simulation._num):
			return n
	if not d.get("ending") is String or d["ending"] != "" and not DeepStory.ENDINGS.has(d["ending"]):
		return "ending"
	if not d["stock"].has_all(stock.keys()) or not d["made"].has_all(made.keys()):
		return "stock"
	if d["quest"] < 0 or d["quest"] > DeepStory.QUESTS.size():
		return "quest"
	var n := DeepData.FLOORS * DeepData.COLS
	if d["dug"].size() != n or d["known"].size() != n or d["find"].size() != n:
		return "grid"
	if not d["dug"].all(Simulation._num) or not d["known"].all(Simulation._num):
		return "grid"
	if not d["plan"].all(func(x: Variant) -> bool: return Simulation._num(x) and x >= 0 and x < n):
		return "plan"
	if not d["find"].all(func(x: Variant) -> bool: return x is String and (x == "" or DeepData.FINDS.has(x))):
		return "find"
	if not d["techs"].all(func(x: Variant) -> bool: return x is String and DeepData.TECH.has(x)):
		return "techs"
	for list in ["pending", "used"]:
		if not d[list].all(func(x: Variant) -> bool: return x is String and DeepStory.EVENTS.has(x)):
			return list
	for x in d["faces"]:
		if not _has_nums(x, ["f", "c", "t", "dur"]) or not inside(int(x["f"]), int(x["c"])) or x["dur"] <= 0.0:
			return "faces"
	for x in d["rooms"]:
		if not _has_nums(x, ["id", "f", "c", "w", "lvl", "t", "dur"]) or not DeepData.ROOMS.has(x.get("kind")):
			return "rooms"
		if x["dur"] <= 0.0 or x["lvl"] < 0 or x["lvl"] > 5 or not inside(int(x["f"]), int(x["c"])) or x["w"] < 1 or not inside(int(x["f"]), int(x["c"] + x["w"] - 1)):
			return "rooms.place"
	for list in ["staff", "applicants"]:
		for x in d[list]:
			if not _has_nums(x, ["id", "lvl", "xp", "room", "mood", "hurt", "trip"]) or not x.get("n") is String or not x.get("known") is bool:
				return list
			if not DeepData.TRAITS.has(x.get("tr")) or not DeepData.SKILLS.has(x.get("main")) or not x.get("sk") is Dictionary or not _has_nums(x["sk"], DeepData.SKILLS.keys()):
				return list + ".sk"
	for list in ["trips", "away"]:
		for x in d[list]:
			if not _has_nums(x, ["i", "need", "dur", "k"] + (["t", "ok", "id"] if list == "away" else [])) or x["i"] < 0 or x["i"] >= DeepData.TRIPS.size() or x["need"] <= 0.0:
				return list
			if list == "away" and (not x.get("ids") is Array or not x["ids"].all(Simulation._num)):
				return "away.ids"
	for x in d["orders"]:
		if not _has_nums(x, ["n", "pay", "t"]) or not stock.has(x.get("k")):
			return "orders"
	return ""


static func _has_nums(d: Variant, keys: Array) -> bool:
	return d is Dictionary and keys.all(func(key: String) -> bool: return Simulation._num(d.get(key)))


func from_dict(d: Dictionary) -> void:
	for n in NUMS:
		set(n, int(d[n]) if get(n) is int else float(d[n]))
	for n in ["dug", "known"]:
		var a: Array[int] = []
		for x in d[n]:
			a.append(int(x))
		set(n, a)
	var texts: Array[String] = []
	texts.assign(d["find"])
	find = texts
	plan = d["plan"].map(func(x: Variant) -> int: return int(x))
	for n in ["techs", "pending", "used"]:
		set(n, d[n].duplicate())
	for n in ["faces", "rooms", "staff", "applicants", "trips", "away", "orders"]:
		set(n, d[n].map(_whole))
	for n in stock:
		stock[n] = float(d["stock"][n])
		made[n] = float(d["made"][n])
	made["money"] = float(d["made"]["money"])
	flags = _whole(d["flags"])
	since = d["since"].duplicate()
	ending = d["ending"]
	_map_rooms()
	_recount()


## JSON отдаёт все числа дробными, а номера и участки нужны целыми.
static func _whole(d: Dictionary) -> Dictionary:
	var out := {}
	for key in d:
		var v: Variant = d[key]
		if key in ["t", "dur", "xp", "mood", "hurt", "k", "ok", "pay", "n"] and Simulation._num(v):
			out[key] = float(v)
		elif v is float:
			out[key] = int(v)
		elif v is Dictionary:
			out[key] = _whole(v)
		elif v is Array:
			out[key] = v.map(func(x: Variant) -> Variant: return int(x) if x is float else x)
		else:
			out[key] = v
	return out
