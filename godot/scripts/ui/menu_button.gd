extends Button
class_name QueenMenuButton

## Bouton menu réutilisable — texte via clé i18n, style SpriteUI (PR Menu).

@export var label_key: String = ""
@export var coming_soon: bool = false


func _ready() -> void:
	if not label_key.is_empty():
		text = I18n.tr_key(label_key)
	custom_minimum_size.x = maxf(custom_minimum_size.x, 200.0)
	SpriteUI.apply_button_styles(self)
	if coming_soon:
		disabled = true
		tooltip_text = I18n.tr_key("ui.common.coming_soon")
