extends Node

## Autoload léger : navigation entre menu principal et table de jeu (PR Menu).

const MAIN_MENU_SCENE := "res://scenes/main_menu/MainMenu.tscn"
const GAME_TABLE_SCENE := "res://scenes/game/GameTable.tscn"

var _auto_start_run_on_table_load := false


func start_new_run() -> void:
	_auto_start_run_on_table_load = true
	get_tree().change_scene_to_file(GAME_TABLE_SCENE)


func return_to_main_menu() -> void:
	_auto_start_run_on_table_load = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func consume_auto_start_run() -> bool:
	var pending := _auto_start_run_on_table_load
	_auto_start_run_on_table_load = false
	return pending
