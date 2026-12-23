extends SceneTree
## Глубина: темп прохождения. godot --headless -s tests/deep.gd -- pace [зёрен] [минут]


func _init() -> void:
	Loc.setup("ru")
	var a := OS.get_cmdline_user_args()
	var seeds := a[1].to_int() if a.size() > 1 else 1
	var most := a[2].to_float() if a.size() > 2 else 2400.0
	for seed_value in [seeds]:
		_pace(seed_value, most)
	quit()


func _pace(seed_value: int, most: float) -> void:
	var b := DeepBot.new(seed_value)
	var r := b.r
	var ticks := Time.get_ticks_msec()
	r.told.connect(func(q: int) -> void:
		var done: Dictionary = DeepStory.QUESTS[q - 1]
		print("  %6.1f мин  %s  | %s" % [b.s.time / 60.0, done["title"], _state(b)]))
	r.act_begun.connect(func(a: int) -> void: print("== Глава %d «%s» с %.0f мин" % [a + 1, DeepStory.ACTS[a], b.s.time / 60.0]))
	var marks := [12.0, 60.0, 150.0, 300.0, 500.0, 700.0]
	while b.s.time / 60.0 < most and r.ending == "":
		b.run(2.0)
		# Снимки партии для проверки экрана.
		if not marks.is_empty() and b.s.time / 60.0 >= marks[0] and DirAccess.dir_exists_absolute(OS.get_environment("DEEP_OUT")):
			var f := FileAccess.open("%s/deep_%d_%d.json" % [OS.get_environment("DEEP_OUT"), seed_value, int(marks.pop_front())], FileAccess.WRITE)
			f.store_string(JSON.stringify(b.s.to_dict(), "", true, true))
		if r.quest > 0 and OS.get_cmdline_user_args().size() > 3:
			print("%.0f бот %d мс, ядро %d мс" % [b.s.time / 60.0, b.t_bot, b.t_sim])
	print("зерно %d: конец «%s» на %.0f мин, задание %d, решений %d, облав %d, самая долгая пауза %.0f с, счёт %d мс" % [seed_value, r.ending, b.s.time / 60.0, r.quest, b.decisions, r.raids, b.idle, Time.get_ticks_msec() - ticks])
	if r.ending == "":
		print("  застрял: ", _state(b), " нужно ", b._need(), " ", r.goal_parts(b.s, DeepStory.QUESTS[r.quest]))
	b.r = null


func _state(b: DeepBot) -> String:
	var r := b.r
	var why := ""
	for c in b.s.intel.causes().slice(0, 2):
		why += " %s %d%%" % [c[0], c[1] * 100]
	b.s.intel.by_cause.clear()
	return why + " $%d (%+d/мин) люд %d гор %d зал %d мат %d(%+.0f) еда %d(%+.0f) наука %d(%+.0f) сплав %d крист %d МВт %d/%d подозр %d настр %d облав %d" % [b.s.economy.money, b.s.economy.net_income(b.s), r.staff.size(), r.depth(), r.rooms.size(),
		r.stock["mat"], r.rates["mat"], r.stock["food"], r.rates["food"], r.stock["sci"], r.rates["sci"], r.stock["alloy"], r.stock["crys"], b.s.power_demand(), b.s.power_capacity(), b.s.intel.suspicion, r.mood_target(), r.raids]
