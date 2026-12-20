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

func summary() -> String:
	var outcome: String = "Custode sconfitto" if extracted and boss_defeated else ("Estrazione riuscita" if extracted else "Incarnazione perduta")
	return "%s · %d stanze · %s %d oggetti / %d polvere" % [outcome, rooms_visited, "Salvati" if extracted else "Persi", loot_items, dust]
