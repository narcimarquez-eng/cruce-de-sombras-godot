extends Node
## Gestor global de audio (ambiente en bucle + pool SFX con jitter de pitch).

signal mute_changed(muted: bool)

const AMBIENT_PATH := "res://assets/audio/ambient/dusk_wind_forest.wav"
const SFX_PATHS := {
	"sword_swing": "res://assets/audio/combat/sword_swing.wav",
	"sword_hit": "res://assets/audio/combat/sword_hit.wav",
	"shield_block": "res://assets/audio/combat/shield_block.wav",
	"dodge_whoosh": "res://assets/audio/combat/dodge_whoosh.wav",
	"player_hurt": "res://assets/audio/combat/player_hurt.wav",
	"wolf_growl": "res://assets/audio/combat/wolf_growl.wav",
	"wolf_bite": "res://assets/audio/combat/wolf_bite.wav",
	"wolf_hit": "res://assets/audio/combat/wolf_hit.wav",
	"wolf_death": "res://assets/audio/combat/wolf_death.wav",
	"ui_click": "res://assets/audio/ui/ui_click.wav",
	"dialogue_open": "res://assets/audio/ui/dialogue_open.wav",
}
const FOOTSTEP_PATHS := {
	0: "res://assets/audio/footsteps/step_grass.wav",
	1: "res://assets/audio/footsteps/step_forest.wav",
	2: "res://assets/audio/footsteps/step_dirt.wav",
	3: "res://assets/audio/footsteps/step_cobble.wav",
	4: "res://assets/audio/footsteps/step_rock.wav",
}

const POOL_SIZE := 8

var _muted: bool = false
var _ambient_player: AudioStreamPlayer = null
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _streams: Dictionary = {}
var _footstep_streams: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()

	for key: String in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)

	for sid: int in FOOTSTEP_PATHS.keys():
		var fpath: String = FOOTSTEP_PATHS[sid]
		if ResourceLoader.exists(fpath):
			_footstep_streams[sid] = load(fpath)

	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_pool.append(p)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	_ambient_player.volume_db = -15.0
	add_child(_ambient_player)
	if ResourceLoader.exists(AMBIENT_PATH):
		var amb := load(AMBIENT_PATH)
		if amb is AudioStreamWAV:
			var wav := amb as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
		_ambient_player.stream = amb
		_ambient_player.play()


func _exit_tree() -> void:
	if _ambient_player != null:
		_ambient_player.stop()
		_ambient_player.stream = null
	for p in _pool:
		p.stop()
		p.stream = null


func is_muted() -> bool:
	return _muted


func set_muted(muted: bool) -> void:
	_muted = muted
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, _muted)
	mute_changed.emit(_muted)


func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted


func play_sfx(sfx_name: String, volume_db: float = -2.0, pitch_jitter: float = 0.07) -> void:
	if _muted or not _streams.has(sfx_name) or _pool.is_empty():
		return
	var stream := _streams[sfx_name] as AudioStream
	if stream == null:
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func play_footstep(surface_id: int) -> void:
	if _muted or _pool.is_empty():
		return
	var sid := surface_id if _footstep_streams.has(surface_id) else 2
	var stream := _footstep_streams.get(sid) as AudioStream
	if stream == null:
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = stream
	p.volume_db = -10.5
	p.pitch_scale = 1.0 + _rng.randf_range(-0.08, 0.08)
	p.play()
