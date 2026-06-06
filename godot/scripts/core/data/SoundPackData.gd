class_name SoundPackData
extends Resource

## Sons d'un thème — clés logiques → chemins res:// (PR Theme Foundation).

@export var id: String = ""
@export var fallback_sound_pack_id: String = ""

@export var music_main_menu: String = ""
@export var music_ambient: String = ""
@export var ui_click: String = ""


func get_ui_path(key: String) -> String:
	match key:
		"click":
			return ui_click
		_:
			return ""


func get_music_path(key: String) -> String:
	match key:
		"main_menu":
			return music_main_menu
		"ambient":
			return music_ambient
		_:
			return ""
