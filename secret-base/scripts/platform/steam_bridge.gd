extends Node
## Мост к Steamworks. Без аддона GodotSteam молча ничего не делает, поэтому игра идёт и вне Steam.
## Имена достижений должны совпасть с заведёнными в Steamworks.

const ACH_WIN := "ACH_BASE_READY"
const ACH_CLEAN := "ACH_CLEAN_HANDS" # победа с подозрением ниже 25%
const ACH_LIFT := "ACH_GOING_DOWN" # построен гараж с подъёмником

var _steam: Object = null


func _ready() -> void:
	if not Engine.has_singleton("Steam"):
		return
	var s := Engine.get_singleton("Steam")
	var res: Variant = s.call("steamInitEx")
	if res is Dictionary and int(res.get("status", 1)) == 0:
		_steam = s
	else:
		push_warning("Steam не инициализирован: %s" % str(res))


func _process(_dt: float) -> void:
	if _steam:
		_steam.call("run_callbacks")


func is_ready() -> bool:
	return _steam != null


func unlock(id: String) -> void:
	if _steam:
		_steam.call("setAchievement", id)
		_steam.call("storeStats")
