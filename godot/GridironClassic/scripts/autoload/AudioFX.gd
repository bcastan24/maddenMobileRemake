extends Node

var sfx_volume: float = 0.85
var crowd_volume: float = 0.55

var _players: Dictionary = {}
var _crowd_loop: AudioStreamPlayer
var _sfx_paths := {
	"click": "res://assets/audio/ui_click.wav",
	"whistle": "res://assets/audio/whistle.wav",
	"snap": "res://assets/audio/snap_hut.wav",
	"hit": "res://assets/audio/pad_hit.wav",
	"kick": "res://assets/audio/kick_boom.wav",
	"cheer": "res://assets/audio/crowd_cheer.wav",
	"pack_rip": "res://assets/audio/pack_rip.wav",
	"elite_pull": "res://assets/audio/elite_pull.wav",
}

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for k in _sfx_paths.keys():
		var stream = load(_sfx_paths[k])
		if stream:
			var p = AudioStreamPlayer.new()
			p.stream = stream
			add_child(p)
			_players[k] = p

	var loop_stream = load("res://assets/audio/crowd_loop.wav")
	if loop_stream:
		if loop_stream is AudioStreamWAV:
			loop_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			loop_stream.loop_end = loop_stream.get_length() * loop_stream.mix_rate
		_crowd_loop = AudioStreamPlayer.new()
		_crowd_loop.stream = loop_stream
		_crowd_loop.volume_db = -18.0
		add_child(_crowd_loop)

func play_sfx(key: String) -> void:
	if sfx_volume <= 0.02:
		return
	var p: AudioStreamPlayer = _players.get(key)
	if p:
		p.volume_db = linear_to_db(clampf(sfx_volume, 0.01, 1.0))
		p.play()

func set_crowd_active(active: bool) -> void:
	if not _crowd_loop:
		return
	if active and crowd_volume > 0.02:
		_crowd_loop.volume_db = linear_to_db(clampf(crowd_volume * 0.45, 0.01, 1.0))
		if not _crowd_loop.playing:
			_crowd_loop.play()
	else:
		_crowd_loop.stop()
