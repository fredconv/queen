# Run modifiers

Pre-round choice cards (`run_modifier.*`) — pick **1 of 3** after the shop (from round 2 onward).

## Schema

```json
{
  "id": "run_modifier.penalty_doubled",
  "effect_id": "double_penalty_points",
  "name_key": "run_modifier.penalty_doubled.name",
  "description_key": "run_modifier.penalty_doubled.description",
  "params": { "gold_multiplier": 0.5 }
}
```

`params` is optional (used by `reduced_round_gold` and `heat_gain_on_trick_win`).

## Pilot modifiers

| id | effect_id |
|----|-----------|
| `run_modifier.penalty_doubled` | `double_penalty_points` |
| `run_modifier.reduced_rewards` | `reduced_round_gold` |
| `run_modifier.heat_on_trick_win` | `heat_gain_on_trick_win` |

Engine hooks: `src/core/run_modifiers.py`, `run_session.py`, `run.py` (trick win heat).

i18n: `content/localization/fr.json` — Godot UI labels in `godot/localization/fr.csv` (`ui.run_modifier.*`).
