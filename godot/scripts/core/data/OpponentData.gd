class_name OpponentData
extends Resource

## Définition data-driven d'un adversaire (PR1 pilote).
## Textes via clés i18n — jamais de FR hardcodé ici.

@export var id: String = ""
@export var player_name: String = ""
@export var ai_profile: String = ""

@export var name_key: String = ""
@export var subtitle_key: String = ""
@export var style_key: String = ""
@export var description_key: String = ""
@export var style_description_key: String = ""
@export var quote_key: String = ""
@export var victory_quote_key: String = ""
@export var table_gaze_key: String = ""
@export var intention_key: String = ""

@export var intention_probability: int = 0
@export var behavior: Dictionary = {}
@export var observation_keys: PackedStringArray = PackedStringArray()
## Secrets plus profonds (débloqués via seuils de confrontations, souvent plus tard).
@export var knowledge_entry_keys: PackedStringArray = PackedStringArray()
## Seuils min. de confrontations par entrée (observations puis secrets). Vide → index+1.
@export var knowledge_unlock_thresholds: PackedInt32Array = PackedInt32Array()

@export var portrait: Texture2D


func get_all_knowledge_entry_ids() -> PackedStringArray:
	var entries := observation_keys.duplicate()
	for key in knowledge_entry_keys:
		entries.append(String(key))
	return entries


func get_unlock_threshold(entry_index: int) -> int:
	if entry_index >= 0 and entry_index < knowledge_unlock_thresholds.size():
		return int(knowledge_unlock_thresholds[entry_index])
	return entry_index + 1


func to_popup_dictionary() -> Dictionary:
	var observations: Array = KnowledgeStore.get_visible_observations(self)
	return {
		"style_label": I18n.tr_key(style_key),
		"subtitle": I18n.tr_key(subtitle_key),
		"description": I18n.tr_key(description_key),
		"style_description": I18n.tr_key(style_description_key),
		"quote": I18n.tr_key(quote_key),
		"behavior": behavior.duplicate(true),
		"observations": observations,
		"intention": I18n.tr_key(intention_key),
		"intention_probability": intention_probability,
		"table_gaze": I18n.tr_key(table_gaze_key),
	}


func get_victory_quote() -> String:
	return I18n.tr_key(victory_quote_key)


func get_table_gaze() -> String:
	return I18n.tr_key(table_gaze_key)
