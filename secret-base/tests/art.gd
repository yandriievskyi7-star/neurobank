extends SceneTree
## Кадры без интерфейса для картинок Steam: godot --path . --resolution 1920x1080 -s res://tests/art.gd -- <папка> <кадр>...
## Вечерний свет: залы светятся сильнее, чем в игре, геометрия та же самая.

const SHOTS := {
	"header": {"t": Vector3(-43, 9, -6), "d": 300.0, "y": -13.0, "p": 9.0},
	"main": {"t": Vector3(-22, 17, -6), "d": 385.0, "y": -13.0, "p": 9.0},
	"small": {"t": Vector3(-37, -17, -6), "d": 128.0, "y": -10.0, "p": 8.0},
	"tall": {"t": Vector3(-9, 23, -6), "d": 480.0, "y": -13.0, "p": 9.0},
	"library": {"t": Vector3(-9, 25, -6), "d": 540.0, "y": -13.0, "p": 9.0},
	"hero": {"t": Vector3(-10, 7, -6), "d": 270.0, "y": -13.0, "p": 9.0},
	"page": {"t": Vector3(-10, 8, -6), "d": 330.0, "y": -13.0, "p": 9.0},
}

var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	for name in args.slice(1):
		var c: Dictionary = SHOTS[name]
		var main: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		Loc.setup("en")
		main._auto = false
		main.set_quality(2)
		root.scaling_3d_scale = 1.0
		var s := Simulation.new(3)
		for id in Bench.LEVELS:
			s.levels[id] = Bench.LEVELS[id]
		s.levels["command"] = 1
		s.time = 60.0 * 6.4
		s.economy.money = 412.0
		main.start_with(s)
		main.hud.visible = false
		main.world.rig.set_mode("cut", true)
		s.runway_time = 14.0
		for i in 30:
			main.world.step(0.1, 0.1)
		s.runway_time = 0.0
		for l: Label3D in main.world.find_children("*", "Label3D", true, false):
			if l in main.world._labels.values() or l.text.ends_with(" м"):
				l.visible = false
		for m: MeshInstance3D in main.world.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is PlaneMesh and (m.mesh as PlaneMesh).size.x > 400.0:
				m.visible = false
		_dusk(main, name)
		var r: CameraRig = main.world.rig
		r.target = c["t"]
		r.dist = c["d"]
		r.yaw = c["y"]
		r.pitch = c["p"]
		r._t = r.target
		r._d = r.dist
		r._y = r.yaw
		r._p = r.pitch
		main.set_process(false)
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/art_%s.png" % [_out, name])
		print("кадр ", name)
		main.queue_free()
		await process_frame
	quit()


func _dusk(main: Node, shot: String) -> void:
	var e: Environment = main.world.rig.env
	# Небо рисует tools/make_steam_art.py, здесь оно только подложка под 3D.
	var back := CanvasLayer.new()
	back.layer = -1
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(Image.load_from_file("%s/bg_%s.png" % [_out, shot]))
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.add_child(tex)
	main.add_child(back)
	e.background_mode = Environment.BG_CANVAS
	e.background_canvas_max_layer = -1
	e.ambient_light_color = Color(0.42, 0.56, 0.78)
	e.ambient_light_energy = 0.34
	e.fog_light_color = Color(0.16, 0.16, 0.19)
	e.glow_intensity = 0.75
	e.glow_bloom = 0.06
	var sun: DirectionalLight3D = main.world._sun
	sun.light_color = Color(1.0, 0.66, 0.40)
	sun.light_energy = 1.9
	sun.look_at_from_position(Vector3(-90, 46, -52), Vector3.ZERO)
	for l: Light3D in main.world.find_children("*", "OmniLight3D", true, false):
		l.light_energy *= 1.5
