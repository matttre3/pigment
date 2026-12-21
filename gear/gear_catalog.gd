class_name GearCatalog
extends Resource

const MAX_UPGRADE: int = 3

@export var pigments: PigmentCatalog
@export var memories: MemoryCatalog
@export var definitions: Array[GearDefinition] = []
@export var affix_definitions: Array[GearAffixDefinition] = []

func get_definition(id: String) -> GearDefinition:
	for definition: GearDefinition in definitions:
		if definition.id == id:
			return definition
	return null

func get_affix(id: String) -> GearAffixDefinition:
	for definition: GearAffixDefinition in affix_definitions:
		if definition.id == id:
			return definition
	return null

func validates(item: GearItem) -> bool:
	if item == null or item.uid.is_empty() or get_definition(item.definition_id) == null:
		return false
	if not item.infusion_id.is_empty() and (pigments == null or pigments.find(item.infusion_id) == null):
		return false
	if item.rarity < GearItem.Rarity.COMMON or item.rarity > GearItem.Rarity.RARE or item.item_level < 1:
		return false
	if item.upgrade_level < 0 or item.upgrade_level > MAX_UPGRADE or item.affixes.size() != int(item.rarity):
		return false
	var seen := PackedStringArray()
	for roll: GearAffixRoll in item.affixes:
		var definition: GearAffixDefinition = get_affix(roll.id)
		if definition == null or seen.has(roll.id) or not definition.accepts(roll.value):
			return false
		seen.append(roll.id)
	return true

func rarity_name(rarity: GearItem.Rarity) -> String:
	match rarity:
		GearItem.Rarity.RARE: return "Rara"
		GearItem.Rarity.UNCOMMON: return "Non comune"
		_: return "Comune"

func read_item(data: Variant) -> GearItem:
	if not data is Dictionary:
		return null
	var uid: Variant = data.get("uid")
	var definition_id: Variant = data.get("definition_id")
	var rarity: int = read_integer(data.get("rarity"), 0, 2)
	var level: int = read_integer(data.get("item_level"), 1, 100000)
	var upgrade: int = read_integer(data.get("upgrade_level"), 0, MAX_UPGRADE)
	var entries: Variant = data.get("affixes")
	var infusion: Variant = data.get("infusion_id", "")
	if not uid is String or not definition_id is String or rarity < 0 or level < 0 or upgrade < 0 or not entries is Array or not infusion is String:
		return null
	var item := GearItem.new(uid, definition_id)
	item.rarity = rarity as GearItem.Rarity
	item.item_level = level
	item.upgrade_level = upgrade
	item.infusion_id = infusion
	for entry: Variant in entries:
		if not entry is Dictionary or not entry.get("id") is String:
			return null
		var value: int = read_integer(entry.get("value"), 0, 100000)
		if value < 0:
			return null
		item.affixes.append(GearAffixRoll.new(entry["id"], value))
	return item if validates(item) else null

static func read_integer(value: Variant, min_value: int, max_value: int) -> int:
	# JSON numbers are decoded as floats. Reject fractions and out-of-range values.
	if not (value is int or value is float):
		return -1
	var number: float = float(value)
	if not is_finite(number) or number < min_value or number > max_value or number != floorf(number):
		return -1
	return int(number)

func resolve_weapon(item: GearItem) -> WeaponDefinition:
	if not validates(item):
		return null
	var base: WeaponDefinition = get_definition(item.definition_id).weapon
	if base == null:
		return null
	var weapon: WeaponDefinition = base.duplicate(false) as WeaponDefinition
	weapon.infusion = pigments.find(item.infusion_id) if pigments != null else null
	var damage: int = item.upgrade_level
	var speed: float = 1.0
	var knockback: float = 1.0
	for roll: GearAffixRoll in item.affixes:
		match get_affix(roll.id).stat:
			GearAffixDefinition.Stat.DAMAGE: damage += roll.value
			GearAffixDefinition.Stat.ATTACK_SPEED: speed += roll.value / 100.0
			GearAffixDefinition.Stat.KNOCKBACK: knockback += roll.value / 100.0
	var attacks: Array[AttackDefinition] = []
	for attack: AttackDefinition in base.ground_combo:
		attacks.append(_modified_attack(attack, damage, speed, knockback))
	weapon.ground_combo = attacks
	if base.air_attack != null:
		weapon.air_attack = _modified_attack(base.air_attack, damage, speed, knockback)
	if item.upgrade_level > 0:
		weapon.display_name += " +" + str(item.upgrade_level)
	return weapon

func _modified_attack(base: AttackDefinition, damage: int, speed: float, knockback: float) -> AttackDefinition:
	var attack: AttackDefinition = base.duplicate(false) as AttackDefinition
	attack.damage += damage
	attack.startup = maxf(0.035, attack.startup / speed)
	attack.recovery = maxf(0.05, attack.recovery / speed)
	attack.knockback *= knockback
	return attack
