extends SceneTree
## Отпечаток исходов свободной игры: уровни кампании не должны её менять.
## godot --headless --path . -s res://tests/same.gd [-- print]

const WANT := {
	1: "true 21.83 29.055 444.190 | true 29.24 79.197 29.382 | false 4.60 100.000 13.377 | ",
	2: "true 22.69 31.456 431.372 | true 26.28 71.772 60.707 | false 4.81 100.000 14.626 | ",
	3: "true 22.94 12.423 388.333 | true 24.43 50.081 361.568 | false 4.55 100.000 13.072 | ",
	4: "true 23.49 14.132 387.147 | true 25.88 68.177 259.361 | false 4.76 100.000 14.321 | ",
}


func _init() -> void:
	var got := {}
	for sd in [1, 2, 3, 4]:
		var a := Bot.play(sd, true)
		var b := Bot.play_medium(sd)
		var c := Bot.play(sd, false)
		var line := ""
		for r: Dictionary in [a, b, c]:
			line += "%s %.2f %.3f %.3f | " % [r["won"], r["days"], r["peak"], r["money"]]
		got[sd] = line
	if "print" in OS.get_cmdline_user_args():
		for sd in got:
			print("\t%d: \"%s\"," % [sd, got[sd]])
		quit()
		return
	var bad := got.keys().filter(func(sd: int) -> bool: return got[sd] != WANT.get(sd))
	for sd in bad:
		print("  FAIL зерно %d: %s вместо %s" % [sd, got[sd], WANT.get(sd)])
	print("ИТОГ: %s" % ("все проверки прошли" if bad.is_empty() else "ошибок: %d" % bad.size()))
	quit(1 if bad else 0)
