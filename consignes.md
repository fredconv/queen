Oui. **Cursor + MVP Python est le bon choix.**  
Le piège à éviter : lui demander “fais-moi le jeu”. Il faut le piloter par petites tâches vérifiables.

Cursor supporte des règles projet via `.cursor/rules/`, utiles pour donner des instructions persistantes à l’agent. ([Cursor](https://cursor.com/docs/rules?utm_source=chatgpt.com))

## Structure de dossier

```txt
queen_of_spades_mvp/
  .cursor/
    rules/
      project.mdc
  src/
    main.py
    card.py
    deck.py
    player.py
    ai.py
    game.py
    scoring.py
  tests/
    test_scoring.py
    test_trick_resolution.py
    test_ai.py
  README.md

```

## `.cursor/rules/project.mdc`

À créer dans Cursor :

```md
# Project: Queen of Spades Roguelite MVP

Build a minimal Python terminal prototype of a roguelite trick-taking card game inspired by Hearts.

## Goal
Validate gameplay fun, not production architecture.

## Hard constraints
- Python only.
- Terminal UI only.
- No graphics.
- No external dependencies unless explicitly approved.
- Keep files small and readable.
- Prefer simple deterministic logic over clever abstractions.
- Add tests for scoring, trick resolution, and AI decisions.
- Do not add features outside the current task.
- Do not refactor unrelated files.
- Before coding, summarize the intended change.
- After coding, explain how to run and test it.

## Game rules for MVP
- 4 players: human + 3 AI.
- Express deck: 36 cards, ranks 6 to Ace.
- 9 tricks per round.
- Hearts are penalty cards.
- Queen of Spades is worth 13 penalty points.
- Player has Resilience from 0 to 50.
- If player reaches 50 penalty points, run ends.
- No trump.
- Must follow suit if possible.
- Highest card of led suit wins the trick.

## AI personalities
- Accountant: avoids taking tricks, plays highest safe card below current winning card when possible.
- Butcher: tries to dump penalty cards on others when possible.
- Widow: if predator mode is active, tries to win tricks.
- Fool: not random; follows a fixed obsession, such as dumping Diamonds first.

## Design principle
The game is about readable manipulation, not perfect card play.

```

## Prompt 1 — créer le squelette

À coller dans Cursor Agent :

```txt
Create the initial Python MVP skeleton for this project.

Use the structure described in .cursor/rules/project.mdc.

Implement:
- Card model with suit, rank, value.
- Express 36-card deck: ranks 6,7,8,9,10,J,Q,K,A.
- Shuffle and deal 9 cards to 4 players.
- Basic Player class.
- Trick resolution: highest card of led suit wins.
- Scoring: hearts = 1 point, Queen of Spades = 13.
- A terminal main.py that deals one round and prints hands.

Do not implement roguelite shop, relics, boss rules, or advanced AI yet.

Add basic pytest tests for:
- deck has 36 cards
- each player gets 9 cards
- Queen of Spades scores 13
- trick winner is highest card of led suit

```

## Prompt 2 — IA lisibles

```txt
Implement basic deterministic AI personalities.

Add AI decision logic for:
1. Accountant: follow suit; if possible, play the highest card that does not win the current trick. If impossible, play the lowest legal card.
2. Widow: in predator mode, play the lowest legal card that wins the trick if possible; otherwise highest legal card.
3. Fool: follows a fixed obsession: when legal, always plays Diamonds first, lowest Diamond first. Otherwise lowest legal card.
4. Butcher: if unable to follow suit, dumps Queen of Spades first, then Hearts highest first, otherwise lowest legal card.

Keep the logic simple and readable.

Add tests proving each personality does its signature behavior.

```

## Prompt 3 — boucle jouable terminal

```txt
Make the game playable in the terminal for one full 9-trick round.

Requirements:
- Show the human player's hand sorted by suit and rank.
- Ask the player to choose a legal card by number.
- Enforce follow-suit rule.
- Let AIs play automatically.
- Resolve each trick.
- Print who won the trick and how many penalty points were taken.
- Track cumulative points for each player.
- At the end, print the round summary.

Do not add shop, relics, animations, or saving yet.

```

## Prompt 4 — hook Chelem

```txt
Add the Chelem Alert prototype.

During a round:
- Track how many Hearts each player has captured.
- If any player reaches 5 captured Hearts, print a dramatic alert:
  "CHELEM ALERT: [name] is hunting the table."
- For Widow only, activate predator mode when she reaches 5 Hearts.
- Ensure the alert triggers only once per player per round.

Add tests for the alert condition if practical.

```

## Prompt 5 — première relique

```txt
Add a minimal relic system with exactly one relic: Blood Pact.

Blood Pact:
- Whenever the human player takes penalty points, they gain 2 gold per penalty point.
- Track human gold.
- Print gold changes clearly.

Do not add a shop yet. Just grant Blood Pact at the start of the run through a constant.

```

## Règle d’utilisation Cursor

Travaille en cycles :

1. demande une seule chose ;
2. lance les tests ;
3. joue une manche ;
4. note ce qui est confus ;
5. seulement ensuite, ajoute la feature suivante.

Ton premier objectif n’est pas “faire un jeu”.  
C’est : **prouver qu’une manche 36 cartes / 9 plis est déjà tendue.**