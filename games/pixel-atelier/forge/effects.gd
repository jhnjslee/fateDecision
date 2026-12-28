extends AudioStreamPlayer

const SAMPLE_RATE := 22050
const SOUNDS := {
	"attack": [0.21, 330.0, 0.42],
	"guard": [0.15, 385.0, 0.12],
	"parry": [0.32, 662.0, 0.13],
	"hurt": [0.25, 101.0, 0.56],
	"ember": [0.23, 520.0, 0.32],
	"select": [0.12, 490.0, 0.09],
}

var samples := {}


func _ready() -> void:
	volume_db = -11.0
	for sound_name: String in SOUNDS:
		var recipe: Array = SOUNDS[sound_name]
		samples[sound_name] = _make_sample(recipe[0], recipe[1], recipe[2])


func play_effect(sound_name: String) -> void:
	stream = samples[sound_name]
	play()


func _make_sample(duration: float, pitch: float, grit: float) -> AudioStreamWAV:
	var random := RandomNumberGenerator.new()
	random.seed = 3908
	var length := roundi(duration * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(length * 2)
	for i in length:
		var age := float(i) / SAMPLE_RATE
		var envelope := minf(age * 450.0, 1.0) * pow(1.0 - age / duration, 3.2)
		var phase := age * TAU * pitch
		var ring := sin(phase * (1.0 - age * 0.8)) * 0.38 + sin(phase * 2.72) * 0.27
		var noise := random.randf_range(-1.0, 1.0) * grit * exp(-age * 32.0)
		bytes.encode_s16(i * 2, roundi(clampf((ring + noise) * envelope, -1.0, 1.0) * 23000.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = SAMPLE_RATE
	sample.data = bytes
	return sample
