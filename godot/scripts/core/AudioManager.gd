extends Node

## Autoload : SFX communs + musique d'ambiance via SoundPack actif.
## Crédits musique : MusicCredits.GOTHIC_AMBIENT / SNES_AMBIENT (écran Crédits à venir).

const COMMON_CARD_DEAL_MULTIPLE := "res://assets/common/sounds/Card Dealing multiple.wav"
const COMMON_CARD_DEAL_ONE := "res://assets/common/sounds/Card Dealing one card.wav"
const COMMON_CARD_PLAY := "res://assets/common/sounds/Card Playing launching one card.wav"
const COMMON_CARD_PLAY_ALT := "res://assets/common/sounds/Card Playing launching one card alt.wav"

const DEFAULT_MUSIC_VOLUME := 0.7
const SETTINGS_PATH := "user://audio_settings.cfg"

var _active_sound_pack: SoundPackData = null
var _music_player: AudioStreamPlayer
var _current_ambient_path := ""
var _music_volume := DEFAULT_MUSIC_VOLUME
var _music_muted := false
## F6 / aperçu scène isolée : musique du thème choisi dans l’inspecteur (sans changer le thème joueur).
var _preview_ambient_theme_id: String = ""


func _ready() -> void:
	_load_settings()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "AmbientMusicPlayer"
	add_child(_music_player)
	_refresh_sound_pack()
	start_ambient_music()


func refresh_from_active_theme() -> void:
	_preview_ambient_theme_id = ""
	_refresh_sound_pack()
	start_ambient_music()


func set_preview_ambient_theme(theme_id: String) -> void:
	_preview_ambient_theme_id = ThemedEditorPreview.resolve_theme_id(theme_id)
	start_ambient_music()


func clear_preview_ambient_theme() -> void:
	if _preview_ambient_theme_id.is_empty():
		return
	_preview_ambient_theme_id = ""
	refresh_from_active_theme()


func get_music_volume() -> float:
	return _music_volume


func get_music_volume_percent() -> int:
	return int(round(_music_volume * 100.0))


func is_music_muted() -> bool:
	return _music_muted


func set_music_volume(volume: float) -> void:
	_music_volume = clampf(volume, 0.0, 1.0)
	_apply_music_volume()
	_save_settings()


func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	if _music_muted:
		stop_ambient_music()
	else:
		start_ambient_music()
	_save_settings()


func _refresh_sound_pack() -> void:
	_active_sound_pack = ThemeRegistry.get_active_sound_pack()


func start_ambient_music() -> void:
	if _music_muted:
		stop_ambient_music()
		return
	var path := _resolve_ambient_path()
	if path.is_empty():
		stop_ambient_music()
		return
	if path == _current_ambient_path and _music_player.playing:
		_apply_music_volume()
		return
	_current_ambient_path = path
	_play_music_loop(path, "music.ambient")


func stop_ambient_music() -> void:
	_current_ambient_path = ""
	if _music_player.playing:
		_music_player.stop()
	_music_player.stream = null


func play_card_deal_multiple() -> void:
	_play_sfx(COMMON_CARD_DEAL_MULTIPLE, "sfx.card_deal_multiple")


func play_card_play() -> void:
	var path := COMMON_CARD_PLAY if randi() % 2 == 0 else COMMON_CARD_PLAY_ALT
	_play_sfx(path, "sfx.card_play")


func play_relic_pick() -> void:
	_play_sfx(COMMON_CARD_DEAL_ONE, "sfx.relic_pick")


func play_ui(key: String) -> void:
	var path := _resolve_ui_path(key)
	if path.is_empty():
		push_warning("AudioManager: empty ui path for '%s'" % key)
		return
	_play_sfx(path, "ui.%s" % key)


func play_music(key: String) -> void:
	var path := _resolve_music_path(key)
	if path.is_empty():
		push_warning("AudioManager: empty music path for '%s'" % key)
		return
	if key == "ambient":
		start_ambient_music()
	else:
		_play_music_loop(path, "music.%s" % key)


func _resolve_ambient_path() -> String:
	var pack := _get_sound_pack_for_ambient()
	if pack == null:
		return ""
	return pack.get_music_path("ambient")


func _get_sound_pack_for_ambient() -> SoundPackData:
	if not _preview_ambient_theme_id.is_empty():
		var theme := ThemeRegistry.get_theme_by_id(_preview_ambient_theme_id)
		if theme != null and not theme.sound_pack_id.is_empty():
			var preview_pack := ThemeRegistry.get_sound_pack_by_id(theme.sound_pack_id)
			if preview_pack != null:
				return preview_pack
	return _get_sound_pack()


func _resolve_ui_path(key: String) -> String:
	var pack := _get_sound_pack()
	if pack == null:
		return ""
	var path := pack.get_ui_path(key)
	if not path.is_empty():
		return path
	return _resolve_fallback_ui_path(pack, key)


func _resolve_music_path(key: String) -> String:
	if key == "ambient":
		return _resolve_ambient_path()
	var pack := _get_sound_pack()
	if pack == null:
		return ""
	var path := pack.get_music_path(key)
	if not path.is_empty():
		return path
	return _resolve_fallback_music_path(pack, key)


func _resolve_fallback_ui_path(pack: SoundPackData, key: String) -> String:
	if pack.fallback_sound_pack_id.is_empty() or pack.fallback_sound_pack_id == pack.id:
		return ""
	var fallback := ThemeRegistry.get_sound_pack_by_id(pack.fallback_sound_pack_id)
	if fallback == null:
		return ""
	return fallback.get_ui_path(key)


func _resolve_fallback_music_path(pack: SoundPackData, key: String) -> String:
	if key == "ambient":
		return ""
	if pack.fallback_sound_pack_id.is_empty() or pack.fallback_sound_pack_id == pack.id:
		return ""
	var fallback := ThemeRegistry.get_sound_pack_by_id(pack.fallback_sound_pack_id)
	if fallback == null:
		return ""
	return fallback.get_music_path(key)


func _get_sound_pack() -> SoundPackData:
	if _active_sound_pack == null:
		_refresh_sound_pack()
	return _active_sound_pack


func _apply_music_volume() -> void:
	if not is_instance_valid(_music_player):
		return
	if _music_muted or _music_volume <= 0.0:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(_music_volume)


func _load_settings() -> void:
	_music_volume = DEFAULT_MUSIC_VOLUME
	_music_muted = false
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	_music_volume = clampf(float(cfg.get_value("audio", "music_volume", DEFAULT_MUSIC_VOLUME)), 0.0, 1.0)
	_music_muted = bool(cfg.get_value("audio", "music_muted", false))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", _music_volume)
	cfg.set_value("audio", "music_muted", _music_muted)
	cfg.save(SETTINGS_PATH)


func _play_sfx(path: String, label: String) -> void:
	var stream := _load_stream(path, label)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _play_music_loop(path: String, label: String) -> void:
	var stream := _load_stream(path, label)
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_player.stream = stream
	_apply_music_volume()
	_music_player.play()


func _load_stream(path: String, label: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: missing audio %s (%s)" % [path, label])
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("AudioManager: failed to load %s (%s)" % [path, label])
	return stream
