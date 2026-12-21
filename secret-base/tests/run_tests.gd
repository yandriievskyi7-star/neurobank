extends SceneTree
## Запуск: godot --headless --path . -s res://tests/run_tests.gd [-- unit | careful | reckless]
## Части независимы, их можно гонять параллельно; без аргумента идут все.

var failed := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failed += 1


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var part := args[0] if args.size() > 0 else "all"
	if part in ["unit", "all"]:
		_test_basics()
		_test_evidence()
		_test_save()
	if part in ["careful", "all"]:
		_test_careful()
	if part in ["reckless", "all"]:
		_test_reckless()
	print("ИТОГ: %s" % ("все проверки прошли" if failed == 0 else "ошибок: %d" % failed))
	quit(1 if failed else 0)


func _test_basics() -> void:
	print("Стройка и экономика")
	var s := Simulation.new(7)
	var m := s.economy.money
	check(s.start_build("sto"), "СТО начинает строиться")
	check(is_equal_approx(s.economy.money, m - 60.0), "стоимость списана")
	check(not s.start_build("sto"), "нельзя строить дважды одновременно")
	check(s.block_reason("hangar") != "", "ангар требует склад")
	var before := s.economy.net_income(s)
	s.advance(25.0)
	check(s.level_of("sto") == 1, "СТО построена по таймеру")
	check(s.economy.net_income(s) > before + 15.0, "доход вырос")
	s.economy.money = 5.0
	check(not s.start_build("crusher"), "без денег стройка не начнётся")


func _test_evidence() -> void:
	print("Улики")
	var s := Simulation.new(7)
	s.economy.pile = 200.0
	s.advance(1.0)
	check(s.intel.evidence["spoil"] > 0.8, "отвал без дробилки — улика")
	check(s.cover_spoil(), "брезент")
	s.advance(0.5)
	check(s.intel.evidence["spoil"] < 0.4, "брезент снижает заметность")
	s.levels["crusher"] = 3
	s.levels["tunnel"] = 1
	s.advance(90.0)
	check(s.intel.evidence["spoil"] < 0.05, "дробилка съедает отвал")

	s = Simulation.new(7)
	s.levels["generator"] = 2
	s.levels["hangar"] = 2
	s.advance(20.0)
	var hot: float = s.intel.evidence["heat"]
	check(hot > 0.3, "генератор греет вентиляцию")
	s.set_quiet(true)
	s.advance(12.0)
	check(s.intel.evidence["heat"] < hot * 0.4, "тишина остужает")
	s.set_quiet(false)
	s.levels["exchanger"] = 3
	s.advance(20.0)
	check(s.intel.evidence["heat"] < 0.05, "теплообменник скрывает тепло")

	s = Simulation.new(7)
	for i in 16:
		s.traffic.hidden_in(s)
	s.traffic.pending.clear()
	s.advance(0.2)
	var e: float = s.intel.evidence["traffic"]
	check(e > 0.5, "перекос въехало/выехало")
	check(s.send_dummies(), "пустые фуры")
	s.advance(0.2)
	check(s.intel.evidence["traffic"] < e, "фуры выравнивают баланс")

	s = Simulation.new(7)
	s.intel.suspicion = 99.9
	s.economy.pile = 500.0
	s.advance(5.0)
	check(s.over and not s.won, "100% — поражение")
	check(s.intel.causes()[0][0] in ["spoil", "entrance"], "разбор называет причину")


func _test_save() -> void:
	print("Сохранения")
	var a := Simulation.new(42)
	a.start_build("sto")
	a.start_build("warehouse")
	a.advance(130.0)
	check(SaveStore.save("test", a), "запись JSON")
	var b := SaveStore.load_slot("test")
	check(b != null, "чтение JSON")
	a.advance(300.0)
	b.advance(300.0)
	check(is_equal_approx(a.economy.money, b.economy.money) and is_equal_approx(a.intel.suspicion, b.intel.suspicion), "после загрузки игра идёт одинаково")
	var f := FileAccess.open(SaveStore.path("test"), FileAccess.WRITE)
	f.store_string("{сломано")
	f.close()
	check(SaveStore.load_slot("test") == null, "битый файл не роняет игру")
	DirAccess.remove_absolute(SaveStore.path("test"))


func _test_careful() -> void:
	print("Баланс: внимательный бот")
	var wins := 0
	var days := 0.0
	var peak := 0.0
	for i in 20:
		var r := Bot.play(i + 1, true)
		if r["won"]:
			wins += 1
			days += r["days"]
		peak += r["peak"] / 20.0
	print("  внимательный: побед %d/20, средняя партия %.1f дн., пик подозрения %.0f%%" % [wins, days / maxi(wins, 1), peak])
	check(wins >= 14, "внимательный игрок обычно побеждает")


func _test_reckless() -> void:
	print("Баланс: беспечный бот")
	var bad := 0
	var bad_days := 0.0
	for i in 20:
		var r := Bot.play(i + 1, false)
		if not r["won"]:
			bad += 1
			bad_days += r["days"]
	print("  беспечный: поражений %d/20, в среднем на %.1f день" % [bad, bad_days / maxi(bad, 1)])
	check(bad >= 17, "игра без прикрытия обычно проигрывается")
