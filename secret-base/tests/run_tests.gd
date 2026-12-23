extends SceneTree
## Запуск: godot --headless --path . -s res://tests/run_tests.gd [-- unit | careful | medium | reckless]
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
		_test_fair()
		_test_save()
	if part in ["careful", "all"]:
		_test_careful()
	if part in ["medium", "all"]:
		_test_medium()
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
	for i in 12:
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


## Правила, на которые жаловались: законное не наказывают, лазеек нет.
func _test_fair() -> void:
	print("Честность проверок")
	var s := Simulation.new(7)
	s.levels["sto"] = 3
	s.levels["camo"] = 2
	s.intel._start(s, "inspection", 1.0)
	s.advance(20.0)
	check(float(s.intel.by_cause.get("jam", 0.0)) < 0.01, "проверка не наказывает за собственную очередь")
	s = Simulation.new(7)
	s.snow = 1.0
	s.advance(1.0)
	check(s.intel.evidence["tracks"] == 0.0, "без рейсов нет следов на снегу")
	for id in ["sto", "crusher", "tunnel", "logistics"]:
		s.levels[id] = Catalog.max_level(id)
	s.advance(1.0)
	check(s.intel.evidence["grid"] == 0.0, "законному бизнесу хватает сети")
	var income := s.economy.net_income(s)
	s.set_quiet(true)
	check(s.economy.net_income(s) < income, "тишина стоит денег")
	s.levels["runway"] = 1
	s.economy.money = 500.0
	s.start_build("warehouse")
	check(not s.can_land(), "в тишине борт не принять")
	s.set_quiet(false)
	check(s.call_plane(), "борт сел")
	s.intel._start(s, "satellite", 1.0)
	s.advance(10.0)
	check(float(s.intel.by_cause.get("landing", 0.0)) == 18.0, "посадка перед самой съёмкой замечена, и один раз")
	s = Simulation.new(7)
	s.levels["command"] = 1
	s.intel.begin_final(s)
	s.advance(0.1)
	check(s.intel.event["dur"] == 15.0, "командный пункт действует и в финале")
	s = Simulation.new(7)
	s.levels["crusher"] = 1
	s.economy.pile = 0.0
	for i in 60:
		s.economy.offers.clear()
		s.economy._make_offer(s)
		var o: Dictionary = s.economy.offers[0]
		if o["type"] == "gravel" and not s.economy.gravel_possible(s, o):
			check(false, "щебень на %d т не успеть" % o["need"])
	s.intel.suspicion = 50.0
	s.economy.money = 500.0
	check(s.hire_lawyer() and is_equal_approx(s.intel.suspicion, 42.0) and s.lawyer_cost() == 56.0, "юрист снимает 8%% и дорожает")
	check(not s.hire_lawyer(), "юрист занят минуту")


func _report(title: String, runs: Array) -> Dictionary:
	var out := {"wins": 0, "days": 0.0, "peak": 0.0, "money": 0.0}
	for r: Dictionary in runs:
		out["wins"] += int(r["won"])
		for k in ["days", "peak", "money"]:
			out[k] += r[k] / runs.size()
	print("  %s: побед %d/%d, партия %.1f дн., пик подозрения %.0f%%, в конце %.0f тыс." % [title, out["wins"], runs.size(), out["days"], out["peak"], out["money"]])
	return out


func _test_careful() -> void:
	print("Баланс: внимательный бот")
	var r := _report("внимательный", range(20).map(func(i: int) -> Dictionary: return Bot.play(i + 1, true)))
	check(r["wins"] >= 19, "внимательный игрок побеждает")
	check(r["money"] <= 450.0, "деньги не копятся без дела")


func _test_medium() -> void:
	print("Баланс: средний бот")
	var r := _report("средний", range(20).map(func(i: int) -> Dictionary: return Bot.play_medium(i + 1)))
	check(r["wins"] >= 15, "средний игрок обычно побеждает")


func _test_reckless() -> void:
	print("Баланс: беспечный бот")
	var r := _report("беспечный", range(20).map(func(i: int) -> Dictionary: return Bot.play(i + 1, false)))
	check(r["wins"] <= 2, "игра без прикрытия проигрывается")
