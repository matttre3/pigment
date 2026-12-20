class_name PigmentCatalog
extends Resource

const CRIMSON: String = "crimson"
const AZURE: String = "azure"
const VIOLET: String = "violet"
const CRIMSON_COLOR := Color("#d52336")
const AZURE_COLOR := Color("#326bc9")

@export var definitions: Array[PigmentDefinition] = []
@export var recipes: Array[PigmentRecipe] = []

func find(id: String) -> PigmentDefinition:
	for definition: PigmentDefinition in definitions:
		if definition.id == id:
			return definition
	return null

func find_recipe(left: String, right: String) -> PigmentRecipe:
	for recipe: PigmentRecipe in recipes:
		if recipe.matches(left, right):
			return recipe
	return null

func recipe_for(output: String) -> PigmentRecipe:
	for recipe: PigmentRecipe in recipes:
		if recipe.output == output:
			return recipe
	return null

func is_core(id: String) -> bool:
	return id == CRIMSON or id == AZURE

func name_for(id: String) -> String:
	var definition: PigmentDefinition = find(id)
	return definition.display_name if definition != null else "Neutra"
