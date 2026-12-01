extends Node
# Autoload "Sfx": sons estilo 8-bit gerados por código (sem arquivos de áudio).

const RATE := 22050

var sounds: Dictionary = {}
var players: Array = []
var next_player: int = 0

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

	sounds["blip"] = _wav(_tone(880.0, 880.0, 0.05, "square", 0.25, 0.3))
	sounds["coin"] = _wav(_seq([[988.0, 0.07], [1319.0, 0.28]], "square", 0.28))
	sounds["start"] = _wav(_seq([
		[523.0, 0.10], [659.0, 0.10], [784.0, 0.10],
		[1047.0, 0.10], [784.0, 0.10], [1047.0, 0.40]], "pulse", 0.30))
	sounds["shot"] = _wav(_mix(
		_tone(3000.0, 120.0, 0.40, "noise", 0.55, 1.0),
		_tone(320.0, 50.0, 0.30, "square", 0.45, 1.0)))
	sounds["swish"] = _wav(_mix(
		_tone(7000.0, 2500.0, 0.28, "noise", 0.30, 1.0),
		_seq([[784.0, 0.07], [988.0, 0.07], [1319.0, 0.07], [1568.0, 0.07], [2093.0, 0.22]], "pulse", 0.28)))
	sounds["rim"] = _wav(_mix(
		_tone(1500.0, 900.0, 0.16, "pulse", 0.30, 1.0),
		_tone(2200.0, 1500.0, 0.10, "square", 0.15, 1.0)))
	sounds["hit"] = _wav(_mix(
		_tone(2200.0, 80.0, 0.60, "noise", 0.55, 1.0),
		_seq([[880.0, 0.06], [1175.0, 0.06], [1568.0, 0.06], [2093.0, 0.16]], "pulse", 0.25)))
	sounds["miss"] = _wav(_mix(
		_tone(330.0, 80.0, 0.40, "square", 0.35, 1.0),
		_tone(500.0, 100.0, 0.15, "noise", 0.30, 1.0)))
	sounds["win"] = _wav(_seq([
		[523.0, 0.09], [659.0, 0.09], [784.0, 0.09], [1047.0, 0.09],
		[784.0, 0.09], [1047.0, 0.09], [1319.0, 0.09], [1568.0, 0.45]], "pulse", 0.30))
	sounds["over"] = _wav(_seq([
		[392.0, 0.22], [370.0, 0.22], [349.0, 0.22], [330.0, 0.55]], "tri", 0.45))

func play(sound: String, vol_db: float = 0.0) -> void:
	if not sounds.has(sound):
		return
	var p: AudioStreamPlayer = players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = sounds[sound]
	p.volume_db = vol_db
	p.play()

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	w.data = bytes
	return w

func _tone(f0: float, f1: float, dur: float, wave: String, vol: float, fade: float = 0.4) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n: int = int(dur * RATE)
	var phase: float = 0.0
	var held: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var f: float = lerpf(f0, f1, u)
		phase += f / float(RATE)
		if phase >= 1.0:
			phase -= 1.0
			held = randf() * 2.0 - 1.0
		var v: float = 0.0
		match wave:
			"square":
				v = 1.0 if phase < 0.5 else -1.0
			"pulse":
				v = 1.0 if phase < 0.25 else -1.0
			"tri":
				v = 4.0 * absf(phase - 0.5) - 1.0
			_:
				v = held
		var env: float = 1.0 - u * fade
		var rel: float = minf(1.0, float(n - i) / 60.0)
		out.append(v * vol * env * rel)
	return out

func _seq(notes: Array, wave: String, vol: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for nt in notes:
		out.append_array(_tone(float(nt[0]), float(nt[0]), float(nt[1]), wave, vol, 0.4))
	return out

func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n: int = maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	for i in range(n):
		var v: float = 0.0
		if i < a.size():
			v += a[i]
		if i < b.size():
			v += b[i]
		out.append(v)
	return out
