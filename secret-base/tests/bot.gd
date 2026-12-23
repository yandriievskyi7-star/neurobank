class_name Bot
extends RefCounted
## Простые игроки для проверки баланса: внимательный, средний (отвлекается и опаздывает), беспечный.

const CAREFUL: Array[String] = [
	"sto", "camo", "crusher", "warehouse", "sto", "barracks", "tunnel", "generator", "exchanger", "garage",
	"canteen", "logistics", "crusher", "snowplow", "medbay", "sto", "exchanger", "generator", "hangar", "camo",
	"logistics", "command",
]
const MEDIUM: Array[String] = [
	"sto", "warehouse", "crusher", "barracks", "camo", "sto", "generator", "tunnel", "canteen", "garage", "medbay",
	"crusher", "exchanger", "hangar", "snowplow", "generator", "logistics", "sto", "command",
]
const RECKLESS: Array[String] = [
	"warehouse", "generator", "barracks", "hangar", "canteen", "medbay", "sto", "garage", "tunnel", "command", "camo",
]


static func play(seed_value: int, careful: bool) -> Dictionary:
	var s := Simulation.new(seed_value)
	var plan := (CAREFUL if careful else RECKLESS).duplicate()
	var peak := 0.0
	while not s.over and s.time < 60.0 * 90.0:
		s.advance(1.0)
		peak = maxf(peak, s.intel.suspicion)
		if not plan.is_empty() and s.start_build(plan[0]):
			plan.pop_front()
		if careful:
			_react(s)
			if s.intel.suspicion > 40.0:
				s.hire_lawyer()
	return {"won": s.won, "days": s.time / Catalog.DAY, "peak": peak, "causes": s.intel.causes(), "money": s.economy.money, "sim": s}


static func _react(s: Simulation) -> void:
	var ev := s.intel.event
	s.set_quiet(not ev.is_empty() and (ev["phase"] == "active" or ev["t"] < 8.0))
	if s.intel.evidence["traffic"] > 0.1:
		s.send_dummies()
	if not ev.is_empty() and ev["type"] != "inspection" and s.intel.evidence["spoil"] > 0.15:
		s.cover_spoil()
	for o in s.economy.offers.duplicate():
		s.economy.accept(s, int(o["id"]))


## Тишина в 60% проверок и с задержкой 2–12 с, брезент в половине, берёт 60% контрактов, строит с заминкой.
static func play_medium(seed_value: int, profile := "normal") -> Dictionary:
	var s := Simulation.new(seed_value, profile)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 7919 + 13
	var plan := MEDIUM.duplicate()
	var peak := 0.0
	var next_build := 0.0
	var had_event := false
	var will_quiet := false
	var will_tarp := false
	var lag := 0.0
	var wants := {}
	while not s.over and s.time < 60.0 * 90.0:
		s.advance(1.0)
		peak = maxf(peak, s.intel.suspicion)
		if not plan.is_empty() and s.time >= next_build and s.start_build(plan[0]):
			plan.pop_front()
			next_build = s.time + r.randf_range(4.0, 12.0)
		if s.intel.suspicion > 50.0:
			s.hire_lawyer()
		var ev := s.intel.event
		if ev.is_empty():
			had_event = false
		elif not had_event:
			had_event = true
			will_quiet = r.randf() < 0.6
			will_tarp = r.randf() < 0.5
			lag = r.randf_range(2.0, 12.0)
		s.set_quiet(had_event and will_quiet and (ev["phase"] == "active" or ev["dur"] - ev["t"] >= lag))
		if s.intel.evidence["traffic"] > 0.35 and r.randf() < 0.1:
			s.send_dummies()
		if had_event and will_tarp and ev["type"] != "inspection" and s.intel.evidence["spoil"] > 0.3:
			s.cover_spoil()
		for o in s.economy.offers.duplicate():
			if wants.get_or_add(o["id"], r.randf() < 0.6) and o["expires"] < 65.0:
				s.economy.accept(s, int(o["id"]))
	return {"won": s.won, "days": s.time / Catalog.DAY, "peak": peak, "causes": s.intel.causes(), "money": s.economy.money, "sim": s}
