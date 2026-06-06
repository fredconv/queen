# Queen — client Godot (Phase A)

Client minimal pour jouer une run via le moteur Python headless.  
Aucune règle du jeu n’est portée en GDScript : Godot affiche le HUD et envoie les actions au bridge.

## Prérequis

- **Godot 4.3+** (Forward+ ou Compatibility)
- **Python 3** avec les dépendances du repo (`c:\Projects\Queen\src`)
- Les tests Python doivent passer : `python -m pytest tests/test_godot_bridge.py -q`

## Conventions fichiers (LF)

**GDScript et scènes Godot : fin de ligne LF uniquement** — pas CRLF Windows.

Godot 4 échoue au parse si des caractères `\r` traînent dans un `.gd` :

```text
Parser Error: Stray carriage return character in source code.
```

**Prévention :**

- Cursor / VS Code : `"files.eol": "\n"` (paramètres workspace ou utilisateur)
- Vérifier la barre de statut de l’éditeur : **LF**, pas **CRLF**, avant de sauvegarder un script Godot
- Après génération ou merge sous Windows : renormaliser les `.gd` concernés en LF

Même règle recommandée pour `content/**/*.json`, `src/**/*.py` et `docs/**/*.md`.

## Ouvrir le projet dans Godot

1. Lance **Godot Engine**.
2. Clique **Import** (ou **Ouvrir** si le projet apparaît déjà).
3. Navigue vers `c:\Projects\Queen\godot\` et sélectionne **`project.godot`**.
4. Godot importe les ressources (première ouverture : quelques secondes).
5. La scène principale est `scenes/main.tscn` (déjà configurée dans `project.godot`).

> **Ne crée pas un second projet ailleurs** : utilise ce dossier `godot/` dans le monorepo Queen pour garder les chemins relatifs vers `launch_bridge.ps1` et `../src`.

## Lancer une run

### Option A — Bridge manuel (recommandé au début)

1. Terminal PowerShell :
   ```powershell
   cd c:\Projects\Queen\godot
   .\launch_bridge.ps1
   ```
   Tu dois voir : `Queen bridge TCP en attente sur 127.0.0.1:8765`
2. Dans Godot, ouvre `scenes/main.tscn` et appuie **F5** (Play).
3. Clique **Connecter** puis **Nouvelle run**.
4. Joue via les boutons de cartes quand le bridge demande une entrée.

### Option B — Lancer depuis Godot

1. **F5** dans l’éditeur (idéalement en lançant Godot **hors** du terminal intégré Cursor si pwsh plante).
2. Clique **Lancer bridge** : tue l’ancien listener sur 8765, puis ouvre une **fenêtre cmd minimisée** avec Python (indépendant du terminal Cursor).
3. Attends ~1 s, la connexion TCP se fait automatiquement.
4. Clique **Nouvelle run**.

### Option C — Ligne de commande (cmd, sans pwsh 7)

```bat
cd c:\Projects\Queen\godot
launch_bridge.bat
```

Même effet que le bouton Godot : libère le port 8765 puis `python -m interfaces.godot_bridge_tcp` dans `..\src`.

## Interface Phase A

| Zone | Rôle |
|------|------|
| Panneau gauche | Résilience, or, heat, reliques, statuts |
| Journal | Événements de manche (plis, table, boutique…) |
| Boutons cartes / boutique | Réponses aux `InputRequired` du bridge |

Couleurs : fond `#0A0A12`, accent `#8B1A1A`, texte `#C4A574`.  
Filtre texture **Nearest** (pixel art) : `project.godot` + `godot/assets/themes/gothic/sprites/README.md`.

Sprites Phase A gothiques dans `godot/assets/themes/gothic/sprites/` (HUD, table, cartes, boutons). Voir le README du dossier pour la carte des assets et les marges 9-slice.

### Scènes UI modulaires (PR UI Composition)

Nouvelles scènes (`Shop.tscn`, futurs `HudPanel`, overlays…) : suivre **`godot/docs/UI_SCENE_CONVENTIONS.md`** (visibilité éditeur, texture fallback, tailles min., F6 avec aperçu fictif, `create()` + pas de règles en GDScript).

## Architecture

```
Godot (GDScript)  ←TCP JSON lines→  python -m interfaces.godot_bridge_tcp
                                              ↓
                                    interfaces.godot_bridge (moteur core)
```

### Machine à états (PR4 — GameTable)

Navigation inter-scènes : **`GameFlow`** (menu ↔ table).  
Phases in-game : **`GamePhaseMachine`** (owned par `main.gd`, pas un autoload).

```mermaid
stateDiagram-v2
    [*] --> Boot
    Boot --> Connecting : table ready
    Connecting --> RunPlaying : start run / RunStarting
    RunPlaying --> RoundEnd : RoundEnded ou InputRequired shop
    RoundEnd --> Shop : continue (buffer boutique)
    Shop --> RunPlaying : skip/achat / RoundStarted
    RunPlaying --> RunEnd : RunSessionEnded
    RoundEnd --> RunEnd : RunSessionEnded
    Shop --> RunEnd : RunSessionEnded
    RunEnd --> Connecting : bridge actif
    Connecting --> Connecting : déconnecté / quit
    RunEnd --> [*] : retour menu (GameFlow)
```

| Phase | Overlays | Actions autorisées |
|-------|----------|-------------------|
| `Boot` / `Connecting` | aucun | connect, lancer bridge, nouvelle run |
| `RunPlaying` | table + main | jouer carte, quitter |
| `RoundEnd` | fin de manche | continuer vers boutique, quitter |
| `Shop` | boutique | acheter, passer (si non bloqué) |
| `RunEnd` | fin de run | retour menu, nouvelle run (si bridge), quitter |

`InputBlockedPhase` : verrou transversal pendant l’attente d’une réponse bridge (équivalent ancien `_awaiting_input_response`).

Fichiers : `godot/scripts/core/GamePhaseMachine.gd`, `godot/scripts/core/phases/*.gd`

Bridge stdio (tests / debug) : `cd src && python -m interfaces.godot_bridge`

## Dépannage

| Problème | Piste |
|----------|--------|
| Connexion refusée | Vérifie que le bridge tourne (`launch_bridge.bat` ou fenêtre cmd « Queen Bridge ») sur le port 8765 |
| `python` introuvable | Utilise le même Python que pour pytest, ou active ton venv |
| Cursor : `pwsh.exe` exit code **-1** | Le terminal intégré PowerShell 7 est cassé ou incompatible — **pas** le bridge Godot en soi. Corrige le profil terminal (ci-dessous) ou lance Godot / le bridge **sans** Cursor |
| **Lancer bridge** échoue depuis Godot | Ouvre `launch_bridge.bat` à la main (double-clic ou `cmd`) : la fenêtre cmd affiche l’erreur Python |
| Fenêtre PowerShell se ferme | Préfère `launch_bridge.bat` (cmd + PowerShell 5.1 système) ou `launch_bridge.ps1` dans **Windows PowerShell** 5.1, pas pwsh 7 |
| Pas de cartes affichées | Attends un `InputRequired` avec `input: play_card` dans le journal |
| Table vide / HUD « — » | Ferme **tous** les terminaux bridge (port 8765), relance `launch_bridge.bat`, reconnecte. Un ancien processus Python garde l’ancien code en mémoire. |
| Journal sans `TrickStarted` / `CardPlayed` | Même cause : bridge obsolète — le script tue désormais l’ancien listener sur 8765 au démarrage. |

### Terminal Cursor / VS Code (pwsh -1)

Si la notification *« The terminal process pwsh.exe terminated with exit code: -1 »* apparaît :

1. **Paramètres** → `Terminal › Integrated › Default Profile: Windows` → choisis **Windows PowerShell** ou **Command Prompt** (évite **PowerShell** / pwsh 7 si celui-ci plante).
2. Redémarre le terminal intégré, ou lance Godot depuis le menu Démarrer / Godot.exe (pas depuis un terminal Cursor cassé).

Le bouton **Lancer bridge** utilise `cmd.exe` + **Windows PowerShell 5.1** (`%SystemRoot%\System32\...\powershell.exe`) pour libérer le port, puis `start /MIN` pour Python — **sans** pwsh 7 ni terminal intégré Cursor.

### Secours : Windows Terminal

```bat
wt -d c:\Projects\Queen\godot cmd /k launch_bridge.bat
```

Ou ouvre **Windows Terminal** → onglet **cmd** → `cd godot` → `launch_bridge.bat`.

## Hors scope Phase A

- GDExtension / règles en GDScript
- Animations cartes, audio, polish visuel avancé
- Rebalancing gameplay
