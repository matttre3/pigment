class_name PlaySettings
extends RefCounted

var effects: float = 1.0
var ambience: float = 0.75
var shake: float = 1.0

func load_from(path: String) -> void:
	if path.is_empty():
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	effects = _read(cfg, "effects", effects)
	ambience = _read(cfg, "ambience", ambience)
	shake = _read(cfg, "shake", shake)

func save_to(path: String) -> bool:
	if path.is_empty():
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("accessibility", "effects", effects)
	cfg.set_value("accessibility", "ambience", ambience)
	cfg.set_value("accessibility", "shake", shake)
	return cfg.save(path) == OK

func apply_audio() -> void:
	_apply_bus(&"Effects", effects)
	_apply_bus(&"Ambience", ambience)

func _apply_bus(bus: StringName, value: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, value <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001)))

func _read(cfg: ConfigFile, key: String, fallback: float) -> float:
	var value: Variant = cfg.get_value("accessibility", key, fallback)
	if value is float or value is int:
		var number := float(value)
		if is_finite(number):
			return clampf(number, 0.0, 1.0)
	return fallback
