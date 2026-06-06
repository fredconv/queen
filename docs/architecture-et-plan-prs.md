# Queen — État actuel & plan d’architecture

Document de partage pour l’équipe dev.  
**Objectif :** décrire où en est le projet, où on va, et un plan d’implémentation incrémental — **sans migration moteur Python → GDScript immédiate**.

**Priorité immédiate :** gameplay **Rang S** (économie fin de manche v2, écran fin de run, connaissance adversaires).

---

## 0. Validation équipe (retour collègue)

**Plan validé.** Points confirmés :

- ✅ Ne **pas** migrer le moteur Python → GDScript maintenant
- ✅ Python reste moteur autoritaire ; Godot = présentation
- ✅ Réduire `main.gd` (trop gros, risque maintenance)
- ✅ `ContentRegistry` + contenu data-driven (adversaires, reliques, events)
- ✅ `Butler` comme point d’entrée unique (PR3)
- ✅ State machine **après** le découpage UI (PR4)

**Ordre acté :**

```text
1. ContentRegistry + Resources   ← PR1 ✅
2. Découpage UI in-game          ← PR2 (+ bouton « Quitter la partie »)
3. Écran d'accueil + GameFlow    ← PR Menu ✅
4. Butler + BridgeEngine         ← PR3 ✅
5. State machine                 ← PR4
6. Thèmes / SNES / sons          ← PR Theme (§9)
```

**Ajustement PR1 :** ne pas migrer tout le contenu d’un coup. Pilote uniquement, prouver le pattern, **généraliser ensuite**.

**Risque identifié :** duplication Python / Godot tant qu’il n’y a pas de **source de vérité unique** pour le contenu → voir §3.5.

**Retour review v2 (validé) :**

- ✅ PR1 minuscule, PR2 priorité dette — inchangé
- ✅ **Log au boot** du `ContentRegistry` (counts, doublons, assets manquants)
- ✅ **Garde-fou IDs dupliqués** : erreur claire si deux fichiers déclarent le même `id`
- ✅ **i18n dès la structure PR1** : clés de traduction, pas de texte hardcodé pour le nouveau code (voir §3.6)

**Retour review v3 (validé — plan prêt à lancer) :**

- ✅ Renommer helper `TrKeys.gd` → **`I18n.gd`** (ou `Localization.gd` — préférer `I18n.gd`)
- ✅ **Fallback traduction** : clé manquante → warning + clé brute en debug, jamais de crash en build
- ✅ **`RelicData` complet dès PR1** : `sprite`, `rarity`, `cost_hint`, `effect_id`, etc. (boutique future-proof)
- ✅ **Lancer PR1 tel quel** — ne pas ajouter de scope

**Thèmes visuels / SNES / sons :** documentés en **§9** — hors PR1–PR4, après PR Menu / Butler.

**Écran d'accueil + quitter partie :** documentés en **§4 PR Menu** et **§4 PR2** — voir aussi `STATUS_DEVELOPMENT.md`.

---

## 1. Résumé en une phrase

Queen est un roguelite de levées (inspiré Hearts) : le **moteur de jeu est en Python headless** (règles, IA, scoring, reliques, run), le **client Godot 4** affiche la table et communique via un **bridge TCP JSON**. Le client grossit vite (`main.gd` ~2 100 lignes) ; la prochaine étape est de **séparer moteur / contenu / UI** pour faciliter les futures mises à jour et DLC.

---

## 2. État actuel

### 2.1 Vue d’ensemble

```
┌─────────────────────────────────────────────────────────────┐
│  Godot 4 (GDScript) — Phase A : présentation seulement      │
│  scenes/main.tscn + scripts/main.gd (~2 100 lignes)         │
│  BridgeClient → TCP 127.0.0.1:8765                          │
└──────────────────────────┬──────────────────────────────────┘
                           │ JSON lines (actions / events)
┌──────────────────────────▼──────────────────────────────────┐
│  Python — moteur autoritaire                                  │
│  python -m interfaces.godot_bridge_tcp  (depuis godot/)       │
│       ↓                                                       │
│  interfaces/godot_bridge.py  →  core/*  (run, run_session…)   │
└─────────────────────────────────────────────────────────────┘
```

| Couche | Rôle | Langage |
|--------|------|---------|
| **Core** | Cartes, plis, scoring, Heat, Chelem, IA, reliques, boutique, run | Python (`src/core/`) |
| **Bridge** | Sérialise événements, gère `InputRequired`, HUD snapshots | Python (`src/interfaces/`) |
| **Client Godot** | Table, main, shop, popups, feedback reliques | GDScript (`godot/scripts/`) |
| **Tests** | ~149 tests pytest (règles, IA, bridge, run session) | Python (`tests/`) |
| **Simulations** | Balance, archétypes, rapports batch | Python (`src/simulations/`) |

### 2.2 Arborescence repo (simplifiée)

```text
Queen/
├── src/                          # Moteur Python headless
│   ├── core/                     # ~27 fichiers — logique de jeu
│   │   ├── card.py, deck.py, trick.py, scoring.py
│   │   ├── heat.py, chelem.py, economy.py, resilience.py
│   │   ├── relics.py             # 8 reliques + RunState
│   │   ├── shop.py, table_events.py
│   │   ├── run.py                # manche (plis)
│   │   ├── run_session.py        # run complète (boutique, fin)
│   │   ├── personality_profiles.py
│   │   └── ai/                   # accountant, butcher, widow, fool
│   ├── interfaces/
│   │   ├── protocol.py           # Contrat Phase A / B / C
│   │   ├── godot_bridge.py
│   │   ├── godot_bridge_tcp.py
│   │   └── event_serialization.py
│   └── simulations/              # outils balance (hors client joueur)
├── godot/                        # Client Godot 4.6
│   ├── scenes/main.tscn          # scène principale
│   ├── scripts/
│   │   ├── main.gd               # ~2 100 lignes — UI + bridge + shop + seats
│   │   ├── bridge_client.gd      # client TCP
│   │   ├── card_widget.gd, relic_widget.gd, relic_tooltip.gd
│   │   ├── opponent_detail_popup.gd, relic_feedback.gd
│   │   └── sprite_ui.gd
│   ├── assets/themes/gothic/sprites/  # pixel art gothique (table, cartes, portraits…)
│   ├── content/base/             # (PR1) opponents/, relics/ — Resources .tres
│   ├── localization/             # (PR1) fr.csv — clés → traductions
│   ├── launch_bridge.bat / .ps1
│   └── README.md
└── tests/                        # ~149 tests pytest
```

### 2.3 Dépendances & lancement

**Prérequis dev :**

- Godot **4.3+** (projet testé en 4.6)
- Python **3** (même interprète que pour pytest)
- Aucune dépendance pip externe approuvée pour le core

**Conventions fichiers (éditeur) :**

| Périmètre | Fin de ligne | Raison |
|-----------|--------------|--------|
| GDScript (`godot/**/*.gd`), scènes `.tscn`, JSON `content/` | **LF** (Unix) | Godot 4 refuse les `\r` → `Parser Error: Stray carriage return character in source code` |
| Python `src/`, `tests/` | **LF** | Cohérence repo, diffs propres |
| Markdown `docs/` | **LF** | Idem |

**À faire côté dev :** Cursor/VS Code → `"files.eol": "\n"` (workspace ou user). Éviter CRLF Windows sur les `.gd`. Si un script Godot ne compile plus après édition, renormaliser en LF (ex. `python -c "..."` ou éditeur « LF » en barre de statut).

**Lancement aujourd’hui (manuel) :**

1. Terminal : `cd godot` → `.\launch_bridge.ps1` (ou `.bat`)
2. Godot F5 → **Connecter** → **Nouvelle run**

Le bridge écoute sur **`127.0.0.1:8765`**. Godot peut aussi lancer le bridge via un bouton (`main.gd` → subprocess + auto-connect), mais ce n’est pas encore le comportement par défaut au boot.

**Actions Godot → Python :**

```json
{"type": "start_run", "seed": 42, "debug_starting_gold": 15}
{"type": "play_card", "index": 1}
{"type": "choose_shop_option", "option": 1}
{"type": "skip_shop"}
{"type": "quit"}
```

**Événements Python → Godot :** flux `GameEvent` sérialisés + `InputRequired` + `HudSnapshot` + `BridgeReady` (voir `src/interfaces/event_serialization.py`).

### 2.4 Ce que Godot fait vs ce que Python fait

| Autorité Python (100 %) | Godot seulement (présentation) |
|-------------------------|--------------------------------|
| Deal, ordre de jeu, coups légaux | Affichage sièges, cartes, HUD |
| Résolution des plis, pénalités | Shop overlay, round-end screen |
| IA (4 personnalités + Heat) | Tooltips reliques, popup adversaire |
| Reliques actives, or, résilience | Feedback flottant reliques (`relic_feedback.gd`) |
| Boutique, fin de run | Logique d’affichage provisoire du gagnant de pli* |

\* `_provisional_trick_winner()` dans `main.gd` duplique partiellement `core/trick.py` **pour l’affichage** — à supprimer quand le moteur sera local.

### 2.5 Duplication de contenu (point d’attention)

Le même contenu « flavor » existe à **deux endroits** :

| Contenu | Python | Godot |
|---------|--------|-------|
| Profils adversaires (style, jauges, citations) | `src/core/personality_profiles.py` | `OPPONENT_PROFILE_BY_NAME` dans `main.gd` |
| Citations de victoire | `personality_profiles.py` + bridge `players_detail` | `VICTORY_QUOTE_BY_NAME` dans `main.gd` |
| Noms / descriptions reliques | `src/core/relics.py` (`RELIC_NAMES`, descriptions) | reçus via bridge (`relic_details`) + fallback UI |

Le bridge envoie déjà `players_detail` et `relic_details` quand il est à jour ; Godot garde des **fallbacks locaux** si le bridge est obsolète. C’est pratique en dev, mais **mauvais pour les DLC** si on continue à dupliquer.

**Décision à moyen terme (post-PR1/PR2) :** une seule source de vérité — fichiers sous `content/` (`.json` et/ou `.tres`) — lue par **Godot et Python**. Tant que PR1 est un pilote Godot-only, la duplication reste acceptable ; elle ne doit pas devenir permanente.

### 2.6 Maturité fonctionnelle (Godot Phase A)

Déjà en place côté client :

- Table 4 joueurs (sièges, portraits, bordures d’état de pli)
- Main en bas (style Balatro), panneau événement étroit
- Boutique overlay (`boutique_background.png`, reliques cliquables, feedback or insuffisant)
- Écran fin de manche (portraits, gagnant, citation, « Vers la boutique »)
- Or debug (`DEBUG_STARTING_GOLD = 15` → bridge)
- Feedback reliques flottant (`RelicEffectTriggered`, Blood Pact, etc.)

Pas encore :

- Panneau événement **illustré** (Chelem, malédiction…)
- Cartes cachées visuellement distinctes (halo « Voilée »)
- Écran fin de **run**
- Auto-launch bridge au F5 par défaut
- Architecture modulaire / content packs

---

## 3. Direction cible (sans tout migrer maintenant)

### 3.1 Principe central

**Séparer le moteur du jeu et le contenu du jeu.**

```text
game_engine/   → règles, orchestration, state machine (Python aujourd’hui, GDScript plus tard)
content/       → adversaires, reliques, events, skins (Resources .tres / JSON)
assets/        → sprites, sons, fonts (déjà godot/assets/)
presentation/  → scènes Godot (Table, Shop, Hand, HUD)
```

**Règle d’or :** l’UI **affiche** et **envoie des intentions** ; elle ne **calcule** pas les règles.

### 3.2 Pattern Butler (orchestrateur)

```text
Godot UI (Controllers)
        ↓
     Butler.gd          ← seul point d’entrée actions joueur
        ↓
  GameEngine (interface)
   ├── BridgeEngine    ← aujourd’hui (TCP Python)
   └── LocalEngine     ← futur (GDScript)
        ↓
   GameState / events
```

Pendant la phase bridge, le Butler **délègue** au Python — il n’implémente pas `CardService.validate_play()` en GDScript.

### 3.3 Content packs & DLC

```text
content/
├── base/
│   ├── opponents/     accountant.tres, butcher.tres, widow.tres
│   ├── relics/
│   ├── events/
│   └── skins/          ← overrides cosmétiques légers (voir aussi §9 Theme vs SkinPack)
├── expansion_01/
│   └── opponents/     cardinal.tres   ← nouveau dossier = nouveau contenu
└── expansion_02/
```

Au boot : **`ContentRegistry`** scanne `content/**/` et fusionne les définitions par `id` stable.

Exemple `OpponentData.tres` :

- `id`, `name_key`, `description_key`, `portrait`, jauges popup (clés ou IDs numériques)
- **`ai_profile`** : `"accountant"` → lien vers module IA Python (puis GDScript)
- **Pas de texte affiché en dur** dans le `.tres` — voir §3.7

Les skins restent **cosmétiques** (aucun impact règles).

### 3.4 IDs stables (obligatoire dès PR1)

Les IDs ne doivent **pas** dépendre du nom affiché (traduction, rename UI). Utiliser un **namespace** stable, aligné sur les IDs Python existants (`RelicId`, `Personality`) :

```text
opponent.accountant
opponent.butcher
opponent.widow
opponent.fool

relic.blood_pact
relic.golden_teeth
relic.velvet_ledger
…

event.chelem_alert
event.cold_eyes
…
```

| Champ Resource | Rôle |
|----------------|------|
| `id` | Clé canonique (`opponent.accountant`) — jamais traduite |
| `name_key`, `description_key`, … | Clés i18n (`opponent.accountant.name`) — voir §3.7 |
| `ai_profile` / `effect_id` | Lien moteur (`accountant`, `blood_pact`) — sans prefix ou mappable |

**Mapping bridge :** le bridge envoie encore des noms joueur (`Accountant`, `Butcher`…). PR1 introduit une table de correspondance `player_name → content id` côté Godot ; à terme le bridge enverra aussi `content_id`.

### 3.5 Source de vérité contenu (moyen terme)

```text
content/                    ← une seule arborescence (repo ou godot/content/)
├── base/opponents/*.json   ← ou .tres exportés / dupliqués en sync
├── base/relics/
└── expansion_01/
        ↓
   Python lit JSON          ← personality_profiles, relics flavor
   Godot lit .tres ou JSON  ← ContentRegistry, UI, DLC
```

**PR1 :** pilote Godot-only acceptable.  
**Après PR2 :** ✅ implémenté — **`content/base/*.json`** à la racine repo, lu par Python et Godot ; `.tres` Godot en fallback éditeur.

### 3.6 Localisation (i18n) — structure dès PR1

Le jeu devra être traduisible **sans refactor massif**. On ne traduit pas encore tout le projet en PR1, mais **on pose les conventions** pour que ajouter une langue = ajouter un fichier.

**Principe :** jamais de texte UI hardcodé dans le code ou les `.tres` pilotes. Toujours **clé → traduction**.

```text
ui.shop.title          → Boutique
ui.shop.skip           → Passer
opponent.accountant.name        → Le Comptable
opponent.accountant.style       → Calculateur
opponent.accountant.description → …
relic.blood_pact.name           → Pacte de Sang
relic.blood_pact.description    → …
```

**Arborescence PR1 (Godot natif CSV) :**

```text
godot/localization/
├── fr.csv          ← langue par défaut (seule langue en PR1)
├── en.csv          ← (PR1b ou plus tard) stub vide / partiel OK
└── README.md       ← convention clés + comment ajouter une langue
```

**Cible moyen terme** (alignée source unique §3.5) :

```text
content/localization/
├── fr.json
├── en.json
└── de.json
```

Godot charge via CSV en PR1 ; migration JSON possible quand Python partagera les mêmes fichiers flavor.

**Dans les `.tres` — ne pas faire :**

```text
display_name = "Le Comptable"
description = "Évite les plis..."
```

**Préférer :**

```text
id = "opponent.accountant"
name_key = "opponent.accountant.name"
style_key = "opponent.accountant.style"
description_key = "opponent.accountant.description"
quote_key = "opponent.accountant.quote"
```

**Reliques — schéma `RelicData` (dès PR1, même pilote) :**

```text
id              # relic.blood_pact
name_key
description_key
flavor_key
sprite          # Texture2D — icône boutique / HUD
rarity          # ex. common, rare, legendary (affichage boutique)
cost_hint       # hint UI seulement — le prix réel reste côté moteur Python
effect_id       # blood_pact — lien moteur
```

**Reliques — clés i18n (exemple) :**

```text
id = "relic.blood_pact"
name_key = "relic.blood_pact.name"
description_key = "relic.blood_pact.description"
flavor_key = "relic.blood_pact.flavor"
```

**UI générique (exemples à centraliser) :**

```text
ui.resources.title
ui.resources.resilience
ui.resources.gold
ui.resources.heat
ui.resources.relics
ui.shop.title
ui.shop.cost
ui.shop.skip
ui.event.title
ui.run.new
ui.run.connect
ui.game.quit
ui.main_menu.play
ui.main_menu.deck
ui.main_menu.relics
ui.main_menu.stats
ui.main_menu.options
ui.main_menu.subtitle
ui.main_menu.tagline
```

**Implémentation Godot :** `TranslationServer` + ressources CSV importées ; autoload **`I18n.gd`** (thin wrapper autour de `tr()`). Locale par défaut : `fr`.

**Convention fallback (obligatoire) :**

| Situation | Comportement |
|-----------|--------------|
| Clé absente du CSV | `push_warning("Missing translation: ui.shop.title")` |
| Build debug / éditeur | Afficher la **clé brute** (`ui.shop.title`) pour repérer l’oubli |
| Build release | Afficher la clé brute ou `[?]` — **ne jamais crasher** |
| Clé vide | Traiter comme absente |

```gdscript
# I18n.gd — comportement attendu
func tr_key(key: String) -> String:
    var text := tr(key)
    if text == key or text.is_empty():
        push_warning("Missing translation: %s" % key)
        return key  # visible en debug ; acceptable en release
    return text
```

**Règle d’équipe (PR1+) :**

> Aucun **nouveau** texte affiché au joueur ne doit être ajouté sans clé de traduction dans `localization/fr.csv`.

Les textes déjà hardcodés dans `main.gd` (~2 100 lignes) ne sont **pas** tous migrés en PR1 — migration progressive en **PR1b / PR2** sur les zones touchées. Le pilote ContentRegistry + popup/tooltip pilotes **doit** être 100 % clés.

**Bridge :** le moteur Python peut encore envoyer des chaînes FR en events ; à terme, envoyer des **clés** (`message_key`) + params, ou laisser Godot traduire côté client à partir de `content_id`.

### 3.7 Migration moteur : plus tard, par modules

| Quand | Quoi |
|-------|------|
| **Maintenant** | Content data-driven + UI modulaire + Butler + bridge |
| **Plus tard** | Port progressif Python → GDScript (trick → round → IA → reliques → run) |
| **Optionnel long terme** | Garder Python pour simulations / balance / CI |

**Ne pas** faire un cutover moteur complet maintenant : ~2 300 lignes de core + ~149 tests pytest + UI en mouvement = risque élevé.

---

## 4. Plan d’implémentation (PR1 → PR Menu → PR4)

Chaque PR est **reviewable**, **testable**, et **ne casse pas** le flux bridge actuel.

**Vue d’ensemble :**

| PR | Nom | Statut |
|----|-----|--------|
| PR1 | ContentRegistry pilote | ✅ Terminé |
| PR2 | Découpage UI in-game + quitter | ✅ Terminé |
| PR Menu | Écran d’accueil + GameFlow | ✅ Terminé |
| PR3 | Butler + BridgeEngine | ✅ Terminé |
| PR4 | State machine phases | ✅ Terminé |

### PR 1 — Pilote contenu : `ContentRegistry` + Resources *(volontairement petit)* ✅

**Statut :** terminé (2026-05-29). Voir `STATUS_DEVELOPMENT.md`.

---

**Scope strict PR1 (ne pas dépasser) :**

| Type | Fichiers pilote | IDs |
|------|-----------------|-----|
| Adversaires | Accountant, Butcher, Widow | `opponent.accountant`, `opponent.butcher`, `opponent.widow` |
| Reliques | Blood Pact, Golden Teeth | `relic.blood_pact`, `relic.golden_teeth` |

**Pas dans PR1 :** Fool, les 6 autres reliques, events, skins, expansion packs, export Python JSON.

**Fichiers créés (Godot) :**

```text
godot/
├── content/base/opponents/
│   ├── accountant.tres
│   ├── butcher.tres
│   └── widow.tres
├── content/base/relics/
│   ├── blood_pact.tres
│   └── golden_teeth.tres
├── localization/
│   └── fr.csv                  # clés pilotes + ui.* de base
├── scripts/core/
│   ├── data/OpponentData.gd
│   ├── data/RelicData.gd
│   ├── ContentRegistry.gd      # autoload
│   └── I18n.gd                 # autoload — tr_key(), fallback traduction
```

**Travail :**

1. Créer `OpponentData` / `RelicData` :
   - `OpponentData` : `id`, `name_key`, `description_key`, `style_key`, `quote_key`, `portrait`, jauges popup…
   - `RelicData` : `id`, `name_key`, `description_key`, `flavor_key`, `sprite`, `rarity`, `cost_hint`, `effect_id`
   - Pas de texte FR dans les Resources.
2. Créer autoload **`I18n.gd`** + `godot/localization/fr.csv` avec les clés des 3 adversaires + 2 reliques pilotes.
3. `ContentRegistry` : scan `res://content/base/opponents/` et `relics/`, index par `id`.
4. **Log au boot** (stdout Godot + optionnel label debug) :

   ```text
   [ContentRegistry] Loaded opponents: 3
   [ContentRegistry] Loaded relics: 2
   [ContentRegistry] Duplicate IDs: none
   [ContentRegistry] Missing assets: none
   ```

5. **Garde-fou doublons :** si deux fichiers déclarent le même `id` → `push_error` explicite + refus de charger le second (ou crash contrôlé en debug). Message type : `Duplicate content id "opponent.accountant" in accountant.tres and cardinal.tres`.
6. **Garde-fou assets :** si `portrait` / `sprite` référencé absent → listé dans `Missing assets` (warning, pas silencieux).
7. Brancher **uniquement** les 3 adversaires pilotes dans le popup — textes via `tr(name_key)`.
8. Brancher **uniquement** les 2 reliques pilotes en fallback tooltip HUD — idem clés.
9. Bridge prime toujours sur `players_detail` / `relic_details` quand présents (mapping `player_name → content id` pour résoudre les clés en fallback).

**Fichiers Python :** aucun changement requis en PR1 (pytest inchangé).

**Critères d’acceptation :**

- [ ] Popup Accountant / Butcher / Widow alimenté par `.tres` + **clés i18n** (FR via `fr.csv`)
- [ ] Tooltips Blood Pact / Golden Teeth via registry en fallback + clés
- [ ] Boot log ContentRegistry visible (counts, doublons, assets manquants)
- [ ] Test manuel : deux `.tres` avec même `id` → **erreur claire** (pas de comportement silencieux)
- [ ] Test manuel : clé i18n absente → **warning** + clé brute affichée, pas de crash
- [ ] `RelicData` pilotes incluent `rarity`, `cost_hint`, `effect_id`, `sprite`
- [ ] `pytest` vert, aucune régression bridge
- [ ] PR reviewable en < ~400 lignes de diff Godot
- [ ] Aucun texte FR **nouveau** hardcodé dans les fichiers PR1

**Après merge PR1 :**

| Suivi | Contenu |
|-------|---------|
| **PR1b** | Fool + 6 reliques + pack `expansion_01/` test + clés i18n associées |
| **PR1b / PR2** | Migrer les strings hardcodées des zones extraites (shop, HUD labels…) vers `ui.*` |

**Hors scope PR1 :** Butler, state machine, extraction scènes, source JSON Python, traduction EN complète, Fool, 6 reliques restantes.

---

### PR 2 — Découpage UI : scènes + controllers *(priorité dette technique)*

**But :** réduire `main.gd` ; une zone = une scène. **C’est la PR qui soulage le plus le projet** — à enchaîner dès que PR1 est mergée.

**Fichiers créés :**

```text
godot/scenes/
├── game/TableView.tscn
├── game/HandView.tscn
├── game/ShopView.tscn
├── game/RoundEndView.tscn
├── ui/HudPanel.tscn
├── ui/GameChrome.tscn          # barre haute : optionnel regroupement
godot/scripts/ui/
├── TableController.gd
├── HandController.gd
├── ShopController.gd
├── HudController.gd
├── RoundEndController.gd
├── GameChromeController.gd     # bouton « Quitter la partie »
```

**Travail :**

1. Extraire **Shop overlay** (~400 lignes) → `ShopView` + `ShopController`.
2. Extraire **Round end overlay** → `RoundEndView`.
3. Extraire construction **sièges / pli** → `TableView` + `HandView`.
4. **`main.gd` devient assembleur** : instancie les vues, route les events bridge.
5. **Bouton « Quitter la partie »** — coin haut-droit de l'écran de jeu :
   - Label via clé `ui.game.quit`
   - Confirmation modale (clé `ui.game.quit_confirm`)
   - Action : envoyer `{"type":"quit"}` au bridge + retour accueil via `GameFlow` (PR Menu ; stub temporaire OK en PR2 si menu pas encore prêt)
   - Ne ferme pas Godot — retour menu ou écran neutre

**Critères d’acceptation :**

- [ ] `main.gd` < ~1 200 lignes (objectif indicatif)
- [ ] Même parcours joueur : connect → run → shop → round end
- [ ] Controllers **n’implémentent aucune règle** (pas de calcul prix boutique, pas de legal moves)
- [ ] Labels des vues extraites passent par clés `ui.*` (pas de nouveaux hardcodes dans Shop/Hud/RoundEnd)
- [ ] Bouton **Quitter la partie** visible en haut à droite pendant une run ; bridge reçoit `quit`

**Hors scope PR2 :** Butler complet, auto-bridge, écran d'accueil complet (→ PR Menu), migration Python.

---

### PR Menu — Écran d'accueil + `GameFlow` *(navigation entre scènes)* ✅

**Statut :** terminé (2026-05-30). Voir `STATUS_DEVELOPMENT.md`.

**But :** faire du menu la **porte d'entrée** du jeu ; séparer navigation et gameplay ; préparer le multi-thème dès la structure (assets via placeholders gothiques, `ThemeRegistry` complet en PR Theme).

**Contrainte majeure :** UI logique ≠ assets ≠ layout. Le menu doit être un **layout thémable à part entière** (comme la table ou la boutique) — un futur `theme.snes` pourra avoir un écran titre SNES sans toucher au gameplay.

**Architecture :**

```text
GameFlow (autoload)          ← scene switcher / game manager léger
        ↓
MainMenuController           ← boutons, navigation, lancer run
        ↓
MainMenuLayout (Gothic v1)   ← composition visuelle
        ↓
ThemeData (stub → PR Theme)  ← fond, logo, cadres, sons
        ↓
I18n                         ← ui.main_menu.*
```

**Changement point d'entrée :**

```text
project.godot run/main_scene :
  avant → scenes/main.tscn (jeu direct)
  après → scenes/main_menu/MainMenu.tscn
           ou scenes/bootstrap/Bootstrap.tscn → charge menu
```

**Arborescence cible :**

```text
godot/
├── scenes/
│   ├── main_menu/
│   │   ├── MainMenu.tscn
│   │   ├── layouts/
│   │   │   ├── GothicMainMenuLayout.tscn   # v1
│   │   │   └── SnesMainMenuLayout.tscn     # stub vide → PR Theme SNES
│   │   └── widgets/
│   │       ├── GothicHomeMenuButton.tscn   # cadre + icône atlas + label (modulaire)
│   │       ├── MenuButton.tscn             # barre HUD / écrans secondaires
│   │       ├── NewsPanel.tscn              # caché v1
│   │       └── SocialPanel.tscn            # caché v1
│   └── game/
│       └── GameTable.tscn                  # ex-main.tscn renommé / extrait
├── scripts/
│   ├── core/GameFlow.gd                    # autoload
│   └── ui/
│       ├── MainMenuController.gd
│       ├── gothic_home_menu_button.gd
│       └── menu_icon_atlas.gd
├── assets/themes/gothic/
│   ├── sprites/
│   │   ├── layout_accueil_no_menu.png      # fond menu (sans boutons)
│   │   └── hud_home_bouton_background.png  # cadre bouton colonne gauche
│   └── ui_icons_master_gothic.png          # atlas 5×5 (legacy)
```

**Layout gothique v1 (référence « QUEEN — TERMINAL DRAMATIC ») :**

| Zone | Contenu v1 | Futur |
|------|------------|-------|
| **Colonne gauche** | 5× `GothicHomeMenuButton` (cadre sprite + icône atlas + label i18n) | Stats run, progression |
| **Centre** | Art baked dans `layout_accueil_no_menu.png` (titre, décor) | Asset thème |
| **Bas** | — (boutons dans colonne gauche) | — |
| **Colonne droite** | Emplacement réservé (masqué v1) | Actus, patch notes, DLC, défis |

**Bouton menu modulaire (`GothicHomeMenuButton`) :**

```text
GothicHomeMenuButton.tscn
├── Background   ← hud_home_bouton_background.png
├── Icon         ← MenuIconAtlas (ui_icons_master_gothic.png, grille 5×5)
└── Label        ← clé i18n (label_key)
```

Exports : `label_key`, `icon_grid` (Vector2i), `coming_soon`. Réutilisable pour tout bouton du menu en changeant icône + texte.

**Boutons v1 fonctionnels :**

- **NOUVELLE RUN** (icône couronne) → `GameFlow.start_new_run()` : lance bridge (auto ou manuel PR3) + charge `GameTable.tscn`
- **OPTIONS** (icône engrenage) → stub ou panneau minimal (volume — stub OK)
- **CODEX / RELIQUES / STATISTIQUES** → visibles mais disabled ou « Bientôt » (clé `ui.common.coming_soon`)

**Thématisation (dès la structure, assets gothiques en v1) :**

Ne pas :

```gdscript
preload("res://assets/gothic/menu_background.png")
```

Préférer (stub PR Menu, complet en PR Theme) :

```gdscript
# GameFlow ou ThemeStub
var bg := _theme.main_menu_background  # placeholder: assets/themes/gothic/...
```

Champs `ThemeData` à prévoir (§9) : `main_menu_background`, `main_menu_logo`, `main_menu_decor`, `layout_id`.

**Audio (structure only v1 — sons stub OK) :**

```text
music.main_menu
ui.hover / ui.click / ui.confirm
```

via `SoundPackData` — aucun chemin audio hardcodé (§9.4).

**Localisation (obligatoire) :**

```text
ui.main_menu.new_run
ui.main_menu.codex
ui.main_menu.relics
ui.main_menu.stats
ui.main_menu.options
ui.main_menu.title
ui.main_menu.subtitle
ui.main_menu.tagline
ui.game.quit
```

**Objectif visuel :** pixel art gothique, noir / rouge / or, inspiré Balatro — solennel, mystérieux, **80 % lisibilité / 20 % décoration**. Pas d'humour cartoon.

**Intégration PR2 :** le bouton « Quitter la partie » appelle `GameFlow.return_to_main_menu()` après `quit` bridge.

**Critères d’acceptation :**

- [x] F5 démarre sur **MainMenu**, pas directement sur la table
- [x] JOUER mène à une run jouable (parcours actuel préservé)
- [x] Quitter depuis la table revient au menu
- [x] Aucun texte menu hardcodé — clés `fr.csv`
- [x] Boutons = scènes `GothicHomeMenuButton.tscn` instanciées dans le layout (icône + label configurables)
- [x] Colonne droite : nœud placeholder documenté (future actus/DLC)
- [x] pytest inchangé

**Hors scope PR Menu :** ThemeRegistry complet, layout SNES rempli, musique finale, stats réelles, auto-bridge (PR3).

---

### PR 3 — Butler + `BridgeEngine` (interface moteur) ✅

**Statut :** terminé (2026-05-30). Voir `STATUS_DEVELOPMENT.md`.

**But :** un seul point d’entrée pour les actions ; préparer le swap futur vers moteur local.

**Fichiers créés :**

```text
godot/scripts/core/
├── Butler.gd
├── GameEngine.gd           # class_name ou RefCounted — interface
└── BridgeEngine.gd         # wrap bridge_client.gd
```

**Travail :**

1. `GameEngine` : méthodes `start_run()`, `play_card(index)`, `choose_shop(option)`, `skip_shop()`, `disconnect()`.
2. `BridgeEngine` : adapte `BridgeClient` + parsing events → signaux structurés.
3. `Butler` : reçoit actions UI, appelle engine, expose `state_changed` / `event_received`.
4. Migrer `main.gd` et controllers : plus d’appels directs à `_bridge.send_action`.
5. **Bonus faible effort :** auto-launch bridge + auto-connect au `_ready()` (flag `AUTO_START_BRIDGE = true`).

**Critères d’acceptation :**

- [x] Tous les chemins d’action passent par Butler
- [x] `BridgeEngine` seul connaît le format JSON TCP
- [x] F5 + auto-bridge (optionnel) → run jouable sans clic « Connecter »
- [x] pytest inchangé (moteur Python intact)

**Hors scope PR3 :** `LocalEngine`, state machine complète, port règles GDScript.

---

### PR 4 — State machine de phases ✅

**Statut :** terminé (2026-05-30). Voir `STATUS_DEVELOPMENT.md` et `godot/README.md` (diagramme).

**But :** remplacer les booléens dispersés (`_run_active`, shop ouvert, round-end buffer…) par des états explicites.

**Fichiers créés :**

```text
godot/scripts/core/
├── GamePhaseMachine.gd
└── phases/
    ├── BasePhase.gd
    ├── BootPhase.gd
    ├── ConnectingPhase.gd
    ├── RunPlayingPhase.gd
    ├── ShopPhase.gd
    ├── RoundEndPhase.gd
    └── InputBlockedPhase.gd   # verrou transversal (attente réponse bridge)
```

**États (GameTable — MainMenu reste sur GameFlow) :**

```text
Boot → Connecting → RunPlaying → RoundEnd → Shop → RunPlaying … → RunEnd → GameFlow menu
```

`TrickPlay` / résolution de pli : sous-état implicite de `RunPlaying` + verrou `InputBlockedPhase`.

**Travail :**

1. Cartographier les booléens actuels dans `main.gd` / controllers.
2. Chaque phase sait : vues visibles, actions autorisées, transition suivante.
3. `main.gd` notifie la machine sur events bridge (`ShopPhaseStarted`, `RoundEnded`, `InputRequired`…).
4. Diagramme dans `godot/README.md`.

**Critères d’acceptation :**

- [x] Plus de `_shop_overlay_visible` + `_round_end_pending` ad hoc (réduits au minimum — machine porte le buffer boutique)
- [x] Shop n’efface plus round-end par erreur (transitions explicites RoundEnd → Shop)
- [x] Diagramme états dans README Godot

**Hors scope PR4 :** migration moteur, nouveaux DLC, GUT tests (souhaitables plus tard).

---

### PR UI Composition — scènes modulaires Godot *(en cours, 2026-06-01)*

**But :** pousser la composition Godot (Scene + Node) pour cartes, boutique, HUD, table et overlays — **sans** déplacer les règles vers GDScript. Le bridge Python reste autoritaire.

**Principe :**

```text
CardData / payload bridge  →  données
Card.tscn / Shop.tscn      →  affichage + input + signaux
main.gd / Butler / phases  →  orchestration
```

**Arborescence cible :**

```text
godot/scenes/
├── ui/
│   ├── Shop.tscn              ✅
│   ├── HudPanel.tscn          ⬜
│   ├── RoundEnd.tscn          ⬜
│   └── RunEnd.tscn            ⬜
├── game/
│   ├── GameTable.tscn         ✅ (à décomposer)
│   ├── TablePlayArea.tscn     ⬜
│   └── PlayerHand.tscn        ⬜
├── card_widget.tscn           ✅ (carte réutilisable)
├── relic_widget.tscn          ✅
└── widgets/
    └── CharacterPortrait.tscn ⬜
```

**Ordre d’implémentation :**

| # | Scène | Notes |
|---|--------|--------|
| 1 | `Shop.tscn` | ✅ Arbre statique ; offres = `RelicWidget` instancié à l’ouverture |
| 2 | `HudPanel.tscn` | Extraire `HudPanel` de `GameTable.tscn` |
| 3 | `TablePlayArea.tscn` | `TrickPanel` + hosts sièges ; `table_view.gd` |
| 4 | `PlayerHand.tscn` | `HandScroll` + `CardChoices` |
| 5 | Overlays fin manche / run | Remplacer `_build_ui()` en `.tscn` |
| 6 | `CharacterPortrait.tscn` | Rail + round-end |

**Critères :** même parcours joueur ; pytest inchangé ; pas de nouvelle règle en GDScript ; thème via `ThemeRegistry` / `UiConstants`.

**Conventions obligatoires (toutes les futures scènes UI) :** voir [`godot/docs/UI_SCENE_CONVENTIONS.md`](../godot/docs/UI_SCENE_CONVENTIONS.md) — résumé :

- `.tscn` : pas de `visible = false` sur la racine ; texture + `custom_minimum_size` pour l’éditeur ; `%` unique names.
- Script : `preload` + `create()` ; thème au `_ready()` ; signaux vers le parent.
- **F6** : `_is_standalone_scene_run()` + `_run_standalone_preview()` avec données fictives (Shop = modèle).
- Jeu complet : masquer jusqu’à l’appel parent + vraies données bridge.
- **Éditeur multi-thème** : `@export editor_preview_theme_id` + liste dynamique `ThemeRegistry.get_registered_theme_ids()` ; fallback gothique — voir `godot/docs/UI_SCENE_CONVENTIONS.md` §8.

**Hors scope :** scène par PNG isolé ; `LocalEngine`.

---

## 5. Après PR4 (roadmap non engagée)

| Étape | Description |
|-------|-------------|
| **PR UI Composition** | Scènes modulaires Shop / HUD / table / overlays — §4 bis ; `Shop.tscn` ✅ |
| **PR1b — généraliser contenu** | Fool + 6 reliques restantes + 1 pack `expansion_01/` test + clés i18n |
| **PR1b / PR2 — i18n UI** | Migrer strings hardcodées `main.gd` → `ui.*` ; ajouter `en.csv` stub |
| **PR Menu — contenu menu** | DECK / STATS / OPTIONS réels, panneau actus colonne droite |
| **Source unique JSON** | `content/base/*.json` + `content/localization/*.json` lus par Python **et** Godot |
| **EventData + panneau illustré** | `content/base/events/` + `EventPanelView` (IDs `event.*`) |
| **Skins cosmétiques simples** | Voir §9 — `SkinPack` pour overrides ponctuels |
| **PR Theme Foundation** | Après PR2/PR3 — `ThemeData`, `SoundPackData`, `ThemeRegistry`, `AudioManager` (§9.8) |
| **PR SNES Theme Prototype** | `theme.snes` + layout + sons pilotes — maquette 16-bit Zelda/Mario comme cible visuelle |
| **LocalEngine** | Port module par module avec tests de parité (seed Python == seed GDScript) |
| **DLC prod** | Pack = dossier ou `.pck` dans `user://dlc/` mergé par `ContentRegistry` |
| **GUT** | Tests Godot sur Registry, Butler, phases (pytest reste référence règles) |
| **PR Economy v2** | Récompenses fin de manche selon classement + maîtrise (§10.2) — moteur Python |
| **PR Augments** | Modificateurs de run (équivalent Jokers Balatro) — §10.4 ✅ |
| **PR Knowledge** | Progression observations adversaires permanentes — §10.6 ✅ |
| **ModifierRegistry** | Registre contenu `augment.*`, `run_modifier.*`, `event.*` — §10.3 ✅ |

Voir **§10** pour la vision gameplay profonde et la règle d'abstraction thématique.

---

## 6. Décisions actées / non actées

| Décision | Statut |
|----------|--------|
| Garder Python moteur pendant refactor UI/content | ✅ Oui |
| Migration moteur complète immédiate | ❌ Non |
| PR1 volontairement minuscule (3 opp. + 2 reliques) | ✅ Oui |
| IDs stables namespaced (`opponent.*`, `relic.*`, `event.*`) | ✅ Oui — dès PR1 |
| i18n : helper **`I18n.gd`** + fallback (warning, pas de crash) | ✅ Oui — PR1 |
| i18n : aucun **nouveau** texte affiché sans clé `fr.csv` | ✅ Oui — PR1 |
| `.tres` : `name_key` / `description_key`, pas de texte FR | ✅ Oui — dès PR1 |
| `RelicData` : `rarity`, `cost_hint`, `effect_id`, `sprite` dès PR1 | ✅ Oui |
| ContentRegistry boot log + erreur IDs dupliqués | ✅ Oui — PR1 |
| Content packs auto-scannés (`base`, `expansion_XX`) | ✅ Oui (cible, test en PR1b) |
| Source unique contenu Python + Godot | ✅ Oui — `content/base/*.json` + `content/localization/fr.json` |
| PR2 = priorité dette `main.gd` | ✅ Oui |
| Bouton « Quitter la partie » (haut droite) | ✅ PR2 + retour menu PR Menu |
| Écran d'accueil + `GameFlow` autoload | ✅ PR Menu |
| Menu = layout thémable (comme table/shop) | ✅ Oui — §4 PR Menu, §9 |
| Butler délègue au bridge en Phase A | ✅ Oui — PR3 |
| State machine après découpage UI + menu | ✅ Oui — PR4 |
| Supprimer Python simulations après port | ❌ Non (optionnel) |
| Auto-bridge au F5 | ✅ PR3 (`Butler.AUTO_START_BRIDGE = true`) |
| Thèmes / layouts / sons complets | 🔶 PR Theme — §9 (après PR Menu) |
| Thème ne change jamais les règles moteur | ✅ Oui |
| **Gameplay indépendant du skin** (IDs abstraits, thème = présentation) | ✅ Oui — §10.1 |
| **Augments** (modificateurs de run, ≠ reliques) | 🔶 Validé design — §10.4, post PR4 |
| **Économie fin de manche** (classement + maîtrise) | 🔶 Validé design — §10.2, à implémenter |
| **ModifierRegistry** (contenu gameplay abstrait) | 🔶 Cible — §10.3, post source JSON |

---

## 7. Commandes utiles pour reviewer

```powershell
# Tests moteur + bridge
cd c:\Projects\Queen\src
python -m pytest tests/ -q

# Bridge manuel
cd c:\Projects\Queen\godot
.\launch_bridge.ps1

# Godot : ouvrir godot/project.godot → F5
```

---

## 8. Références dans le repo

| Sujet | Fichier |
|-------|---------|
| Contrat Phase A/B/C | `src/interfaces/protocol.py` |
| Profils adversaires | `src/core/personality_profiles.py` |
| Reliques & IDs | `src/core/relics.py` |
| Or fin de manche (actuel) | `src/core/economy.py` — voir §10.2 cible |
| Run complète | `src/core/run_session.py` |
| Sérialisation events | `src/interfaces/event_serialization.py` |
| Client Godot monolithique | `godot/scripts/main.gd` |
| Client TCP | `godot/scripts/bridge_client.gd` |
| README client | `godot/README.md` |
| Règles projet (headless core) | `.cursor/rules/project.mdc` |
| Maquette thème SNES (référence visuelle) | asset workspace — style 16-bit outdoor table (Zelda/Mario) |

---

## 9. Thèmes visuels, skins, layouts et sons

**Vision :** le même jeu (mêmes règles, mêmes IDs contenu) peut ressembler au style gothique actuel, à un **thème SNES 16-bit** (Zelda/Mario — voir maquette : table herbe, barre adversaires en haut, panneau ressources à droite), à Halloween, Noël, etc.

Certains thèmes remplacent seulement des assets ; d’autres (ex. SNES) impliquent un **layout d’écran** et une **ambiance sonore** dédiés.

**Hors scope PR1–PR Menu.** PR Menu pose la structure thémable avec assets gothiques en dur **via stub** ; PR Theme generalise via `ThemeRegistry`.

### 9.1 Principe central

Séparer clairement :

```text
Theme     = assets + palette + fonts + sons (+ layout_id)
Layout    = organisation de l’écran (scène .tscn)
SoundPack = musiques + SFX + ambiances pour un thème
SkinPack  = override cosmétique léger (1 sprite, pas tout un thème)
```

| Changement | Mécanisme |
|------------|-----------|
| Petit changement cosmétique | **SkinPack** |
| Style profond ou proportions différentes | **ThemePack + Layout dédié** |
| Ambiance sonore | **SoundPack** |

Un thème léger réutilise le layout existant (`layout.gothic`).  
Un thème radical (SNES) a son propre layout jeu **et menu** (`SnesGameLayout.tscn`, `SnesMainMenuLayout.tscn`).

Le **menu principal** est un layout thémable à part entière — même règle que la table ou la boutique (§4 PR Menu).

### 9.2 Arborescence cible

```text
godot/
├── content/base/themes/
│   ├── gothic.tres
│   ├── snes.tres
│   ├── halloween.tres
│   └── christmas.tres
│
├── content/base/sound_packs/
│   ├── gothic_sounds.tres
│   ├── snes_sounds.tres
│   ├── halloween_sounds.tres
│   └── christmas_sounds.tres
│
├── assets/themes/
│   ├── gothic/
│   │   ├── sprites/          # cards/, hud/, table/, shop/, opponents/, relics/
│   │   └── audio/            # music/, ambience/, ui/, cards/, relics/, shop/, events/
│   ├── snes/
│   │   ├── sprites/
│   │   └── audio/
│   ├── halloween/
│   └── christmas/
│
└── scenes/layouts/
    ├── GothicMainMenuLayout.tscn    # §4 PR Menu
    ├── SnesMainMenuLayout.tscn
    ├── GothicGameLayout.tscn
    ├── GothicShopLayout.tscn
    ├── SnesGameLayout.tscn
    └── SnesShopLayout.tscn
```

Les assets gothiques Phase A vivent sous `godot/assets/themes/gothic/sprites/` ; icônes menu sous `godot/assets/themes/gothic/queen_gothic_icons_contour_cropped/`.

### 9.3 ThemeData

Resource Godot — référence visuelle + layout + sons :

```text
id                    # theme.gothic
name_key              # theme.gothic.name
layout_id             # layout.gothic | layout.snes
fallback_theme_id     # theme.gothic

font_primary
font_pixel
palette_id

card_frame
card_back
table_background
shop_background
hud_panel
button_frame
suit_icons
relic_card_frame

main_menu_background
main_menu_logo
main_menu_decor
main_menu_layout_id       # layout.gothic_main_menu | layout.snes_main_menu

sound_pack_id             # sound_pack.gothic
```

**Overrides par ID contenu** (même adversaire, portrait différent) :

```text
theme.gothic → opponent.accountant → portrait_accountant_gothic.png
theme.snes   → opponent.accountant → portrait_accountant_snes.png
```

Les IDs contenu (`opponent.accountant`, `relic.blood_pact`) restent stables — seules les **variantes visuelles** changent.

### 9.4 SoundPackData

Regroupe tous les sons d’un thème. Résolution par **clé logique**, jamais par chemin hardcodé.

```text
id                      # sound_pack.gothic
fallback_sound_pack_id  # sound_pack.gothic

music_main_menu
music_run
music_shop
music_boss
music_run_end

ambience_table
ambience_shop
ambience_event

ui_hover
ui_click
ui_cancel
ui_confirm
ui_error

card_hover
card_select
card_play
card_flip
card_hidden_reveal
trick_win
trick_loss

relic_trigger
relic_buy
relic_denied

shop_open
shop_buy
shop_skip

event_trigger
chelem_alert
heat_increase
pressure_targeted
```

**Fallback sonore (obligatoire) :**

```text
Son absent dans sound_pack.snes → fallback sound_pack.gothic → warning log
```

Aucun écran silencieux ou crash par sound pack incomplet — même philosophie que `I18n.tr_key()`.

### 9.5 Exemples de combinaisons

```text
theme.gothic.layout      = layout.gothic
theme.gothic.sound_pack  = sound_pack.gothic

theme.halloween.layout      = layout.gothic      # même layout, assets + sons différents
theme.halloween.sound_pack  = sound_pack.halloween

theme.snes.layout      = layout.snes            # layout dédié (maquette 16-bit)
theme.snes.sound_pack  = sound_pack.snes
```

### 9.6 Résolution assets et audio (à éviter / à faire)

**Ne pas faire :**

```gdscript
texture = preload("res://assets/themes/gothic/sprites/card_back.png")
AudioStreamPlayer.stream = preload("res://assets/sounds/click.wav")
```

**Préférer :**

```gdscript
ThemeManager.texture("card_back")
ThemeManager.portrait("opponent.accountant")
AudioManager.play("ui.click")
```

Chaîne de résolution :

```text
thème actif → ThemeData / SoundPackData → clé logique → asset
                                              ↓ si absent
                                         fallback_theme / fallback_sound_pack
                                              ↓ si absent
                                         warning + placeholder (pas de crash)
```

### 9.7 Règle d’équipe — ce qu’un thème peut / ne peut pas changer

| Un thème **peut** changer | Un thème **ne change jamais** |
|---------------------------|-------------------------------|
| Sprites, fonds, frames UI | Règles de jeu |
| Polices, palette couleurs | Scoring, IA |
| Layout écran (si dédié) | Reliques actives (effets) |
| Musiques, SFX, ambiances | Événements (logique) |
| Portraits / cartes visuelles | Coûts boutique (moteur) |
| | Probabilités, seeds |

Le moteur Python (puis `LocalEngine`) ignore le thème — **présentation Godot uniquement**.

### 9.8 PRs recommandées (post PR2/PR3)

**PR Theme Foundation** (infrastructure, pas de SNES complet) :

- [x] `ThemeData.gd`, `SoundPackData.gd`
- [x] `ThemeRegistry.gd` + `AudioManager.gd` (autoloads)
- [x] `theme.gothic` par défaut (= assets actuels migrés)
- [x] `sound_pack.gothic` par défaut (stub SFX OK)
- [x] `fallback_theme_id`, `fallback_sound_pack_id`
- [x] Boot log (comme ContentRegistry)

**PR SNES Theme Prototype** (pilote visuel + sonore) :

- [x] `theme.snes`, `sound_pack.snes` (stub)
- [ ] `SnesGameLayout.tscn` (+ shop si différent)
- [ ] Sprites SNES pilotes : table, HUD, quelques cartes, portraits Accountant/Butcher/Widow
- [ ] Sons 16-bit pilotes : `ui.click`, `card_play`, `ambience_table`, `music_run`
- [x] Sélecteur de thème debug (menu Options)
- [x] `SnesMainMenuLayout.tscn` + routage layout (`layout_id`)
- [x] Placeholders PNG (menu, bouton, table) — remplacer chemins dans `snes.tres` plus tard

**Ordre suggéré :**

```text
PR1 → PR2 → PR3 → PR4 → PR Theme Foundation → PR SNES Prototype
```

### 9.9 Lien avec i18n et content packs

| Système | Rôle |
|---------|------|
| **ContentRegistry** | Qui est Accountant, texte via `name_key` |
| **ModifierRegistry** | Augments, run modifiers, events — IDs abstraits + `effect_id` (§10.3) |
| **I18n** | Traduction des clés |
| **ThemeRegistry** | À quoi il ressemble, comment ça sonne |
| **Layout scenes** | Où c’est placé à l’écran |

Un DLC gameplay (`expansion_01`) ajoute des `.tres` opponents/relics.  
Un DLC cosmétique (`theme.snes` ou pack skins) ajoute des assets + optional layout — **sans toucher au moteur**.

---

## 10. Gameplay profond & abstraction thématique

**Contexte (review design 2026-05-30) :** Queen a déjà cartes, adversaires, reliques, Heat, résilience et boutique — mais il manque la couche qui crée les **runs mémorables** (« cette run était basée sur X + Y + Z »), comme les Jokers dans Balatro. Cette section fixe les **principes d'architecture** et la **roadmap gameplay** — indépendamment du thème visuel (gothique, SNES, sci-fi…).

### 10.1 Règle d'équipe — gameplay ≠ thème

> **Aucun système gameplay ne doit dépendre d'un univers graphique particulier.**  
> Le moteur (Python headless) manipule uniquement des **concepts abstraits** : `modifier.*`, `augment.*`, `event.*`, `relic.*`, `opponent.*`, `run_modifier.*`.  
> Les thèmes (`ThemeRegistry`, `I18n`, assets) fournissent la **représentation** visuelle, sonore et narrative de ces concepts.

**Conséquence :** un même `augment.safe_loss` peut s'afficher :

| Thème | Nom affiché (i18n) |
|-------|---------------------|
| Gothique | Pacte du Corbeau |
| SNES / Zelda | Bénédiction de Farore |
| Sci-fi | Algorithme opportuniste |

**Anti-patterns à éviter :**

```text
❌  event.double_penalty codé comme "Lune Sanglante" dans le moteur Python
❌  run_modifier.high_heat nommé "Table Sanglante" dans run_session.py
❌  effet conditionné au texte FR ou au sprite gothique
```

**Patterns corrects :**

```text
✅  effect_id = "bonus_gold_on_voluntary_loss"  →  augment.corvid_pact
✅  event_id = "event.double_penalty"           →  i18n + art par thème
✅  run_modifier_id = "run_modifier.high_heat"   →  règle moteur + skin
```

**Table de transposition (exemples) :**

| Concept moteur (abstrait) | Gothique | SNES Zelda | Sci-fi |
|---------------------------|----------|------------|--------|
| Relique | Relique maudite | Artefact ancien | Module |
| Or | Or | Rubis | Crédits |
| Heat | Suspicion | Renommée | Niveau d'alerte |
| Augment | Pacte / Faveur | Bénédiction | Protocole |
| Adversaire | Le Comptable | Sage Kokiri | IA tactique |
| Run modifier | Destin de table | Malédiction de Ganon | Anomalie de secteur |

Balatro n'est pas « un jeu de poker » — c'est **modificateurs + synergies + build**. Queen vise la même structure :

```text
Levées + modificateurs + synergies + gestion du risque
```

### 10.2 Économie fin de manche — état actuel vs cible

#### État actuel (moteur Python, `economy.py`)

```python
# award_round_gold : or = round_penalties × 1 (si pénalités > 0)
```

| Comportement | Détail |
|--------------|--------|
| Or fin de manche | **Proportionnel aux pénalités prises** (+1 or / pénalité) |
| Classement (1er, 2e…) | **N'influence pas** l'or directement |
| Relique Velvet Ledger | Bonus séparé pour manche « propre » (peu de pénalités) |

**Problème design identifié :** finir 1er avec 2 pénalités et finir dernier avec 18 pénalités n'ont pas assez de contraste économique. Le joueur qui **maîtrise la table** devrait sentir une **meilleure économie** — pas seulement survivre.

#### Cible validée (à implémenter — PR Economy v2)

Récompense fin de manche **additive** :

```text
Or de base : 5

Bonus classement :
  +3  vainqueur (moins de pénalités / 1er)
  +2  2e
  +1  3e
  +0  dernier

Bonus maîtrise (pénalités du joueur sur la manche) :
  0–3 pénalités   → +3 or
  4–8             → +2 or
  9–15            → +1 or
  16+             → +0
```

**Exemple :** victoire avec 2 pénalités → `5 + 3 + 3 = 11 or`.  
**Exemple :** dernière place, 18 pénalités → `5 + 0 + 0 = 5 or`.

**Implémentation :**

- Moteur Python uniquement (`economy.py`, `run_session.py`)
- Event bridge enrichi (`RoundGoldAwarded` : détail base / placement / maîtrise — optionnel)
- Tests pytest dédiés ; **ne pas** hardcoder de libellés thématiques
- Réviser ou remplacer la formule actuelle « or × pénalités » (aujourd'hui contre-intuitive)

**Priorité :** **Rang S** (voir §10.7).

### 10.3 ModifierRegistry — registre contenu gameplay abstrait

Complète `ContentRegistry` (présentation + métadonnées `.tres`) et le moteur Python (effets).

```text
ContentRegistry     →  opponents, relics, sprites, clés i18n
ModifierRegistry      →  augments, run_modifiers, table_events (data)
ThemeRegistry         →  assets, layout, sons
I18n                  →  traduction clés → texte affiché
```

**Arborescence cible (post source JSON unique) :**

```text
content/base/
├── opponents/
├── relics/
├── augments/           # augment.* — effets run-wide, slots limités
├── run_modifiers/      # run_modifier.* — choix pré-manche (1 sur 3)
├── events/             # event.* — événements de table majeurs
└── localization/
    └── fr.json         # augment.corvid_pact.name, event.double_penalty.title, …
```

**Schéma Augment (conceptuel) :**

```text
id:           augment.corvid_pact
effect_id:    bonus_gold_on_voluntary_loss    # moteur Python — jamais de texte FR
rarity:       rare                            # common | uncommon | rare | legendary
slot_cost:    1
cost_hint:    6
tags:         [economy, loss_positive]
name_key:     augment.corvid_pact.name        # i18n — thème via traduction / pack
description_key: augment.corvid_pact.description
sprite_key:   augment.corvid_pact.sprite      # ThemeRegistry résout le sprite
```

**Schéma Run modifier (conceptuel) :**

```text
id:           run_modifier.high_heat
effect_id:    heat_gain_on_trick_win
name_key:     run_modifier.high_heat.name
# Pas "Chasse Royale" dans le moteur — seulement dans fr.csv / theme pack
```

**Schéma Event (conceptuel) :**

```text
id:           event.double_penalty
effect_id:    double_penalty_points
name_key:     event.double_penalty.name
art_key:      event.double_penalty.art
```

Le moteur ne connaît que `effect_id` + paramètres. Godot affiche via `I18n` + `ThemeRegistry`.

### 10.4 Augments — modificateurs de run (≠ reliques)

**Rôle :** couche « Jokers Balatro » — créer des **builds** et des **synergies** pendant la run.

| | Relique | Augment |
|---|---------|---------|
| Nature | Objet d'inventaire | Règle / pacte / modificateur global |
| Persistance | Run (vendable / destructible selon règles) | Run (slots dédiés) |
| Quantité | Variable (HUD reliques) | **3 à 5 slots max** (cible) |
| Acquisition | Boutique (actuel) | Boutique (+ autres voies plus tard) |
| ID | `relic.*` | `augment.*` |
| Effet moteur | `relics.py` | Nouveau module `augments.py` (à créer) |

**Raretés (cible) :** `common`, `uncommon`, `rare`, `legendary` — probabilités boutique à balancer (inspiré Balatro : ~70 % / 25 % / 5 % / quête).

**Éditions / modificateurs sur augments (phase ultérieure) :** équivalent Brillante / Holographique / Polychrome / Négatif — IDs abstraits (`edition.foil`, `edition.holo`…), jamais de noms thématiques dans le moteur.

**Exemples d'`effect_id` (abstraits) :**

```text
bonus_gold_on_voluntary_loss
resilience_when_opponent_over_penalty_threshold
double_heat_bonuses_if_player_has_heat
gold_per_relic_owned
```

**Priorité :** **Rang A** — après PR4 + économie v2 + écran fin de run.

### 10.5 Run modifiers — variance inter-manches

Avant certaines manches : choix **1 sur 3** cartes de modificateur temporaire ou persistent (StS-like).

```text
run_modifier.penalty_doubled     → effect_id: double_penalty_points
run_modifier.reduced_rewards     → effect_id: shop_gold_multiplier (0.5)
run_modifier.heat_on_trick_win   → effect_id: heat_gain_on_trick_win
```

Même règle §10.1 : IDs et `effect_id` abstraits ; le thème fournit le nom (« Malédiction de Ganon » vs « Lune sanglante »).

**Priorité :** **Rang B** (après Augments pilote).

### 10.6 Secrets & connaissance adversaires

Extension naturelle du système **observations / popup adversaire** déjà en place.

```text
knowledge.widow.avoids_queen_when_holding
knowledge.widow.protects_hearts_late
knowledge.widow.targets_leader
```

- Progression **meta** (entre runs) : débloqué après N victoires / confrontations
- Affichage via popup existant + clés i18n
- Moteur : flags ou compteurs persistants (hors scope immédiat)

**Priorité :** **Rang S** (forte valeur, faible risque technique si data-driven).

### 10.7 Priorités gameplay (ordre recommandé)

| Rang | Système | Pourquoi |
|------|---------|----------|
| **S** | Économie fin de manche v2 (§10.2) | Feedback immédiat « bien jouer = riche » |
| **S** | Écran fin de run | Boucle roguelite complète |
| **S** | Progression connaissance adversaires (§10.6) | Rejouabilité + profondeur IA perçue |
| **A** | Augments pilote (3–5 effets, boutique) | Builds mémorables — cœur « Balatro-like » |
| **A** | ModifierRegistry + source JSON | Prérequis DLC / thèmes / augments |
| **B** | Run modifiers (choix 1/3) | Variance sans complexifier la boutique |
| **B** | Événements de table majeurs illustrés (`event.*`) | Moments forts narratifs — data-driven |
| **C** | Reliques avancées / éditions augments | Quand les systèmes S–B sont stables |

**Ne pas faire maintenant :** empiler 20 reliques ou 50 effets sans Augments + économie v2.

### 10.8 Lien architecture existante

```text
                    ┌─────────────────┐
                    │  Python moteur  │
                    │  effect_id only │
                    └────────┬────────┘
                             │
         ┌───────────────────┼───────────────────┐
         ▼                   ▼                   ▼
  ModifierRegistry    ContentRegistry      (simulations)
  augment.*           relic.* / opponent.*
  run_modifier.*
  event.*
         │                   │
         └─────────┬─────────┘
                   ▼
            Godot Phase A
         I18n + ThemeRegistry + UI
         (aucune règle en GDScript)
```

**Ordre technique suggéré (post PR4) :**

```text
PR4  State machine
  →  PR Economy v2  (Python + tests) ✅
  →  PR Run End Screen  (Godot) ✅
  →  PR Knowledge v1  (data + popup) ✅
  →  Source JSON unique  (prérequis ModifierRegistry) ✅
  →  PR Augments v1  (3–5 augments, slots, boutique) ✅
  →  PR Theme Foundation  (§9)
  →  PR Run Modifiers / Events illustrés
```

---

*Document aligné équipe — 2026. Dernière mise à jour : §10 gameplay profond & abstraction thématique ; PR3 Butler.*
