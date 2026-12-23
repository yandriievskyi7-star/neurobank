class_name DeepBot
extends RefCounted
## Игрок для «Глубины»: чинит, что болит, ведёт задание, копит на исследования. Нужен, чтобы мерить темп.

var s: Simulation
var r: DeepRules
var marks: Array = [] # [минута, что случилось]
var idle := 0.0 # самое долгое время без единого действия игрока
var decisions := 0
var t_sim := 0.0
var t_bot := 0.0
var _last := 0.0
var _shuffled := 0.0
var _rng := RandomNumberGenerator.new()
var lazy := 1.0 # во сколько раз реже смотрит на базу


func _init(seed_value: int) -> void:
	s = Simulation.new(seed_value, "", LevelDef.DEEP)
	r = s.rules
	_rng.seed = seed_value


func did(what := "") -> void:
	decisions += 1
	idle = maxf(idle, s.time - _last)
	_last = s.time
	if what != "":
		marks.append([s.time / 60.0, what])


func run(minutes: float) -> void:
	var stop := s.time + minutes * 60.0
	while s.time < stop:
		var t := Time.get_ticks_usec()
		s.advance(4.0 * lazy)
		var u := Time.get_ticks_usec()
		think()
		t_sim += (u - t) / 1000.0
		t_bot += (Time.get_ticks_usec() - u) / 1000.0


func think() -> void:
	_surface()
	for id in r.pending.duplicate():
		var n: int = DeepStory.EVENTS[id]["opts"].size()
		var pick := _rng.randi() % n
		r.choose(s, id, pick)
		did()
	var act := r.chapter()
	_tech()
	_buy()
	_people()
	_rooms()
	_dig()
	for o in r.orders.duplicate():
		if r.stock[o["k"]] > o["n"] * 1.3 and r.deliver(s, o):
			did()
	if r.away.size() < r.max_trips():
		for t in r.trips.duplicate():
			var skill: String = DeepData.TRIPS[t["i"]]["skill"]
			var pool := r.staff.filter(r.can_go)
			pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sk"][skill] > b["sk"][skill])
			var team := pool.slice(0, 3)
			if pool.size() >= 6 and r.trip_chance(t, team) > 0.6 and r.send(s, t, team):
				did()
				break


## Задание просит постройку наверху: копит на неё, как и написано игроку.
func _surf() -> String:
	var id: String = DeepStory.QUESTS[r.quest]["goal"].get("surf", "") if r.quest < DeepStory.QUESTS.size() else ""
	return id if id != "" and s.level_of(id) == 0 and not s.is_building(id) else ""


func _surface() -> void:
	if s.economy.money < 30.0 + 40.0 * r.chapter():
		for n: String in DeepRules.SELL:
			if r.stock[n] > maxf(r.sell_size(n) * 2.5, r.cap() * 0.5) and r.sell(s, n):
				did()
				break
	if _surf() != "" and s.start_build(_surf()):
		did()
	var ev := s.intel.event
	var q: bool = not ev.is_empty() and (ev["phase"] == "active" or ev["t"] < 6.0) and s.intel.suspicion > 25.0
	if q != s.quiet:
		s.set_quiet(q)
	if s.intel.evidence["traffic"] > 0.15 and s.send_dummies():
		did()
	if s.intel.suspicion > 55.0 and s.hire_lawyer():
		did()
	for o in s.economy.offers.duplicate():
		if s.economy.accept(s, int(o["id"])):
			did()
	for id in ["sto", "camo", "crusher", "sto", "exchanger", "crusher", "logistics", "snowplow", "garage", "sto", "exchanger", "tunnel", "camo", "logistics", "tunnel", "crusher", "garage", "snowplow", "exchanger"]:
		if s.level_of(id) >= s.max_level(id) or s.is_building(id):
			continue
		if s.economy.money > s.cost_of(id, s.level_of(id) + 1) * 1.25 and s.start_build(id):
			did()
		break


func _tech() -> void:
	var best := ""
	for id: String in DeepData.TECH:
		if r.tech_reason(id) == "" and (best == "" or DeepData.TECH[id]["cost"] < DeepData.TECH[best]["cost"]):
			best = id
	# Сначала то, без чего не пройти пласт или задание.
	var goal := _wanted_tech()
	if goal != "" and r.tech_reason(goal) == "":
		best = goal
	elif goal != "" and best != "" and r.stock["sci"] - DeepData.TECH[best]["cost"] < DeepData.TECH[goal]["cost"] * 0.3 and DeepData.TECH[best]["cost"] > 80:
		return
	if best != "" and r.learn(s, best):
		did("исследование: " + DeepData.TECH[best]["name"])


func _wanted_tech() -> String:
	# Копит не только на текущее задание: смотрит и на те, что впереди.
	for q in range(r.quest, mini(r.quest + 7, DeepStory.QUESTS.size())):
		var id := _tech_for(DeepStory.QUESTS[q]["goal"])
		if id != "":
			return id
	return ""


func _tech_for(g: Dictionary) -> String:
	var want := ""
	if g.has("room"):
		want = DeepData.ROOMS[g["room"]].get("tech", "")
	elif g.has("depth") or g.has("notes"):
		want = DeepData.LAYERS[DeepData.layer(mini(r.depth(), DeepData.FLOORS - 1))]["tech"]
	while want != "" and not r.has(want):
		var miss := ""
		for n in DeepData.TECH[want]["need"]:
			if not r.has(n):
				miss = n
		if miss == "":
			return want
		want = miss
	return ""


func _people() -> void:
	while r.staff.size() < r.beds() and r.staff.size() < mini(60, 6 + r.chapter() * 6 + r.depth()):
		var hit := false
		for i in r.applicants.size():
			if s.economy.money > r.hire_cost(r.applicants[i]) * 1.5 and r.hire(s, i):
				did()
				hit = true
				break
		if not hit:
			break
	if r.rates["food"] < 0.0 and r.stock["food"] < 40.0:
		for m in r.staff:
			if m["room"] == -1:
				r.assign(s, m, 0)
	r.autofill(s)
	if s.time - _shuffled > 300.0:
		_shuffled = s.time
		r.reshuffle(s)
		did()


func _buy() -> void:
	if s.intel.evidence["traffic"] > 0.2 or s.intel.suspicion > 60.0:
		return
	if r.stock["mat"] < minf(r.cap() * 0.5, 40.0 + 250.0 * r.chapter()) and s.economy.money > r.supply_cost("mat") * 2.0 and r.buy(s, "mat"):
		did()
	if r.hungry and r.buy(s, "food"):
		did()


func _need() -> Array:
	var out: Array = []
	if s.power_demand() > s.power_capacity() - 3.0:
		out.append("reactor" if r.has("reactor") and r.room_count("reactor") < 3 else "power")
	if r.rates["food"] < 1.0:
		out.append("farm" if r.has("farm") else "kitchen")
	if r.water > r.pumping() and r.has("drain"):
		out.append("pump")
	if r.depth() > r.air() - 1 and r.has("vent"):
		out.append("vent")
	if r.quest < DeepStory.QUESTS.size():
		var g: Dictionary = DeepStory.QUESTS[r.quest]["goal"]
		if g.has("room") and r.room_count(g["room"]) == 0 and r.has(DeepData.ROOMS[g["room"]].get("tech", "")):
			out.append(g["room"])
		if g.has("staff") and r.beds() < g["staff"]:
			out.append("quarters")
	if r.beds() <= r.staff.size():
		out.append("quarters")
	if r.stock["mat"] > r.cap() * 0.9 or r.stock["alloy"] > r.cap() * 0.9:
		out.append("store")
	var a := r.chapter()
	for want: Array in [["workshop", 1 + a / 2], ["lab", 1 + (a + 1) / 2], ["store", 1 + a / 2], ["rest", 1 + a / 2], ["radio", 1], ["guard", 1], ["plant", a / 2 + 1], ["mine", maxi(1, a - 1)], ["smelter", maxi(1, a - 1)], ["school", 1], ["archive", 1], ["prism", 2], ["medbay", 1], ["hangar", 1]]:
		if r.has(DeepData.ROOMS[want[0]].get("tech", "")) and r.room_count(want[0]) < want[1]:
			out.append(want[0])
	return out


func _rooms() -> void:
	if _surf() != "":
		return
	if r.sites() >= r.max_sites():
		return
	for kind in _need():
		# Полупустых залов хватает: нужны люди, а не стены.
		if DeepData.ROOMS[kind]["crew"] != "" and r.rooms.filter(func(x: Dictionary) -> bool: return x["kind"] == kind and r.assigned(x["id"]).size() < r.slots(x)).size() > 1:
			continue
		var up := {}
		for x in r.rooms:
			if x["kind"] == kind and x["lvl"] > 0 and x["lvl"] < 5 and not r.building(x) and (up.is_empty() or x["lvl"] < up["lvl"]):
				up = x
		var target := {}
		for low in [false, true]: # сначала там, где есть воздух
			for f in r.depth():
				for c in DeepData.COLS:
					if target.is_empty() and r.spot(kind, f, c) >= 0 and (not DeepData.ROOMS[kind].has("on") or r.find[DeepRules._i(f, r.spot(kind, f, c))] == "ore") and (low or f < r.air()) and (kind == "mine" or low or r.find[DeepRules._i(f, c)] != "ore"):
						target = {"f": f, "c": c}
		var new_ok := not target.is_empty() and r.room_reason(s, kind, target["f"], target["c"]) == ""
		var up_ok := not up.is_empty() and r.upgrade_reason(s, up) == ""
		if up_ok and (target.is_empty() or r.room_cost(kind, up["lvl"] + 1)["money"] < r.room_cost(kind, 1)["money"] * 2.2 or not new_ok):
			r.upgrade(s, up)
			did()
			return
		if new_ok and r.place(s, kind, target["f"], target["c"]):
			did("зал: " + DeepData.ROOMS[kind]["name"])
			return
		return # копим на первое по важности
	# Всё есть — улучшаем самое слабое.
	var low := {}
	for x in r.rooms:
		if not r.building(x) and x["lvl"] > 0 and x["lvl"] < 5 and (low.is_empty() or x["lvl"] < low["lvl"]):
			low = x
	if not low.is_empty() and r.upgrade(s, low):
		did()


func _dig() -> void:
	if r.faces.size() >= r.max_faces():
		return
	var g: Dictionary = DeepStory.QUESTS[r.quest]["goal"] if r.quest < DeepStory.QUESTS.size() else {"dug": 999}
	var room := 0
	for f in r.depth():
		for c in DeepData.COLS:
			if r.is_open(f, c) and c != DeepRules.SHAFT and r.room_at(f, c).is_empty() and (r.is_open(f, c - 1) and c - 1 != DeepRules.SHAFT and r.room_at(f, c - 1).is_empty()):
				room += 1
	if g.has("depth") and r.depth() < g["depth"] and r.dig_reason(s, r.depth(), DeepRules.SHAFT) == "":
		r.dig(s, r.depth(), DeepRules.SHAFT)
		did()
		return
	var best := Vector2i(-1, -1)
	var v := -INF
	for f in r.depth():
		for c in DeepData.COLS:
			if r.is_open(f, c) or c == DeepRules.SHAFT or r.dig_reason(s, f, c) != "":
				continue
			var what := r.find[DeepRules._i(f, c)] if r.known[DeepRules._i(f, c)] else ""
			var score: float = {"note": 9.0, "cache": 5.0, "crys": 5.0, "cave": 3.0, "ore": 4.0, "water": -4.0, "gas": -3.0}.get(what, 0.0) - f * 0.1
			if g.get("room", "") == "mine" and what == "ore":
				score += 9.0
			if g.has("notes") and r.find[DeepRules._i(f, c)] == "note":
				score += 5.0
			if score > v:
				v = score
				best = Vector2i(f, c)
	if best.x >= 0 and (room < 4 or v > 2.0 or g.has("dug") or g.has("notes") or g.get("room", "") == "mine"):
		r.dig(s, best.x, best.y)
		did()
	elif (room < 4 or g.has("notes") or g.has("dug")) and r.dig_reason(s, r.depth(), DeepRules.SHAFT) == "":
		r.dig(s, r.depth(), DeepRules.SHAFT)
