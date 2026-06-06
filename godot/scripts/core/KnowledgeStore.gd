extends Node

## Persistance meta : confrontations par adversaire et observations débloquées (PR Knowledge v1).

const SAVE_PATH := "user://knowledge_progress.json"

var _progress: Dictionary = {}


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	_progress.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("KnowledgeStore: cannot read %s" % SAVE_PATH)
		return
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("KnowledgeStore: invalid JSON in %s" % SAVE_PATH)
		return
	_progress = parsed as Dictionary


func save_progress() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("KnowledgeStore: cannot write %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(_progress, "\t"))
	file.close()


func record_run_opponents(opponent_ids: Array[String]) -> void:
	var seen: Dictionary = {}
	for opponent_id in opponent_ids:
		var oid := str(opponent_id).strip_edges()
		if oid.is_empty() or seen.has(oid):
			continue
		seen[oid] = true
		var record := _get_or_create_record(oid)
		record["confrontations"] = int(record.get("confrontations", 0)) + 1
		_unlock_entries_for(oid)
	save_progress()


func get_confrontations(opponent_id: String) -> int:
	var record: Variant = _progress.get(opponent_id)
	if typeof(record) != TYPE_DICTIONARY:
		return 0
	return int((record as Dictionary).get("confrontations", 0))


func is_knowledge_unlocked(opponent_id: String, entry_id: String) -> bool:
	var record: Variant = _progress.get(opponent_id)
	if typeof(record) != TYPE_DICTIONARY:
		return false
	var unlocked: Variant = (record as Dictionary).get("unlocked_knowledge", [])
	if typeof(unlocked) != TYPE_ARRAY:
		return false
	return entry_id in unlocked


## Entrées pour le popup : { text, locked, unlock_at } (unlock_at si verrouillé).
func get_visible_observations(opponent: OpponentData) -> Array:
	var entries: Array = []
	if opponent == null:
		return entries
	var opponent_id := opponent.id
	if opponent_id.is_empty():
		return entries
	var confrontations := get_confrontations(opponent_id)
	var entry_ids := opponent.get_all_knowledge_entry_ids()
	for index in entry_ids.size():
		var entry_id := str(entry_ids[index])
		var threshold := opponent.get_unlock_threshold(index)
		var unlocked := _is_entry_unlocked(opponent_id, entry_id, confrontations, threshold)
		var line_text := I18n.tr_key(entry_id) if unlocked else I18n.tr_key("ui.knowledge.locked")
		entries.append({
			"text": line_text,
			"locked": not unlocked,
			"unlock_at": threshold if not unlocked else 0,
		})
	return entries


func _is_entry_unlocked(opponent_id: String, entry_id: String, confrontations: int, threshold: int) -> bool:
	if is_knowledge_unlocked(opponent_id, entry_id):
		return true
	return confrontations >= threshold


func _unlock_entries_for(opponent_id: String) -> void:
	var opponent := ContentRegistry.get_opponent_by_id(opponent_id)
	if opponent == null:
		return
	var record := _get_or_create_record(opponent_id)
	var confrontations := int(record.get("confrontations", 0))
	var unlocked: Array = _unlocked_list_from_record(record)
	var entry_ids := opponent.get_all_knowledge_entry_ids()
	for index in entry_ids.size():
		var entry_id := str(entry_ids[index])
		if entry_id in unlocked:
			continue
		if confrontations >= opponent.get_unlock_threshold(index):
			unlocked.append(entry_id)
	record["unlocked_knowledge"] = unlocked


func _get_or_create_record(opponent_id: String) -> Dictionary:
	var existing: Variant = _progress.get(opponent_id)
	if typeof(existing) == TYPE_DICTIONARY:
		return existing as Dictionary
	var record := {
		"confrontations": 0,
		"unlocked_knowledge": [],
	}
	_progress[opponent_id] = record
	return record


func _unlocked_list_from_record(record: Dictionary) -> Array:
	var unlocked: Variant = record.get("unlocked_knowledge", [])
	if typeof(unlocked) == TYPE_ARRAY:
		return unlocked.duplicate()
	return []
