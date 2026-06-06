extends Control

## Contrôleur écran d'accueil : layout monté depuis ThemeRegistry (PR SNES Theme).

const THEME_GOTHIC := "theme.gothic"
const THEME_SNES := "theme.snes"

@onready var _layout_host: Control = $LayoutHost
@onready var _options_dialog: AcceptDialog = %OptionsDialog

var _layout_instance: Control
var _new_run_button: GothicHomeMenuButton
var _options_button: GothicHomeMenuButton
var _theme_gothic_button: Button
var _theme_snes_button: Button
var _music_volume_slider: HSlider
var _music_volume_value_label: Label
var _music_mute_checkbox: CheckBox


func _ready() -> void:
	_mount_layout()
	_resolve_layout_nodes()
	_apply_theme_visuals()
	_wire_left_nav()
	_setup_options_dialog()
	AudioManager.start_ambient_music()


func _mount_layout() -> void:
	if _layout_host == null:
		return
	for child in _layout_host.get_children():
		child.queue_free()
	var scene_path := ThemeRegistry.get_main_menu_layout_scene()
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("MainMenuController: cannot load layout %s" % scene_path)
		return
	_layout_instance = packed.instantiate() as Control
	if _layout_instance == null:
		return
	_layout_host.add_child(_layout_instance)
	_layout_instance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_register_layout_scene_owner(_layout_instance)


func _register_layout_scene_owner(root: Node) -> void:
	var scene_owner := owner if owner != null else self
	_assign_scene_owner_recursive(root, scene_owner)


func _assign_scene_owner_recursive(node: Node, scene_owner: Node) -> void:
	node.owner = scene_owner
	for child in node.get_children():
		_assign_scene_owner_recursive(child, scene_owner)


func _resolve_layout_nodes() -> void:
	if _layout_instance == null:
		return
	_new_run_button = _find_layout_node("NewRunButton") as GothicHomeMenuButton
	_options_button = _find_layout_node("OptionsButton") as GothicHomeMenuButton
	if _new_run_button == null:
		push_warning("MainMenuController: NewRunButton introuvable — navigation run inactive.")
	if _options_button == null:
		push_warning("MainMenuController: OptionsButton introuvable — options inactive.")


func _find_layout_node(node_name: String) -> Node:
	if _layout_instance == null:
		return null
	return _layout_instance.find_child(node_name, true, false)


func _apply_theme_visuals() -> void:
	_apply_theme_background()
	_apply_title_block()
	_apply_info_panel()


func _apply_theme_background() -> void:
	if _layout_instance == null:
		return
	var active_theme := ThemeRegistry.get_active_theme()
	var color_bg := _layout_instance.get_node_or_null("BackgroundColor") as ColorRect
	if color_bg != null and active_theme != null:
		color_bg.color = active_theme.color_background
	var bg := _layout_instance.get_node_or_null("Background") as TextureRect
	if bg == null:
		return
	var path := ""
	if active_theme != null and not active_theme.main_menu_background.is_empty():
		path = active_theme.main_menu_background
	var tex := ThemeRegistry.resolve_texture(path)
	if tex == null:
		bg.visible = false
		return
	bg.texture = tex
	bg.visible = true
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _apply_title_block() -> void:
	var active_theme := ThemeRegistry.get_active_theme()
	if active_theme == null:
		return
	var title := _find_layout_node("TitleLabel") as Label
	var subtitle := _find_layout_node("SubtitleLabel") as Label
	var tagline := _find_layout_node("TaglineLabel") as Label
	if title != null:
		title.add_theme_color_override("font_color", active_theme.color_title)
	if subtitle != null:
		subtitle.add_theme_color_override("font_color", active_theme.color_subtitle)
	if tagline != null:
		tagline.add_theme_color_override("font_color", active_theme.color_tagline)
	# Le branding est porté par l'illustration de fond (gothique / SNES).
	var title_block := _find_layout_node("TitleBlock") as Control
	if title_block != null:
		title_block.visible = false


func _apply_info_panel() -> void:
	if _layout_instance == null:
		return
	var panel := _layout_instance.get_node_or_null("MarginContainer/MainVBox/BodyRow/InfoPanel") as PanelContainer
	if panel == null:
		return
	var active_theme := ThemeRegistry.get_active_theme()
	if active_theme == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = active_theme.color_panel_bg
	style.border_color = active_theme.color_panel_border
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)


func _wire_left_nav() -> void:
	if _new_run_button != null:
		if not _new_run_button.pressed.is_connected(_on_run_pressed):
			_new_run_button.pressed.connect(_on_run_pressed)
	elif _layout_instance != null:
		var fallback := _layout_instance.get_node_or_null(
			"MarginContainer/MainRow/LeftColumn/NewRunButton"
		) as BaseButton
		if fallback != null and not fallback.pressed.is_connected(_on_run_pressed):
			fallback.pressed.connect(_on_run_pressed)
	if _options_button != null:
		if not _options_button.pressed.is_connected(_on_options_pressed):
			_options_button.pressed.connect(_on_options_pressed)
	elif _layout_instance != null:
		var fallback := _layout_instance.get_node_or_null(
			"MarginContainer/MainRow/LeftColumn/OptionsButton"
		) as BaseButton
		if fallback != null and not fallback.pressed.is_connected(_on_options_pressed):
			fallback.pressed.connect(_on_options_pressed)


func _setup_options_dialog() -> void:
	if not is_instance_valid(_options_dialog):
		return
	_options_dialog.title = I18n.tr_key("ui.main_menu.options")
	_options_dialog.dialog_text = ""
	_options_dialog.ok_button_text = I18n.tr_key("ui.common.ok")
	for child in _options_dialog.get_children():
		if child.name.begins_with("Theme"):
			child.queue_free()
	var root := VBoxContainer.new()
	root.name = "ThemeOptionsRoot"
	root.add_theme_constant_override("separation", 12)
	var audio_label := Label.new()
	audio_label.text = I18n.tr_key("ui.main_menu.music_volume_label")
	root.add_child(audio_label)
	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 8)
	_music_volume_slider = HSlider.new()
	_music_volume_slider.min_value = 0.0
	_music_volume_slider.max_value = 100.0
	_music_volume_slider.step = 1.0
	_music_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_volume_slider.value = AudioManager.get_music_volume_percent()
	_music_volume_slider.value_changed.connect(_on_music_volume_changed)
	volume_row.add_child(_music_volume_slider)
	_music_volume_value_label = Label.new()
	_music_volume_value_label.custom_minimum_size.x = 48
	_music_volume_value_label.text = "%d%%" % AudioManager.get_music_volume_percent()
	volume_row.add_child(_music_volume_value_label)
	root.add_child(volume_row)
	_music_mute_checkbox = CheckBox.new()
	_music_mute_checkbox.text = I18n.tr_key("ui.main_menu.music_mute")
	_music_mute_checkbox.button_pressed = AudioManager.is_music_muted()
	_music_mute_checkbox.toggled.connect(_on_music_mute_toggled)
	root.add_child(_music_mute_checkbox)
	var theme_label := Label.new()
	theme_label.text = I18n.tr_key("ui.main_menu.theme_label")
	root.add_child(theme_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_theme_gothic_button = Button.new()
	_theme_gothic_button.text = I18n.tr_key("ui.main_menu.theme_gothic")
	_theme_gothic_button.pressed.connect(_on_theme_gothic_pressed)
	row.add_child(_theme_gothic_button)
	_theme_snes_button = Button.new()
	_theme_snes_button.text = I18n.tr_key("ui.main_menu.theme_snes")
	_theme_snes_button.pressed.connect(_on_theme_snes_pressed)
	row.add_child(_theme_snes_button)
	root.add_child(row)
	_options_dialog.add_child(root)
	_refresh_theme_selector_buttons()


func _refresh_theme_selector_buttons() -> void:
	var active_id := ThemeRegistry.get_active_theme_id()
	if is_instance_valid(_theme_gothic_button):
		_theme_gothic_button.disabled = active_id == THEME_GOTHIC
	if is_instance_valid(_theme_snes_button):
		_theme_snes_button.disabled = active_id == THEME_SNES


func _switch_theme(theme_id: String) -> void:
	if ThemeRegistry.get_active_theme_id() == theme_id:
		return
	ThemeRegistry.set_active_theme(theme_id)
	ThemeRegistry.persist_active_theme()
	get_tree().reload_current_scene()


func _on_theme_gothic_pressed() -> void:
	_switch_theme(THEME_GOTHIC)


func _on_theme_snes_pressed() -> void:
	_switch_theme(THEME_SNES)


func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_music_volume(value / 100.0)
	if is_instance_valid(_music_volume_value_label):
		_music_volume_value_label.text = "%d%%" % int(round(value))


func _on_music_mute_toggled(pressed: bool) -> void:
	AudioManager.set_music_muted(pressed)
	if is_instance_valid(_music_volume_slider):
		_music_volume_slider.editable = not pressed


func _on_run_pressed() -> void:
	GameFlow.start_new_run()


func _on_options_pressed() -> void:
	if is_instance_valid(_options_dialog):
		_refresh_theme_selector_buttons()
		_refresh_audio_controls()
		_options_dialog.popup_centered()


func _refresh_audio_controls() -> void:
	if is_instance_valid(_music_volume_slider):
		_music_volume_slider.set_value_no_signal(float(AudioManager.get_music_volume_percent()))
		_music_volume_slider.editable = not AudioManager.is_music_muted()
	if is_instance_valid(_music_volume_value_label):
		_music_volume_value_label.text = "%d%%" % AudioManager.get_music_volume_percent()
	if is_instance_valid(_music_mute_checkbox):
		_music_mute_checkbox.set_pressed_no_signal(AudioManager.is_music_muted())
