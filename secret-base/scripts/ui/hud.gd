class_name Hud
extends CanvasLayer
## Собирает панели и раз в 0,1 с обновляет их из симуляции.

var top := TopBar.new()
var build := BuildPanel.new()
var side := SidePanel.new()
var bottom := BottomBar.new()
var screens := Screens.new()
var overlay: ShaderMaterial

var _root := Control.new()
var _play := Control.new() # всё, что скрывается под стартовым экраном
var _banner := PanelContainer.new()
var _banner_text: Label
var _banner_sub: Label
var _banner_bar: ProgressBar
var _flash_text := ""
var _flash_kind := ""
var _flash_t := 0.0


func _ready() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	var tintr := ColorRect.new()
	tintr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tintr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay = ShaderMaterial.new()
	overlay.shader = load("res://shaders/scan_overlay.gdshader")
	tintr.material = overlay
	_root.add_child(tintr)
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_play)
	_play.add_child(top)
	_place(build, Control.PRESET_TOP_LEFT, Vector4(12, 76, 0, 76))
	build.offset_right = 12 + 306
	_place(side, Control.PRESET_TOP_RIGHT, Vector4(-12 - 318, 76, -12, 76))
	_place(bottom, Control.PRESET_CENTER_BOTTOM, Vector4(0, -12, 0, -12))
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_make_banner()
	_root.add_child(screens)


func _place(c: Control, preset: Control.LayoutPreset, off: Vector4) -> void:
	_play.add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.z
	c.offset_bottom = off.w


func _make_banner() -> void:
	_place(_banner, Control.PRESET_CENTER_TOP, Vector4(0, 76, 0, 76))
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 420
	col.add_theme_constant_override("separation", 5)
	_banner.add_child(col)
	_banner_text = UiKit.label("", 15, UiKit.INK, true)
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner_text)
	_banner_sub = UiKit.label("", 12, UiKit.DIM)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner_sub)
	_banner_bar = UiKit.bar(5)
	col.add_child(_banner_bar)


func set_playing(on: bool) -> void:
	_play.visible = on


func flash(kind: String, text: String) -> void:
	_flash_kind = kind
	_flash_text = text
	_flash_t = 4.5


func tick(dt: float) -> void:
	_flash_t = maxf(0.0, _flash_t - dt)


func refresh(sim: Simulation, selected: String, speed_index: int) -> void:
	top.refresh(sim, speed_index)
	build.refresh(sim, selected)
	side.refresh(sim, selected)
	bottom.refresh(sim)
	_refresh_banner(sim)


func _refresh_banner(sim: Simulation) -> void:
	var ev := sim.intel.event
	_banner.visible = _flash_t > 0.0 or not ev.is_empty()
	if _flash_t > 0.0 and (ev.is_empty() or ev["phase"] == "warn" and _flash_kind == "bad"):
		_banner_text.text = _flash_text
		_banner_text.add_theme_color_override("font_color", UiKit.kind_color(_flash_kind).lerp(UiKit.INK, 0.25))
		_banner_sub.visible = false
		_banner_bar.visible = false
		return
	if ev.is_empty():
		return
	_banner_sub.visible = true
	_banner_bar.visible = true
	var live: bool = ev["phase"] == "active"
	var n := Loc.t(Intel.EVENTS[ev["type"]]["name"])
	_banner_text.text = Loc.t("%s идёт, ещё %d с") % [n, ceili(ev["t"])] if live else Loc.t("%s через %d с") % [n, ceili(ev["t"])]
	_banner_text.add_theme_color_override("font_color", UiKit.BAD if live else UiKit.AMBER)
	_banner_bar.value = ev["t"] / ev["dur"]
	UiKit.tint(_banner_bar, UiKit.BAD if live else UiKit.AMBER)
	var hits: Array[String] = []
	for k in Intel.EVENTS[ev["type"]]["weights"]:
		var v: float = sim.intel._lift_visible(sim) if k == "lift" else sim.intel.evidence[k]
		if v > 0.08:
			hits.append(Loc.t(Intel.INFO[k]["name"]).to_lower())
	_banner_sub.text = Loc.t("Сейчас увидят: ") + ", ".join(hits) if not hits.is_empty() else "Сейчас смотреть не на что"
