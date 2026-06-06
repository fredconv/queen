class_name AugmentData
extends Resource

## Définition data-driven d'un augment (modificateur de run).

@export var id: String = ""
@export var effect_id: String = ""

@export var name_key: String = ""
@export var description_key: String = ""
@export var sprite_key: String = ""

@export var rarity: String = "common"
@export var slot_cost: int = 1
@export var cost_hint: int = 0
@export var tags: PackedStringArray = PackedStringArray()


func get_display_name() -> String:
	return I18n.tr_key(name_key)


func get_description() -> String:
	return I18n.tr_key(description_key)
