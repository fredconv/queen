extends Node
class_name BridgeClient

## Client TCP JSON lines vers le bridge Python Queen.

const DEFAULT_HOST := "127.0.0.1"
const DEFAULT_PORT := 8765
const CONNECT_TIMEOUT_MS := 15000
const CONNECT_RETRY_INTERVAL_MS := 250
const DISCONNECT_GRACE_FRAMES := 45

signal line_received(payload: Dictionary)
signal bridge_connected()
signal connection_failed(reason: String)
signal bridge_disconnected(reason: String)

var _peer: StreamPeerTCP = null
var _buffer := ""
var _connecting := false
var _connect_host := DEFAULT_HOST
var _connect_port := DEFAULT_PORT
var _connect_deadline_ms := 0
var _next_retry_ms := 0
var _disconnect_emitted := false
var _session_connected := false
var _bad_status_frames := 0
var _suppress_quit_on_close := false


func connect_to_bridge(host: String = DEFAULT_HOST, port: int = DEFAULT_PORT) -> void:
	if _connecting and _connect_host == host and _connect_port == port:
		return
	if is_bridge_connected() and _connect_host == host and _connect_port == port:
		return

	var send_quit := is_bridge_connected()
	_close_peer(send_quit)
	_disconnect_emitted = false
	_connect_host = host
	_connect_port = port
	_connect_deadline_ms = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	_next_retry_ms = 0
	_connecting = true
	_begin_connect_attempt()


func disconnect_from_bridge() -> void:
	_close_peer(true)
	_disconnect_emitted = true


func abort_connect() -> void:
	if not _connecting and _peer == null:
		return
	_close_peer(false)


func notify_server_closed() -> void:
	_suppress_quit_on_close = true
	_close_peer(false)
	_disconnect_emitted = true


func is_bridge_connected() -> bool:
	if _peer == null:
		return false
	_peer.poll()
	return _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED


func is_connecting() -> bool:
	return _connecting


func send_action(action: Dictionary) -> bool:
	if not is_bridge_connected():
		push_warning("Bridge non connecté, action ignorée: %s" % action.get("type", "?"))
		return false
	var line := JSON.stringify(action) + "\n"
	var error_code := _peer.put_data(line.to_utf8_buffer())
	if error_code != OK:
		_handle_connection_lost("Envoi impossible (%s)" % error_code)
		return false
	return true


func _close_peer(send_quit: bool) -> void:
	if _peer == null:
		_reset_connection_state()
		return

	if send_quit and not _suppress_quit_on_close:
		_peer.poll()
		if _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			var line := JSON.stringify({"type": "quit"}) + "\n"
			_peer.put_data(line.to_utf8_buffer())

	_peer.disconnect_from_host()
	_peer = null
	_reset_connection_state()


func _reset_connection_state() -> void:
	_buffer = ""
	_connecting = false
	_connect_deadline_ms = 0
	_next_retry_ms = 0
	_bad_status_frames = 0
	_session_connected = false
	_suppress_quit_on_close = false


func _emit_disconnected(reason: String) -> void:
	if _disconnect_emitted:
		return
	_disconnect_emitted = true
	_close_peer(false)
	bridge_disconnected.emit(reason)


func _handle_connection_lost(reason: String) -> void:
	_emit_disconnected(reason)


func _begin_connect_attempt() -> void:
	_peer = StreamPeerTCP.new()
	var error_code := _peer.connect_to_host(_connect_host, _connect_port)
	if error_code != OK:
		_schedule_retry_or_fail("connect_to_host a échoué (%s)" % error_code)


func _schedule_retry_or_fail(reason: String) -> void:
	_close_peer(false)
	if Time.get_ticks_msec() >= _connect_deadline_ms:
		_connecting = false
		connection_failed.emit(
			"%s — le bridge n'écoute pas sur %s:%d. Lance launch_bridge.bat ou vérifie Python."
			% [reason, _connect_host, _connect_port]
		)
		return
	_next_retry_ms = Time.get_ticks_msec() + CONNECT_RETRY_INTERVAL_MS


func _process(_delta: float) -> void:
	if _connecting and _peer == null:
		if Time.get_ticks_msec() >= _connect_deadline_ms:
			_connecting = false
			connection_failed.emit(
				"Délai dépassé — le bridge n'écoute pas sur %s:%d."
				% [_connect_host, _connect_port]
			)
			return
		if Time.get_ticks_msec() >= _next_retry_ms:
			_begin_connect_attempt()
		return

	if _peer == null:
		return

	_peer.poll()
	var status := _peer.get_status()

	if _connecting:
		if status == StreamPeerTCP.STATUS_CONNECTED:
			_connecting = false
			_bad_status_frames = 0
			_session_connected = true
			bridge_connected.emit()
		elif status == StreamPeerTCP.STATUS_ERROR:
			_schedule_retry_or_fail("Connexion refusée")
		elif Time.get_ticks_msec() >= _connect_deadline_ms:
			_connecting = false
			connection_failed.emit(
				"Délai dépassé — le bridge n'écoute pas sur %s:%d."
				% [_connect_host, _connect_port]
			)
			_close_peer(false)
		return

	if status == StreamPeerTCP.STATUS_CONNECTED:
		_bad_status_frames = 0
	elif status == StreamPeerTCP.STATUS_CONNECTING:
		return
	else:
		_bad_status_frames += 1
		if _bad_status_frames < DISCONNECT_GRACE_FRAMES:
			return
		var reason := "Connexion TCP perdue."
		if status == StreamPeerTCP.STATUS_ERROR:
			reason = "Erreur réseau TCP (le bridge Python a peut-être planté)."
		_handle_connection_lost(reason)
		return

	var available := _peer.get_available_bytes()
	if available <= 0:
		return

	var chunk := _peer.get_partial_data(available)
	if chunk[0] != OK:
		_bad_status_frames += 1
		if _bad_status_frames >= DISCONNECT_GRACE_FRAMES:
			_handle_connection_lost("Lecture TCP impossible (%s)" % chunk[0])
		return

	_buffer += chunk[1].get_string_from_utf8()
	_flush_lines()


func _flush_lines() -> void:
	while true:
		var newline_index := _buffer.find("\n")
		if newline_index == -1:
			break

		var line := _buffer.substr(0, newline_index).strip_edges()
		_buffer = _buffer.substr(newline_index + 1)
		if line.is_empty():
			continue

		var payload: Variant = JSON.parse_string(line)
		if typeof(payload) != TYPE_DICTIONARY:
			push_warning("Ligne JSON invalide: %s" % line)
			continue

		line_received.emit(payload)
