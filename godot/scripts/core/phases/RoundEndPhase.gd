extends BasePhase
class_name RoundEndPhase

## Overlay fin de manche — boutique en attente explicite (PR4).


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.ROUND_END


func is_action_allowed(action_id: String) -> bool:
	return action_id in ["round_end_continue", "quit"]


func handle_bridge_event(machine: GamePhaseMachine, event_type: String, payload: Dictionary) -> bool:
	match event_type:
		"RoundEnded":
			machine.set_round_end_payload(payload)
			machine.set_shop_continue_ready(not machine.get_pending_shop_payload().is_empty())
			return true
		"InputRequired":
			if str(payload.get("input", "")) == "shop":
				machine.buffer_shop_payload(payload)
				machine.set_shop_continue_ready(true)
				return true
			if str(payload.get("input", "")) == "run_modifier":
				machine.buffer_run_modifier_payload(payload)
				return true
		"RoundStarted":
			machine.clear_shop_buffer()
			machine.clear_round_end_payload()
			machine.transition_to(GamePhaseMachine.Phase.RUN_PLAYING)
			return true
		"RunSessionEnded":
			machine.clear_shop_buffer()
			machine.clear_round_end_payload()
			machine.set_run_end_payload(payload)
			machine.transition_to(GamePhaseMachine.Phase.RUN_END)
			return true
	return false


func on_enter(machine: GamePhaseMachine, _context: Dictionary) -> void:
	machine.set_shop_continue_ready(not machine.get_pending_shop_payload().is_empty())
