extends Node

## Autoload : résolution clé → traduction (UI via fr.csv, contenu via content/localization/fr.json).

const CSV_PATH := "res://localization/fr.csv"

var _strings: Dictionary = {}


func _ready() -> void:
	_load_csv(CSV_PATH)
	_load_content_json()


func _content_json_path() -> String:
	return RepoPaths.content_localization_fr_json()


func _load_csv(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_warning("I18n: missing CSV %s" % path)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("I18n: cannot read %s" % path)
		return
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var sep := line.find(",")
		if sep < 0:
			continue
		var key := line.substr(0, sep).strip_edges()
		var value := _parse_csv_value(line.substr(sep + 1))
		if not key.is_empty():
			_strings[key] = value
	file.close()


func _load_content_json() -> void:
	var path := _content_json_path()
	if not FileAccess.file_exists(path):
		push_warning("I18n: missing content JSON %s" % path)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("I18n: cannot read %s" % path)
		return
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not parsed is Dictionary:
		push_warning("I18n: invalid content JSON %s" % path)
		return
	for key in (parsed as Dictionary):
		var value := str((parsed as Dictionary)[key])
		if not value.is_empty():
			_strings[str(key)] = value


func _parse_csv_value(raw: String) -> String:
	var trimmed := raw.strip_edges()
	if trimmed.length() >= 2 and trimmed.begins_with("\"") and trimmed.ends_with("\""):
		return trimmed.substr(1, trimmed.length() - 2).replace("\"\"", "\"")
	return trimmed


func tr_key(key: String) -> String:
	if key.is_empty():
		return ""
	if _strings.has(key):
		var text := str(_strings[key])
		if not text.is_empty():
			return text
	push_warning("Missing translation: %s" % key)
	return key


func has_key(key: String) -> bool:
	return _strings.has(key) and not str(_strings[key]).is_empty()
