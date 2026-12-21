class_name CombatFeedback
extends Node2D
## Per-level audiovisual presentation, driven exclusively by gameplay signals.

const JUMP: AudioStream = preload("res://assets/audio/jump.wav")
const LAND: AudioStream = preload("res://assets/audio/land.wav")
const DASH: AudioStream = preload("res://assets/audio/dash.wav")
const IMPACT: AudioStream = preload("res://assets/audio/impact.wav")
const HURT: AudioStream = preload("res://assets/audio/hurt.wav")
const TELEGRAPH: AudioStream = preload("res://assets/audio/telegraph.wav")
const PROJECTILE: AudioStream = preload("res://assets/audio/projectile.wav")
const DISSOLVE: AudioStream = preload("res://assets/audio/dissolve.wav")
const EQUIP: AudioStream = preload("res://assets/audio/equip.wav")

func _exit_tree() -> void:
	# A level may be unloaded while a one-shot is still playing.
	for child: Node in get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()
		elif child is AudioStreamPlayer2D:
			(child as AudioStreamPlayer2D).stop()

func play_jump() -> void:
	_play(JUMP, -12.0)

func play_landing() -> void:
	_play(LAND, -15.0)

func play_dash() -> void:
	_play(DASH, -8.0)

func play_swing(definition: AttackDefinition) -> void:
	_play(definition.swing_sound, -9.0)

func play_impact(_hitstop: float, point: Vector2, damage: int) -> void:
	_play(IMPACT, -6.0, clampf(1.13 - damage * 0.1, 0.8, 1.1))
	_burst(point, 0.85 + damage * 0.17)

func play_pigment_impact(point: Vector2, color: Color, damage: int) -> void:
	_play(IMPACT if damage > 0 else EQUIP, -10.0, 1.15)
	_burst(point, 0.95 + damage * 0.15, color)

func play_hurt(hit: HitData, player: Node2D) -> void:
	_play(HURT, -8.0)
	_burst(player.global_position + (Vector2.ZERO if player is PlanarPlayer else Vector2(0, -28)), 1.0 + hit.damage * 0.12)

func play_telegraph(point: Vector2) -> void:
	_play_at(TELEGRAPH, point, -14.0)

func play_projectile(point: Vector2) -> void:
	_play_at(PROJECTILE, point, -13.0)

func play_enemy_swing(definition: AttackDefinition, enemy: Node2D) -> void:
	_play_at(definition.swing_sound, enemy.global_position, -15.0)

func play_dissolve(enemy: Node2D) -> void:
	_play_at(DISSOLVE, enemy.global_position, -10.0)

func play_perfect_dodge(point: Vector2) -> void:
	_play(EQUIP, -10.0, 1.55)
	_burst(point, 1.75, Color("#f1e7c9"))

func play_hazard_pulse(point: Vector2) -> void:
	_play_at(IMPACT, point, -14.0)
	_burst(point, 1.15, Color("#e8ddc0"))

func play_boss_phase(point: Vector2) -> void:
	_play_at(TELEGRAPH, point, -7.0)
	_burst(point, 2.4)

func play_memory_clue(stream: AudioStream) -> void:
	_play(stream, -8.0)

func play_equip() -> void:
	_play(EQUIP, -13.0)

func _play(stream: AudioStream, volume: float, pitch: float = 1.0) -> void:
	if stream == null or DisplayServer.get_name() == "headless":
		return
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.bus = &"Effects"
	audio.volume_db = volume
	audio.pitch_scale = pitch
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _play_at(stream: AudioStream, point: Vector2, volume: float) -> void:
	if stream == null or DisplayServer.get_name() == "headless":
		return
	var audio := AudioStreamPlayer2D.new()
	audio.stream = stream
	audio.bus = &"Effects"
	audio.volume_db = volume
	audio.max_distance = 700.0
	audio.attenuation = 1.3
	audio.position = to_local(point)
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _burst(point: Vector2, strength: float, tint: Color = Color(0.98, 0.96, 0.88)) -> void:
	var effect := ImpactBurst.new()
	effect.position = to_local(point)
	effect.strength = strength
	effect.tint = tint
	add_child(effect)
