extends BasePhase
class_name ShopPhase

## Overlay boutique — n'efface pas round-end avant transition explicite (PR4).


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.SHOP


func is_action_allowed(action_id: String) -> bool:
	if InputBlockedPhase.is_blocking():
		return false
	return action_id in ["choose_shop_option", "skip_shop", "quit"]


func handle_bridge_event(machine: GamePhaseMachine, event_type: String, payload: Dictionary) -> bool:
	match event_type:
		"RoundStarted":
			machine.clear_shop_buffer()
			machine.transition_to(GamePhaseMachine.Phase.RUN_PLAYING)
			return true
		"RunSessionEnded":
			machine.clear_shop_buffer()
			machine.clear_round_end_payload()
			machine.set_run_end_payload(payload)
			machine.transition_to(GamePhaseMachine.Phase.RUN_END)
			return true
		"InputRequired":
			if str(payload.get("input", "")) == "run_modifier":
				machine.buffer_run_modifier_payload(payload)
				return true
		"ShopChoiceMade", "ShopRejected":
			return false
	return false
