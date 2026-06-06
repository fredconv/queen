extends Control

## Contrôleur principal Phase A : assembleur bridge + HUD + main (PR2).
## Shop, RoundEnd, Table et GameChrome sont dans godot/scripts/ui/.

const COLOR_CHELEM_ALERT := Color("#E85D5D")
const COLOR_EVENT_PROMINENT := Color("#E8C97A")
const DEBUG_STARTING_GOLD := 15
const MAX_LOG_LINES := 120
# Rythme d'affichage : pause entre deux cartes posées pour les voir arriver une à une.
const PACE_BETWEEN_CARDS_SEC := 0.5
# Petite respiration après l'annonce d'un nouveau pli avant la première carte.
const PACE_AFTER_TRICK_STARTED_SEC := 0.3
const HUD_TITLE_FONT_SIZE := 18
const HUD_STATUS_MAX_WIDTH := 184
const HAND_SCROLL_MIN_HEIGHT := 128.0
# Colonne droite = largeur d'une carte de siège ; la table prend tout le reste.
const RIGHT_PANEL_WIDTH := 120.0
const TRICK_PANEL_MIN_WIDTH := 560.0
# Survol carte main : la carte monte légèrement puis revient (la case container ne bouge pas).
const CARD_HOVER_LIFT_PX := 11.0
const CARD_HOVER_TWEEN_SEC := 0.1

const CARD_WIDGET_SCENE := preload("res://scenes/card_widget.tscn")
const RELIC_WIDGET_SCENE := preload("res://scenes/relic_widget.tscn")
const RELIC_FEEDBACK_SCRIPT := preload("res://scripts/relic_feedback.gd")
const GAME_CHROME_SCRIPT := preload("res://scripts/ui/game_chrome.gd")

@onready var _bridge: BridgeClient = $BridgeClient
@onready var _resilience_label: Label = %ResilienceLabel
@onready var _gold_label: Label = %GoldLabel
@onready var _heat_label: Label = %HeatLabel
@onready var _relics_label: Label = %RelicsLabel
@onready var _relics_row: HFlowContainer = %RelicsRow
@onready var _status_label: Label = %StatusLabel
@onready var _event_log: RichTextLabel = %EventLog
@onready var _log_toggle_button: Button = %LogToggleButton
@onready var _log_panel: VBoxContainer = %LogPanel
@onready var _input_prompt: Label = %InputPromptLabel
@onready var _card_choices: HBoxContainer = %CardChoices
@onready var _trick_status_label: Label = %TrickStatusLabel
@onready var _trick_panel: Control = %TrickPanel
@onready var _seat_host_by_position: Dictionary = {
	UiConstants.SEAT_TOP: %SeatTopHost,
	UiConstants.SEAT_LEFT: %SeatLeftHost,
	UiConstants.SEAT_RIGHT: %SeatRightHost,
	UiConstants.SEAT_BOTTOM: %SeatBottomHost,
}
@onready var _event_state_panel: PanelContainer = %EventStatePanel
@onready var _event_art_frame: PanelContainer = %EventArtFrame
@onready var _event_art: TextureRect = %EventArt
@onready var _event_art_placeholder: Label = %EventArtPlaceholderLabel
@onready var _event_title: Label = %EventTitle
@onready var _chelem_alert_label: Label = %ChelemAlertLabel
@onready var _targeting_pressure_label: Label = %TargetingPressureLabel
@onready var _state_heat_label: Label = %StateHeatLabel
@onready var _table_event_label: Label = %TableEventLabel
@onready var _side_portrait_rail: SidePortraitRail = %SidePortraitRail

var _bridge_ready := false
var _auto_connecting := false
var _pending_auto_run := false
var _phase_machine: GamePhaseMachine
var _log_lines: PackedStringArray = []
var _run_status_message := ""
# File d'évènements bridge dépilée au rythme du jeu (voir _run_event_pump).
var _event_queue: Array = []
var _event_pump_active := false
var _fast_forward_until_hand := false
var _relic_tooltip: RelicTooltip
var _relic_feedback  # RelicFeedback (preload explicite : évite l'échec de résolution class_name au 1er scan)
# Grande carte de personnage affichée au survol d'un portrait de siège.
var _opponent_popup: OpponentDetailPopup
# Détails par joueur reçus via HudSnapshot.players_detail (capability "opponent_details"),
# indexés par nom. Vide si bridge ancien (le popup retombe alors sur le minimum dispo).
var _player_detail_by_name: Dictionary = {}
var _log_visible := false
var _game_chrome  # game_chrome.gd (CanvasLayer)
var _shop_overlay: ShopOverlay
var _run_modifier_overlay: RunModifierOverlay
var _round_end_overlay: RoundEndOverlay
var _run_end_overlay: RunEndOverlay
var _table_view: TableView


func _ready() -> void:
	# Taille mini de fenêtre : garantit que toute la colonne droite (adversaires + état)
	# reste visible sans scroll en usage normal. Le ScrollContainer ne sert que de filet.
	var window := get_window()
	if window != null:
		# Plancher relevé : la table (siège haut/bas = portrait + carte 144px) + le HUD/log
		# tiennent sans scroll. Budget vertical mini ≈ 840 px (voir calcul ci-dessous).
		window.min_size = Vector2i(1024, 880)
	_relic_tooltip = RelicTooltip.new()
	add_child(_relic_tooltip)
	_relic_feedback = RELIC_FEEDBACK_SCRIPT.new()
	add_child(_relic_feedback)
	_opponent_popup = OpponentDetailPopup.new()
	add_child(_opponent_popup)
	_game_chrome = GAME_CHROME_SCRIPT.new()
	add_child(_game_chrome)
	_game_chrome.quit_confirmed.connect(_on_quit_confirmed)
	_shop_overlay = ShopOverlay.create()
	add_child(_shop_overlay)
	_shop_overlay.input_action.connect(_on_shop_input_action)
	_shop_overlay.relic_tooltip_show.connect(_show_relic_tooltip)
	_shop_overlay.relic_tooltip_hide.connect(_hide_relic_tooltip)
	_run_modifier_overlay = RunModifierOverlay.new()
	add_child(_run_modifier_overlay)
	_run_modifier_overlay.input_action.connect(_on_run_modifier_input_action)
	_run_modifier_overlay.relic_tooltip_show.connect(_show_relic_tooltip)
	_run_modifier_overlay.relic_tooltip_hide.connect(_hide_relic_tooltip)
	_round_end_overlay = RoundEndOverlay.new()
	_trick_panel.add_child(_round_end_overlay)
	_round_end_overlay.continue_pressed.connect(_on_round_end_continue_pressed)
	_run_end_overlay = RunEndOverlay.new()
	_trick_panel.add_child(_run_end_overlay)
	_run_end_overlay.menu_pressed.connect(_on_run_end_menu_pressed)
	_run_end_overlay.new_run_pressed.connect(_on_run_end_new_run_pressed)
	_table_view = TableView.new()
	add_child(_table_view)
	_table_view.setup(
		_seat_host_by_position,
		_trick_status_label,
		_opponent_popup,
		_player_detail_by_name
	)
	if _side_portrait_rail != null:
		_side_portrait_rail.setup(
			_opponent_popup,
			_table_view.get_popup_detail_for
		)
	_apply_theme()
	_phase_machine = GamePhaseMachine.new()
	_phase_machine.phase_changed.connect(_on_phase_changed)
	_phase_machine.shop_continue_ready_changed.connect(_on_shop_continue_ready_changed)
	_clear_input_ui()
	_table_view.clear_trick_display()
	_reset_event_state_panel()
	Butler.setup_bridge_client(_bridge)
	Butler.event_received.connect(_on_bridge_line)
	Butler.bridge_connected.connect(_on_bridge_connected)
	Butler.connection_failed.connect(_on_bridge_connection_failed)
	Butler.bridge_disconnected.connect(_on_bridge_disconnected)
	Butler.bridge_ready.connect(_on_butler_bridge_ready)
	_pending_auto_run = GameFlow.consume_auto_start_run()
	if _pending_auto_run:
		_set_status("Préparation de la run…")
	else:
		_set_status("Connexion au bridge…")
	_phase_machine.notify_boot_finished()
	if _log_toggle_button != null:
		_log_toggle_button.pressed.connect(_on_log_toggle_pressed)
	_set_log_visible(false)
	_begin_session_bootstrap()


func _apply_theme() -> void:
	var hud_title: Label = %HudTitle
	if hud_title != null:
		hud_title.add_theme_color_override("font_color", UiConstants.color_text())
		hud_title.add_theme_font_size_override("font_size", HUD_TITLE_FONT_SIZE)
		hud_title.autowrap_mode = TextServer.AUTOWRAP_OFF
		hud_title.clip_text = true
		hud_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	for label: Label in [
		_resilience_label,
		_gold_label,
		_heat_label,
		_relics_label,
		_trick_status_label,
	]:
		if label != null:
			label.add_theme_color_override("font_color", UiConstants.color_text())
			label.clip_contents = false

	if _input_prompt != null:
		_input_prompt.add_theme_color_override("font_color", UiConstants.color_text_on_background())
		_input_prompt.clip_contents = false

	if _status_label != null:
		_status_label.add_theme_color_override("font_color", UiConstants.color_text())
		_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status_label.custom_minimum_size.x = HUD_STATUS_MAX_WIDTH
		_status_label.clip_contents = false

	if _relics_label != null:
		_relics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_relics_label.custom_minimum_size.x = HUD_STATUS_MAX_WIDTH

	if _trick_status_label != null:
		_trick_status_label.add_theme_font_size_override("font_size", 13)
		# Au centre de la table, entre les sièges : on tronque plutôt que déborder sur eux.
		_trick_status_label.clip_text = true
		_trick_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	if _event_log != null:
		_event_log.add_theme_color_override("default_color", UiConstants.color_text())
		_event_log.add_theme_color_override("font_selected_color", UiConstants.color_text())

	if _log_toggle_button != null:
		SpriteUI.apply_button_styles(_log_toggle_button)

	GameTableThemeBinder.apply(self)
	TablePlayAreaLayout.install(self)
	if _side_portrait_rail != null:
		_side_portrait_rail.refresh_portraits()
	_apply_table_row_layout()

	if _card_choices != null:
		_card_choices.add_theme_constant_override("separation", 8)
		_card_choices.alignment = BoxContainer.ALIGNMENT_END
	var hand_scroll := _card_choices.get_parent() if _card_choices != null else null
	if hand_scroll is ScrollContainer:
		(hand_scroll as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		(hand_scroll as ScrollContainer).vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		hand_scroll.custom_minimum_size.y = HAND_SCROLL_MIN_HEIGHT

	for panel: PanelContainer in [_event_state_panel, _event_art_frame]:
		if panel != null:
			panel.add_theme_stylebox_override("panel", UiConstants.make_placeholder_style())

	for label: Label in [
		%EventTitle,
		_event_art_placeholder,
		_chelem_alert_label,
		_targeting_pressure_label,
		_state_heat_label,
		_table_event_label,
	]:
		if label != null:
			label.add_theme_color_override("font_color", UiConstants.color_text())

	# La hauteur de la zone art est gouvernée par EventArtFrame (min 56) ; on n'impose
	# pas de min plus grand ici pour ne pas regonfler la colonne droite.
	if _event_art != null:
		_event_art.custom_minimum_size = Vector2(0, 0)

	for narrow_label: Label in [
		_chelem_alert_label,
		_targeting_pressure_label,
		_state_heat_label,
		_table_event_label,
	]:
		if narrow_label != null:
			narrow_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			narrow_label.clip_text = false


func _apply_table_row_layout() -> void:
	# Renforce la scène : colonne événements fixe (~1 carte), table en expand.
	var root_hbox := get_node_or_null("MarginContainer/RootHBox") as HBoxContainer
	if root_hbox != null:
		root_hbox.add_theme_constant_override("separation", 8)
	var table_row := get_node_or_null("MarginContainer/RootHBox/MainVBox/TableRow") as HBoxContainer
	if table_row != null:
		table_row.add_theme_constant_override("separation", 8)
	var trick_panel := get_node_or_null(
		"MarginContainer/RootHBox/MainVBox/TableRow/TrickPanel"
	) as Control
	if trick_panel != null:
		trick_panel.custom_minimum_size.x = TRICK_PANEL_MIN_WIDTH
		trick_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trick_panel.clip_contents = false
	var seat_clip := get_node_or_null(
		"MarginContainer/RootHBox/MainVBox/TableRow/TrickPanel/TrickMargin/SeatClip"
	) as Control
	if seat_clip != null:
		seat_clip.clip_contents = false
	var right_panel := get_node_or_null(
		"MarginContainer/RootHBox/MainVBox/TableRow/RightPanel"
	) as Control
	if right_panel != null:
		right_panel.custom_minimum_size.x = RIGHT_PANEL_WIDTH
		right_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if _event_state_panel != null:
		_event_state_panel.custom_minimum_size.x = RIGHT_PANEL_WIDTH
		_event_state_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if _log_toggle_button != null:
		_log_toggle_button.custom_minimum_size = Vector2(40, 24)
	call_deferred("_refresh_table_play_area")


func _refresh_table_play_area() -> void:
	TablePlayAreaLayout.refresh(self)


func _on_quit_confirmed() -> void:
	if Butler.is_bridge_connected():
		Butler.request_quit()
	_phase_machine.notify_quit_from_ui()
	_set_input_locked(false)
	_clear_input_ui()
	_table_view.clear_trick_display()
	_table_view.reset_seats()
	_reset_event_state_panel()
	GameFlow.return_to_main_menu()


func _on_shop_input_action(action: Dictionary) -> void:
	if not _send_input_action(action):
		_set_input_locked(false)


func _on_run_modifier_input_action(action: Dictionary) -> void:
	if not _send_input_action(action):
		_set_input_locked(false)


func _begin_session_bootstrap() -> void:
	if _pending_auto_run or Butler.AUTO_START_BRIDGE:
		await _connect_bridge_async()
	if _pending_auto_run:
		await _wait_for_bridge_ready()
		if _bridge_ready:
			_start_new_run()
		else:
			_set_status("Impossible de démarrer la run — bridge indisponible.")
		_pending_auto_run = false


func _connect_bridge_async() -> void:
	if _auto_connecting or Butler.is_bridge_connected():
		return
	_auto_connecting = true
	_phase_machine.notify_connecting()
	if _pending_auto_run:
		_set_status("Préparation de la run…")
	else:
		_set_status("Bridge en cours de démarrage…")
	await Butler.launch_bridge_and_connect()
	_auto_connecting = false
	if not Butler.is_bridge_connected() and _pending_auto_run:
		_set_status("Connexion au bridge impossible.")


func _wait_for_bridge_ready() -> void:
	var deadline_ms := Time.get_ticks_msec() + 8000
	while not _bridge_ready and Time.get_ticks_msec() < deadline_ms:
		if not Butler.is_bridge_connected():
			return
		await get_tree().process_frame


func _start_new_run() -> void:
	if not _bridge_ready:
		return
	_event_queue.clear()
	_fast_forward_until_hand = true
	_phase_machine.notify_run_started_from_ui()
	_clear_input_ui()
	_set_status("Lancement de la run…")
	Butler.request_start_run(DEBUG_STARTING_GOLD)


func _on_bridge_connected() -> void:
	if _pending_auto_run:
		_set_status("Connecté. Préparation de la run…")
	else:
		_set_status("Connecté. En attente de BridgeReady…")
	_warn_if_bridge_ready_missing()


func _on_butler_bridge_ready(_version: int) -> void:
	if not _bridge_ready:
		_bridge_ready = true
		_phase_machine.notify_bridge_ready()


func _warn_if_bridge_ready_missing() -> void:
	await get_tree().create_timer(3.0).timeout
	if _bridge_ready or not Butler.is_bridge_connected():
		return
	_set_status(
		"Pas de BridgeReady — ferme les terminaux bridge Python, puis relance depuis le menu."
	)


func _on_bridge_connection_failed(reason: String) -> void:
	_bridge_ready = false
	_pending_auto_run = false
	_phase_machine.notify_bridge_disconnected()
	_set_status(reason)


func _on_bridge_disconnected(reason: String = "Connexion perdue.") -> void:
	_bridge_ready = false
	_pending_auto_run = false
	_fast_forward_until_hand = false
	_phase_machine.notify_bridge_disconnected()
	_event_queue.clear()
	_set_input_locked(false)
	_set_status("Bridge déconnecté — %s Retourne au menu pour relancer." % reason)
	_clear_input_ui()
	_table_view.clear_trick_display()
	_table_view.reset_seats()
	_reset_event_state_panel()


func _on_bridge_line(payload: Dictionary) -> void:
	# On n'affiche pas tout dans la même frame : on empile et on dépile au rythme du jeu.
	_event_queue.append(payload)
	_start_event_pump()


func _start_event_pump() -> void:
	if _event_pump_active:
		return
	_event_pump_active = true
	_run_event_pump()


func _run_event_pump() -> void:
	while not _event_queue.is_empty():
		var payload: Dictionary = _event_queue.pop_front()
		_handle_bridge_event(payload)
		var delay := _pace_delay_for(payload)
		if delay > 0.0:
			await get_tree().create_timer(delay).timeout
	_event_pump_active = false


func _pace_delay_for(payload: Dictionary) -> float:
	if _fast_forward_until_hand:
		return 0.0
	# Seuls les évènements d'affichage du pli sont temporisés.
	# Les invites (InputRequired) et autres évènements passent sans délai ajouté :
	# comme ils arrivent APRÈS les cartes dans le flux, l'ordre reste correct et
	# l'envoi d'action n'est jamais bloqué par cette file.
	match str(payload.get("type", "")):
		"CardPlayed":
			return PACE_BETWEEN_CARDS_SEC
		"TrickStarted":
			return PACE_AFTER_TRICK_STARTED_SEC
		"TrickResolved":
			# Maintient le pli complet + gagnant à l'écran avant que le pli suivant ne l'efface.
			return UiConstants.TRICK_WINNER_HIGHLIGHT_SEC
		_:
			return 0.0


func _handle_bridge_event(payload: Dictionary) -> void:
	var event_type: String = str(payload.get("type", ""))
	match event_type:
		"BridgeReady":
			var bridge_version := int(payload.get("version", 0))
			var capabilities: Variant = payload.get("capabilities", [])
			var trick_table_ok := _capabilities_has_trick_table(capabilities)
			if bridge_version < 2 or not trick_table_ok:
				_bridge_ready = false
				_set_status(
					"Bridge obsolete (v%s) — ferme tous les terminaux bridge, relance launch_bridge.bat, reconnecte."
					% str(payload.get("version", "?"))
				)
				_append_log(
					"[AVERT] Bridge sans evenements de pli (trick_table). Relance obligatoire apres mise a jour du code Python."
				)
			else:
				_bridge_ready = true
				_phase_machine.notify_bridge_ready()
				_set_status("Bridge pret (v%s)." % str(payload.get("version", "?")))
		"HudSnapshot":
			_update_hud(payload)
			_update_event_state_from_snapshot(payload)
			_capture_players_detail(payload)
		"ScoreboardUpdated":
			_table_view.update_scoreboard(payload)
		"ChelemAlertRaised":
			_on_chelem_alert_raised(payload)
		"TableEventTriggered":
			_on_table_event_triggered(payload)
		"RoundStarted":
			_phase_machine.handle_bridge_event(event_type, payload)
			_update_hud_from_round(payload)
			AudioManager.play_card_deal_multiple()
		"InputRequired":
			_handle_input_required(payload)
		"BridgeError":
			_append_log("[ERREUR] %s" % str(payload.get("message", "?")))
			_set_input_locked(false)
			if not InputBlockedPhase.is_blocking():
				_set_status(str(payload.get("message", "Erreur bridge.")))
		"BridgeQuit":
			_phase_machine.handle_bridge_event(event_type, payload)
			_bridge_ready = false
			_set_status(str(payload.get("message", "Bridge terminé.")))
			_clear_input_ui()
			Butler.request_notify_server_closed()
		"RunSessionEnded":
			_fast_forward_until_hand = false
			_record_knowledge_from_run()
			_phase_machine.handle_bridge_event(event_type, payload)
			if _phase_machine.should_show_run_end():
				_apply_run_end_phase_ui()
			_append_log(
				"Run terminé — manches: %s, or: %s, raison: %s"
				% [
					str(payload.get("rounds_survived", "?")),
					str(payload.get("total_gold", "?")),
					str(payload.get("end_reason", "?")),
				]
			)
			_set_status("Run terminé.")
			_clear_input_ui()
			_table_view.clear_trick_display()
			_table_view.reset_seats()
			_reset_event_state_panel()
		"TrickStarted":
			_table_view.on_trick_started(payload)
		"CardPlayed":
			_table_view.on_card_played(payload)
			if not _fast_forward_until_hand:
				AudioManager.play_card_play()
		"TrickResolved":
			_table_view.on_trick_resolved(payload)
			_append_log(_format_game_event(payload))
		"ShopPhaseStarted":
			_append_log(_format_game_event(payload))
		"ShopRejected":
			_on_shop_rejected(payload)
		"ShopChoiceMade":
			_on_shop_choice_made(payload)
		"RunModifierPhaseStarted":
			_append_log(_format_game_event(payload))
		"RunModifierChoiceMade":
			_on_run_modifier_choice_made(payload)
		"BloodPactTriggered":
			_on_blood_pact_triggered(payload)
		"RoundGoldAwarded":
			_on_round_gold_awarded(payload)
		"RelicEffectTriggered":
			_on_relic_effect_triggered(payload)
		"AugmentEffectTriggered":
			_on_augment_effect_triggered(payload)
		"RoundEnded":
			_on_round_ended(payload)
		"RunStarting":
			_phase_machine.handle_bridge_event(event_type, payload)
			_append_log(_format_game_event(payload))


func _update_hud(snapshot: Dictionary) -> void:
	_resilience_label.text = "Résilience: %s / %s" % [
		str(snapshot.get("resilience", "?")),
		str(snapshot.get("resilience_limit", "?")),
	]
	_gold_label.text = "Or: %s" % str(snapshot.get("gold", "?"))
	_heat_label.text = "Heat: %s" % str(snapshot.get("heat", "?"))

	# "relic_details" (nom + description) prime sur "relics" (noms seuls, rétrocompat).
	var relics_data: Variant = snapshot.get("relic_details", null)
	if typeof(relics_data) != TYPE_ARRAY:
		relics_data = snapshot.get("relics", [])
	_update_relics(relics_data)

	var extras: PackedStringArray = []
	if bool(snapshot.get("queen_marked", false)):
		extras.append("Queen marquée")
	if int(snapshot.get("targeting_pressure", 0)) > 0:
		extras.append("Pression ciblage: %s" % str(snapshot.get("targeting_pressure")))
	if bool(snapshot.get("chelem_alert_active", false)):
		extras.append("Chelem Alert")
	if int(snapshot.get("round_heat_bonus", 0)) > 0:
		extras.append("Heat bonus manche: +%s" % str(snapshot.get("round_heat_bonus")))
	var augment_count := int(snapshot.get("augment_count", 0))
	if augment_count > 0:
		extras.append("Augments: %s" % str(augment_count))

	if not extras.is_empty():
		_set_status(", ".join(extras))
	elif not _run_status_message.is_empty():
		_set_status(_run_status_message)


func _update_event_state_from_snapshot(snapshot: Dictionary) -> void:
	# Panneau "Événement / État" : duplique les indicateurs clés du HUD gauche
	# (Heat, pression de ciblage, Chelem Alert) sans casser le HUD existant.
	_state_heat_label.text = "Heat: %s" % str(snapshot.get("heat", "?"))

	var pressure := int(snapshot.get("targeting_pressure", 0))
	if pressure > 0:
		_targeting_pressure_label.text = "Ciblage: %s" % str(pressure)
	else:
		_targeting_pressure_label.text = ""

	var chelem_active := bool(snapshot.get("chelem_alert_active", false))
	if chelem_active:
		_chelem_alert_label.text = "Chelem!"
	else:
		_chelem_alert_label.text = ""
	_refresh_event_panel_prominence()


func _capture_players_detail(snapshot: Dictionary) -> void:
	# Champ additif "players_detail" (capability "opponent_details") : on l'indexe par nom
	# pour alimenter le popup au survol. Absent (bridge ancien) => on garde l'ancienne table.
	var players_detail: Variant = snapshot.get("players_detail", null)
	if typeof(players_detail) != TYPE_ARRAY:
		return
	var by_name := {}
	for entry in players_detail:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var player_name := str((entry as Dictionary).get("name", ""))
		if player_name.is_empty():
			continue
		by_name[player_name] = entry
	if not by_name.is_empty():
		_player_detail_by_name = by_name


func _record_knowledge_from_run() -> void:
	var opponent_ids: Array[String] = []
	for player_name in _player_detail_by_name:
		var opponent := ContentRegistry.get_opponent_by_player_name(str(player_name))
		if opponent != null and not opponent.id.is_empty():
			opponent_ids.append(opponent.id)
	if opponent_ids.is_empty():
		return
	KnowledgeStore.record_run_opponents(opponent_ids)


func _on_chelem_alert_raised(payload: Dictionary) -> void:
	_chelem_alert_label.text = "Chelem!"
	var message := str(payload.get("message", "")).strip_edges()
	if not message.is_empty():
		_table_event_label.text = message
	_refresh_event_panel_prominence()


func _on_table_event_triggered(payload: Dictionary) -> void:
	var title := str(payload.get("title", "")).strip_edges()
	var art_key := str(payload.get("art_key", "")).strip_edges()
	var legacy_id := str(payload.get("event_id", "")).strip_edges()
	var content_id := str(payload.get("content_id", "")).strip_edges()

	if title.is_empty() and ModifierRegistry != null:
		var event_data: EventData = null
		if not content_id.is_empty():
			event_data = ModifierRegistry.get_event_by_id(content_id)
		if event_data == null and not legacy_id.is_empty():
			event_data = ModifierRegistry.get_event_by_legacy_id(legacy_id)
		if event_data != null:
			title = event_data.get_display_name()
			if art_key.is_empty():
				art_key = event_data.art_key

	if _event_title != null:
		_event_title.text = title
		_event_title.visible = not title.is_empty()

	var art_tex: Texture2D = null
	if not art_key.is_empty():
		art_tex = ThemeRegistry.resolve_event_art(art_key)
	if _event_art != null:
		_event_art.texture = art_tex

	var message := str(payload.get("message", "")).strip_edges()
	var target := str(payload.get("target_player", "")).strip_edges()
	if message.is_empty():
		message = title if not title.is_empty() else legacy_id
	if not target.is_empty():
		_table_event_label.text = "%s — %s" % [target, message]
	else:
		_table_event_label.text = message
	_refresh_event_panel_prominence()


func _refresh_event_panel_prominence() -> void:
	var chelem_text := "" if _chelem_alert_label == null else _chelem_alert_label.text.strip_edges()
	var chelem_active := not chelem_text.is_empty()
	var pressure_text := (
		"" if _targeting_pressure_label == null else _targeting_pressure_label.text.strip_edges()
	)
	var pressure_active := not pressure_text.is_empty()
	var table_text := "" if _table_event_label == null else _table_event_label.text.strip_edges()
	var has_table_event := not table_text.is_empty()

	if _chelem_alert_label != null:
		_chelem_alert_label.visible = chelem_active
		if chelem_active:
			_chelem_alert_label.add_theme_color_override("font_color", COLOR_CHELEM_ALERT)
			_chelem_alert_label.add_theme_font_size_override("font_size", 13)
	if _targeting_pressure_label != null:
		_targeting_pressure_label.visible = pressure_active
		if pressure_active:
			_targeting_pressure_label.add_theme_color_override("font_color", COLOR_EVENT_PROMINENT)
			_targeting_pressure_label.add_theme_font_size_override("font_size", 11)
	if _table_event_label != null:
		_table_event_label.visible = has_table_event
		if has_table_event:
			_table_event_label.add_theme_color_override("font_color", COLOR_EVENT_PROMINENT)
			_table_event_label.add_theme_font_size_override("font_size", 11)
	if _event_art_placeholder != null:
		var has_art := _event_art != null and _event_art.texture != null
		_event_art_placeholder.visible = not chelem_active and not has_table_event and not has_art


func _reset_event_state_panel() -> void:
	_chelem_alert_label.text = ""
	_chelem_alert_label.visible = false
	_targeting_pressure_label.text = ""
	_targeting_pressure_label.visible = false
	_state_heat_label.text = "Heat: —"
	if _event_title != null:
		_event_title.text = ""
		_event_title.visible = false
	_table_event_label.text = ""
	_table_event_label.visible = false
	if _event_art != null:
		_event_art.texture = null
	_refresh_event_panel_prominence()


func _handle_input_required(payload: Dictionary) -> void:
	var input_type: String = str(payload.get("input", ""))
	_set_input_locked(false)

	if input_type == "play_card":
		_fast_forward_until_hand = false
		_clear_play_input_ui()
		_table_view.set_turn_player(UiConstants.RUN_PLAYER_NAME)
		_input_prompt.text = "Choisis une carte à jouer :"
		var legal_cards: Array = payload.get("legal_cards", [])
		# Map carte (label) -> index attendu par le bridge (position 1-based dans la liste légale).
		# legal_indices n'est qu'une suite [1..N] positionnelle, donc on mappe par label
		# (les cartes d'une main sont uniques).
		var legal_index_by_label := {}
		for legal_data in legal_cards:
			if typeof(legal_data) != TYPE_DICTIONARY:
				continue
			legal_index_by_label[str(legal_data.get("label", ""))] = int(legal_data.get("index", 0))

		# On affiche TOUTE la main ; repli sur les cartes légales si la main complète manque.
		var hand: Array = payload.get("hand", [])
		var cards_to_show: Array = hand if not hand.is_empty() else legal_cards
		for card_data in cards_to_show:
			if typeof(card_data) != TYPE_DICTIONARY:
				continue
			var label := str(card_data.get("label", "?"))
			var hidden := bool(card_data.get("hidden", false))
			var is_legal := legal_index_by_label.has(label)
			if is_legal:
				var play_index := int(legal_index_by_label[label])
				_card_choices.add_child(_make_card_choice_button(label, hidden, true, func(slot: Control) -> void:
					if _send_play_card(play_index):
						_table_view.place_seat_card(UiConstants.RUN_PLAYER_NAME, label)
						# Seule la carte jouée quitte la main (face visible comme face cachée) ;
						# les autres restent affichées jusqu'au prochain InputRequired.
						call_deferred("_remove_card_choice", slot)
				))
			else:
				# Carte illégale : visible mais grisée et non cliquable.
				_card_choices.add_child(_make_card_choice_button(label, hidden, false, Callable()))
		return

	if input_type == "shop":
		# Ne pas appeler _clear_input_ui() : la machine de phases garde round-end visible.
		_input_prompt.text = ""
		_hide_relic_tooltip()
		_clear_card_choices()
		_phase_machine.handle_bridge_event("InputRequired", payload)
		if _phase_machine.should_show_round_end():
			_apply_round_end_phase_ui()
		return

	if input_type == "run_modifier":
		_input_prompt.text = ""
		_hide_relic_tooltip()
		_clear_card_choices()
		_phase_machine.handle_bridge_event("InputRequired", payload)
		if _phase_machine.get_phase() == GamePhaseMachine.Phase.SHOP:
			_shop_overlay.hide_shop()
			_phase_machine.notify_shop_closed()
		return

	_clear_play_input_ui()
	_input_prompt.text = "Entrée requise: %s" % input_type


func _send_input_action(action: Dictionary) -> bool:
	if InputBlockedPhase.is_blocking() or not Butler.is_bridge_connected():
		return false
	if not _phase_machine.is_action_allowed(str(action.get("type", ""))):
		return false
	_set_input_locked(true)
	var ok := false
	match str(action.get("type", "")):
		"play_card":
			ok = Butler.request_play_card(int(action.get("index", -1)))
		"choose_shop_option":
			ok = Butler.request_shop_choice(int(action.get("option", -1)))
		"skip_shop":
			ok = Butler.request_skip_shop()
		"choose_run_modifier_option":
			ok = Butler.request_run_modifier_choice(int(action.get("option", -1)))
		"skip_run_modifier":
			ok = Butler.request_skip_run_modifier()
		_:
			push_warning("Action bridge inconnue: %s" % str(action.get("type", "?")))
	if not ok:
		_set_input_locked(false)
	return ok


func _send_play_card(play_index: int) -> bool:
	return _send_input_action({"type": "play_card", "index": play_index})


func _capabilities_has_trick_table(capabilities: Variant) -> bool:
	if typeof(capabilities) != TYPE_ARRAY:
		return false
	for entry in capabilities:
		if str(entry) == "trick_table":
			return true
	return false


func _set_input_locked(locked: bool) -> void:
	_phase_machine.set_input_blocked(locked)
	_set_buttons_disabled_recursive(_card_choices, locked)
	if _shop_overlay != null:
		_shop_overlay.set_strip_locked(locked)
	if _run_modifier_overlay != null:
		_run_modifier_overlay.set_strip_locked(locked)


func _set_buttons_disabled_recursive(node: Node, locked: bool) -> void:
	for child in node.get_children():
		if child is Button:
			# Les cartes illégales restent toujours désactivées, même quand on déverrouille.
			if not locked and bool((child as Button).get_meta("not_playable", false)):
				(child as Button).disabled = true
			else:
				(child as Button).disabled = locked
		elif child is Container:
			_set_buttons_disabled_recursive(child, locked)


func _make_card_choice_button(card_label: String, hidden: bool, playable: bool, callback: Callable) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CardWidget.CARD_SIZE_HAND
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if playable else Control.CURSOR_ARROW
	var empty_style := SpriteUI.make_transparent_button_style()
	button.add_theme_stylebox_override("normal", empty_style)
	button.add_theme_stylebox_override("hover", empty_style.duplicate())
	button.add_theme_stylebox_override("pressed", empty_style.duplicate())
	button.add_theme_stylebox_override("disabled", empty_style.duplicate())
	button.add_theme_stylebox_override("focus", empty_style.duplicate())
	var card := CARD_WIDGET_SCENE.instantiate() as CardWidget
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(card)
	card.configure_for_anchor_parent()
	card.set_display_size(CardWidget.CARD_SIZE_HAND)
	card.setup(card_label)
	card.set_hidden(hidden)
	card.set_playable(playable)
	if playable:
		button.pressed.connect(func() -> void:
			callback.call(button)
		)
		button.mouse_entered.connect(func() -> void:
			if not button.disabled:
				_set_card_lift(card, true)
				card.set_hover_border(true)
		)
		button.mouse_exited.connect(func() -> void:
			_set_card_lift(card, false)
			card.set_hover_border(false)
		)
	else:
		# Carte illégale : grisée, non cliquable, pas de survol. Reste désactivée même
		# après un déverrouillage d'input (voir _set_buttons_disabled_recursive).
		button.disabled = true
		button.set_meta("not_playable", true)
	return button


func _set_card_lift(card: Control, lifted: bool) -> void:
	if not is_instance_valid(card):
		return
	if card.has_meta("lift_tween"):
		var previous: Variant = card.get_meta("lift_tween")
		if previous is Tween and (previous as Tween).is_valid():
			(previous as Tween).kill()
	var target_y := -CARD_HOVER_LIFT_PX if lifted else 0.0
	var tween := card.create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "position:y", target_y, CARD_HOVER_TWEEN_SEC)
	card.set_meta("lift_tween", tween)


func _show_relic_tooltip(relic_name: String, description: String) -> void:
	if is_instance_valid(_relic_tooltip):
		_relic_tooltip.show_tooltip(relic_name, description)


func _hide_relic_tooltip() -> void:
	if is_instance_valid(_relic_tooltip):
		_relic_tooltip.hide_tooltip()


func _clear_play_input_ui() -> void:
	_input_prompt.text = ""
	_hide_relic_tooltip()
	_clear_card_choices()
	if _phase_machine == null or not _phase_machine.should_show_shop():
		_shop_overlay.hide_shop()


func _clear_input_ui() -> void:
	if _phase_machine == null:
		_shop_overlay.hide_shop()
		_round_end_overlay.hide_overlay()
		_run_end_overlay.hide_overlay()
		return
	_clear_play_input_ui()
	if not _phase_machine.should_show_round_end():
		_round_end_overlay.hide_overlay()
	if not _phase_machine.should_show_shop():
		_shop_overlay.hide_shop()
	if not _phase_machine.should_show_run_end():
		_run_end_overlay.hide_overlay()
	if (
		not _phase_machine.should_show_round_end()
		and not _phase_machine.should_show_shop()
	):
		_phase_machine.clear_shop_buffer()


func _remove_card_choice(slot: Control) -> void:
	# Retire UNE seule carte de la main (celle qu'on vient de jouer) sans toucher aux autres.
	if not is_instance_valid(slot):
		return
	if is_instance_valid(_card_choices) and slot.get_parent() == _card_choices:
		_card_choices.remove_child(slot)
	slot.queue_free()


func _clear_card_choices() -> void:
	# Détache immédiatement (plus de carte fantôme à l'écran) puis libère la mémoire.
	# Vaut pour toutes les cartes, face visible comme face cachée.
	if not is_instance_valid(_card_choices):
		return
	for child in _card_choices.get_children():
		_card_choices.remove_child(child)
		child.queue_free()


func _apply_gold_total(total_gold: Variant) -> void:
	if total_gold == null:
		return
	_gold_label.text = "Or: %s" % str(total_gold)
	if _shop_overlay != null:
		_shop_overlay.update_gold(int(total_gold))


func _on_blood_pact_triggered(payload: Dictionary) -> void:
	var gold_gained := int(payload.get("gold_gained", 0))
	var penalty_points := int(payload.get("penalty_points", 0))
	_apply_gold_total(payload.get("total_gold"))
	var message := "+%d Or (%d pénalités)" % [gold_gained, penalty_points]
	if is_instance_valid(_relic_feedback):
		_relic_feedback.show_relic_effect("Blood Pact", message, gold_gained)


func _on_round_gold_awarded(payload: Dictionary) -> void:
	var amount := int(payload.get("amount", 0))
	_apply_gold_total(payload.get("total_gold"))
	if amount > 0 and is_instance_valid(_relic_feedback):
		_relic_feedback.show_message("+%d Or (fin de manche)" % amount)


func _on_relic_effect_triggered(payload: Dictionary) -> void:
	var relic_name := str(payload.get("relic_name", ""))
	var message := str(payload.get("message", ""))
	var gold_gained := int(payload.get("gold_gained", 0))
	_apply_gold_total(payload.get("total_gold"))
	if is_instance_valid(_relic_feedback):
		_relic_feedback.show_relic_effect(relic_name, message, gold_gained)


func _on_shop_rejected(payload: Dictionary) -> void:
	var gold := int(payload.get("gold", _shop_overlay.get_gold()))
	var cost := int(payload.get("cost", _shop_overlay.get_cost()))
	_shop_overlay.update_gold_cost(gold, cost)
	var message := str(payload.get("message", ""))
	if message.is_empty():
		_shop_overlay.show_cannot_afford(gold, cost)
	else:
		_shop_overlay.show_feedback(message)
	_set_input_locked(false)


func _on_augment_effect_triggered(payload: Dictionary) -> void:
	var gold_gained := int(payload.get("gold_gained", 0))
	_apply_gold_total(payload.get("total_gold"))
	var augment_id := str(payload.get("augment_id", ""))
	var display_name := augment_id
	if ModifierRegistry != null:
		var augment := ModifierRegistry.get_augment_by_id(augment_id)
		if augment != null:
			display_name = augment.get_display_name()
	if gold_gained > 0 and is_instance_valid(_relic_feedback):
		_relic_feedback.show_relic_effect(display_name, "+%d Or (augment)" % gold_gained, gold_gained)


func _on_run_modifier_choice_made(payload: Dictionary) -> void:
	var modifier_name := str(payload.get("modifier_name", ""))
	if not modifier_name.is_empty():
		_append_log("Modificateur: %s" % modifier_name)
	else:
		_append_log("Modificateur passé.")
	if _run_modifier_overlay != null:
		_run_modifier_overlay.hide_run_modifier()
	_phase_machine.notify_run_modifier_closed()
	_set_input_locked(false)


func _on_shop_choice_made(payload: Dictionary) -> void:
	var choice := int(payload.get("choice", 0))
	var relic_name: Variant = payload.get("relic_name")
	var augment_name: Variant = payload.get("augment_name")
	var gold_remaining: Variant = payload.get("gold_remaining")
	if gold_remaining != null:
		_gold_label.text = "Or: %s" % str(gold_remaining)
		_shop_overlay.update_gold(int(gold_remaining))

	if choice == 0:
		_shop_overlay.hide_shop()
		_phase_machine.notify_shop_closed()
		_set_input_locked(false)
		return

	if relic_name == null or str(relic_name).is_empty():
		if augment_name == null or str(augment_name).is_empty():
			_shop_overlay.show_cannot_afford(_shop_overlay.get_gold(), _shop_overlay.get_cost())
			_set_input_locked(false)
			return

	_shop_overlay.hide_shop()
	_phase_machine.notify_shop_closed()
	if relic_name != null and not str(relic_name).is_empty():
		AudioManager.play_relic_pick()
	if is_instance_valid(_relic_feedback):
		if relic_name != null and not str(relic_name).is_empty():
			_relic_feedback.show_acquired(str(relic_name))
		elif augment_name != null and not str(augment_name).is_empty():
			_relic_feedback.show_acquired(str(augment_name))
	_set_input_locked(false)


func _on_round_ended(payload: Dictionary) -> void:
	_append_log(_format_game_event(payload))
	_phase_machine.handle_bridge_event("RoundEnded", payload)
	if _phase_machine.should_show_round_end():
		_apply_round_end_phase_ui()


func _on_round_end_continue_pressed() -> void:
	_phase_machine.notify_round_end_continue()


func _on_run_end_menu_pressed() -> void:
	if Butler.is_bridge_connected():
		Butler.request_quit()
	_phase_machine.notify_quit_from_ui()
	_set_input_locked(false)
	_clear_input_ui()
	_table_view.clear_trick_display()
	_table_view.reset_seats()
	_reset_event_state_panel()
	GameFlow.return_to_main_menu()


func _on_run_end_new_run_pressed() -> void:
	if not _bridge_ready or not Butler.is_bridge_connected():
		return
	_run_end_overlay.hide_overlay()
	_start_new_run()


func _apply_round_end_phase_ui() -> void:
	var payload := _phase_machine.get_round_end_payload()
	if payload.is_empty() or str(payload.get("type", "")) != "RoundEnded":
		payload = _table_view.get_last_scoreboard_payload()
	_round_end_overlay.show_overlay(
		payload,
		not _phase_machine.get_pending_shop_payload().is_empty()
	)
	_round_end_overlay.set_continue_enabled(_phase_machine.is_shop_continue_ready())


func _apply_run_end_phase_ui() -> void:
	var payload := _phase_machine.get_run_end_payload()
	if payload.is_empty() or str(payload.get("type", "")) != "RunSessionEnded":
		return
	_run_end_overlay.show_overlay(payload, _bridge_ready and Butler.is_bridge_connected())


func _on_phase_changed(_old_phase: GamePhaseMachine.Phase, new_phase: GamePhaseMachine.Phase) -> void:
	match new_phase:
		GamePhaseMachine.Phase.RUN_PLAYING:
			_round_end_overlay.hide_overlay()
			_run_end_overlay.hide_overlay()
			if not _phase_machine.should_show_shop():
				_shop_overlay.hide_shop()
			if _run_modifier_overlay != null:
				_run_modifier_overlay.hide_run_modifier()
		GamePhaseMachine.Phase.ROUND_END:
			_shop_overlay.hide_shop()
			if _run_modifier_overlay != null:
				_run_modifier_overlay.hide_run_modifier()
			_run_end_overlay.hide_overlay()
			_apply_round_end_phase_ui()
		GamePhaseMachine.Phase.SHOP:
			_round_end_overlay.hide_overlay()
			_run_end_overlay.hide_overlay()
			if _run_modifier_overlay != null:
				_run_modifier_overlay.hide_run_modifier()
			_shop_overlay.show_shop(_phase_machine.get_pending_shop_payload())
		GamePhaseMachine.Phase.RUN_MODIFIER:
			_round_end_overlay.hide_overlay()
			_run_end_overlay.hide_overlay()
			_shop_overlay.hide_shop()
			if _run_modifier_overlay != null:
				_run_modifier_overlay.show_run_modifier(
					_phase_machine.get_pending_run_modifier_payload()
				)
		GamePhaseMachine.Phase.RUN_END:
			_round_end_overlay.hide_overlay()
			_shop_overlay.hide_shop()
			if _run_modifier_overlay != null:
				_run_modifier_overlay.hide_run_modifier()
			_apply_run_end_phase_ui()
		GamePhaseMachine.Phase.CONNECTING:
			_round_end_overlay.hide_overlay()
			_run_end_overlay.hide_overlay()
			_shop_overlay.hide_shop()
			if _run_modifier_overlay != null:
				_run_modifier_overlay.hide_run_modifier()


func _on_shop_continue_ready_changed(ready: bool) -> void:
	if _phase_machine.should_show_round_end():
		_round_end_overlay.set_continue_enabled(ready)


func _update_hud_from_round(payload: Dictionary) -> void:
	_resilience_label.text = "Résilience: %s / %s" % [
		str(payload.get("resilience_total", "?")),
		str(payload.get("resilience_limit", "?")),
	]
	_gold_label.text = "Or: %s" % str(payload.get("gold", "?"))
	_update_relics(payload.get("relic_names", []))


func _update_relics(relics: Variant) -> void:
	# Un seul sprite (relic_widget) réutilisé par relique, avec son nom en surimpression.
	# Chaque entrée peut être un nom (String) ou {name, description} pour le tooltip.
	if not is_instance_valid(_relics_row):
		return
	_hide_relic_tooltip()
	for child in _relics_row.get_children():
		_relics_row.remove_child(child)
		child.queue_free()

	var entries: Array = relics if typeof(relics) == TYPE_ARRAY else []
	if entries.is_empty():
		_relics_label.text = "Reliques: (aucune)"
		_relics_row.hide()
		return

	_relics_label.text = "Reliques:"
	_relics_row.show()
	for entry in entries:
		var relic_name := ""
		var relic_desc := ""
		if typeof(entry) == TYPE_DICTIONARY:
			relic_name = str((entry as Dictionary).get("name", ""))
			relic_desc = str((entry as Dictionary).get("description", ""))
		else:
			relic_name = str(entry)
		var enriched := ContentRegistry.enrich_relic_entry(relic_name, relic_desc)
		relic_name = str(enriched.get("name", relic_name))
		relic_desc = str(enriched.get("description", relic_desc))
		var widget := RELIC_WIDGET_SCENE.instantiate() as RelicWidget
		_relics_row.add_child(widget)
		widget.configure_for_container_parent()
		widget.set_relic_name(relic_name)
		widget.set_description(relic_desc)
		# Survol d'une relique possédée : ré-affiche son effet via le tooltip partagé.
		widget.mouse_entered.connect(func() -> void:
			_show_relic_tooltip(widget.get_relic_name(), widget.get_description())
		)
		widget.mouse_exited.connect(func() -> void:
			_hide_relic_tooltip()
		)


func _on_log_toggle_pressed() -> void:
	_set_log_visible(not _log_visible)


func _set_log_visible(visible: bool) -> void:
	_log_visible = visible
	if _log_panel != null:
		_log_panel.visible = visible
	if _log_toggle_button != null:
		_log_toggle_button.text = "Log ▾" if visible else "Log"
	if visible and _event_log != null:
		_refresh_log_display()


func _refresh_log_display() -> void:
	if _event_log == null:
		return
	_event_log.text = "\n".join(_log_lines)
	_event_log.scroll_to_line(maxi(0, _event_log.get_line_count() - 1))


func _append_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > MAX_LOG_LINES:
		_log_lines = _log_lines.slice(_log_lines.size() - MAX_LOG_LINES)
	if _log_visible:
		_refresh_log_display()


func _format_game_event(payload: Dictionary) -> String:
	var event_type := str(payload.get("type", "Event"))
	match event_type:
		"TrickResolved":
			return "Pli gagné par %s (%s pts)" % [
				str(payload.get("winner_name", "?")),
				str(payload.get("penalty_points", "?")),
			]
		"TableEventTriggered":
			return "[Table] %s" % str(payload.get("message", "?"))
		"ChelemAlertRaised":
			return "[Chelem] %s" % str(payload.get("message", "?"))
		"RoundStarted":
			return "— Manche %s —" % str(payload.get("round_index", "?"))
		"RoundEnded":
			return "Manche finie — or: %s" % str(payload.get("gold", "?"))
		"ShopPhaseStarted":
			return "Boutique (manche %s)" % str(int(payload.get("round_index", 0)))
		"RunModifierPhaseStarted":
			return "Modificateur de run (manche %s)" % str(int(payload.get("round_index", 0)))
		"RunStarting":
			return "Run seed %s" % str(payload.get("seed", "?"))
		_:
			return "%s %s" % [event_type, JSON.stringify(payload)]


func _set_status(message: String) -> void:
	_run_status_message = message
	if _status_label != null:
		_status_label.text = "Statut: %s" % message


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Butler.request_disconnect()
