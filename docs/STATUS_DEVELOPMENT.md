# Queen — Statut de développement

**Source de vérité sur l'état réel du projet.**  
À lire **après** [`architecture-et-plan-prs.md`](architecture-et-plan-prs.md) avant toute modification proposée par un humain ou une IA.

**Règle d'équipe :** à la fin de chaque PR significative, mettre à jour ce fichier **avant** de considérer la PR terminée. Une fonctionnalité n'est « livrée » que si le code merge, les tests passent, **et** ce document est à jour.

---

## 1. Résumé actuel du projet

Queen est un roguelite de levées inspiré de Hearts (deck express 36 cartes, 9 plis, pénalités cœurs / Dame de Pique, résilience, or, reliques, boutique entre manches).

- **Moteur autoritaire :** Python headless (`src/core/`, ~2 300 lignes, ~149 tests pytest).
- **Client graphique :** Godot 4.6 (`godot/`) — **Phase A** : présentation uniquement, aucune règle en GDScript.
- **Liaison :** bridge TCP JSON sur `127.0.0.1:8765` (`interfaces/godot_bridge_tcp.py` + `bridge_client.gd`).

**Gameplay jouable via Godot :** run → manches → plis → scoring → fin de manche → boutique → reliques / feedback → fin de run (résilience).

**Prochaine étape planifiée :** **PR UI Composition** (scènes modulaires Godot) en parallèle des sprites SNES ; puis art SNES in-game final (remplacer placeholders `assets/themes/snes/sprites/`).

**Vision gameplay documentée :** [`architecture-et-plan-prs.md` §10](architecture-et-plan-prs.md) — abstraction thématique, Augments, ModifierRegistry, priorités post-PR4.

---

## 2. Dernière mise à jour

```text
Date   : 2026-06-01
Auteur : Cursor (PR SNES in-game theme foundation)
Branche : (vérifier git)
PR     : SNES in-game theme — ThemeGameAssets, UiConstants getters, widgets thématiques
```

**Documents de référence :**

| Document | Rôle |
|----------|------|
| [`architecture-et-plan-prs.md`](architecture-et-plan-prs.md) | Vision, architecture cible, plan PR1–PR4, i18n, thèmes |
| **Ce fichier** | État réel aujourd'hui, dettes, journal |

---

## 3. État d'avancement global

Légende : `[ ]` Non commencé · `[~]` En cours · `[x]` Terminé

### Moteur Python

```text
[x] Core cartes / deck / plis / scoring
[x] Heat, Chelem, IA (4 personnalités)
[x] 8 reliques + RunState
[x] Run session (manches, boutique, résilience, table events)
[x] Bridge TCP + sérialisation events
[x] Profils adversaires (personality_profiles.py)
[x] Cartes cachées (hidden.py)
[x] Or debug (QUEEN_DEBUG_STARTING_GOLD / debug_starting_gold bridge)
[x] RelicEffectTriggered, RoundGoldAwarded, BloodPactTriggered (events)
[x] Simulations / rapports balance (src/simulations/)
[x] ~149 tests pytest
```

### Client Godot (Phase A)

```text
[x] Bridge TCP + reconnexion
[x] Lancement bridge depuis Godot (bouton + launch_bridge.bat/ps1)
[x] Table 4 sièges (portraits, scores, cartes de pli)
[x] Main joueur (bas, style Balatro)
[x] HUD (résilience, or, heat, reliques)
[x] Boutique overlay (fond, reliques cliquables, or insuffisant)
[x] Écran fin de manche (portraits, gagnant, citation, « Vers la boutique »)
[x] Popup détail adversaire (profil local + bridge players_detail)
[x] Feedback reliques flottant (relic_feedback.gd)
[x] Tooltips reliques HUD
[x] Journal événements (onglet Log)
[x] Panneau événement illustré (event.* title + art)
[x] Auto-launch bridge au GameTable _ready (`Butler.AUTO_START_BRIDGE = true`, PR3)
[x] Bouton « Quitter la partie » (PR2) — retour menu via GameFlow (PR Menu)
[x] Écran d'accueil Main Menu (PR Menu)
[x] ContentRegistry pilote (PR1)
[x] I18n.gd + fr.csv (PR1)
[x] Butler (PR3)
[x] BridgeEngine + GameEngine interface (PR3)
[x] Cartes cachées visuellement distinctes (halo « Voilée »)
[x] Écran fin de run
[ ] Économie fin de manche v2 (classement + maîtrise — archi §10.2)
[x] Augments + ModifierRegistry (archi §10.3–10.4)
[x] Progression connaissance adversaires (archi §10.6)
```

### Refactor architecture (plan validé)

```text
[ ] PR1 — ContentRegistry + OpponentData / RelicData + I18n.gd
[x] PR1 — ContentRegistry pilote (3 opp. + 2 reliques + I18n + boot log)
[ ] PR1b — Généraliser contenu + expansion_01 test
[x] PR2 — Découpage UI in-game + bouton quitter
[x] PR Menu — Écran d'accueil + GameFlow
[x] PR3 — Butler + BridgeEngine
[x] PR4 — State machine phases
[x] PR Economy v2 — récompenses manche (Python, §10.2)
[x] PR Augments v1 — modificateurs de run (§10.4)
[x] ModifierRegistry + source JSON (§10.3)
[x] PR Events illustrés — event.* panneau title + art
[x] Source unique JSON (Python + Godot)
[x] PR Theme Foundation — ThemeData, ThemeRegistry, AudioManager (§9.8)
[x] PR SNES Theme Prototype (§9.8) — placeholders + layout swap + debug selector
[x] PR SNES in-game theme foundation — ThemeGameAssets, couleurs/sprites runtime via ThemeRegistry
[ ] LocalEngine (port moteur GDScript)
[ ] PR UI Composition — scènes modulaires (Shop, HUD, table, overlays…)
[ ] PR UI Composition — `Shop.tscn` ✅
[ ] PR UI Composition — `HudPanel.tscn`
[ ] PR UI Composition — `TablePlayArea.tscn` / `PlayerHand.tscn`
[ ] PR UI Composition — `RoundEnd.tscn`, `RunEnd.tscn`, `CharacterPortrait.tscn`
```

---

## 4. Fonctionnalités terminées

### Bridge TCP Python ↔ Godot

**Statut :** Terminé (Phase A)

**Description :**
- Actions : `start_run`, `play_card`, `choose_shop_option`, `skip_shop`, `quit`
- Events : flux `GameEvent` + `InputRequired` + `HudSnapshot` + `BridgeReady`
- Port `8765`, kill stale listener via `kill_bridge_port.ps1`

**Notes :**
- Redémarrer le bridge après **chaque** changement Python — sinon comportement stale fréquent.
- Version bridge v2 + capability `trick_table` requise côté Godot.

---

### Gameplay run / manche / pli

**Statut :** Terminé (moteur Python)

**Description :**
- Run multi-manches jusqu'à résilience 50
- 9 plis par manche, IA injectée, métriques collectées
- Events structurés sans I/O dans le core

---

### Boutique Godot

**Statut :** Terminé (UI)

**Description :**
- Overlay `boutique_background.png`, slots reliques positionnés
- Achat / skip, feedback or insuffisant, overlay reste ouvert si refus
- `ShopRejected` / `ShopChoiceMade` côté bridge

**Notes :**
- Bug historique : shop `InputRequired` effaçait l'overlay fin de manche — corrigé (buffer round-end avant boutique).

---

### Écran fin de manche

**Statut :** Terminé (UI)

**Description :**
- 4 portraits, surbrillance gagnant, citation (`winner_quote` / fallback local)
- Bouton « Vers la boutique » avant phase shop

---

### Écran fin de run

**Statut :** Terminé (UI)

**Description :**
- Overlay `RunEndOverlay` sur le feutre : stats finales (`RunSessionEnded`)
- Manches survécues, résilience, or total, reliques ; raison de fin (i18n)
- Boutons « Retour au menu » (GameFlow + quit bridge) et « Nouvelle run » (si bridge prêt)
- Phase `RunEndPhase` + helpers `GamePhaseMachine.should_show_run_end()`

---

### Feedback reliques (Godot)

**Statut :** Terminé (UI)

**Description :**
- `RelicEffectTriggered`, `BloodPactTriggered`, `RoundGoldAwarded`
- Label flottant via `relic_feedback.gd` (preload explicite, pas `class_name` seul)

---

### Or debug boutique

**Statut :** Terminé

**Description :**
- Godot envoie `debug_starting_gold: 15` au `start_run`
- Python : `resolve_debug_starting_gold()` + env `QUEEN_DEBUG_STARTING_GOLD`

---

### Profils adversaires (popup)

**Statut :** Terminé (UI + bridge + PR1 registry)

**Description :**
- Bridge envoie `players_detail` quand à jour (prime sur registry)
- Fallback `ContentRegistry` pour Accountant, Butcher, Widow (`.tres` + `fr.csv`)

---

### PR1 — ContentRegistry (pilote)

**Statut :** Terminé (2026-05-29)

**Livré :**
- `OpponentData.gd`, `RelicData.gd`, `ContentRegistry.gd`, `I18n.gd` (autoloads)
- `content/base/opponents/` : accountant, butcher, widow (`.tres`)
- `content/base/relics/` : blood_pact, golden_teeth (`.tres`)
- `localization/fr.csv` — clés i18n pilotes
- Boot log registry (counts, doublons, assets manquants)
- Garde-fou IDs dupliqués (`push_error`)
- `main.gd` : popup / table_gaze / victory quote / tooltip reliques via registry (pilotes)
- Suppression de `OPPONENT_PROFILE_BY_NAME` hardcodé (~70 lignes)

**Non migré (PR1b) :** Fool, 6 autres reliques, strings `main.gd` → `ui.*`

---

## 5. Travail en cours

### PR UI Composition — scènes Godot modulaires

**Objectif :** composition Scene + Node (carte, boutique, HUD, table…) ; règles toujours côté bridge Python ; widgets = affichage + signaux.

**Ordre acté :**

```text
1. Shop.tscn              ✅ scenes/ui/Shop.tscn + shop_overlay.gd (@onready)
2. HudPanel.tscn          ⬜ extraire panneau RESSOURCES de GameTable.tscn
3. TablePlayArea.tscn     ⬜ TrickPanel + sièges (table_view.gd)
4. PlayerHand.tscn        ⬜ main + prompt
5. RoundEnd / RunEnd      ⬜ overlays aujourd’hui construits en .new()
6. CharacterPortrait.tscn ⬜ slot réutilisable (rail + fin de manche)
```

**Déjà en scènes :** `card_widget.tscn`, `relic_widget.tscn`, `GameTable.tscn`, menu + `SidePortraitRail.tscn`.

**Hors scope :** une scène par texture (`suit_heart.png`) ; logique de pli / prix dans les scènes.

**Conventions (éditeur + F6 + jeu) :** [`godot/docs/UI_SCENE_CONVENTIONS.md`](../godot/docs/UI_SCENE_CONVENTIONS.md) — à appliquer sur **chaque** nouvelle scène (HudPanel, RoundEnd, etc.).

Voir `architecture-et-plan-prs.md` § PR UI Composition.

---

### PR2 — Découpage UI in-game

**Objectif :** Extraire Shop, RoundEnd, Table en modules GDScript ; ajouter bouton **Quitter la partie** (haut droite).

**État :** **Terminé** (2026-05-30).

**Fichiers créés :**

```text
godot/scripts/ui/
├── ui_constants.gd       # couleurs / constantes partagées
├── game_chrome.gd        # bouton quitter + confirmation (CanvasLayer 70)
├── shop_overlay.gd       # ShopOverlay (CanvasLayer 60)
├── round_end_overlay.gd  # RoundEndOverlay (Control, parent = trick_panel)
└── table_view.gd         # TableView (sièges, pli, scoreboard)
```

**Résultat :** `main.gd` réduit de **~2 340 → ~1 147 lignes** (objectif < ~1 200 atteint). Hand cards / bridge / HUD / event pump restent dans `main.gd`.

**i18n ajouté :** `ui.game.quit`, `ui.game.quit_confirm`, `ui.common.yes`, `ui.common.no`, `ui.shop.skip`, `ui.round_end.continue`.

**Quitter :** envoie `{"type":"quit"}` au bridge, réinitialise l'UI, retour menu via `GameFlow.return_to_main_menu()` (PR Menu).

**Hors scope PR2 :** HandView scène dédiée, GameFlow (→ PR Menu), écran d'accueil (→ PR Menu).

Voir [`architecture-et-plan-prs.md` §4 PR2](architecture-et-plan-prs.md).

---

### PR Menu — Écran d'accueil ✅

**Objectif :** Menu « QUEEN — TERMINAL DRAMATIC » comme porte d'entrée ; autoload `GameFlow` pour changer de scène ; layout gothique thémable.

**État :** **Terminé** (2026-05-30). Spec : [`architecture-et-plan-prs.md` §4 PR Menu](architecture-et-plan-prs.md).

**Fichiers créés :**

```text
godot/scenes/main_menu/
├── MainMenu.tscn
├── layouts/GothicMainMenuLayout.tscn
└── widgets/GothicHomeMenuButton.tscn, MenuButton.tscn, NewsPanel.tscn, SocialPanel.tscn
godot/scenes/game/GameTable.tscn          # ex-main.tscn
godot/scripts/core/GameFlow.gd            # autoload
godot/scripts/ui/MainMenuController.gd
godot/scripts/ui/gothic_home_menu_button.gd
godot/scripts/ui/menu_icon_atlas.gd
godot/scripts/ui/menu_button.gd
godot/scripts/ui/menu_theme_stub.gd
godot/assets/themes/gothic/sprites/layout_accueil_no_menu.png
godot/assets/themes/gothic/sprites/hud_home_bouton_background.png
godot/assets/themes/gothic/ui_icons_master_gothic.png
```

**V1 livré :**
- F5 → `MainMenu.tscn` (plus la table directement)
- **NOUVELLE RUN** → `GameFlow.start_new_run()` → `GameTable.tscn` (Connecter / Lancer bridge / Nouvelle run inchangés)
- **Quitter** depuis la table → `GameFlow.return_to_main_menu()`
- CODEX / RELIQUES / STATISTIQUES → disabled + tooltip `ui.common.coming_soon`
- OPTIONS → dialog stub (`ui.main_menu.options_stub`)
- i18n `ui.main_menu.*`, `ui.common.coming_soon`, `ui.common.ok`
- Colonne droite masquée v1 (`RightColumnPlaceholder` documenté pour actus/DLC)
- Fond `layout_accueil_no_menu.png` (sans boutons baked) + colonne gauche **dynamique**
- `GothicHomeMenuButton.tscn` modulaire (cadre `hud_home_bouton_background.png` + icône atlas `ui_icons_master_gothic.png` + label i18n)
- `MenuIconAtlas.gd` — grille 5×5, constantes par icône (couronne, livre, amulette…)
- `QueenMenuButton.tscn` conservé pour autres écrans / barre HUD (`SpriteUI`)

**Hors scope v1 :** ThemeRegistry complet, colonne actus visible, musique finale, stats réelles, auto-bridge (PR3).

---

### Écran d'accueil + navigation

**Statut :** **Terminé** (PR Menu)

**Implémenté :**
- `MainMenu.tscn` — point d'entrée F5 (`project.godot` run/main_scene)
- `GameFlow` autoload (`start_new_run`, `return_to_main_menu`)
- `GothicMainMenuLayout.tscn` — fond sans menu baked + colonne gauche 5× `GothicHomeMenuButton`
- Thémable via `ThemeRegistry` + `theme.gothic` (MenuThemeStub deprecated wrapper)

---

### Bouton « Quitter la partie »

**Statut :** **Terminé** (PR2)

**Implémenté :**
- `GameChrome` — coin haut-droit pendant une run active
- Clés `ui.game.quit`, `ui.game.quit_confirm`, `ui.common.yes`, `ui.common.no`
- Bridge `quit` + reset UI ; retour menu via `GameFlow.return_to_main_menu()` ✅ (PR Menu)

---

## 6. Décisions d'architecture

### Python reste moteur autoritaire

| | |
|---|---|
| **Quoi** | Aucune migration complète GDScript avant stabilisation UI/content |
| **Pourquoi** | ~149 tests pytest, simulations balance, bridge fonctionnel |
| **Impact** | Godot = présentation ; règles dans `src/core/` uniquement |

---

### Pas de migration moteur maintenant

| | |
|---|---|
| **Quoi** | Hybrid Python + Godot conservé Phase A |
| **Pourquoi** | Coût port ~semaines ; UI encore en mouvement |
| **Impact** | Butler + LocalEngine plus tard ; swap derrière interface |

---

### Content data-driven + IDs namespacés

| | |
|---|---|
| **Quoi** | `opponent.accountant`, `relic.blood_pact`, clés i18n `*.name` |
| **Pourquoi** | DLC, traduction, pas de texte hardcodé |
| **Impact** | PR1 pose le pattern ; source JSON unique ✅ (`content/` repo root) |

---

### i18n par clés dès PR1 (nouveau code)

| | |
|---|---|
| **Quoi** | `I18n.tr_key()` + `fr.csv` ; fallback warning, pas de crash |
| **Pourquoi** | Éviter dette traduction |
| **Impact** | `main.gd` existant migré progressivement PR1b/PR2 |

---

### State machine après découpage UI ✅

| | |
|---|---|
| **Quoi** | PR4 livré — `GamePhaseMachine` + phases sous `godot/scripts/core/phases/` |
| **Pourquoi** | Extraire shop/table d'abord ; FSM sur base stable |
| **Impact** | Remplace `_run_active`, `_pending_shop_payload` ; buffer boutique explicite RoundEnd → Shop |

---

### GameFlow + menu comme porte d'entrée

| | |
|---|---|
| **Quoi** | ✅ PR Menu livré : `MainMenu.tscn` + autoload `GameFlow` ; F5 → menu |
| **Pourquoi** | Identité produit ; navigation claire ; base multi-thème |
| **Impact** | `project.godot` main_scene → MainMenu ; quit → `return_to_main_menu()` |

---

### Menu = layout thémable

| | |
|---|---|
| **Quoi** | Même principe que table/shop — `GothicMainMenuLayout`, futur SNES |
| **Pourquoi** | Thème SNES = écran titre différent sans toucher gameplay |
| **Impact** | §9 ThemeData inclut `main_menu_*` ; pas d'assets hardcodés |

---

### Thèmes / layouts / sons (post PR Menu)

| | |
|---|---|
| **Quoi** | ThemeData, SoundPackData, layouts jeu **et menu** — §9 plan archi |
| **Pourquoi** | Maquette SNES = layouts dédiés |
| **Impact** | PR Theme Foundation ✅ ; SNES prototype reste à faire |

---

### Gameplay indépendant du thème (acté 2026-05-30)

| | |
|---|---|
| **Quoi** | Moteur = IDs abstraits (`augment.*`, `event.*`, `effect_id`) ; thème = i18n + assets |
| **Pourquoi** | SNES / gothique / DLC sans toucher Python ; même mécanique, autre habillage |
| **Impact** | §10 archi ; pas de noms « Lune sanglante » dans `run_session.py` |
| **Statut** | ✅ Règle documentée — implémentation Augments / ModifierRegistry **non commencée** |

---

### Économie fin de manche v2 (validé, non implémenté)

| | |
|---|---|
| **Quoi** | Or = base + bonus **classement** + bonus **maîtrise** (peu de pénalités) |
| **Aujourd'hui** | `award_round_gold` : or = pénalités × 1 — le classement n'influence pas l'or |
| **Pourquoi** | « Bien jouer = meilleure économie » ; contraste 1er vs dernier |
| **Impact** | PR Economy v2 (Python + pytest) après PR4 — voir §10.2 |

---

### Augments ≠ reliques (validé, non implémenté)

| | |
|---|---|
| **Quoi** | Couche « Jokers Balatro » : 3–5 slots, boutique, raretés, `effect_id` abstrait |
| **Reliques** | Objets inventaire — déjà en place (`relic.*`, 8 effets) |
| **Augments** | Modificateurs de run — futur `augment.*` + `augments.py` |
| **Impact** | PR Augments v1 après économie v2 + source JSON — voir §10.4 |

---

### Priorités gameplay post-PR4 (Rang S → C)

| Rang | Système |
|------|---------|
| **S** | Économie manche v2 · écran fin de run · connaissance adversaires |
| **A** | Augments pilote · ModifierRegistry |
| **B** | Run modifiers (1/3) · events table illustrés |
| **C** | Reliques avancées · éditions augments |

Détail : [`architecture-et-plan-prs.md` §10.7](architecture-et-plan-prs.md).

---

## 7. Problèmes rencontrés

### Bridge Python stale (port 8765)

**Symptôme :** HUD vide, events manquants, ancien code en mémoire.  
**Cause :** Processus bridge non redémarré après edit Python.  
**Solution :** `kill_bridge_port.ps1` + relance ; à terme auto-bridge PR3.

---

### Overlay boutique effaçait fin de manche

**Symptôme :** Écran victoire disparaissait à l'ouverture shop.  
**Cause :** `InputRequired` shop appelait `_clear_input_ui()` trop agressivement.  
**Solution :** Buffer round-end jusqu'à « Vers la boutique ».  
**Suivi :** ✅ PR4 — transitions explicites `RoundEndPhase` → `ShopPhase` ; `InputBlockedPhase` pour verrou bridge.

---

### RelicFeedback — parse error Godot

**Symptôme :** `Could not find type RelicFeedback`.  
**Cause :** Script créé hors éditeur ; `class_name` non résolu au parse de `main.gd`.  
**Solution :** `preload("res://scripts/relic_feedback.gd")` + `_ready()` au lieu de `_init()`.

---

### Duplication contenu Python / Godot

**Symptôme :** Profils / citations dans `personality_profiles.py` **et** `main.gd`.  
**Cause :** Fallback client + bridge capability.  
**Solution prévue :** PR1 registry + source JSON unique post-PR2.

---

### `main.gd` monolithique

**Symptôme :** ~2 340 lignes (PR2 avant), maintenance difficile.  
**État PR2 :** extrait Shop / RoundEnd / Table → **~1 147 lignes** ; Hand + bridge encore dans `main.gd`.

---

## 8. Dette technique

| Dette | Risque | Mitigation planifiée |
|-------|--------|----------------------|
| `main.gd` ~1 147 lignes (était ~2 340) | Hand/bridge encore centralisés | HandView PR2b / PR3 |
| Contenu dupliqué Python/Godot | Drift DLC / i18n | ✅ Source JSON unique (`content/`) — ModifierRegistry à suivre |
| Textes FR hardcodés composants extraits | Traduction coûteuse | PR1b migration `ui.*` restants |
| `_provisional_trick_winner()` Godot | Affichage ≠ moteur | Supprimer avec LocalEngine |
| Lancement bridge manuel | Friction dev | Auto-bridge PR3 ✅ (`Butler.AUTO_START_BRIDGE`) |
| 0 test GUT Godot | Régressions UI | GUT post PR3 |
| F5 démarre directement en jeu (pas de menu) | UX prototype, pas produit | ✅ PR Menu |
| Icônes menu accueil (atlas 64×64) | Crop / affichage Godot pas au point | Reprendre avec PNG source artiste ou slices individuelles |
| Quitter sans retour menu | Retour connect seulement | ✅ GameFlow PR Menu |
| Fins de ligne CRLF sur `.gd` | Godot : parse error `\r` | **LF obligatoire** — voir archi §2.3, `godot/README.md` |

---

## 7bis. Conventions éditeur (LF)

Tous les fichiers texte du repo (**Python, GDScript, JSON contenu, Markdown**) doivent être en **LF**, pas CRLF.

- **Symptôme Godot :** `Parser Error: Stray carriage return character in source code` (souvent ligne 1 d’un `.gd` édité sous Windows).
- **Correctif :** rouvrir le fichier, passer en LF, sauvegarder ; ou renormaliser le dossier `godot/scripts/`.
- **Prévention :** `"files.eol": "\n"` dans Cursor/VS Code ; ne pas laisser Git convertir en CRLF à la checkout (`core.autocrlf` / `.gitattributes` `*.gd text eol=lf` si besoin).

---

## 9. Roadmap

### Court terme (acté)

```text
PR1  ContentRegistry pilote ✅
PR2  Découpage UI in-game + bouton « Quitter la partie » ✅
PR Menu  Écran d'accueil + GameFlow (layout gothique thémable)
PR3  Butler + BridgeEngine (+ auto-bridge optionnel) ✅
PR4  State machine phases
```

### Moyen terme

```text
PR UI Composition  Shop → HUD → Table → Hand → overlays (en cours)
PR4              State machine phases
PR Economy v2    Or fin de manche : classement + maîtrise (§10.2) ✅
PR Run End       Écran fin de run ✅
PR Knowledge v1  Observations adversaires persistantes (§10.6) ✅
PR1b             Généraliser contenu + pack expansion_01 test
Source JSON      content/ partagé Python + Godot + ModifierRegistry ✅
PR Augments v1   3–5 modificateurs de run, boutique (§10.4) ✅
PR Events illustrés (event.* data-driven) ✅
Cartes cachées visuelles
```

### Long terme

```text
PR Run Modifiers   Choix 1/3 pré-manche (§10.5) ✅
PR SNES Theme Prototype (§9.8)
DLC (content packs + themes)
LocalEngine (port moteur GDScript module par module)
Python simulations conservées optionnellement pour balance
```

---

## 10. Journal chronologique

*(Ajouter une entrée à chaque PR / étape importante — du plus récent au plus ancien.)*

---

### 2026-06-01 — PR UI Composition : `Shop.tscn`

**Fait :**
- `godot/scenes/ui/Shop.tscn` — arbre boutique (dimmer, fond, slot reliques, feedback) éditable dans l’éditeur
- `shop_overlay.gd` — `@onready` + `ShopOverlay.create()` ; offres dynamiques inchangées (`RelicWidget` instancié)
- `main.gd` — instancie la scène au lieu de `ShopOverlay.new()`

**Prochaine étape :**
- `HudPanel.tscn` ou sprites SNES (parallèle)

---

### 2026-05-31 — Cartes cachées visuelles (halo « Voilée »)

**Fait :**
- `card_widget.gd` / `card_widget.tscn` : dos teinté + overlay violet + bordure lumineuse + label i18n `ui.card.hidden_veil`
- Main joueur : cartes `hidden: true` du bridge restent jouables mais visuellement distinctes

**Prochaine étape :**
- Sprites SNES in-game ou migration thème table/HUD

---

### 2026-05-31 — PR Events illustrés (`event.*`)

**Fait :**
- 3 JSON `content/base/events/` (`table_talks`, `cold_eyes`, `hunger_at_table`) + clés `fr.json`
- Python `load_all_events`, `ModifierRegistry` events + lookup legacy id (`table_talks` → `event.table_talks`)
- Bridge `TableEventTriggered` : `content_id`, `name_key`, `title`, `art_key`
- Godot `EventData.gd`, `ModifierRegistry` events, `ThemeRegistry.resolve_event_art`
- `main.gd` : `%EventTitle` + `%EventArt` depuis payload ; placeholders PNG gothic/events/
- Tests `test_table_events_content.py` + extension `test_modifier_registry` / bridge

**Prochaine étape :**
- Cartes cachées visuelles (halo « Voilée ») ou sprites SNES in-game (roadmap)

---

### 2026-05-31 — PR Run Modifiers (§10.5)

**Fait :**
- 3 JSON pilotes `content/base/run_modifiers/` + clés `fr.json`
- Python `run_modifiers.py`, `ModifierRegistry` run_modifiers, `RunState.active_round_modifier_id`
- `run_session` : offre après boutique dès `round_index >= 1` ; effets `double_penalty_points`, `reduced_round_gold`, `heat_gain_on_trick_win`
- Événements `RunModifierPhaseStarted` / `RunModifierChoiceMade` + bridge `InputRequired` `run_modifier`
- Godot `run_modifier_overlay.gd`, phase `RUN_MODIFIER`, actions `choose_run_modifier_option` / `skip_run_modifier`
- Tests `test_run_modifiers.py`

**Prochaine étape :**
- PR Events illustrés (`event.*`)

---

### 2026-06-01 — PR SNES in-game theme foundation

**Fait :**
- `ThemeGameAssets.gd` + `gothic_game_assets.tres` / `snes_game_assets.tres` — sprites table, HUD, cartes, portraits, boutique + couleurs UI
- `ThemeRegistry` : `get_active_game_assets`, `resolve_game_asset_path`, `resolve_portrait`, `resolve_shop_background`, `get_game_color`
- `GameTableThemeBinder` — HUD patch + table felt + fond depuis le thème actif
- `UiConstants` : getters thématiques (`color_text()`, `shop_background_path()`, etc.) ; usages migrés dans table, shop, round/run end, main
- `card_widget.gd`, `relic_widget.gd`, `sprite_ui.gd` — textures depuis ThemeRegistry (plus de preload gothique hardcodé pour les couleurs)
- Dossier `assets/themes/snes/sprites/` (placeholders copiés gothic) + `ART_PROMPTS.md` (prompts pixel art SNES)

**Placeholder vs réel :**
- Placeholder : PNG gothic copiés dans le dossier SNES ; `snes_game_assets.tres` pointe déjà vers les bons chemins
- Réel : remplacer les PNG selon `ART_PROMPTS.md` (640×480 boutique, 32×32 suits, etc.)

**Prochaine étape :**
- Générer / intégrer les vrais sprites SNES pilotes ; ajuster `shop_bg_texture_size` si besoin

---

### 2026-05-31 — PR SNES Theme Prototype (Option B — placeholders)

**Fait :**
- `theme.snes` + `sound_pack.snes` (stub) dans `godot/content/base/`
- `SnesMainMenuLayout.tscn` — palette bleu/violet, panneau info, sans assets gothiques
- `ThemeRegistry.get_main_menu_layout_scene()` — routage layout depuis `ThemeData.layout_id`
- `MainMenu.tscn` → `LayoutHost` dynamique ; `MainMenuController` monte le layout actif
- Sélecteur debug **Options → Gothique / SNES** ; persistance `user://active_theme.txt`
- `main.gd` : `TableFelt` via `ThemeRegistry.resolve_texture(theme.table_background)` si défini
- Placeholders PNG `assets/themes/snes/placeholders/` (menu, bouton, table)
- i18n `theme.snes.name` + clés sélecteur thème

**Placeholder vs réel :**
- Placeholder : couleurs unies 64×64 / 320×240, icônes menu encore gothiques, HUD inchangé
- Réel (PR ultérieure) : remplacer chemins dans `snes.tres`, sprites 16-bit, `SnesGameLayout`

**Prochaine étape :**
- Sprites SNES pilotes (table, HUD, cartes, portraits) ; `SnesGameLayout.tscn`

---

### 2026-05-31 — PR Theme Foundation

**Fait :**
- `ThemeData.gd`, `SoundPackData.gd` — ressources thème + sons
- Autoloads `ThemeRegistry.gd`, `AudioManager.gd` (boot log, fallback, stub audio)
- `godot/content/base/themes/gothic.tres` + `sound_packs/gothic_sounds.tres`
- Migration menu : `GothicHomeMenuButton`, `MainMenuController` via ThemeRegistry
- `MenuThemeStub` → wrapper deprecated déléguant à ThemeRegistry
- i18n `theme.gothic.name`

**Prochaine étape :**
- PR SNES Theme Prototype (layout + assets + sélecteur debug)

---

### 2026-05-31 — PR Augments v1 + ModifierRegistry

**Fait :**
- Python `ModifierRegistry` (`src/content/modifier_registry.py`) + `load_all_augments()` ; 5 JSON pilotes `content/base/augments/`
- `src/core/augments.py` — 3 slots max, `RunState.augments` (content ids), 5 effets : `gold_per_relic_owned`, `bonus_gold_on_clean_round`, `shop_gold_discount`, `bonus_gold_on_first_place`, `flat_gold_per_round`
- Boutique : jusqu'à 3 choix (2 reliques + 1 augment si slot libre) ; `AugmentEffectTriggered` + sérialisation bridge
- Godot `ModifierRegistry.gd` autoload + badge `ui.shop.augment` dans `shop_overlay.gd`
- Stubs `content/base/run_modifiers/`, `content/base/events/` (README only)
- Tests `test_modifier_registry.py`, `test_augments.py` — **180 pytest** verts

**Docs :** §3 checklist, archi §10 ordre technique, `content/README.md`

---

### 2026-05-31 — Source JSON unique : content/ partagé Python + Godot

**Fait :**
- `content/base/` — 3 adversaires + 2 reliques pilotes en JSON canonique (repo root)
- `content/localization/fr.json` — clés `opponent.*`, `relic.*`, `knowledge.*`
- Python `src/content/` — `paths`, `loader`, `registry`, `localization` ; `personality_profiles.py` lit JSON + fr.json
- Godot `ContentRegistry.gd` — charge JSON repo root (JSON-primary) ; `.tres` fallback éditeur
- Godot `I18n.gd` — merge `content/localization/fr.json` ; `fr.csv` réservé aux clés `ui.*`
- Tests `tests/test_content_registry.py`

**Docs :** checklist §3, décision archi §6 ✅, `content/README.md`

---

### 2026-05-31 — PR Knowledge v1 : progression observations adversaires (Godot)

**Fait :**
- `KnowledgeStore.gd` autoload — `user://knowledge_progress.json`, confrontations + `unlocked_knowledge` par `opponent.*`
- `OpponentData` — `knowledge_entry_keys`, `knowledge_unlock_thresholds` ; popup via `get_visible_observations`
- `OpponentDetailPopup` — observations verrouillées (`???`) + indice confrontations
- `main.gd` — `record_run_opponents` sur `RunSessionEnded` (ids depuis `players_detail`)
- `ContentRegistry` — `get_opponent_by_player_name` / `get_opponent_by_id`
- Seuils `[1,2,3,4,5]` sur widow / butcher / accountant + 1 secret `knowledge.*` par profil

**Docs :** checklist §2 Godot, roadmap PR Knowledge ✅

---

### 2026-05-31 — PR Run End : Écran fin de run (Godot)

**Fait :**
- `RunEndPhase.gd` — phase `RUN_END`, payload `RunSessionEnded`, actions menu / nouvelle run
- `RunEndOverlay` — stats finales, raison de fin i18n, boutons Retour au menu / Nouvelle run
- `GamePhaseMachine` — `set/get/clear_run_end_payload`, `should_show_run_end()`
- `main.gd` — overlay piloté par phase ; signaux menu → GameFlow, nouvelle run → bridge
- Clés i18n `ui.run_end.*` dans `fr.csv`

**Docs :** checklist §2 Godot, roadmap PR Run End ✅

---

### 2026-05-30 — Review design gameplay (§10)

**Décisions documentées (pas encore codées) :**
- Règle : gameplay abstrait, thème = présentation uniquement
- Économie manche v2 : base + classement + maîtrise (remplace formule actuelle or × pénalités)
- Augments (`augment.*`) comme couche Jokers — distinct des reliques
- ModifierRegistry : augments, run_modifiers, events — IDs + `effect_id`
- Priorités Rang S→C intégrées roadmap post-PR4

**Docs :** `architecture-et-plan-prs.md` §10, `STATUS_DEVELOPMENT.md` §6

**Suite actée :** Rang S (économie, fin de run, knowledge)

---

### 2026-05-30 — PR4 : State machine phases

**Fait :**
- `GamePhaseMachine.gd` — enum phases, `transition_to()`, signaux `phase_changed` / `shop_continue_ready_changed`
- Phases : Boot, Connecting, RunPlaying, RoundEnd, Shop ; `InputBlockedPhase` (verrou transversal)
- `main.gd` : booléens `_run_active` / `_pending_shop_payload` supprimés ; overlays pilotés par phase
- Buffer boutique préservé : `InputRequired` shop → `RoundEnd` → continue → `Shop`
- Diagramme mermaid dans `godot/README.md`
- 149 pytest OK (Python inchangé)

**Prochaine étape :**
- PR Economy v2 (Rang S)

---

### 2026-05-30 — PR3 : Butler + BridgeEngine

**Fait :**
- `GameEngine.gd` — interface RefCounted (start_run, play_card, shop, quit, connect/disconnect)
- `BridgeEngine.gd` — wrap `BridgeClient`, seul module qui formate les actions JSON TCP
- `Butler.gd` autoload — point d'entrée unique (`request_*`), forward signaux bridge
- `main.gd` migré : plus d'appels directs `send_action` ; setup via `Butler.setup_bridge_client`
- Auto-bridge au `_ready` GameTable : `Butler.AUTO_START_BRIDGE = true` (launch + connect)
- Boutons barre haute (Lancer bridge, Connecter, Nouvelle run) conservés
- 149 pytest OK

**Prochaine étape :**
- PR Economy v2 (Rang S)

---

### 2026-05-30 — PR Menu : boutons accueil modulaires (sprites gothiques)

**Fait :**
- Fond menu → `layout_accueil_no_menu.png` (art sans boutons baked)
- `GothicHomeMenuButton.tscn` + `MenuIconAtlas.gd` (icône changeable via `icon_grid`)
- Assets : `hud_home_bouton_background.png`, `themes/gothic/ui_icons_master_gothic.png`
- Colonne gauche : NOUVELLE RUN, CODEX, RELIQUES, STATISTIQUES, OPTIONS
- `MenuThemeStub` : chemins centralisés menu + icônes

**Prochaine étape :**
- PR SNES Theme Prototype (`ThemeRegistry` actif ; migration table/HUD reste pour SNES PR)

---

### 2026-05-30 — PR Menu : écran d'accueil + GameFlow

**Fait :**
- Autoload `GameFlow.gd` (`start_new_run`, `return_to_main_menu`)
- Scènes `MainMenu.tscn`, `GothicMainMenuLayout.tscn`, `MenuButton.tscn`, placeholders News/Social
- `GameTable.tscn` (copie de `main.tscn`) ; F5 → menu
- `MainMenuController.gd` + i18n `ui.main_menu.*`
- Quit depuis table → retour menu
- 149 pytest OK

**Prochaine étape :**
- PR3 Butler + BridgeEngine

---

### 2026-05-29 — Spec PR Menu + quitter partie (doc)

**Fait :**
- Plan PR Menu intégré (`architecture-et-plan-prs.md` §4)
- Bouton quitter → PR2 ; menu + `GameFlow` → PR Menu
- Menu = layout thémable (§9 `main_menu_*`)
- Clés i18n `ui.main_menu.*`, `ui.game.quit`

**Prochaine étape :**
- Implémenter PR2

---

### 2026-05-29 — PR1 ContentRegistry pilote

**Fait :**
- `I18n.gd` + `fr.csv` (clés opponent.* / relic.*)
- `ContentRegistry` autoload (scan, boot log, doublons, assets manquants)
- 3 `.tres` adversaires + 2 reliques pilotes
- Intégration `main.gd` (popup, gaze, victory quote, HUD reliques fallback)
- 149 tests pytest verts

**Prochaine étape :**
- PR2 découpage UI + quitter

---

### 2026-05-29 — Documentation architecture + statut

**Fait :**
- Plan PR1–PR4 validé équipe (`architecture-et-plan-prs.md`)
- i18n clés, IDs namespacés, RelicData complet, I18n.gd
- Section thèmes SNES / SoundPack / layouts (§9)
- Création de ce fichier `STATUS_DEVELOPMENT.md`

**Décisions :**
- PR1 reste minuscule ; ne pas élargir le scope
- Thèmes hors PR1–PR4

**Prochaine étape :**
- Implémenter PR1 ContentRegistry pilote

---

### 2026-05 (sessions récentes) — Godot Phase A polish

**Fait :**
- Feedback reliques flottant (`relic_feedback.gd`, events Python)
- Or debug `debug_starting_gold`
- Écran fin de manche + buffer avant boutique
- Shop overlay (fond, or insuffisant, reliques slot)
- Layout table (main bas, panneau événement étroit)
- Popup adversaire + `players_detail` bridge
- Fix `RelicFeedback` preload

**Problèmes :**
- Round-end vs shop overlay (résolu)
- Bridge stale récurrent (workflow : redémarrer bridge)

---

### Antérieur — Fondations MVP

**Fait :**
- Core Python headless complet (run, reliques, shop, heat, chelem, table events)
- Bridge TCP Godot Phase A
- Client Godot jouable (connect, run, cartes, boutique)
- Suite pytest (~149 tests)
- Simulations et rapports balance

---

## 11. Commandes utiles (reprise rapide)

```powershell
# Tests moteur + bridge
cd c:\Projects\Queen\src
python -m pytest tests/ -q

# Bridge
cd c:\Projects\Queen\godot
.\launch_bridge.ps1

# Godot : ouvrir godot/project.godot → F5 → Connecter → Nouvelle run

# Manche terminal (sans Godot)
cd c:\Projects\Queen
.\play.ps1
```

---

## 12. Fichiers clés

| Zone | Fichiers |
|------|----------|
| Moteur run | `src/core/run_session.py`, `src/core/run.py` |
| Reliques | `src/core/relics.py` |
| Bridge | `src/interfaces/godot_bridge.py`, `godot/scripts/bridge_client.gd` |
| Client UI | `godot/scripts/main.gd` (~1 147 lignes), `godot/scenes/main.tscn` |
| UI modules PR2 | `godot/scripts/ui/` (game_chrome, shop_overlay, round_end_overlay, table_view, ui_constants) |
| Profils | `src/core/personality_profiles.py` |
| Tests bridge | `tests/test_godot_bridge.py` |
| Plan archi | `docs/architecture-et-plan-prs.md` |
| Statut dev | `docs/STATUS_DEVELOPMENT.md` |
| ContentRegistry | `godot/scripts/core/ContentRegistry.gd` |
| i18n | `godot/scripts/core/I18n.gd`, `godot/localization/fr.csv` |

---

*Maintenir ce document à jour est obligatoire pour considérer une PR comme terminée.*
