class_name DeepCards
extends RefCounted
## Сюжетные экраны «Глубины»: они останавливают время. Открываются поверх обычных окон Screens.


static func _who(box: VBoxContainer, id: String) -> void:
	var row := DeepKit.row(box, 14)
	row.add_child(DeepKit.face(id, 64))
	var col := DeepKit.box(row, 2)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(UiKit.label(DeepKit.who_name(id), 18, DeepStory.WHO[id][2], true))
	col.add_child(UiKit.label(DeepStory.WHO[id][1], 13, UiKit.DIM))


static func event(s: Screens, sim: Simulation, id: String) -> void:
	var d: Dictionary = DeepStory.EVENTS[id]
	s._open("deep", "Рация", "", 0.5, 620)
	_who(s._box, d["who"])
	s._box.add_child(UiKit.para(d["text"], 16, UiKit.INK))
	for i in d["opts"].size():
		var o: Dictionary = d["opts"][i]
		var b := s._add_button(Loc.t(o["t"]), func() -> void: _answer(s, sim, id, i))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s._add_button("Ответить позже", s.close).flat = true


static func _answer(s: Screens, sim: Simulation, id: String, n: int) -> void:
	var rules: DeepRules = sim.rules
	var got := rules.choose(sim, id, n)
	if got.is_empty():
		s.close()
		return
	if id == "door":
		ending(s, sim)
		return
	s._open("deep", "Рация", "", 0.5, 620)
	_who(s._box, DeepStory.EVENTS[id]["who"])
	s._box.add_child(UiKit.para(got["text"], 16, UiKit.INK))
	var out: PackedStringArray = []
	if not got["gain"].is_empty():
		out.append(DeepRules.gain_text(got["gain"]))
	if got["sus"] != 0:
		out.append(Loc.t("подозрение %s%d%%") % ["+" if got["sus"] > 0 else "−", absi(got["sus"])])
	if got["mood"] != 0:
		out.append(Loc.t("настроение %s%d") % ["+" if got["mood"] > 0 else "−", absi(got["mood"])])
	if not out.is_empty():
		s._box.add_child(UiKit.para(", ".join(out), 13, UiKit.INFO))
	s._add_button("Дальше", s.close, true)


static func act(s: Screens, a: int) -> void:
	s._open("deep", Loc.t("Глава %d: %s") % [a + 1, Loc.t(DeepStory.ACTS[a])], "", 0.7, 560)
	s._box.add_child(UiKit.para(DeepStory.ACT_TEXT[a], 16, UiKit.INK))
	s._add_button("Дальше", s.close, true)
	Sfx.play("done")


static func intro(s: Screens) -> void:
	act(s, 0)


static func away(s: Screens, seconds: float, gain: Dictionary) -> void:
	s._open("deep", "Пока вас не было", "", 0.55, 520)
	_who(s._box, "nina")
	s._box.add_child(UiKit.para(Loc.t("Прошло %d ч %d мин. База работала вполсилы, вот что накопилось:") % [int(seconds / 3600.0), int(fmod(seconds, 3600.0) / 60.0)], 15, UiKit.INK))
	for n in gain:
		if gain[n] > 0.0:
			s._box.add_child(UiKit.label("%s +%s" % [Loc.t(DeepData.STOCK_NAMES[n]), Loc.num(gain[n])], 15, DeepKit.TINT[n], true))
	s._add_button("За работу", s.close, true)


static func ending(s: Screens, sim: Simulation) -> void:
	var rules: DeepRules = sim.rules
	var e: Array = DeepStory.ENDINGS[rules.ending if rules.ending != "" else "end_seal"]
	s._open("deep", e[0], "", 0.8, 680)
	s._box.add_child(UiKit.para(e[1], 16, UiKit.INK))
	s._box.add_child(UiKit.para(Loc.t("Дней под горой: %d. Участков выкопано: %d. Людей: %d. Записей: %d.") % [int(sim.time / Catalog.DAY), rules.dug.count(1), rules.staff.size(), rules.notes], 13))
	s._box.add_child(UiKit.para("Следующий объект начнётся с пустой горы. Порода там твёрже на 20%, зато залы выпускают на 10% больше.", 13, UiKit.INFO))
	s._add_button(Loc.t("Начать Объект-%d") % (rules.number + 1), func() -> void: s.deep_game.emit(rules.number + 1), true)
	s._add_button("Остаться и копать дальше", s.close)
