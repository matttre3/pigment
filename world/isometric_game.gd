class_name IsometricAdventure
extends PigmentGame
## Uses the existing adventure and persistence, with a projected presentation per supported room.

@onready var view: AdventureProjectionView = $ProjectedView

func _load_scene(scene: PackedScene, arrival: String = "") -> void:
	view.detach()
	super._load_scene(scene, arrival)
	if level.planar and (level.level_id in ["archive", "village"] or level.chamber):
		player.camera.enabled = false
		get_viewport().canvas_transform = Transform2D.IDENTITY
		level.hide()
		view.attach(level, player as PlanarPlayer)
