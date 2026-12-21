class_name AmbientDirector
extends Node
## Crossfades sparse original ambience as the room changes.

const ARCHIVE: AudioStream = preload("res://assets/audio/ambience_archive.wav")
const VILLAGE: AudioStream = preload("res://assets/audio/ambience_village.wav")
const CUSTODIAN: AudioStream = preload("res://assets/audio/ambience_custodian.wav")

var _current: AudioStream
var _active: AudioStreamPlayer
var _fade: Tween

func enter(level_id: String, boss: bool = false, refuge: bool = false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var track: AudioStream = CUSTODIAN if boss else (VILLAGE if level_id == "village" or refuge else ARCHIVE)
	if track == _current:
		return
	_current = track
	if is_instance_valid(_fade):
		_fade.kill()
	# Dispose an interrupted crossfade before starting a new one.
	for child: Node in get_children():
		var audio := child as AudioStreamPlayer
		if audio != _active:
			audio.stop()
			audio.queue_free()
	var previous: AudioStreamPlayer = _active
	_active = AudioStreamPlayer.new()
	_active.bus = &"Ambience"
	var loop := track.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_active.stream = loop
	_active.volume_db = -60.0
	add_child(_active)
	_active.play()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(_active, "volume_db", -13.0, 1.15)
	if is_instance_valid(previous):
		_fade.tween_property(previous, "volume_db", -60.0, 1.15)
		_fade.chain().tween_callback(_release.bind(previous))

func _release(audio: AudioStreamPlayer) -> void:
	if is_instance_valid(audio):
		audio.stop()
		audio.queue_free()

func _exit_tree() -> void:
	for child: Node in get_children():
		(child as AudioStreamPlayer).stop()
