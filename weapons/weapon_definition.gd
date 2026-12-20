class_name WeaponDefinition
extends Resource

enum Form { SWORD, SCYTHE }

@export var form: Form = Form.SWORD
@export var display_name: String = "Lama d'archivio"
@export var description: String = "Rapida · Colpi ravvicinati"
@export var infusion: PigmentDefinition
@export var ground_combo: Array[AttackDefinition] = []
@export var air_attack: AttackDefinition
@export_range(0.0, 0.5) var combo_buffer: float = 0.2
