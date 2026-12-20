class_name PigmentLabPanel
extends Panel

signal infusion_requested(uid: String, pigment_id: String)
signal closed

@onready var items: ItemList = $Items
@onready var formulas: ItemList = $Formulas
@onready var balance: Label = $Balance
@onready var preview: Label = $Preview
@onready var status: Label = $Status
@onready var apply_button: Button = $Apply

var _profile: GearProfile
var _catalog: GearCatalog
var _uid: String
var _pigment_id: String

func _ready() -> void:
	hide()
	items.item_selected.connect(_select_item)
	formulas.item_selected.connect(_select_formula)
	formulas.item_activated.connect(_activate_formula)
	apply_button.pressed.connect(apply_selected)
	($Close as Button).pressed.connect(closed.emit)

func open(profile: GearProfile, catalog: GearCatalog) -> void:
	_uid = profile.equipped_uid
	_pigment_id = PigmentCatalog.CRIMSON
	show()
	refresh(profile, catalog)
	formulas.grab_focus()

func refresh(profile: GearProfile, catalog: GearCatalog) -> void:
	_profile = profile
	_catalog = catalog
	balance.text = "Nuclei   Rosso %s  ·  Blu %s     |     Frammenti   R %d  ·  B %d" % [
		"✓" if profile.unlocked_cores.has(PigmentCatalog.CRIMSON) else "—",
		"✓" if profile.unlocked_cores.has(PigmentCatalog.AZURE) else "—",
		profile.fragments.crimson, profile.fragments.azure
	]
	items.clear()
	var index: int = 0
	for i: int in range(profile.items.size()):
		var item: GearItem = profile.items[i]
		var weapon: WeaponDefinition = catalog.resolve_weapon(item)
		items.add_item(("◆ " if item.uid == profile.equipped_uid else "◇ ") + weapon.display_name + " · " + catalog.pigments.name_for(item.infusion_id).get_slice(" · ", 0))
		if item.uid == _uid:
			index = i
	items.select(index)
	_uid = profile.items[index].uid
	formulas.clear()
	formulas.add_item("Neutra · Rimuovi infusione")
	var formula_index: int = 0
	for i: int in range(catalog.pigments.definitions.size()):
		var definition: PigmentDefinition = catalog.pigments.definitions[i]
		formulas.add_item(definition.display_name + (" · Fusione R+B" if catalog.pigments.recipe_for(definition.id) != null else ""))
		if definition.id == _pigment_id:
			formula_index = i + 1
	formulas.select(formula_index)
	_select_formula(formula_index)

func set_status(text: String) -> void:
	status.text = text

func _select_item(index: int) -> void:
	_uid = _profile.items[index].uid
	_update_preview()

func _select_formula(index: int) -> void:
	_pigment_id = "" if index == 0 else _catalog.pigments.definitions[index-1].id
	_update_preview()

func _activate_formula(index: int) -> void:
	_select_formula(index)
	apply_selected()

func _update_preview() -> void:
	var item: GearItem = _profile.find_item(_uid)
	if item == null:
		apply_button.disabled = true
		return
	var current: String = _catalog.pigments.name_for(item.infusion_id)
	var title: String = _catalog.resolve_weapon(item).display_name + "   ·   Attuale: " + current
	if _pigment_id.is_empty():
		preview.text = title + "\nRimuove gratuitamente l'infusione. I frammenti spesi restano consumati."
	else:
		var definition: PigmentDefinition = _catalog.pigments.find(_pigment_id)
		var recipe: PigmentRecipe = _catalog.pigments.recipe_for(definition.id)
		var recipe_note: String = "  ·  Fusione R+B / B+R" if recipe != null else ""
		preview.text = title + "\n" + definition.display_name + recipe_note + "\nCosto: R %d · B %d   |   %s\n%s" % [
			definition.crimson_cost, definition.azure_cost,
			"Nuclei disponibili" if _profile.has_cores(definition) else "Nucleo mancante",
			definition.description,
		]
	var available: bool = _profile.can_infuse(_uid, _pigment_id, _catalog)
	apply_button.disabled = not available
	apply_button.text = "Rimuovi" if _pigment_id.is_empty() else ("Fondi e infondi" if _catalog.pigments.recipe_for(_pigment_id) != null else "Infondi")

func apply_selected() -> void:
	if not apply_button.disabled:
		infusion_requested.emit(_uid, _pigment_id)
