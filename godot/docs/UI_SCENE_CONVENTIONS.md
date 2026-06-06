# Conventions — scènes UI Godot (PR UI Composition)

Checklist **obligatoire** pour chaque nouvelle scène d’élément ou d’écran (`Shop.tscn`, `HudPanel.tscn`, overlays…).  
Référence implémentée : `scenes/ui/Shop.tscn` + `scripts/ui/shop_overlay.gd`.

---

## 1. Rôles

| Couche | Rôle |
|--------|------|
| **Python / bridge** | Règles, données, `InputRequired` |
| **Scène `.tscn`** | Arbre visuel + zones cliquables |
| **Script** | Affichage, signaux, pas de règles de jeu |
| **Parent (`main.gd`, phase)** | Quand montrer/cacher, payload bridge |

Ne pas mettre de logique de scoring, prix réel, coups légaux dans la scène.

---

## 2. Fichier `.tscn` (éditeur Godot)

### Visibilité

- **Ne pas** mettre `visible = false` sur la racine dans le `.tscn` (sinon rien dans l’éditeur).
- Masquer en jeu dans le script : `visible = false` seulement si la scène est **enfant** d’une table / menu, pas en F6 isolé (voir §4).

### Aperçu dans l’éditeur (onglet scène, sans F6)

- **Texture / sprite de fallback** dans le `.tscn` (ex. asset gothique) même si le runtime charge le thème actif via `ThemeRegistry` / `UiConstants`.
- **`custom_minimum_size`** sur le panneau principal (ex. fond boutique `640×480`, racine `1280×720`) pour que `CenterContainer` / ancres aient une taille.
- Labels de zone optionnels en édition (ex. « Feedback boutique ») ; les cacher en jeu si besoin.
- Nœuds clés en **`unique_name_in_owner`** (`%ShopStrip`, etc.) pour `@onready` stable.

### Structure

- Racine souvent `CanvasLayer` (overlay) ou `Control` (widget réutilisable).
- Enfant `Root` en **Full Rect** sous la couche si overlay plein écran.
- Contenu dynamique (liste d’offres, cartes…) : conteneur vide dans la scène (`HBox` / `VBox`), rempli par le script à l’ouverture.

### Textures

- Filtre **Nearest** pour pixel art (`texture_filter = 0`).
- Pas de texte gameplay baked dans les PNG — labels Godot + i18n.

---

## 3. Script compagnon

### Instanciation

```gdscript
const MY_SCENE := preload("res://scenes/ui/MyScreen.tscn")

static func create() -> MyScreen:
    return MY_SCENE.instantiate() as MyScreen
```

Le parent utilise `MyScreen.create()`, pas `MyScreen.new()`.

### `@onready` + `%`

```gdscript
@onready var _strip: HBoxContainer = %MyStrip
```

### Thème runtime

- Au `_ready()` : appliquer couleurs / textures via `UiConstants` / `ThemeRegistry` (comme `_apply_shop_background_texture()`).
- Garder une texture par défaut dans le `.tscn` pour l’éditeur.

### Connexions

- Signaux vers le parent : `input_action`, `pressed`, etc.
- Pas d’appel direct au `BridgeClient` depuis la scène widget.

---

## 4. F6 — lancer la scène seule (aperçu)

Comportement attendu :

| Contexte | Comportement |
|----------|----------------|
| Éditeur (onglet) | Arbre + assets de fallback visibles |
| **F6** sur la scène | Aperçu jouable avec **données fictives** |
| Jeu complet (`GameTable`) | Caché ou inactif jusqu’à l’appel parent ; vraies données bridge |

Pattern GDScript (à répliquer sur chaque overlay / écran) :

```gdscript
func _ready() -> void:
    # … init visuel, thème, ancres …
    if _is_standalone_scene_run():
        _run_standalone_preview()
    elif not Engine.is_editor_hint():
        visible = false  # ou équivalent (cache overlay)


func _is_standalone_scene_run() -> bool:
    return not Engine.is_editor_hint() and get_tree().current_scene == self


func _run_standalone_preview() -> void:
    visible = true
    # layout si taille dépend du viewport
    show_…({ ... payload fictif minimal ... })
```

- **`get_tree().current_scene == self`** : vrai seulement en F6 sur cette scène ; faux quand instanciée sous `GameTable`.
- Payload fictif : 1–2 entrées représentatives (relique, augment, bouton skip, etc.).
- Musique / autoloads au F6 : normal (`ThemeRegistry`, `AudioManager`).

---

## 5. Overlays (Shop, RoundEnd, RunEnd…)

- `layer` explicite (ex. boutique `60`).
- Dimmer `ColorRect` plein écran + panneau centré.
- `show_* (payload)` / `hide_*()` ; vider les conteneurs dynamiques dans `hide_*`.
- Verrouillage boutons : `set_*_locked(bool)` pendant attente bridge.

---

## 6. Ce qu’on ne met pas en scène

- PNG isolés (`suit_heart.png`) — textures seulement.
- Nœuds d’une seule ligne sans réutilisation.
- Règles métier ou prix calculés en GDScript.

---

## 7. Migration d’un ancien `*_overlay.gd` qui fait `.new()`

1. Copier l’arbre de `_build_ui()` / `_build_overlay()` dans une `.tscn`.
2. Remplacer les champs par `@onready` + `%`.
3. Ajouter `create()` + preload scène.
4. Parent : `X.create()` au lieu de `X.new()`.
5. Ajouter §4 (F6 preview) si overlay ou écran testable seul.
6. Vérifier éditeur + F6 + run complète.

---

## 8. Aperçu multi-thème dans l’éditeur

Chaque scène / widget UI expose :

```gdscript
@export var editor_preview_theme_id: String = "theme.gothic"
```

- **Liste déroulante** : plugin éditeur `addons/queen_editor` (OptionButton) — activé dans **Projet → Paramètres du projet → Plugins → Queen Editor**. Sans plugin : menu **enum** natif (`theme.gothic`, `theme.snes`).
- **Inspecteur vide sur la racine (`Shop`, `CanvasLayer`)** : bug fréquent Godot 4.6 + `@tool` sur `CanvasLayer`. **Contournement** : nœud enfant **`ThemePreviewEditor`** (`editor_theme_preview_node.gd`) — sélectionne-le dans l’**arborescence** : groupe **Aperçu thème** → `preview_theme`.
- **CRLF** dans les `.gd` → *Stray carriage return* → aucun export nulle part. Fichiers en **LF** + **Recharger le projet**.
- Erreurs `ThemeRegistry: not ThemeData …_game_assets.tres` : bruit corrigé (scan ignore `*_game_assets.tres`).
- **Ne pas** mettre de `set(...)` sur `@export editor_preview_theme_id` (sinon Godot force une ligne de texte).
- **Liste dynamique** : tous les `theme.*` via `ThemeRegistry` ou scan `content/base/themes/*.tres`.
- **Fallback** : asset manquant → `fallback_theme_id` / gothique.
- **Script `@tool`** : `_process` éditeur + `_apply_editor_theme_preview()` quand la valeur change.

**Déjà branché :** `Shop.tscn`, `card_widget.tscn`.

**En jeu :** l’export éditeur est ignoré ; thème actif = menu / persistance joueur.

**Éditeur vs F6 :**
- Changer le thème dans l’inspecteur met à jour **la vue 2D** (textures via nœuds `%`, `_resolve_scene_nodes()`).
- **F6** : visuel + **musique** du thème choisi (`AudioManager.set_preview_ambient_theme`) ; à la fermeture de la fenêtre, retour au thème joueur.
- **Scènes enfants** : `ThemedEditorPreview.apply_preview_theme_subtree()` propage aux enfants / instances qui ont `editor_preview_theme_id`.

**API :** `ThemeRegistry.get_registered_theme_ids()`, `resolve_game_asset_path_for_theme()`, `resolve_shop_background_for_theme()`, `get_game_color_for_theme()`.

---

## 9. Prochaines scènes (ordre acté)

| Scène | Script | F6 preview |
|-------|--------|------------|
| `HudPanel.tscn` | `hud_panel.gd` ou existant | optionnel (HUD toujours visible en table) |
| `RoundEnd.tscn` | `round_end_overlay.gd` | oui — payload manche fictif |
| `RunEnd.tscn` | `run_end_overlay.gd` | oui |
| `TablePlayArea.tscn` | `table_view.gd` | difficile seul — préférer F5 GameTable |
| `CharacterPortrait.tscn` | widget dédié | oui — 1 portrait test |

---

*Dernière mise à jour : 2026-06-01 — extrait des correctifs Shop.tscn (visible, tailles, texture fallback, F6).*
