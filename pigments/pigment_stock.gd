class_name PigmentStock
extends RefCounted

var crimson: int = 0
var azure: int = 0

func _init(red_amount: int = 0, blue_amount: int = 0) -> void:
	crimson = red_amount
	azure = blue_amount

func valid() -> bool:
	return crimson >= 0 and azure >= 0 and crimson <= 1000000000 and azure <= 1000000000

func can_add(other: PigmentStock) -> bool:
	return other != null and other.valid() and crimson + other.crimson <= 1000000000 and azure + other.azure <= 1000000000

func add(other: PigmentStock) -> bool:
	if not can_add(other):
		return false
	crimson += other.crimson
	azure += other.azure
	return true

func can_pay(red_amount: int, blue_amount: int) -> bool:
	return red_amount >= 0 and blue_amount >= 0 and crimson >= red_amount and azure >= blue_amount

func spend(red_amount: int, blue_amount: int) -> bool:
	if not can_pay(red_amount, blue_amount):
		return false
	crimson -= red_amount
	azure -= blue_amount
	return true

func to_data() -> Dictionary:
	return {"crimson": crimson, "azure": azure}

static func from_data(data: Variant) -> PigmentStock:
	if not data is Dictionary:
		return null
	var red_amount: int = GearCatalog.read_integer(data.get("crimson"), 0, 1000000000)
	var blue_amount: int = GearCatalog.read_integer(data.get("azure"), 0, 1000000000)
	if red_amount < 0 or blue_amount < 0:
		return null
	return PigmentStock.new(red_amount, blue_amount)
