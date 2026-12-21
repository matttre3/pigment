class_name IsometricSandbox
extends PigmentGame
## Standalone comparison scene. The ordinary game still owns enemies, combat and HUD.

@onready var view: IsometricView = $ProjectedView

func _load_scene(scene: PackedScene, arrival: String = "") -> void:
	super._load_scene(scene, arrival)
	player.camera.enabled = false
	get_viewport().canvas_transform = Transform2D.IDENTITY
	level.hide()
	view.attach(level, player as PlanarPlayer)
	_update_view_labels()
	_update_objective(level.remaining_enemies())

func _unhandled_input(event: InputEvent) -> void:
	if not get_tree().paused and not _transitioning and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB:
		set_planar_preview(not view.planar_preview)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func set_planar_preview(enabled: bool) -> void:
	view.planar_preview = enabled
	view.refresh_projection()
	_update_view_labels()

func _update_view_labels() -> void:
	hud.region.text = "SANDBOX · PLANARE" if view.planar_preview else "SANDBOX · ISOMETRIA"
	hud.keys.text = "WASD/Stick · Muovi    Spazio/B · Scatto    J/X o clic · Attacca    Q/LB · Arma    Tab · Camera    R · Reset    Esc · Pausa"

func _update_objective(count: int) -> void:
	hud.update_objective("Echi rimasti: %d" % count if count > 0 else "Arena liberata · scegli un varco o premi R")

func start_expedition(_requested_seed: int = -1) -> void:
	hud.show_notice("Questa sandbox confronta le due camere. Avventura disponibile dalla scena principale.")

func _interact(point: InteractionPoint) -> void:
	if point != null and point.destination == "sandbox" and point.needs_clear and level.remaining_enemies() == 0 and point.route_index == 1:
		_switch_weapon()
	super._interact(point)
