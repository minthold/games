extends Node
## 효과음(Kenney CC0). 끄기 설정은 user://settings.cfg에 남는다.

const SETTINGS := "user://settings.cfg"
const SOUNDS := {
	&"click": preload("res://assets/sfx/click.ogg"),
	&"place": preload("res://assets/sfx/place.ogg"),
	&"chime": preload("res://assets/sfx/chime.ogg"),
}
## 카테고리별 프로시저럴 효과음 정의(주파수 시작·끝 Hz, 길이 초, 파형, 노이즈 비율)
const SYNTH_DEFS := {
	&"totem": {f0 = 260.0, f1 = 130.0, dur = 0.28, wave = &"sine", noise = 0.12},
	&"dash": {f0 = 520.0, f1 = 220.0, dur = 0.12, wave = &"tri", noise = 0.35},
	&"raze": {f0 = 180.0, f1 = 55.0, dur = 0.32, wave = &"square", noise = 0.4},
	&"blight": {f0 = 220.0, f1 = 95.0, dur = 0.24, wave = &"saw", noise = 0.25},
	&"boss_p2": {f0 = 140.0, f1 = 48.0, dur = 0.55, wave = &"saw", noise = 0.3},
	&"crisis": {f0 = 330.0, f1 = 440.0, dur = 0.42, wave = &"square", noise = 0.1},
	&"innate": {f0 = 440.0, f1 = 880.0, dur = 0.35, wave = &"sine", noise = 0.05},
	&"warn_hp": {f0 = 110.0, f1 = 62.0, dur = 0.22, wave = &"sine", noise = 0.06},
	&"warn_blight": {f0 = 195.0, f1 = 130.0, dur = 0.42, wave = &"saw", noise = 0.14},
}
## 같은 소리가 한 프레임에 몰리면(적 수백 마리) 이만큼만 낸다
const MAX_VOICES := 12

var muted := false
var _rng := RandomNumberGenerator.new()
var _voices := 0
var _streams := {}


func _ready() -> void:
	_rng.randomize()
	for k: StringName in SOUNDS:
		_streams[k] = SOUNDS[k]
	for k: StringName in SYNTH_DEFS:
		_streams[k] = _bake(SYNTH_DEFS[k])
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		muted = cfg.get_value("audio", "muted", false)


func _bake(d: Dictionary) -> AudioStreamWAV:
	var rate := 22050
	var n := int(float(d.dur) * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var f0: float = d.f0
	var f1: float = d.f1
	var noise_w: float = d.noise
	var wave: StringName = d.wave
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = int(f0 * 31.0 + f1 * 17.0)
	for i in n:
		var u := float(i) / maxf(float(n - 1), 1.0)
		var freq := lerpf(f0, f1, u)
		phase += TAU * freq / float(rate)
		var sig := sin(phase)
		if wave == &"square":
			sig = 1.0 if sig >= 0.0 else -1.0
		elif wave == &"saw":
			sig = fmod(phase / PI, 2.0) - 1.0
		elif wave == &"tri":
			sig = asin(sig) * (2.0 / PI)
		if noise_w > 0.0:
			sig = lerpf(sig, s_rng.randf_range(-1.0, 1.0), noise_w)
		var env := minf(u * 25.0, 1.0) * pow(1.0 - u, 1.6)
		var sample := int(clampf(sig * env * 0.55, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func play(key: StringName, volume := 1.0, pitch := 1.0) -> void:
	if muted or _voices >= MAX_VOICES:
		return
	var stream: AudioStream = _streams.get(key, SOUNDS.get(key, SOUNDS[&"click"]))
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = pitch * _rng.randf_range(0.95, 1.05)
	player.finished.connect(_on_done.bind(player))
	_voices += 1
	add_child(player)
	player.play()


func _on_done(player: AudioStreamPlayer) -> void:
	_voices -= 1
	player.queue_free()


func set_muted(on: bool) -> void:
	muted = on
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("audio", "muted", on)
	cfg.save(SETTINGS)
