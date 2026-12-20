class_name GearInventoryPanel
extends Panel

signal equip_requested(uid: String)
signal upgrade_requested(uid: String)
signal closed

@onready var items: ItemList = $Items
@onready var balance: Label = $Balance
@onready var details: Label = $Details
@onready var comparison: Label = $Comparison
@onready var status: Label = $Status
@onready var equip_button: Button = $Equip
@onready var upgrade_button: Button = $Upgrade

var _profile: GearProfile
var _catalog: GearCatalog
var _selected_uid: String = ""

func _ready() -> void:
	hide()
	items.item_selected.connect(_on_selected)
	items.item_activated.connect(_on_activated)
	equip_button.pressed.connect(equip_selected)
	upgrade_button.pressed.connect(upgrade_selected)
	($Close as Button).pressed.connect(closed.emit)

func open(profile: GearProfile, catalog: GearCatalog) -> void:
	_selected_uid = profile.equipped_uid
	show()
	refresh(profile, catalog)
	items.grab_focus()

func refresh(profile: GearProfile, catalog: GearCatalog) -> void:
	_profile = profile
	_catalog = catalog
	balance.text = "Polvere d'inchiostro  %d   ·   Oggetti stabilizzati  %d" % [profile.dust, profile.items.size()]
	items.clear()
	var index: int = 0
	for i: int in range(profile.items.size()):
		var item: GearItem = profile.items[i]
		var name: String = catalog.resolve_weapon(item).display_name
		items.add_item(("%s  " % ("◆" if item.uid == profile.equipped_uid else "◇")) + name + " · " + catalog.rarity_name(item.rarity))
		if item.uid == _selected_uid:
			index = i
	if not profile.items.is_empty():
		items.select(index)
		_on_selected(index)

func set_status(text: String) -> void:
	status.text = text

func equip_selected() -> void:
	if not _selected_uid.is_empty():
		equip_requested.emit(_selected_uid)

func upgrade_selected() -> void:
	if not _selected_uid.is_empty():
		upgrade_requested.emit(_selected_uid)

func _on_activated(index: int) -> void:
	_on_selected(index)
	equip_selected()

func _on_selected(index: int) -> void:
	if index < 0 or index >= _profile.items.size():
		return
	var item: GearItem = _profile.items[index]
	_selected_uid = item.uid
	var weapon: WeaponDefinition = _catalog.resolve_weapon(item)
	var equipped: WeaponDefinition = _catalog.resolve_weapon(_profile.equipped())
	var stats := PackedStringArray()
	stats.append(weapon.display_name + " · " + _catalog.rarity_name(item.rarity))
	stats.append("Livello %d  ·  Infusione: %s" % [item.item_level, _catalog.pigments.name_for(item.infusion_id)])
	stats.append("Combo  %d + %d   |   Attacco aereo  %d" % [weapon.ground_combo[0].damage, weapon.ground_combo[1].damage, weapon.air_attack.damage])
	stats.append("Primo colpo  %.0f ms   |   Portata  %.0f px" % [weapon.ground_combo[0].startup*1000.0, weapon.ground_combo[0].hitbox_offset.x + weapon.ground_combo[0].hitbox_size.x/2])
	for affix: GearAffixRoll in item.affixes:
		var definition: GearAffixDefinition = _catalog.get_affix(affix.id)
		stats.append("%s  +%d%s" % [definition.display_name, affix.value, "%" if definition.stat != GearAffixDefinition.Stat.DAMAGE else ""])
	details.text = "\n".join(stats)
	comparison.text = "Equipaggiata: %s\nPrimo colpo  %d danno · %.0f ms   |   Differenza danno %+d" % [equipped.display_name, equipped.ground_combo[0].damage, equipped.ground_combo[0].startup*1000.0, weapon.ground_combo[0].damage-equipped.ground_combo[0].damage]
	equip_button.disabled = item.uid == _profile.equipped_uid
	upgrade_button.text = "Potenzia · %d polvere" % _profile.upgrade_cost(item) if item.upgrade_level < GearCatalog.MAX_UPGRADE else "Potenziamento massimo"
	upgrade_button.disabled = item.upgrade_level >= GearCatalog.MAX_UPGRADE or _profile.dust < _profile.upgrade_cost(item)
