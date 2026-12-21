class_name PausePanel
extends CanvasLayer

signal resume_requested
signal settings_changed

@onready var effects: HSlider = $Shade/Card/Effects
@onready var ambience: HSlider = $Shade/Card/Ambience
@onready var shake: HSlider = $Shade/Card/Shake
@onready var resume: Button = $Shade/Card/Resume
var _settings: PlaySettings

func _ready() -> void:
	hide()
	effects.value_changed.connect(_change)
	ambience.value_changed.connect(_change)
	shake.value_changed.connect(_change)
	resume.pressed.connect(func() -> void: resume_requested.emit())

func open(settings: PlaySettings) -> void:
	_settings = settings
	effects.set_value_no_signal(settings.effects)
	ambience.set_value_no_signal(settings.ambience)
	shake.set_value_no_signal(settings.shake)
	show()
	resume.grab_focus()

func _change(_value: float) -> void:
	if _settings == null:
		return
	_settings.effects = effects.value
	_settings.ambience = ambience.value
	_settings.shake = shake.value
	settings_changed.emit()

func set_planar_controls(planar: bool, map_available: bool = false) -> void:
	var controls: Label = $Shade/Card/Controls
	if planar:
		controls.text = "WASD/Levetta — muovi · Spazio/B — scatto\nJ/X o clic — attacca · Levetta destra — mira\nE/Y — interagisci" + (" · M — mappa" if map_available else "") + "\nQ/LB — arma · I/View — deposito\nF1 prologo · F2 movimento · F3 combattimento\nF4 spedizione · F6 arena · R ripristina area di prova"
	else:
		controls.text = "A/D o levetta — muovi · Spazio/A — salta\nShift/B — scatto · J/X — attacca · E/Y — interagisci\nQ/LB — cambia arma · I/View — deposito\nF1 prologo · F2 movimento · F3 combattimento\nF4 spedizione · F6 arena · R ripristina area di prova"
