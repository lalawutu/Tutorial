extends Node

## AudioManager
## 負責南排灣語本機音檔零延遲播放，以及即時純程式合成音效（無外部依賴、零延遲、正向回饋）

var voice_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer

var cached_streams: Dictionary = {}
var procedural_sfx: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	voice_player = AudioStreamPlayer.new()
	voice_player.name = "VoicePlayer"
	voice_player.bus = "Master"
	add_child(voice_player)
	
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SFXPlayer"
	sfx_player.bus = "Master"
	add_child(sfx_player)
	
	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	ambient_player.bus = "Master"
	add_child(ambient_player)
	
	_build_procedural_sounds()

## 停止所有音訊播放
func stop_all() -> void:
	if voice_player and voice_player.playing:
		voice_player.stop()
	if sfx_player and sfx_player.playing:
		sfx_player.stop()

## 播放題目族語音檔
func play_voice(res_path: String) -> void:
	if res_path.is_empty():
		return
		
	var stream: AudioStream = null
	if cached_streams.has(res_path):
		stream = cached_streams[res_path]
	elif ResourceLoader.exists(res_path):
		stream = load(res_path)
		cached_streams[res_path] = stream
		
	if stream:
		voice_player.stop()
		voice_player.stream = stream
		voice_player.play()
	else:
		push_warning("Audio not found: " + res_path)

func is_voice_playing() -> bool:
	return voice_player.is_playing()

## 播放 UI 點擊音效
func play_click() -> void:
	_play_sfx("click", -6.0)

## 答對音效（音調隨 Combo 微微爬升，增強手感回饋）
func play_correct(combo: int = 1) -> void:
	var pitch = clampf(1.0 + (combo - 1) * 0.04, 1.0, 1.8)
	_play_sfx("correct", -3.0, pitch)

## 賽跑衝刺（Turbo）音效
func play_turbo() -> void:
	_play_sfx("turbo", -2.0)

## 豐收鐮刀揮砍與入籃音效
func play_harvest() -> void:
	_play_sfx("harvest", -3.0)

## 第一次答錯溫和晃動音效（柔和木琴低音，非刺激警報聲）
func play_gentle_try_again() -> void:
	_play_sfx("gentle_wrong", -4.0)

## 結算慶祝音效
func play_fanfare() -> void:
	_play_sfx("fanfare", -2.0)

func _play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if procedural_sfx.has(sfx_name):
		var p = AudioStreamPlayer.new()
		add_child(p)
		p.stream = procedural_sfx[sfx_name]
		p.volume_db = volume_db
		p.pitch_scale = pitch_scale
		p.play()
		p.finished.connect(func(): p.queue_free())

## 程式化合成簡潔舒適的 16-bit PCM 音效
func _build_procedural_sounds() -> void:
	procedural_sfx["click"] = _generate_tone(880.0, 0.04, "sine", 0.005, 0.03)
	procedural_sfx["correct"] = _generate_arpeggio([523.25, 659.25, 783.99, 1046.50], 0.08) # C5-E5-G5-C6
	procedural_sfx["turbo"] = _generate_sweep(200.0, 900.0, 0.35, "sawtooth")
	procedural_sfx["harvest"] = _generate_harvest_chime()
	procedural_sfx["gentle_wrong"] = _generate_gentle_wrong()
	procedural_sfx["fanfare"] = _generate_fanfare()

func _create_wav(byte_data: PackedByteArray, sample_rate: int = 44100) -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = byte_data
	return wav

func _generate_tone(freq: float, duration: float, wave_type: String, attack: float, decay: float) -> AudioStreamWAV:
	var sample_rate = 44100
	var total_samples = int(duration * sample_rate)
	var bytes = PackedByteArray()
	bytes.resize(total_samples * 2)
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var sample_val = 0.0
		if wave_type == "sine":
			sample_val = sin(TAU * freq * t)
		elif wave_type == "sawtooth":
			sample_val = 2.0 * fmod(freq * t, 1.0) - 1.0
		
		# Envelope
		var env = 1.0
		if t < attack:
			env = t / attack
		elif t > duration - decay:
			env = (duration - t) / decay
		sample_val *= env * 0.7
		
		var int_val = int(clampf(sample_val, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, int_val)
		
	return _create_wav(bytes, sample_rate)

func _generate_sweep(start_freq: float, end_freq: float, duration: float, wave_type: String) -> AudioStreamWAV:
	var sample_rate = 44100
	var total_samples = int(duration * sample_rate)
	var bytes = PackedByteArray()
	bytes.resize(total_samples * 2)
	
	var phase = 0.0
	for i in range(total_samples):
		var t = float(i) / duration
		var freq = lerpf(start_freq, end_freq, t)
		phase += TAU * freq / sample_rate
		var sample_val = sin(phase) if wave_type == "sine" else (2.0 * fmod(phase / TAU, 1.0) - 1.0)
		
		var env = sin(PI * t) # smooth bell curve
		sample_val *= env * 0.6
		var int_val = int(clampf(sample_val, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, int_val)
		
	return _create_wav(bytes, sample_rate)

func _generate_arpeggio(freqs: Array, note_duration: float) -> AudioStreamWAV:
	var sample_rate = 44100
	var total_duration = note_duration * freqs.size()
	var total_samples = int(total_duration * sample_rate)
	var bytes = PackedByteArray()
	bytes.resize(total_samples * 2)
	
	for i in range(total_samples):
		var note_idx = int(float(i) / (note_duration * sample_rate))
		note_idx = mini(note_idx, freqs.size() - 1)
		var freq = freqs[note_idx]
		var t_in_note = fmod(float(i) / sample_rate, note_duration)
		var env = exp(-t_in_note * 12.0)
		var sample_val = (sin(TAU * freq * t_in_note) + 0.3 * sin(TAU * freq * 2.0 * t_in_note)) * env * 0.6
		var int_val = int(clampf(sample_val, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, int_val)
		
	return _create_wav(bytes, sample_rate)

func _generate_harvest_chime() -> AudioStreamWAV:
	var sample_rate = 44100
	var duration = 0.35
	var total_samples = int(duration * sample_rate)
	var bytes = PackedByteArray()
	bytes.resize(total_samples * 2)
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var env = exp(-t * 10.0)
		# 亮麗的高泛音鈴鐺聲 (784Hz + 1568Hz + 2352Hz)
		var sample_val = (sin(TAU * 784.0 * t) + 0.5 * sin(TAU * 1568.0 * t) + 0.25 * sin(TAU * 2352.0 * t)) * env * 0.5
		var int_val = int(clampf(sample_val, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, int_val)
		
	return _create_wav(bytes, sample_rate)

func _generate_gentle_wrong() -> AudioStreamWAV:
	# 溫和低音雙敲擊 (木琴溫潤質感 220Hz -> 196Hz)
	var sample_rate = 44100
	var duration = 0.3
	var total_samples = int(duration * sample_rate)
	var bytes = PackedByteArray()
	bytes.resize(total_samples * 2)
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var freq = 220.0 if t < 0.15 else 196.0
		var sub_t = fmod(t, 0.15)
		var env = exp(-sub_t * 18.0)
		var sample_val = sin(TAU * freq * sub_t) * env * 0.4
		var int_val = int(clampf(sample_val, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, int_val)
		
	return _create_wav(bytes, sample_rate)

func _generate_fanfare() -> AudioStreamWAV:
	return _generate_arpeggio([523.25, 659.25, 783.99, 1046.50, 1318.51], 0.12)
