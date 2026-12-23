class_name Balance
extends RefCounted
## Числа сложности. BASE — профиль «норма», остальные хранят только отличия.
## Симуляция держит свой словарь (sim.bal), поэтому загрузка другой партии правила не подменяет.

const BASE := {
	"start_money": 170.0, "base_income": 14.0, "income": 1.0, "cost": 1.0, "contract": 0.9,
	"offer_min": 45.0, "offer_max": 75.0, "quiet_income": 0.85, "grid_free": 10.0,
	"passive": 0.8, "weight": 1.0, "bio": 1.0, "hard_day": 0.010, "hard_max": 0.20,
	"first": 110.0, "gap_min": 75.0, "gap_max": 105.0, "gap": 1.0, "warn": 20.0, "warn_cmd": 10.0,
	"truck_tol": 2.0, "truck_back": 0.45, "truck_forget": 0.5,
	"law_cost": 40.0, "law_growth": 1.4, "road_cap": 0.65, "final_n": 4,
	"heat_rate": 0.22, # как быстро вентиляция греется и остывает
}
const PROFILES := {
	"easy": {
		"start_money": 200.0, "income": 1.05, "passive": 0.6, "weight": 0.85, "hard_max": 0.10,
		"first": 130.0, "gap_min": 100.0, "gap_max": 140.0, "warn": 26.0,
	},
	"normal": {},
	"hard": {
		"income": 0.95, "passive": 0.9, "weight": 1.05, "hard_day": 0.015, "hard_max": 0.30,
		"first": 95.0, "gap_min": 70.0, "gap_max": 95.0, "warn": 16.0,
		"truck_tol": 1.5, "truck_back": 0.40, "law_cost": 50.0, "law_growth": 1.5, "final_n": 5,
	},
}


## Профиль по имени; «normal:hard» — ровно посередине между двумя.
static func profile(name: String) -> Dictionary:
	var out := BASE.duplicate()
	var parts := name.split(":")
	out.merge(PROFILES[parts[0]], true)
	if parts.size() > 1:
		var other := BASE.duplicate()
		other.merge(PROFILES[parts[1]], true)
		for k: String in out:
			out[k] = (float(out[k]) + float(other[k])) * 0.5
	return out
