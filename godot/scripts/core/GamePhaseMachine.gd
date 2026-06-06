extends RefCounted
class_name GamePhaseMachine

## Machine à états pour GameTable — visibilité overlays et transitions bridge (PR4).

enum Phase {
	BOOT,
	CONNECTING,
	RUN_PLAYING,
	ROUND_END,
	SHOP,
	RUN_MODIFIER,
	RUN_END,
}

signal phase_changed(old_phase: Phase, new_phase: Phase)
signal shop_continue_ready_changed(ready: bool)

var _phase: Phase = Phase.BOOT
var _phases: Dictionary = {}
var _pending_shop_payload: Dictionary = {}
var _pending_run_modifier_payload: Dictionary = {}
var _round_end_payload: Dictionary = {}
var _run_end_payload: Dictionary = {}
var _shop_continue_ready := false


func _init() -> void:
	_register_phase(BootPhase.new())
	_register_phase(ConnectingPhase.new())
	_register_phase(RunPlayingPhase.new())
	_register_phase(RoundEndPhase.new())
	_register_phase(ShopPhase.new())
	_register_phase(RunModifierPhase.new())
	_register_phase(RunEndPhase.new())


func _register_phase(phase_handler: BasePhase) -> void:
	_phases[phase_handler.get_id()] = phase_handler


func get_phase() -> Phase:
	return _phase


func get_current_handler() -> BasePhase:
	return _phases.get(_phase, null)


func is_run_active() -> bool:
	return _phase in [Phase.RUN_PLAYING, Phase.ROUND_END, Phase.SHOP, Phase.RUN_MODIFIER]


func is_action_allowed(action_id: String) -> bool:
	if InputBlockedPhase.is_blocking() and action_id in [
		"play_card",
		"choose_shop_option",
		"skip_shop",
		"choose_run_modifier_option",
		"skip_run_modifier",
	]:
		return false
	var handler: BasePhase = get_current_handler()
	if handler == null:
		return false
	return handler.is_action_allowed(action_id)


func get_pending_shop_payload() -> Dictionary:
	return _pending_shop_payload


func get_round_end_payload() -> Dictionary:
	return _round_end_payload


func is_shop_continue_ready() -> bool:
	return _shop_continue_ready


func should_show_round_end() -> bool:
	return _phase == Phase.ROUND_END


func should_show_shop() -> bool:
	return _phase == Phase.SHOP


func should_show_run_modifier() -> bool:
	return _phase == Phase.RUN_MODIFIER


func get_pending_run_modifier_payload() -> Dictionary:
	return _pending_run_modifier_payload


func buffer_run_modifier_payload(payload: Dictionary) -> void:
	_pending_run_modifier_payload = payload.duplicate(true)


func clear_run_modifier_buffer() -> void:
	_pending_run_modifier_payload.clear()


func should_show_run_end() -> bool:
	return _phase == Phase.RUN_END


func get_run_end_payload() -> Dictionary:
	return _run_end_payload


func set_run_end_payload(payload: Dictionary) -> void:
	_run_end_payload = payload.duplicate(true)


func clear_run_end_payload() -> void:
	_run_end_payload.clear()


func buffer_shop_payload(payload: Dictionary) -> void:
	_pending_shop_payload = payload.duplicate(true)


func clear_shop_buffer() -> void:
	_pending_shop_payload.clear()
	_shop_continue_ready = false
	shop_continue_ready_changed.emit(false)


func clear_between_round_buffers() -> void:
	clear_shop_buffer()
	clear_run_modifier_buffer()


func set_round_end_payload(payload: Dictionary) -> void:
	_round_end_payload = payload.duplicate(true)


func clear_round_end_payload() -> void:
	_round_end_payload.clear()


func set_shop_continue_ready(ready: bool) -> void:
	if _shop_continue_ready == ready:
		return
	_shop_continue_ready = ready
	shop_continue_ready_changed.emit(ready)


func set_input_blocked(blocked: bool) -> void:
	InputBlockedPhase.set_blocking(blocked)


func transition_to(phase: Phase, context: Dictionary = {}) -> void:
	if phase == _phase:
		var handler_same: BasePhase = get_current_handler()
		if handler_same != null:
			handler_same.on_enter(self, context)
		return
	var old_phase := _phase
	var old_handler: BasePhase = _phases.get(old_phase, null)
	if old_handler != null:
		old_handler.on_exit(self)
	_phase = phase
	var new_handler: BasePhase = _phases.get(phase, null)
	if new_handler != null:
		new_handler.on_enter(self, context)
	phase_changed.emit(old_phase, phase)


func handle_bridge_event(event_type: String, payload: Dictionary) -> bool:
	var handler: BasePhase = get_current_handler()
	if handler != null and handler.handle_bridge_event(self, event_type, payload):
		return true
	return _handle_global_bridge_event(event_type, payload)


func notify_boot_finished() -> void:
	if _phase == Phase.BOOT:
		transition_to(Phase.CONNECTING)


func notify_connecting() -> void:
	if _phase in [Phase.BOOT, Phase.CONNECTING, Phase.RUN_END]:
		transition_to(Phase.CONNECTING)


func notify_bridge_ready() -> void:
	if _phase in [Phase.BOOT, Phase.CONNECTING]:
		transition_to(Phase.CONNECTING)


func notify_run_starting() -> void:
	clear_between_round_buffers()
	clear_round_end_payload()
	clear_run_end_payload()
	transition_to(Phase.RUN_PLAYING)


func notify_run_started_from_ui() -> void:
	notify_run_starting()


func notify_bridge_disconnected() -> void:
	InputBlockedPhase.reset()
	clear_between_round_buffers()
	clear_round_end_payload()
	clear_run_end_payload()
	transition_to(Phase.CONNECTING)


func notify_bridge_quit() -> void:
	InputBlockedPhase.reset()
	clear_between_round_buffers()
	clear_round_end_payload()
	clear_run_end_payload()
	transition_to(Phase.CONNECTING)


func notify_round_end_continue() -> void:
	if _pending_shop_payload.is_empty():
		return
	transition_to(Phase.SHOP, {"shop_payload": _pending_shop_payload})


func notify_shop_closed() -> void:
	if _phase != Phase.SHOP:
		return
	if not _pending_run_modifier_payload.is_empty():
		transition_to(Phase.RUN_MODIFIER, {"run_modifier_payload": _pending_run_modifier_payload})
	else:
		transition_to(Phase.RUN_PLAYING)


func notify_run_modifier_closed() -> void:
	if _phase != Phase.RUN_MODIFIER:
		return
	transition_to(Phase.RUN_PLAYING)


func notify_quit_from_ui() -> void:
	InputBlockedPhase.reset()
	clear_between_round_buffers()
	clear_round_end_payload()
	clear_run_end_payload()
	transition_to(Phase.CONNECTING)


func _handle_global_bridge_event(event_type: String, payload: Dictionary) -> bool:
	match event_type:
		"RunStarting":
			notify_run_starting()
			return true
		"RunSessionEnded":
			clear_between_round_buffers()
			clear_round_end_payload()
			set_run_end_payload(payload)
			transition_to(Phase.RUN_END)
			return true
		"RoundStarted":
			if _phase in [Phase.ROUND_END, Phase.SHOP, Phase.RUN_MODIFIER]:
				clear_between_round_buffers()
				clear_round_end_payload()
				transition_to(Phase.RUN_PLAYING)
			return false
		"BridgeQuit":
			notify_bridge_quit()
			return true
	return false
