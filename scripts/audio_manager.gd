extends Node

const SAMPLE_RATE := 22050
const PLAYER_COUNT := 20

var sounds: Dictionary = {}
var aliases := {
	"reroll": "ui", "risk": "ui", "lock": "ui", "auction": "coins",
	"hero_charge": "arrow", "hero_trap": "build", "hero_overclock": "storm",
	"hero_down": "danger", "hero_judgement": "relic", "hero_curse": "soul",
	"dragon_fire": "dragon", "dragon_storm": "storm", "hero_frost": "frost",
}
var volumes := {
	"ui": -15.0, "build": -8.0, "upgrade": -9.0, "coins": -11.0,
	"wave": -7.0, "clear": -8.0, "defeat": -5.0, "victory": -6.0,
	"card": -11.0, "relic": -6.0, "danger": -6.0, "revive": -7.0,
	"arrow": -16.0, "bomb": -11.0, "storm": -15.0, "solar": -17.0,
	"soul": -14.0, "frost": -14.0, "dragon": -9.0, "quake": -8.0, "meteor": -7.0,
}
var minimum_intervals := {
	"ui": 0.045, "arrow": 0.075, "bomb": 0.13, "storm": 0.09,
	"solar": 0.075, "soul": 0.11, "frost": 0.10, "dragon": 0.18,
}
var players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var last_played_ms: Dictionary = {}
var next_player := 0
var muted := false
var mode := "menu"
var last_event := ""
var rng := RandomNumberGenerator.new()

func setup(initially_muted: bool = false) -> void:
	if not players.is_empty():
		set_muted(initially_muted)
		return
	rng.seed = 20260810
	_build_sounds()
	for _index in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		players.append(player)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Master"
	music_player.stream = _build_music_loop()
	music_player.volume_db = -18.0
	add_child(music_player)
	set_muted(initially_muted)
	if not muted:
		music_player.play()

func set_mode(new_mode: String) -> void:
	mode = new_mode
	if is_instance_valid(music_player) and not muted:
		music_player.volume_db = -18.0 if mode == "menu" else -19.0

func set_muted(value: bool) -> void:
	muted = value
	if not is_instance_valid(music_player):
		return
	if muted:
		music_player.stop()
		for player in players:
			player.stop()
	elif not music_player.playing:
		music_player.volume_db = -18.0 if mode == "menu" else -19.0
		music_player.play()

func toggle_mute() -> bool:
	set_muted(not muted)
	return muted

func shutdown() -> void:
	muted = true
	if is_instance_valid(music_player):
		music_player.stop()
		music_player.stream = null
	for player in players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	sounds.clear()
	last_played_ms.clear()

func _exit_tree() -> void:
	shutdown()

func play(event_name: String, intensity: float = 1.0) -> void:
	if muted or players.is_empty():
		return
	var sound_name := str(aliases.get(event_name, event_name))
	if not sounds.has(sound_name):
		return
	var now := Time.get_ticks_msec()
	var minimum_ms := int(float(minimum_intervals.get(sound_name, 0.0)) * 1000.0)
	if now - int(last_played_ms.get(sound_name, -100000)) < minimum_ms:
		return
	last_played_ms[sound_name] = now
	last_event = event_name
	var player := _available_player()
	player.stream = sounds[sound_name]
	player.volume_db = float(volumes.get(sound_name, -12.0)) + linear_to_db(clampf(intensity, 0.35, 1.4))
	player.pitch_scale = rng.randf_range(0.96, 1.04)
	player.play()

func _available_player() -> AudioStreamPlayer:
	for player in players:
		if not player.playing:
			return player
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	return player

func _build_sounds() -> void:
	sounds.ui = _synth({"frequency": 720.0, "duration": 0.055, "volume": 0.22, "wave": "triangle", "sweep": 180.0, "release": 0.04})
	sounds.build = _synth({"frequency": 145.0, "duration": 0.22, "volume": 0.55, "wave": "square", "noise": 0.28, "sweep": -55.0, "release": 0.16})
	sounds.upgrade = _synth({"frequency": 420.0, "duration": 0.34, "volume": 0.38, "wave": "triangle", "sweep": 520.0, "harmonic": 0.42, "release": 0.12})
	sounds.coins = _synth({"frequency": 1120.0, "duration": 0.24, "volume": 0.30, "wave": "sine", "sweep": 410.0, "harmonic": 0.65, "release": 0.18})
	sounds.wave = _synth({"frequency": 164.81, "duration": 0.82, "volume": 0.52, "wave": "triangle", "sweep": 55.0, "harmonic": 0.58, "attack": 0.06, "release": 0.25})
	sounds.clear = _synth({"frequency": 293.66, "duration": 0.62, "volume": 0.42, "wave": "triangle", "sweep": 293.66, "harmonic": 0.45, "release": 0.28})
	sounds.defeat = _synth({"frequency": 155.56, "duration": 1.10, "volume": 0.58, "wave": "saw", "sweep": -90.0, "noise": 0.10, "attack": 0.03, "release": 0.36})
	sounds.victory = _synth({"frequency": 261.63, "duration": 1.15, "volume": 0.48, "wave": "triangle", "sweep": 261.63, "harmonic": 0.52, "attack": 0.03, "release": 0.30})
	sounds.card = _synth({"frequency": 520.0, "duration": 0.28, "volume": 0.32, "wave": "sine", "sweep": 260.0, "harmonic": 0.30, "release": 0.16})
	sounds.relic = _synth({"frequency": 196.0, "duration": 0.95, "volume": 0.48, "wave": "triangle", "sweep": 392.0, "harmonic": 0.62, "attack": 0.04, "release": 0.34})
	sounds.danger = _synth({"frequency": 92.5, "duration": 0.48, "volume": 0.62, "wave": "square", "sweep": 18.0, "noise": 0.12, "release": 0.24})
	sounds.revive = _synth({"frequency": 220.0, "duration": 0.72, "volume": 0.44, "wave": "sine", "sweep": 660.0, "harmonic": 0.48, "release": 0.26})
	sounds.arrow = _synth({"frequency": 1280.0, "duration": 0.09, "volume": 0.24, "wave": "triangle", "sweep": -720.0, "noise": 0.08, "release": 0.07})
	sounds.bomb = _synth({"frequency": 118.0, "duration": 0.36, "volume": 0.64, "wave": "sine", "sweep": -72.0, "noise": 0.56, "release": 0.29})
	sounds.storm = _synth({"frequency": 1380.0, "duration": 0.16, "volume": 0.30, "wave": "square", "sweep": -360.0, "noise": 0.18, "release": 0.12})
	sounds.solar = _synth({"frequency": 940.0, "duration": 0.14, "volume": 0.22, "wave": "sine", "sweep": 170.0, "harmonic": 0.52, "release": 0.10})
	sounds.soul = _synth({"frequency": 360.0, "duration": 0.28, "volume": 0.32, "wave": "sine", "sweep": 110.0, "harmonic": 0.70, "release": 0.22})
	sounds.frost = _synth({"frequency": 1520.0, "duration": 0.19, "volume": 0.26, "wave": "triangle", "sweep": -520.0, "noise": 0.08, "release": 0.16})
	sounds.dragon = _synth({"frequency": 105.0, "duration": 0.52, "volume": 0.62, "wave": "saw", "sweep": -34.0, "noise": 0.32, "harmonic": 0.40, "release": 0.31})
	sounds.quake = _synth({"frequency": 72.0, "duration": 0.58, "volume": 0.70, "wave": "sine", "sweep": -28.0, "noise": 0.48, "release": 0.44})
	sounds.meteor = _synth({"frequency": 180.0, "duration": 0.74, "volume": 0.68, "wave": "saw", "sweep": -120.0, "noise": 0.45, "release": 0.48})

func _synth(spec: Dictionary) -> AudioStreamWAV:
	var frequency := float(spec.get("frequency", 440.0))
	var duration := float(spec.get("duration", 0.2))
	var volume := float(spec.get("volume", 0.35))
	var wave := str(spec.get("wave", "sine"))
	var sweep := float(spec.get("sweep", 0.0))
	var noise_amount := float(spec.get("noise", 0.0))
	var harmonic := float(spec.get("harmonic", 0.0))
	var attack := maxf(0.001, float(spec.get("attack", 0.008)))
	var release := maxf(0.001, float(spec.get("release", duration * 0.45)))
	var frame_count := maxi(1, int(duration * SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	var phase := 0.0
	var noise_rng := RandomNumberGenerator.new()
	noise_rng.seed = int(frequency * 1000.0 + duration * 100000.0)
	for frame in frame_count:
		var time := float(frame) / SAMPLE_RATE
		var progress := time / duration
		var current_frequency := maxf(25.0, frequency + sweep * progress)
		phase += TAU * current_frequency / SAMPLE_RATE
		var oscillator := sin(phase)
		match wave:
			"triangle": oscillator = asin(sin(phase)) * 2.0 / PI
			"square": oscillator = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw": oscillator = 2.0 * (phase / TAU - floor(phase / TAU + 0.5))
		oscillator += sin(phase * 2.01) * harmonic
		oscillator += noise_rng.randf_range(-1.0, 1.0) * noise_amount
		var envelope := minf(1.0, time / attack) * minf(1.0, (duration - time) / release)
		envelope *= 1.0 - progress * 0.18
		var sample := int(clampf(oscillator * volume * envelope, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(frame * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	return stream

func _build_music_loop() -> AudioStreamWAV:
	var duration := 8.0
	var frame_count := int(duration * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	var notes := [220.0, 261.63, 293.66, 261.63, 196.0, 220.0, 174.61, 196.0]
	var noise_rng := RandomNumberGenerator.new()
	noise_rng.seed = 8831
	for frame in frame_count:
		var time := float(frame) / SAMPLE_RATE
		var local_time := fmod(time, 1.0)
		var note := float(notes[mini(notes.size() - 1, int(time))])
		var drone := sin(TAU * 110.0 * time) * 0.22 + sin(TAU * 164.81 * time) * 0.10
		var pluck_envelope := exp(-4.1 * local_time) * minf(1.0, local_time / 0.015)
		var pluck := (sin(TAU * note * time) + sin(TAU * note * 2.0 * time) * 0.30) * pluck_envelope * 0.28
		var beat_time := fmod(time, 2.0)
		var drum := 0.0
		if beat_time < 0.12:
			drum = noise_rng.randf_range(-1.0, 1.0) * exp(-32.0 * beat_time) * 0.12
		var sample := int(clampf((drone + pluck + drum) * 0.56, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(frame * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frame_count
	stream.data = bytes
	return stream
