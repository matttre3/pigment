class_name ExpeditionResult
extends RefCounted

var run_id: String
var seed: int
var extracted: bool
var boss_defeated: bool
var rooms_visited: int
var encounters_cleared: int
var health_remaining: int
var loot_items: int
var dust: int
var crimson_fragments: int
var azure_fragments: int
var pending_cores := PackedStringArray()

func summary() -> String:
	var outcome: String = "Custode sconfitto" if extracted and boss_defeated else ("Estrazione riuscita" if extracted else "Incarnazione perduta")
	return "%s · %d stanze · %s %d ogg / P%d R%d B%d" % [outcome, rooms_visited, "Salvati" if extracted else "Persi", loot_items, dust, crimson_fragments, azure_fragments]
