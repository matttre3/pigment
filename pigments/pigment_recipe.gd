class_name PigmentRecipe
extends Resource

@export var first: String
@export var second: String
@export var output: String

func matches(left: String, right: String) -> bool:
	return (first == left and second == right) or (first == right and second == left)
