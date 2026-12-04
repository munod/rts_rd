extends Node
## AudioManager (autoload) — SFX com pool de vozes, voz EVA e buses em runtime.
##
## Arquivos: `game/assets/audio/sfx/*.wav` (gerados por `tools/gen_sfx.py`)
## e `game/assets/audio/voice/*.wav` (Kokoro, `tools/gen_voice.py`).
## Buses `SFX` e `EVA` são criados aqui em runtime (não há bus layout):
## `EVA` passa por band-pass + distorção leve = filtro de rádio retrô.
##
## Os WAVs ausentes são ignorados em silêncio — o jogo funciona sem áudio
## (headless, testes, build antes da geração).

const SFX_DIR := "res://assets/audio/sfx/"
const VOICE_DIR := "res://assets/audio/voice/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL := 12
const BUS_SFX := "SFX"
const BUS_EVA := "EVA"
const BUS_MUSIC := "Music"
const GUARD := 0.05   # anti-empilhamento do mesmo som (s)

var _sfx: Dictionary = {}      # id -> AudioStream
var _voice: Dictionary = {}    # id -> AudioStream
var _music: Dictionary = {}    # id -> AudioStreamWAV (com loop nativo)
var _music_player: AudioStreamPlayer
var _music_id := ""
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last: Dictionary = {}     # id -> Time.get_ticks_msec
var _eva: AudioStreamPlayer
var _eva_queue: Array[String] = []
var _eva_current := ""
## C — momento do último alerta EVA: barks ficam calados por 5 s depois
## de um alerta, e alertas sempre interrompem barks (nunca o contrário).
var _last_alert := -100000
const EVA_ALERT_GAP_MS := 5000
const BARK_PREFIX := "bark_"
var _amb: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_load_dir(SFX_DIR, _sfx)
	_load_dir(VOICE_DIR, _voice)
	_load_music()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	_music_player.volume_db = -13.0
	add_child(_music_player)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_pool.append(p)
	_eva = AudioStreamPlayer.new()
	_eva.bus = BUS_EVA
	_eva.volume_db = -2.0
	add_child(_eva)
	_eva.finished.connect(_eva_next)
	_amb = AudioStreamPlayer.new()
	_amb.bus = BUS_SFX
	add_child(_amb)
	if OS.get_environment("RTS_NO_AUDIO") != "1":
		print("[AUDIO] %d sfx, %d vozes" % [_sfx.size(), _voice.size()])


## Toca um SFX (se existir). `pitch_var` dá variação para não soar repetitivo.
func play_sfx(id: String, vol_db := 0.0, pitch_var := 0.05) -> void:
	if not _sfx.has(id):
		return
	var now := Time.get_ticks_msec()
	if _last.has(id) and now - int(_last[id]) < int(GUARD * 1000.0):
		return
	_last[id] = now
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = _sfx[id]
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + (randf_range(-pitch_var, pitch_var) if pitch_var > 0.0 else 0.0)
	p.play()


## Fala da EVA. Barks (id "bark_*") são flavor e NUNCA ocupam o canal de
## alertas: sem fila, sem interrupção e silêncio de 5 s após qualquer
## alerta (C). Alertas passam na frente de bark e enfileiram no máx. 1.
func play_eva(id: String) -> void:
	if not _voice.has(id):
		return
	var now := Time.get_ticks_msec()
	if id.begins_with(BARK_PREFIX):
		if now - _last_alert < EVA_ALERT_GAP_MS or _eva.playing:
			return
		_start_eva(id)
		return
	_last_alert = now
	if _eva.playing:
		if _eva_current.begins_with(BARK_PREFIX):
			# alerta interrompe o bark em andamento
			_eva.stop()
			_eva_queue.clear()
			_start_eva(id)
			return
		if _eva_queue.size() >= 1:
			_eva_queue.pop_front()
		_eva_queue.append(id)
		return
	_start_eva(id)


## Loop de ambiente (vista da partida). Silencia se o arquivo não existe.
func set_ambience(id: String, vol_db := -16.0) -> void:
	if not _sfx.has(id):
		return
	if _amb.stream == _sfx[id] and _amb.playing:
		return
	_amb.stream = _sfx[id]
	_amb.volume_db = vol_db
	_amb.play()


func stop_ambience() -> void:
	_amb.stop()


func has_sfx(id: String) -> bool:
	return _sfx.has(id)


func _eva_next() -> void:
	if _eva_queue.is_empty():
		return
	_start_eva(_eva_queue.pop_front())


func _start_eva(id: String) -> void:
	_eva_current = id
	_eva.stream = _voice[id]
	_eva.play()


func _load_dir(path: String, into: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		if not f.ends_with(".wav"):
			continue
		var stream := load(path + f)
		if stream is AudioStream:
			into[f.get_basename()] = stream


## Buses criados em runtime (idempotente).
func _ensure_buses() -> void:
	# limiter no Master: N tiros simultâneos não podem clipar a mistura
	var master := AudioServer.get_bus_index("Master")
	if master != -1 and AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectLimiter.new()
		lim.threshold_db = -3.0
		lim.ceiling_db = -1.0
		lim.soft_clip_db = -1.5
		AudioServer.add_bus_effect(master, lim)
	if AudioServer.get_bus_index(BUS_SFX) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS_SFX)
		AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_index(BUS_EVA) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS_EVA)
		AudioServer.set_bus_send(i, "Master")
		# Rádio retrô: band-pass estreito + distorção leve de válvula
		var filt := AudioEffectBandPassFilter.new()
		filt.cutoff_hz = 1500.0
		filt.resonance = 1.4
		filt.db = AudioEffectFilter.FILTER_18DB
		AudioServer.add_bus_effect(i, filt)
		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_CLIP
		dist.keep_hf_hz = 4000.0
		dist.drive = 0.4
		AudioServer.add_bus_effect(i, dist)
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		AudioServer.add_bus()
		var m := AudioServer.bus_count - 1
		AudioServer.set_bus_name(m, BUS_MUSIC)
		AudioServer.set_bus_send(m, "Master")


## Carrega a trilha com loop nativo (AudioStreamWAV LOOP_FORWARD).
func _load_music() -> void:
	var dir := DirAccess.open(MUSIC_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		if not f.ends_with(".wav"):
			continue
		var stream = load(MUSIC_DIR + f)
		if stream is AudioStreamWAV:
			if stream.format == AudioStreamWAV.FORMAT_16_BITS:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = stream.data.size() / 2   # mono 16-bit: bytes/2 = frames
				_music[f.get_basename()] = stream
			else:
				push_warning("[AUDIO] %s não é PCM16 (fmt=%d) — sem loop" % [f, stream.format])


## Toca a trilha em loop (idempotente). Silenciosa se o arquivo não existe.
func set_music(id: String) -> void:
	if not _music.has(id) or _music_id == id:
		return
	_music_id = id
	_music_player.stream = _music[id]
	_music_player.play()
	print("[AUDIO] music=%s (loop %d frames)" % [id,
		(_music[id] as AudioStreamWAV).loop_end])
