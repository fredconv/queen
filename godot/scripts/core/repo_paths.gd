extends RefCounted
class_name RepoPaths

## Chemins repo : projet Godot dans `<repo>/godot/`, JSON canonique dans `<repo>/content/`.


static func godot_project_dir() -> String:
	return ProjectSettings.globalize_path("res://").get_base_dir()


static func repo_root() -> String:
	var project_dir := godot_project_dir()
	var parent := project_dir.get_base_dir()
	if FileAccess.file_exists(parent.path_join("content/localization/fr.json")):
		return parent
	if DirAccess.dir_exists_absolute(parent.path_join("content/base/augments")):
		return parent
	return project_dir


static func content_base_dir() -> String:
	return repo_root().path_join("content/base")


static func content_localization_fr_json() -> String:
	return repo_root().path_join("content/localization/fr.json")
