# Queen Editor (plugin Godot)

## Theme preview dropdown

Sur les scènes UI (`Shop`, `CardWidget`, …), propriété **Editor Preview Theme Id** :

- **Plugin actif** : liste tous les thèmes trouvés dans `content/base/themes/` (OptionButton).
- **Plugin inactif** : menu déroulant de secours (`theme.gothic`, `theme.snes` via `@export_enum`).

## Activation

1. **Projet → Paramètres du projet → Plugins**
2. **Queen Editor** → cocher **Activé**
3. Redémarrer Godot si la liste n’apparaît pas.

Le plugin est aussi référencé dans `project.godot` (`editor_plugins`).

## Nouveau thème

Ajouter `content/base/themes/mon_theme.tres` puis recharger le projet.  
Si le plugin est actif, il apparaît automatiquement. Sinon, ajouter l’id dans `@export_enum(...)` des scripts concernés (temporaire).
