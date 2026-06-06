class_name EventData
extends Resource

## Définition data-driven d'un événement de table majeur (event.*).

@export var id: String = ""
@export var effect_id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
@export var art_key: String = ""


func get_display_name() -> String:
	return I18n.tr_key(name_key)


func get_description() -> String:
	return I18n.tr_key(description_key)
