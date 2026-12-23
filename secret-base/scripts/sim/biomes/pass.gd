class_name PassRules
extends Rules
## Зимний перевал: метель приходит по часам и заметает колею, в ясную погоду след держится.

func step(sim: Simulation, dt: float) -> void:
	if sim.snowing > 0.0:
		sim.traffic.activity = maxf(0.0, sim.traffic.activity - dt / 12.0)


func measure(sim: Simulation, ev: Dictionary) -> void:
	if sim.snowing > 0.0:
		ev["tracks"] *= 0.2


func gauges(sim: Simulation) -> Array:
	if sim.snowing > 0.0:
		return [{"name": "Метель", "value": sim.snowing / float(sim.level["snow"]["on"]), "good": true, "note": "Колею заметает: везите сейчас."}]
	return [{"name": "Ясная погода", "value": sim.next_snow / float(sim.level["snow"]["off"]), "good": false, "note": "След у скалы виден всем. Полоса показывает, сколько ждать метели."}]
