class_name Rules
extends RefCounted
## Особенность места. Базовый класс ничего не меняет: так идёт свободная игра и глава «Гора».
## Наследники живут в sim/biomes и не трогают ядро.


static func make(name: String) -> Rules:
	match name:
		"pass": return PassRules.new()
		"forest": return ForestRules.new()
		"deep": return DeepRules.new()
	return Rules.new()


func setup(_sim: Simulation) -> void:
	pass


func step(_sim: Simulation, _dt: float) -> void:
	pass


## Свои улики, которых нет в основной игре.
func evidence() -> Array[String]:
	return []


func measure(_sim: Simulation, _ev: Dictionary) -> void:
	pass


## Что из улики видит этот проверяющий.
func seen(_sim: Simulation, _type: String, _key: String, v: float) -> float:
	return v


## Прибавка к легальному доходу, тыс. $/мин.
func income(_sim: Simulation) -> float:
	return 0.0


## Жалованье, которое платят сверх содержания построек, тыс. $/мин.
func wages(_sim: Simulation) -> float:
	return 0.0


## Уровень зала, которого нет среди построек уровня: база под землёй может вести свой счёт.
func level(_id: String) -> int:
	return 0


## Своё потребление и своя выработка, МВт. Выработка −1 — считать по генераторной.
func power() -> Vector2:
	return Vector2(0.0, -1.0)


func heat(_sim: Simulation, h: float) -> float:
	return h


## Во сколько раз реже приходят проверки.
func gap() -> float:
	return 1.0


## Множитель всех улик.
func pressure() -> float:
	return 1.0


## Подозрение дошло до 100%. true — место справилось само, партия продолжается.
func caught(_sim: Simulation) -> bool:
	return false


## Условия победы сверх списка построек: [{text, args, ok}].
func conditions(_sim: Simulation) -> Array:
	return []


## Показатели места для сводки: [{name, value 0..1, good — много это хорошо, note}].
func gauges(_sim: Simulation) -> Array:
	return []


## Свои кнопки нижней панели: [{id, name, state, args, tip, ok, on}].
func actions(_sim: Simulation) -> Array:
	return []


func act(_sim: Simulation, _id: String) -> bool:
	return false


func stat(_sim: Simulation, _key: String) -> float:
	return 0.0


## Поля, которые пишутся в сохранение: числа, флаги и словари чисел.
func fields() -> Array[String]:
	return []


func to_dict() -> Dictionary:
	var d := {}
	for f in fields():
		d[f] = get(f)
	return d


func validate(d: Dictionary) -> String:
	for f in fields():
		var was: Variant = get(f)
		var v: Variant = d.get(f)
		if was is bool:
			if not v is bool:
				return f
		elif was is Dictionary:
			if not v is Dictionary or not v.values().all(Simulation._num):
				return f
		elif not Simulation._num(v):
			return f
	return ""


## Партия загружена целиком.
func loaded(_sim: Simulation) -> void:
	pass


func from_dict(d: Dictionary) -> void:
	for f in fields():
		var was: Variant = get(f)
		if was is int:
			set(f, int(d[f]))
		else:
			set(f, d[f])
