extends Node

## Autoload — point d'entrée unique pour les actions joueur (PR3).
## Preloads explicites : évite l'échec Butler si global_script_class_cache pas encore prêt (Godot 4.6).

const BridgeEngineScript = preload("res://scripts/core/BridgeEngine.gd")

const AUTO_START_BRIDGE := true
const EXISTING_BRIDGE_WAIT_MS := 4000
const LAUNCH_CONNECT_TIMEOUT_MS := 15000
const BRIDGE_BIND_WAIT_MS := 2500

signal bridge_connected
signal bridge_disconnected(reason: String)
signal connection_failed(reason: String)
signal event_received(payload: Dictionary)
signal bridge_ready(version: int)

var _engine = null

func setup_bridge_client(client) -> void:
	_teardown_engine()
	var bridge_engine = BridgeEngineScript.new()
	bridge_engine.setup(client)
	_engine = bridge_engine
	_connect_engine_signals(bridge_engine)

func request_connect() -> void:
	if _engine != null:
		_engine.connect_bridge()


func request_disconnect() -> void:
	if _engine != null:
		_engine.disconnect_bridge()


func request_abort_connect() -> void:
	if _engine != null:
		_engine.abort_connect()


func request_notify_server_closed() -> void:
	if _engine != null:
		_engine.notify_server_closed()


func request_start_run(debug_starting_gold: int) -> bool:
	if _engine == null:
		return false
	return _engine.start_run(debug_starting_gold)


func request_play_card(index: int) -> bool:
	if _engine == null:
		return false
	return _engine.play_card(index)


func request_shop_choice(option: int) -> bool:
	if _engine == null:
		return false
	return _engine.choose_shop(option)


func request_skip_shop() -> bool:
	if _engine == null:
		return false
	return _engine.skip_shop()


func request_run_modifier_choice(option: int) -> bool:
	if _engine == null:
		return false
	return _engine.choose_run_modifier(option)


func request_skip_run_modifier() -> bool:
	if _engine == null:
		return false
	return _engine.skip_run_modifier()


func request_quit() -> bool:
	if _engine == null:
		return false
	return _engine.quit()


func is_bridge_connected() -> bool:
	return _engine != null and _engine.is_bridge_connected()


func is_connecting() -> bool:
	return _engine != null and _engine.is_connecting()


func request_launch_bridge() -> int:
	if not _kill_stale_bridge_on_port():
		return -1
	return _launch_bridge_process()


func wait_for_bridge_connection() -> void:
	if is_bridge_connected():
		return
	await _wait_ms(BRIDGE_BIND_WAIT_MS)
	if not is_connecting():
		request_connect()
	await _wait_until_connected_or_timeout(LAUNCH_CONNECT_TIMEOUT_MS)


func launch_bridge_and_connect() -> void:
	if is_bridge_connected():
		return
	# Réutiliser un bridge déjà lancé (ex. terminal) avant de tuer le port.
	request_connect()
	await _wait_until_connected_or_idle(EXISTING_BRIDGE_WAIT_MS)
	if is_bridge_connected():
		return
	if is_connecting():
		request_abort_connect()
	if not _kill_stale_bridge_on_port():
		connection_failed.emit(
			"Port 8765 occupé — ferme les terminaux bridge Python, puis réessaie."
		)
		return
	var pid := _launch_bridge_process()
	if pid <= 0:
		connection_failed.emit(
			"Impossible de lancer le bridge — vérifie Python ou lance launch_bridge.bat."
		)
		return
	await _wait_ms(BRIDGE_BIND_WAIT_MS)
	request_connect()
	await _wait_until_connected_or_timeout(LAUNCH_CONNECT_TIMEOUT_MS)
	if not is_bridge_connected() and not is_connecting():
		connection_failed.emit(
			"Bridge lancé mais connexion impossible sur 127.0.0.1:8765."
		)

func _connect_engine_signals(engine) -> void:
	engine.connected.connect(_on_engine_connected)
	engine.connection_failed.connect(_on_engine_connection_failed)
	engine.disconnected.connect(_on_engine_disconnected)
	engine.line_received.connect(_on_engine_line_received)
	engine.bridge_ready.connect(_on_engine_bridge_ready)


func _teardown_engine() -> void:
	if _engine == null:
		return
	if _engine.has_method("setup"):
		_engine.setup(null)
	_disconnect_engine_signals(_engine)
	_engine = null

func _disconnect_engine_signals(engine) -> void:
	if engine.connected.is_connected(_on_engine_connected):
		engine.connected.disconnect(_on_engine_connected)
	if engine.connection_failed.is_connected(_on_engine_connection_failed):
		engine.connection_failed.disconnect(_on_engine_connection_failed)
	if engine.disconnected.is_connected(_on_engine_disconnected):
		engine.disconnected.disconnect(_on_engine_disconnected)
	if engine.line_received.is_connected(_on_engine_line_received):
		engine.line_received.disconnect(_on_engine_line_received)
	if engine.bridge_ready.is_connected(_on_engine_bridge_ready):
		engine.bridge_ready.disconnect(_on_engine_bridge_ready)


func _on_engine_connected() -> void:
	bridge_connected.emit()


func _on_engine_connection_failed(reason: String) -> void:
	connection_failed.emit(reason)


func _on_engine_disconnected(reason: String) -> void:
	bridge_disconnected.emit(reason)


func _on_engine_line_received(payload: Dictionary) -> void:
	event_received.emit(payload)


func _on_engine_bridge_ready(version: int) -> void:
	bridge_ready.emit(version)


func _wait_until_connected_or_idle(max_ms: int) -> void:
	var deadline_ms := Time.get_ticks_msec() + max_ms
	while Time.get_ticks_msec() < deadline_ms:
		if is_bridge_connected():
			return
		if not is_connecting():
			return
		await get_tree().process_frame


func _wait_until_connected_or_timeout(max_ms: int) -> void:
	var deadline_ms := Time.get_ticks_msec() + max_ms
	while Time.get_ticks_msec() < deadline_ms:
		if is_bridge_connected():
			return
		if not is_connecting() and not is_bridge_connected():
			request_connect()
		await get_tree().process_frame


func _wait_ms(max_ms: int) -> void:
	var deadline_ms := Time.get_ticks_msec() + max_ms
	while Time.get_ticks_msec() < deadline_ms:
		await get_tree().process_frame


func _get_src_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").path_join("src").simplify_path()


func _get_bridge_launch_bat() -> String:
	return ProjectSettings.globalize_path("res://launch_bridge.bat")


func _get_kill_bridge_script() -> String:
	return ProjectSettings.globalize_path("res://kill_bridge_port.ps1")


func _kill_stale_bridge_on_port() -> bool:
	var script := _get_kill_bridge_script()
	if not FileAccess.file_exists(script):
		push_warning("Script introuvable: %s" % script)
		return true

	var output: Array = []
	var exit_code := OS.execute(
		_resolve_powershell_executable(),
		PackedStringArray([
			"-NoProfile",
			"-ExecutionPolicy",
			"Bypass",
			"-File",
			script,
			"-Port",
			"8765",
			"-WaitMs",
			"500",
		]),
		output,
		true,
		false
	)
	return exit_code == 0


func _split_command_output(output: Array) -> PackedStringArray:
	var lines: PackedStringArray = []
	for entry in output:
		var text := str(entry).strip_edges()
		if text.is_empty():
			continue
		for segment in text.split("\n", false):
			var line := segment.strip_edges()
			if not line.is_empty():
				lines.append(line)
	return lines


func _is_windows_app_python_shim(path: String) -> bool:
	return path.find("WindowsApps") != -1


func _resolve_python_executable() -> String:
	var output: Array = []
	var exit_code := OS.execute("where", PackedStringArray(["python"]), output, true, false)
	if exit_code == 0:
		for line in _split_command_output(output):
			if _is_windows_app_python_shim(line):
				continue
			return line

	exit_code = OS.execute("where", PackedStringArray(["py"]), output, true, false)
	if exit_code == 0:
		for line in _split_command_output(output):
			if not _is_windows_app_python_shim(line):
				return line
		return "py"

	return ""


func _resolve_cmd_executable() -> String:
	var comspec := OS.get_environment("ComSpec").strip_edges()
	if not comspec.is_empty() and FileAccess.file_exists(comspec):
		return comspec
	return "C:\\Windows\\System32\\cmd.exe"


func _resolve_powershell_executable() -> String:
	var root := OS.get_environment("SystemRoot").strip_edges()
	if root.is_empty():
		root = "C:\\Windows"
	var ps51 := root.path_join("System32").path_join("WindowsPowerShell").path_join("v1.0").path_join(
		"powershell.exe"
	)
	if FileAccess.file_exists(ps51):
		return ps51
	return "powershell"


func _launch_bridge_process() -> int:
	var bat := _get_bridge_launch_bat()
	if FileAccess.file_exists(bat):
		var cmd := _resolve_cmd_executable()
		# Titre vide obligatoire : "start Queen Bridge" casse le lancement (2 args au lieu d'un titre).
		var pid := OS.create_process(
			cmd,
			PackedStringArray(["/c", "start", "", "/MIN", bat]),
			false
		)
		if pid > 0:
			return pid
		push_warning("Echec start launch_bridge.bat — tentative Python directe.")

	var src_dir := _get_src_dir()
	if not DirAccess.dir_exists_absolute(src_dir):
		push_warning("Dossier src introuvable: %s" % src_dir)
		return -1

	var python := _resolve_python_executable()
	if python.is_empty():
		push_warning("Python introuvable (PATH). Lance launch_bridge.bat depuis cmd.")
		return -1

	var cmd := _resolve_cmd_executable()
	var program_args: PackedStringArray
	if python == "py":
		program_args = PackedStringArray(["py", "-3", "-m", "interfaces.godot_bridge_tcp"])
	else:
		program_args = PackedStringArray([python, "-m", "interfaces.godot_bridge_tcp"])
	var args := PackedStringArray(["/c", "start", "", "/MIN", "/D", src_dir])
	args.append_array(program_args)
	var pid := OS.create_process(cmd, args, false)
	if pid <= 0:
		push_warning(
			"Impossible de lancer le bridge (cmd=%s). Double-clique launch_bridge.bat ou lance-le depuis cmd."
			% cmd
		)
		return -1
	return pid
