extends Node
## Autoload "Sfx": every sound is synthesised at startup, there are no audio files.

const RATE := 22050

var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _music: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _humming := false
var _task := -1
var _song: PackedByteArray


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	# name: duration, start Hz, end Hz, noise 0-1, volume, square wave?
	_make("swing", 0.16, 500, 160, 0.95, 0.35)
	_make("hit", 0.09, 260, 90, 0.6, 0.5)
	_make("kill", 0.14, 420, 110, 0.35, 0.45, true)
	_make("hurt", 0.28, 210, 70, 0.35, 0.8, true)
	_make("boom", 0.7, 120, 32, 0.75, 0.9)
	_make("slam", 0.5, 90, 30, 0.45, 0.9)
	_make("shoot", 0.15, 900, 260, 0.4, 0.4)
	_make("fire", 0.35, 330, 120, 0.8, 0.5)
	_make("ice", 0.12, 2400, 1700, 0.55, 0.16)
	_make("zap", 0.22, 1700, 200, 0.7, 0.45, true)
	_make("dash", 0.2, 300, 800, 0.9, 0.3)
	_make("step", 0.07, 170, 90, 0.6, 0.3)
	_make("jump", 0.12, 240, 420, 0.1, 0.25)
	_make("click", 0.05, 900, 700, 0.1, 0.3)
	_make("nope", 0.18, 170, 120, 0.1, 0.35, true)
	_make("teleport", 0.3, 300, 1500, 0.15, 0.3)
	_notes("coin", [1320, 1760], 0.06, 0.3)
	_notes("reveal", [523, 659, 784], 0.08, 0.35)
	_notes("jackpot", [523, 659, 784, 1047, 1319, 1568], 0.1, 0.45)
	_notes("clear", [392, 523, 659, 784, 1047], 0.14, 0.45)
	_notes("death", [330, 294, 247, 165], 0.28, 0.5)
	_notes("horn", [147, 147, 220], 0.32, 0.6)
	_notes("soul", [880, 1109, 1319, 1760], 0.09, 0.35)
	_notes("level", [659, 784, 988, 1319], 0.07, 0.4)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_hum = AudioStreamPlayer.new()
	_hum.stream = _crackle()
	_hum.volume_db = -60.0
	add_child(_hum)
	if DisplayServer.get_name() != "headless":
		_task = WorkerThreadPool.add_task(_compose)
	apply_volume.call_deferred()


func _process(delta: float) -> void:
	if _hum.playing:
		_hum.volume_db = move_toward(_hum.volume_db, -9.0 if _humming else -60.0, delta * (400.0 if _humming else 260.0))
		if not _humming and _hum.volume_db <= -59.0:
			_hum.stop()
	_humming = false # whoever hums says so every frame
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var s := _stream(_song)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		@warning_ignore("integer_division")
		s.loop_end = _song.size() / 2
		_music.stream = s
		_music.play()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(G.settings.volume, 0.0001)))
	_music.volume_db = linear_to_db(maxf(G.settings.music, 0.0001)) - 8.0


## Plays a sound; repeats closer than `gap` seconds are dropped so crowds don't turn into noise.
func play(id: String, pitch := 1.0, volume := 0.0, gap := 0.04) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(id, -1.0) < gap:
		return
	_last[id] = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[id]
	p.pitch_scale = maxf(pitch * randf_range(0.94, 1.06), 0.05)
	p.volume_db = volume
	p.play()


## The ray of lightning, for as long as this is called with `on`.
func hum(on: bool) -> void:
	if on:
		_humming = true
		if not _hum.playing:
			_hum.play(randf() * 0.5)


## A second of buzz and crackle that loops.
func _crackle() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	var low := 0.0
	var snap := 0.0
	for i in RATE:
		var t := float(i) / RATE
		if randf() < 0.0022:
			snap = randf_range(0.4, 1.0)
		snap *= 0.985
		low += (randf_range(-1, 1) - low) * 0.5
		var buzz := (1.0 if fmod(t * 98.0, 1.0) < 0.5 else -1.0) * 0.10 + sin(TAU * 196.0 * t) * 0.10 + sin(TAU * 588.0 * t + 3.0 * sin(TAU * 7.0 * t)) * 0.05
		out.append(buzz * (0.8 + 0.2 * sin(TAU * 13.0 * t)) + low * snap * 0.55)
	var s := _stream(_pack(out))
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = RATE
	return s


func _stream(bytes: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	return s


func _pack(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	return bytes


func _make(id: String, dur: float, f0: float, f1: float, noise: float, vol: float, square := false) -> void:
	var out := PackedFloat32Array()
	var n := int(dur * RATE)
	var phase := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / n
		var f := f0 * pow(f1 / f0, t)
		phase += f / RATE
		var w := (1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * 0.5 if square else sin(phase * TAU)
		# Noise through a low-pass that follows the pitch.
		low += (randf_range(-1, 1) - low) * clampf(f * 6.0 / RATE, 0.02, 1.0)
		var env := minf(t * 40.0, 1.0) * pow(1.0 - t, 2.0)
		out.append((w * (1.0 - noise) + low * 1.6 * noise) * env * vol)
	_sounds[id] = _stream(_pack(out))


func _notes(id: String, freqs: Array, step: float, vol: float) -> void:
	var out := PackedFloat32Array()
	out.resize(int((step * freqs.size() + 0.45) * RATE))
	for k in freqs.size():
		var start := int(k * step * RATE)
		var n := int(0.45 * RATE)
		for i in n:
			var t := float(i) / RATE
			var a: float = TAU * freqs[k] * t
			out[start + i] += (sin(a) + 0.35 * sin(a * 2.0) + 0.2 * sin(a * 3.0)) * exp(-t * 7.0) * vol * 0.6
	_sounds[id] = _stream(_pack(out))


## A short Dorian lute-and-drum loop, plucked strings by Karplus-Strong.
func _compose() -> void:
	const BEAT := 0.2727
	var total := int(BEAT * 2 * 64 * RATE / 2)
	var mix := PackedFloat32Array()
	mix.resize(total)
	var scale := [146.8, 164.8, 174.6, 196.0, 220.0, 246.9, 261.6, 293.7, 329.6, 349.2, 392.0, 440.0]
	var tune := [7, -1, 8, 9, 8, -1, 7, 4, 6, -1, 7, 8, 7, -1, 4, -1, 7, -1, 8, 9, 11, -1, 10, 9, 8, 9, 8, 6, 7, -1, -1, -1,
		9, -1, 9, 10, 11, -1, 9, 7, 8, -1, 8, 9, 10, -1, 8, 6, 7, 8, 9, 7, 6, 7, 8, 6, 4, 6, 7, 5, 7, -1, -1, -1]
	var bass := [0, 0, 3, 0, 0, 4, 3, 0, 2, 2, 3, 3, 0, 4, 0, 0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in tune.size():
		if tune[i] >= 0:
			_pluck(mix, int(i * BEAT * RATE), scale[tune[i]], 0.30, 1.1, rng)
		if i % 4 == 0:
			var b: float = scale[bass[i / 4]] * 0.5
			_pluck(mix, int(i * BEAT * RATE), b, 0.34, 1.6, rng)
			_pluck(mix, int((i + 2) * BEAT * RATE), b * 1.5, 0.2, 1.0, rng)
		if i % 4 == 0 or i % 8 == 6: # hand drum
			var start := int(i * BEAT * RATE)
			for j in int(0.18 * RATE):
				var t := float(j) / RATE
				mix[(start + j) % total] += sin(TAU * (95.0 * t - 120.0 * t * t)) * exp(-t * 22.0) * 0.42
	_song = _pack(mix)


func _pluck(mix: PackedFloat32Array, start: int, freq: float, vol: float, dur: float, rng: RandomNumberGenerator) -> void:
	var n := int(RATE / freq)
	var ring := PackedFloat32Array()
	for i in n:
		ring.append(rng.randf_range(-1, 1))
	var k := 0
	var size := mix.size()
	for i in int(dur * RATE):
		var next := (k + 1) % n
		var v := ring[k]
		ring[k] = (v + ring[next]) * 0.497
		mix[(start + i) % size] += v * vol
		k = next
