# Queen of Spades Roguelite MVP

Prototype terminal Python d'un jeu de levées inspiré de Hearts.

## Architecture headless

```
src/
  core/                 moteur sans I/O (règles, IA, manche, événements)
  interfaces/terminal/  présentation CLI (print, input, formatage)
  simulations/          avatar debug, batch, rapports Markdown
tests/
```

Le core ne fait jamais `print()` ni `input()`. Il reçoit des choosers injectés et émet des événements structurés (`core/events.py`).

## Lancer une manche

```powershell
cd C:\Projects\Queen
python src/interfaces/terminal/main.py
```

Ou :

```powershell
.\play.ps1
```

## Tests

```powershell
python -m pytest tests/ -v
```

## Simulation debug

```powershell
python src/debug_sim.py
.\debug.ps1
python src/debug_sim.py --profile balance
```

## Règles MVP

- 4 joueurs, jeu express 36 cartes (6 à As)
- 9 cartes par joueur, 9 plis
- Cœurs = 1 point de pénalité, Dame de Pique = 13
- Obligation de suivre la couleur ; plus haute carte de la couleur demandée gagne

## IA (MVP)

- **Accountant** : évite de prendre le pli
- **Butcher** : se débarrasse des pénalités quand il est défaussé
- **Widow** : passive par défaut ; mode prédateur après Chelem Alert
- **Fool** : joue les Carreaux en priorité

## Heat (anti-passivité MVP)

Score par joueur : **+6** si pénalités = 0, **+3** si pénalités ≤ 2, **+5** si Chelem Alert, **+1** par tranche de 10 gold, **+1** par déclenchement Blood Pact.

## Run structure (prototype)

- **Resilience** : cumul des pénalités du joueur run ; fin à **50**
- **Multi-manches** : or et reliques persistent
- **Économie** : +1 gold par point de pénalité pris en fin de manche (+ Blood Pact en pli)
- **Boutique** : 2 reliques aléatoires ou skip (10 gold)

```powershell
python src/run_sim.py --profile quick
python src/run_sim.py --profile balance
```

## Archétypes de run (meta profiling)

Compare **Passive / Greed / Predator** sur les mêmes seeds :

```powershell
python src/archetype_sim.py
python src/archetype_sim.py --profile balance
```

## Reliques (prototype)

- **Blood Pact** via `STARTING_RELICS` — +2 gold par point de pénalité (humain)
