class_name MemoryDefinition
extends Resource

@export var id: String
@export var display_name: String
@export var artifact_name: String
@export var owner_id: String
@export var owner_name: String
@export var return_dialogue: DialogueDefinition
@export var restoration_color: Color
@export_multiline var offer_text: String
@export_multiline var archive_text: String
@export var owner_consents_return: bool
@export var owner_consents_archive: bool

@export_category("Hidden discovery")
## Empty accepts any authored secret slot in the current expedition pool.
@export var secret_room_ids: PackedStringArray = []
@export var clue_text: String = "Una risonanza affiora dalle rovine."
@export var clue_audio: AudioStream
@export_multiline var discovery_text: String
