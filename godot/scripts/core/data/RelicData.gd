class_name RelicData
extends Resource

## Définition data-driven d'une relique (PR1 pilote).

@export var id: String = ""
@export var bridge_name: String = ""
@export var effect_id: String = ""

@export var name_key: String = ""
@export var description_key: String = ""
@export var flavor_key: String = ""

@export var sprite: Texture2D
@export var rarity: String = "common"
@export var cost_hint: int = 0


func get_display_name() -> String:
	return I18n.tr_key(name_key)


func get_description() -> String:
	return I18n.tr_key(description_key)


func get_flavor() -> String:
	return I18n.tr_key(flavor_key)
