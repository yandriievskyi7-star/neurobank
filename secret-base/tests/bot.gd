class_name Bot
extends RefCounted
## Простой игрок для проверки баланса.

const CAREFUL: Array[String] = [
	"sto", "camo", "crusher", "warehouse", "sto", "barracks", "tunnel", "generator", "exchanger", "garage",
	"canteen", "logistics", "crusher", "snowplow", "medbay", "sto", "exchanger", "generator", "hangar", "camo",
	"logistics", "command",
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
	return {"won": s.won, "days": s.time / Catalog.DAY, "peak": peak, "causes": s.intel.causes(), "sim": s}


static func _react(s: Simulation) -> void:
	var ev := s.intel.event
	s.set_quiet(not ev.is_empty() and (ev["phase"] == "active" or ev["t"] < 8.0))
	if s.intel.evidence["traffic"] > 0.1:
		s.send_dummies()
	if not ev.is_empty() and ev["type"] != "inspection" and s.intel.evidence["spoil"] > 0.15:
		s.cover_spoil()
	for o in s.economy.offers.duplicate():
		s.economy.accept(s, int(o["id"]))
