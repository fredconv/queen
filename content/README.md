# Queen — canonical shared content

Single source of truth for gameplay content read by **Python** (`src/content/`) and **Godot** (`ContentRegistry.gd`, `I18n.gd`).

## Layout

```text
content/
├── base/
│   ├── opponents/     # one JSON file per opponent
│   ├── relics/        # one JSON file per relic
│   ├── augments/      # one JSON file per augment (run-wide modifiers)
│   ├── run_modifiers/ # stub — pre-round choices (not implemented)
│   └── events/        # stub — major table events (not implemented)
└── localization/
    └── fr.json        # opponent.*, relic.*, augment.*, knowledge.*
```

Godot UI strings (`ui.*`) stay in `godot/localization/fr.csv`.

## Line endings (LF)

JSON and all text under `content/` must use **LF** line endings, not CRLF. Same rule for Godot scripts — see `godot/README.md` and `docs/architecture-et-plan-prs.md` §2.3.

## Path resolution

| Consumer | Content JSON | Localization |
|----------|--------------|--------------|
| Python | `src/content/paths.py` → repo root `content/` | `content/localization/fr.json` |
| Godot | `ProjectSettings.globalize_path("res://").get_base_dir()/content/base/` | same repo root `content/localization/fr.json` |

Python also exposes `ModifierRegistry` (`src/content/modifier_registry.py`) for augments; Godot uses autoload `ModifierRegistry.gd`.

The Godot project lives in `godot/`; repo root is one level up.

## Opponent JSON schema

```json
{
  "id": "opponent.accountant",
  "player_name": "Accountant",
  "ai_profile": "accountant",
  "name_key": "opponent.accountant.name",
  "subtitle_key": "opponent.accountant.subtitle",
  "style_key": "opponent.accountant.style",
  "description_key": "opponent.accountant.description",
  "style_description_key": "opponent.accountant.style_description",
  "quote_key": "opponent.accountant.quote",
  "victory_quote_key": "opponent.accountant.victory_quote",
  "table_gaze_key": "opponent.accountant.table_gaze",
  "intention_key": "opponent.accountant.intention",
  "intention_probability": 82,
  "behavior": { "aggression": 1, "patience": 6, "prevision": 8, "ruse": 4 },
  "observation_keys": ["opponent.accountant.obs.1", "..."],
  "knowledge_entry_keys": ["knowledge.accountant.never_overpays"],
  "knowledge_unlock_thresholds": [1, 2, 3, 4, 5],
  "portrait_path": "assets/sprites/personnage_comptable.png"
}
```

- `ai_profile` must match a Python `Personality` enum value.
- `portrait_path` is relative to the Godot project (`godot/`), loaded as `res://` + path.
- All `*_key` fields must exist in `content/localization/fr.json`.

## Relic JSON schema

```json
{
  "id": "relic.blood_pact",
  "bridge_name": "Blood Pact",
  "effect_id": "blood_pact",
  "name_key": "relic.blood_pact.name",
  "description_key": "relic.blood_pact.description",
  "flavor_key": "relic.blood_pact.flavor",
  "sprite_path": "assets/sprites/card_relique_temporaire.png",
  "rarity": "common",
  "cost_hint": 10
}
```

- `bridge_name` matches the name sent over the Python bridge.
- `effect_id` matches Python `RelicId` value where applicable.

## Augment JSON schema

```json
{
  "id": "augment.hoarders_instinct",
  "effect_id": "gold_per_relic_owned",
  "rarity": "common",
  "slot_cost": 1,
  "cost_hint": 10,
  "tags": ["economy", "synergy"],
  "name_key": "augment.hoarders_instinct.name",
  "description_key": "augment.hoarders_instinct.description",
  "sprite_key": "augment.hoarders_instinct.sprite"
}
```

- `effect_id` is the only hook the Python engine understands (see `src/core/augments.py`).
- `RunState.augments` stores content ids (`augment.*`), not effect ids.

## Adding content

1. Add JSON under `content/base/opponents/`, `relics/`, or `augments/`.
2. Add all referenced keys to `content/localization/fr.json`.
3. Add Godot assets under `godot/assets/` and reference via `*_path` fields.
4. Run Python tests: `cd src && python -m pytest ../tests/test_content_registry.py ../tests/test_modifier_registry.py -q`
5. Launch Godot (F5) and check boot log: `[ContentRegistry] Loaded opponents/relics`.

## Fallback `.tres`

`godot/content/base/*.tres` remain as editor fallbacks. JSON at repo root is loaded first; `.tres` entries are skipped when the same `id` is already registered.
