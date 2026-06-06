extends CanvasLayer

## Barre chrome in-game : lien quitter discret (coin haut-droit) + confirmation (PR2).

signal quit_confirmed

const COLOR_TEXT := Color("#C4A574")
const COLOR_HOVER := Color("#E8C97A")

var _quit_button: Button
var _confirm_dialog: ConfirmationDialog


func _ready() -> void:
	layer = 70
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "ChromeRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_quit_button = Button.new()
	_quit_button.name = "QuitButton"
	_quit_button.flat = true
	_quit_button.focus_mode = Control.FOCUS_NONE
	_quit_button.text = "× %s" % I18n.tr_key("ui.game.quit_short")
	_quit_button.custom_minimum_size = Vector2(72, 24)
	_quit_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quit_button.offset_left = -88.0
	_quit_button.offset_top = 10.0
	_quit_button.offset_right = -12.0
	_quit_button.offset_bottom = 34.0
	_quit_button.add_theme_color_override("font_color", COLOR_TEXT)
	_quit_button.add_theme_color_override("font_hover_color", COLOR_HOVER)
	_quit_button.add_theme_color_override("font_pressed_color", COLOR_HOVER.darkened(0.15))
	_quit_button.add_theme_font_size_override("font_size", 13)
	_quit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_flat_button_styles(_quit_button)
	_quit_button.pressed.connect(_on_quit_pressed)
	root.add_child(_quit_button)

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.title = I18n.tr_key("ui.game.quit")
	_confirm_dialog.dialog_text = I18n.tr_key("ui.game.quit_confirm")
	_confirm_dialog.ok_button_text = I18n.tr_key("ui.common.yes")
	_confirm_dialog.cancel_button_text = I18n.tr_key("ui.common.no")
	_confirm_dialog.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	add_child(_confirm_dialog)
	_confirm_dialog.confirmed.connect(_on_quit_confirmed)


func _apply_flat_button_styles(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty.duplicate())
	button.add_theme_stylebox_override("pressed", empty.duplicate())
	button.add_theme_stylebox_override("disabled", empty.duplicate())
	button.add_theme_stylebox_override("focus", empty.duplicate())
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.modulate = Color(1.08, 1.04, 1.0)
	)
	button.mouse_exited.connect(func() -> void:
		button.modulate = Color.WHITE
	)


func _on_quit_pressed() -> void:
	if is_instance_valid(_confirm_dialog):
		_confirm_dialog.popup_centered()


func _on_quit_confirmed() -> void:
	quit_confirmed.emit()
