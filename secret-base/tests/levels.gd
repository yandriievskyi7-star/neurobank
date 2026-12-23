extends SceneTree
## Уровни кампании: данные в порядке, решение есть, а игра «по-старому» не проходит.
## godot --headless --path . -s res://tests/levels.gd -- <data | номер> [зёрен]

## Уровни, где особенность только показывают: простая игра вправе победить.
const INTRO := [1, 6, 7]
## plan — порядок стройки знающего игрока, naive — того, кто не понял особенность места.
const PLAYS := {
	1: {"plan": ["sto", "camo", "crusher", "warehouse", "barracks"]},
	2: {"plan": ["tunnel", "crusher", "sto", "camo", "warehouse", "hangar"], "naive": ["warehouse", "sto", "camo", "hangar", "crusher"]},
	3: {"plan": ["sto", "camo", "crusher", "warehouse", "barracks", "canteen", "sto", "warehouse"]},
	4: {"plan": ["sto", "camo", "generator", "exchanger", "crusher", "sto", "generator", "barracks", "command"], "naive": ["sto", "camo", "crusher", "barracks", "sto", "generator", "generator", "command"]},
	5: {"plan": ["sto", "garage", "camo", "logistics", "crusher", "barracks", "garage", "canteen", "medbay"], "naive": ["sto", "barracks", "crusher", "canteen", "medbay", "camo", "garage", "garage"]},
	6: {"plan": []},
	7: {"plan": ["sto", "camo", "crusher", "warehouse", "barracks", "canteen"]},
	8: {"plan": ["sawmill", "camo", "sto", "crusher", "warehouse", "nursery", "barracks", "generator", "exchanger", "canteen", "nursery", "medbay"],
		"naive": ["sawmill", "camo", "sto", "crusher", "sawmill", "sto", "warehouse", "barracks", "generator", "exchanger", "canteen", "medbay"]},
	9: {"plan": ["sto", "camo", "crusher", "garage", "nursery", "sto", "hangar"], "naive": ["sto", "sawmill", "crusher", "garage", "sto", "hangar"]},
	10: {"plan": ["sto", "nursery", "camo", "crusher", "warehouse", "barracks", "generator", "nursery", "exchanger", "garage", "canteen", "medbay"],
		"naive": ["sto", "camo", "crusher", "sto", "warehouse", "logistics", "barracks", "generator", "garage", "canteen", "medbay"]},
	11: {"plan": ["sto", "camo", "crusher", "nursery", "warehouse", "generator", "exchanger", "crusher", "nursery", "generator", "hangar"],
		"naive": ["sto", "camo", "crusher", "warehouse", "generator", "sto", "generator", "crusher", "hangar"]},
	12: {"plan": ["sto", "camo", "nursery", "logistics", "warehouse", "barracks", "nursery", "generator", "logistics", "exchanger", "garage", "canteen", "medbay", "hangar"],
		"naive": ["sto", "camo", "sto", "warehouse", "barracks", "generator", "garage", "logistics", "canteen", "medbay", "sto", "exchanger", "hangar"]},
}

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failed += int(not ok)


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "data":
		_data()
	else:
		_level(a[0].to_int(), a[1].to_int() if a.size() > 1 else 20)
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	quit(1 if failed else 0)


func _data() -> void:
	for id in range(1, LevelDef.COUNT + 1):
		var d := LevelDef.by_id(id)
		var bad: Array[String] = []
		if d.is_empty():
			check(false, "уровень %d: файла нет" % id)
			continue
		for k: String in d:
			if not LevelDef.DEFAULTS.has(k):
				bad.append("лишнее поле " + k)
		for i: String in d["items"]:
			if not Catalog.ITEMS.has(i):
				bad.append("нет объекта " + i)
			for r: String in Catalog.item(i)["requires"]:
				if not r in d["items"]:
					bad.append("%s требует %s" % [i, r])
		for i: String in d["need"]:
			if not i in d["items"] or int(d["max_levels"].get(i, 9)) < int(d["need"][i]) or Catalog.max_level(i) < int(d["need"][i]):
				bad.append("цель недостижима: " + i)
		for t: String in d["pool"] + d["final"]:
			if not Intel.EVENTS.has(t):
				bad.append("нет проверки " + t)
		for k: String in d["bal"]:
			if not Balance.BASE.has(k):
				bad.append("нет числа " + k)
		var s := Simulation.new(1, "", id)
		for k: String in d["evidence"] + d["ev_k"].keys():
			if not k in s.intel.keys and k != "lift":
				bad.append("нет улики " + k)
		if s.cost_of("sto", 1) + s.cost_of("camo", 1) > s.economy.money:
			bad.append("денег на старте не хватает")
		if d["stars"].size() != 2:
			bad.append("звёзд не две")
		for list: Array in d["stars"]:
			for c: Dictionary in list:
				if not c["stat"].begins_with("seen.") and not LevelDef.STAT_TEXT.has(c["stat"]):
					bad.append("условие " + c["stat"])
				s.stat(c["stat"])
		# Сохранение посреди партии: дальше всё идёт одинаково.
		s.start_build("sto")
		s.advance(95.0)
		var why := Simulation.validate(JSON.parse_string(JSON.stringify(s.to_dict(), "", true, true)))
		if why != "":
			bad.append("сохранение: " + why)
		else:
			var b := Simulation.from_dict(JSON.parse_string(JSON.stringify(s.to_dict(), "", true, true)))
			s.advance(200.0)
			b.advance(200.0)
			if absf(s.intel.suspicion - b.intel.suspicion) > 0.0001 or absf(s.economy.money - b.economy.money) > 0.0001 or not _same(s.rules.to_dict(), b.rules.to_dict()):
				bad.append("после загрузки партия идёт иначе")
		check(bad.is_empty(), "уровень %d «%s» %s" % [id, d["name"], bad])


## 7 и 7.0 после JSON — одно и то же.
static func _same(a: Variant, b: Variant) -> bool:
	if a is Dictionary:
		return a.size() == b.size() and a.keys().all(func(k: Variant) -> bool: return b.has(k) and _same(a[k], b[k]))
	return is_equal_approx(float(a), float(b))


func _level(id: int, runs: int) -> void:
	for smart in [true, false]:
		var won := 0
		var days := 0.0
		var peak := 0.0
		var money := 0.0
		var lost: Array = []
		var stars := [0, 0, 0, 0]
		var why := {}
		for i in runs:
			var r := play(id, i + 1, smart)
			var s: Simulation = r["sim"]
			stars[LevelDef.stars(s)] += 1
			peak += r["peak"] / runs
			money += s.economy.money / runs
			if s.won:
				won += 1
				days += r["days"]
			else:
				lost.append(snappedf(r["days"], 0.1))
			for c: Array in s.intel.causes():
				why[c[0]] = float(why.get(c[0], 0.0)) + c[1] / runs
			if i == 0 and "-v" in OS.get_cmdline_user_args():
				print("  ", r["line"], " конец ", snappedf(r["days"], 0.1), " ", s.stats, " ", s.rules.to_dict())
		var top := why.keys()
		top.sort_custom(func(a: String, b: String) -> bool: return why[a] > why[b])
		print("УРОВЕНЬ %d %s: побед %d/%d, %.1f дн, пик %.0f%%, остаток %.0f, звёзды %s, поражения %s, улики %s" % [id, "с решением" if smart else "по-старому", won, runs,
			days / maxi(won, 1), peak, money, stars.slice(1), lost.slice(0, 6), top.slice(0, 4).map(func(k: String) -> String: return "%s %.0f%%" % [k, why[k] * 100.0])])
		if smart:
			check(won >= runs * 0.8, "решение работает")
			check(stars[2] + stars[3] > 0, "вторая звезда достижима")
		elif not id in INTRO:
			# Глава 1 лёгкая: без понимания правила победить можно, но только на одну звезду.
			if id < 6:
				check(stars[2] + stars[3] <= runs * 0.3, "по-старому больше одной звезды не взять")
			else:
				check(won <= runs * 0.3, "по-старому не пройти")


static func play(id: int, seed_value: int, smart: bool) -> Dictionary:
	var s := Simulation.new(seed_value, "", id)
	var p: Dictionary = PLAYS[id]
	var plan: Array = (p["plan"] if smart or not p.has("naive") else p["naive"]).duplicate()
	if plan.is_empty():
		plan = (Bot.CAREFUL if smart else Bot.MEDIUM).duplicate()
	var peak := 0.0
	var line := ""
	while not s.over and s.time < 60.0 * 60.0:
		s.advance(1.0)
		peak = maxf(peak, s.intel.suspicion)
		if not plan.is_empty() and (not smart or _ready_for(id, s, plan[0])) and s.start_build(plan[0]):
			line += "%s@%.1f " % [plan.pop_front(), s.time / 60.0]
		if id == 5 and smart:
			s.set_quiet(not s.intel.event.is_empty() and (s.intel.event["phase"] == "active" or s.intel.event["t"] < 8.0)) # без пустых фур
		else:
			Bot._react(s)
		if s.intel.suspicion > 40.0:
			s.hire_lawyer()
		if smart:
			_tactic(id, s)
	return {"days": s.time / Catalog.DAY, "peak": peak, "sim": s, "line": line}


## Что знающий игрок придерживает.
static func _ready_for(id: int, s: Simulation, item: String) -> bool:
	match id:
		2: return item != "hangar" or s.economy.pile < 14.0
		9: return item != "hangar" or s.economy.pile < 40.0
		12: return item != "hangar" or s.economy.pile < 20.0
	return true


static func _tactic(id: int, s: Simulation) -> void:
	var e := s.intel.event
	match id:
		3:
			# В ясную погоду стоим, если колея уже видна.
			if s.snowing < 10.0:
				s.set_quiet(true)
		4:
			s.set_quiet(not e.is_empty() and (e["phase"] == "active" or e["t"] < 18.0))
		8:
			var f := s.rules as ForestRules
			if f.cutting != (f.canopy > 62.0) and s.level_of("sawmill") > 0:
				f.act(s, "cut")
		9:
			var f := s.rules as ForestRules
			var best := 0
			for i in 3:
				if s.intel.evidence[ForestRules.TRAILS[i]] < s.intel.evidence[ForestRules.TRAILS[best]] - 0.05:
					best = i
			if f.trail != best and not e.is_empty() and e["type"] == "ranger" and s.intel.evidence[ForestRules.TRAILS[f.trail]] > 0.2:
				f.act(s, "trail")
			if f.cutting and s.level_of("sawmill") > 0 and f.canopy < 70.0:
				f.act(s, "cut")
		11:
			var f := s.rules as ForestRules
			if f.risk > 88.0:
				f.act(s, "break")
