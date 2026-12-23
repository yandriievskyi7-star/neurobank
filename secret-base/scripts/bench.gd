class_name Bench
extends Node
## Замер скорости и снимки: Object30.exe -- --bench <папка> [кадров] [графика 0–2]
## Полностью построенная база, три режима камеры, итог в bench.json.

const LEVELS := {
	"sto": 3, "crusher": 3, "camo": 2, "warehouse": 2, "barracks": 2, "generator": 3, "garage": 2, "tunnel": 2, "hangar": 2,
	"canteen": 2, "medbay": 2, "exchanger": 3, "snowplow": 2, "logistics": 2, "runway": 1,
}

var main: Node
var folder := ""
var frames := 240
var quality := 1


## Папка из командной строки или пустая строка, если замер не просили.
static func requested() -> PackedStringArray:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--bench")
	if i < 0 or i + 1 >= a.size():
		return PackedStringArray()
	return a.slice(i + 1, i + 4)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	main._auto = false
	main.no_saves = true
	main.set_quality(quality)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var s := Simulation.new(3)
	for id in LEVELS:
		s.levels[id] = LEVELS[id]
	s.economy.money = 1250.0
	s.time = 60.0 * 9.3
	main.start_with(s)
	s.economy.money = 5000.0
	s.start_build("command")
	s.economy.money = 1250.0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var out := {
		"version": ProjectSettings.get_setting("application/config/version"),
		"os": OS.get_name() + " " + OS.get_version(), "gpu": RenderingServer.get_video_adapter_name(),
		"api": RenderingServer.get_current_rendering_driver_name(), "method": RenderingServer.get_current_rendering_method(),
		"quality": main.quality, "window": str(get_window().size), "modes": {},
	}
	Engine.max_fps = 0
	for mode: String in ["cut", "surface", "scan"]:
		main.world.rig.set_mode(mode, true)
		for i in 4:
			await get_tree().process_frame
		var ms: Array[float] = []
		var gpu := 0.0
		var cpu := 0.0
		var last := Time.get_ticks_usec()
		for i in frames:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			ms.append((now - last) / 1000.0)
			last = now
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / frames
			cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / frames
		var sum := 0.0
		for v in ms:
			sum += v
		ms.sort()
		out["modes"][mode] = {
			"fps": snappedf(1000.0 * ms.size() / sum, 0.1), "worst_1pct_ms": snappedf(ms[int(ms.size() * 0.99)], 0.01),
			"gpu_ms": snappedf(gpu, 0.01), "script_ms": snappedf(cpu, 0.01),
			"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"triangles": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		}
		get_viewport().get_texture().get_image().save_png(folder.path_join(mode + ".png"))
	out["video_mem_mb"] = snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1)
	var f := FileAccess.open(folder.path_join("bench.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	else:
		push_error("Замер: нет доступа к папке %s" % folder)
	print("BENCH ", JSON.stringify(out))
	get_tree().quit()
