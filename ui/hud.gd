class_name PigmentHUD
extends CanvasLayer

signal dialogue_closed

@onready var region: Label = $Interface/Region
@onready var health: Label = $Interface/Health
@onready var loot_label: Label = $Interface/Loot
@onready var memory_slot: Label = $Interface/MemorySlot
@onready var objective: Label = $Interface/Objective
@onready var weapon: Label = $Interface/Weapon
@onready var dash_label: Label = $Interface/DashLabel
@onready var dash_meter: ProgressBar = $Interface/DashMeter
@onready var prompt: Label = $Interface/Prompt
@onready var keys: Label = $Interface/Keys
@onready var map: ExpeditionMap = $Interface/ExpeditionMap
@onready var notice_panel: Panel = $Interface/NoticePanel
@onready var notice: Label = $Interface/NoticePanel/Notice
@onready var dialogue_panel: Panel = $Interface/Dialogue
@onready var speaker: Label = $Interface/Dialogue/Speaker
@onready var line: Label = $Interface/Dialogue/Line
@onready var next: Label = $Interface/Dialogue/Next
@onready var fade: ColorRect = $Interface/Fade
@onready var inventory: GearInventoryPanel = $Interface/Inventory
@onready var lab: PigmentLabPanel = $Interface/PigmentLab
@onready var decision: NarrativeChoicePanel = $Interface/NarrativeChoice

var _map_enabled: bool = true
var _dialogue: DialogueDefinition
var _index: int
var _notice_remaining: float
var _fade_tween: Tween

func _ready() -> void:
	dialogue_panel.hide()
	prompt.hide()
	notice_panel.hide()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_notice_remaining = maxf(0.0, _notice_remaining - delta)
	if _notice_remaining <= 0.0:
		notice_panel.hide()

func show_level(title: String) -> void:
	region.text = title.to_upper()
	_fade_in(Color("#25241f"), 0.42)

func update_controls(level_id: String, planar: bool = false, map_available: bool = false) -> void:
	keys.text = "WASD/Stick · Muovi    Spazio/B · Scatto    J/X o clic · Attacca    E/Y · Interagisci" if planar else "A/D · Muovi    Spazio/A · Salta    Shift/B · Scatto    J/X · Attacco    E/Y · Interagisci"
	if map_available and level_id == "expedition":
		keys.text += "    M · Mappa"
	if level_id == "village":
		keys.text += "    I/View · Deposito"
	elif level_id == "sandbox" or level_id == "arena":
		keys.text += "    F2/F3 · Test    R · Reset"
	keys.text += "    Esc/Start · Pausa"

func update_map(expedition: ExpeditionState) -> void:
	map.present(expedition)
	map.visible = map.visible and _map_enabled

func toggle_map() -> void:
	_map_enabled = not _map_enabled
	map.visible = _map_enabled and map.journey != null and map.journey.graph.spatial

func update_health(current: int, maximum: int) -> void:
	health.text = "◆ ".repeat(current) + "◇ ".repeat(maximum-current) + "  " + str(current) + "/" + str(maximum)

func update_loot(value: String) -> void:
	loot_label.text = value

func update_memory_slot(value: String) -> void:
	memory_slot.text = value
	memory_slot.visible = not value.is_empty()

func update_weapon(definition: WeaponDefinition, can_switch: bool) -> void:
	var infusion: String = ""
	var ink := Color(0.15,0.14,0.13,1)
	if definition.infusion != null:
		infusion = " · " + definition.infusion.display_name.get_slice(" · ", 0)
		ink = definition.infusion.color.darkened(0.15)
	weapon.text = definition.display_name + infusion + ("  ·  Q / LB" if can_switch else "")
	weapon.add_theme_color_override("font_color", ink)

func update_dash(ready: bool, charge: float) -> void:
	dash_label.text = "SCATTO PRONTO" if ready else "SCATTO IN RICARICA"
	dash_meter.value = charge

func update_objective(text: String) -> void:
	objective.text = text

func show_prompt(text: String) -> void:
	prompt.text = text
	prompt.visible = not text.is_empty() and not is_dialogue_open() and not inventory.visible and not lab.visible and not decision.visible

func show_notice(text: String, duration: float = 2.7, lower: bool = false) -> void:
	notice_panel.position.y = 480.0 if lower else 90.0
	notice.text = text
	_notice_remaining = duration
	notice_panel.show()

func is_dialogue_open() -> bool:
	return _dialogue != null

func start_dialogue(definition: DialogueDefinition) -> void:
	if definition == null or definition.lines.is_empty():
		return
	_dialogue = definition
	_index = 0
	dialogue_panel.show()
	prompt.hide()
	_render_line()

func advance_dialogue() -> void:
	if not is_dialogue_open():
		return
	_index += 1
	if _index >= _dialogue.lines.size():
		abort_dialogue()
		dialogue_closed.emit()
	else:
		_render_line()

func abort_dialogue() -> void:
	_dialogue = null
	dialogue_panel.hide()

func _render_line() -> void:
	if _index == _dialogue.resonance_line:
		speaker.text = "RISONANZA"
		_fade_in(Color(0.95, 0.92, 0.84, 0.50), 0.7)
	else:
		speaker.text = _dialogue.title.to_upper()
	line.text = _dialogue.lines[_index]
	next.text = "E / Y  ·  " + ("Concludi" if _index == _dialogue.lines.size()-1 else "Continua") + "    " + str(_index + 1) + "/" + str(_dialogue.lines.size())


func _fade_in(from_color: Color, duration: float) -> void:
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
	fade.color = from_color
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade, "color:a", 0.0, duration)
