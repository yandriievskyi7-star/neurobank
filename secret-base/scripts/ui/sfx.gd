class_name Sfx
extends Node
## Сигналы синтезируются на старте, фоновая музыка — assets/music/under_the_mountain.ogg.

static var _self: Sfx

var _streams := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_self = self
	for bus: String in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var music := AudioStreamPlayer.new()
	music.stream = load("res://assets/music/under_the_mountain.ogg")
	music.bus = "Music"
	music.volume_db = -9.0
	music.finished.connect(music.play)
	add_child(music)
	music.play()
	_streams = {
		"click": _tone([[620.0, 0.035]], 0.16),
		"build": _tone([[330.0, 0.07], [440.0, 0.09]], 0.22),
		"done": _tone([[523.0, 0.08], [659.0, 0.08], [784.0, 0.16]], 0.24),
		"alert": _tone([[440.0, 0.14], [0.0, 0.05], [440.0, 0.14]], 0.30),
		"bad": _tone([[220.0, 0.16], [165.0, 0.26]], 0.32),
	}
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	if _self == self:
		_self = null


static func play(id: String) -> void:
	if _self == null:
		return
	for p in _self._players:
		if not p.playing:
			p.stream = _self._streams[id]
			p.play()
			return


## notes: [[частота, длительность], ...]
static func _tone(notes: Array, volume: float) -> AudioStreamWAV:
	const RATE := 22050
	var data := PackedByteArray()
	for n in notes:
		var count := int(n[1] * RATE)
		for i in count:
			var t := float(i) / RATE
			var env := minf(1.0, i / 90.0) * pow(1.0 - float(i) / count, 1.4)
			var v: float = sin(TAU * n[0] * t) * 0.8 + sin(TAU * n[0] * 2.0 * t) * 0.2
			var s := int(clampf(v * env * volume, -1.0, 1.0) * 32767.0)
			data.append(s & 0xFF)
			data.append((s >> 8) & 0xFF)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
