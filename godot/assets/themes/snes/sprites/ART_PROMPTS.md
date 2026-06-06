# Prompts ChatGPT — sprites SNES in-game (Queen)

Style cible : **pixel art 16-bit SNES**, palette limitée (~32 couleurs), contours nets, **pas de filtre bilinéaire** (Nearest en Godot). Ambiance taverne fantasy sombre avec touches cyan/or pour l’UI. Fond transparent sauf indication.

Exporter en **PNG**, une image par fichier listé ci-dessous.

---

## Table & HUD

### `table_felt.png` — 640×256 px
> Pixel art SNES, vue de dessus d’un tapis de table de cartes dans une taverne sombre. Vert forêt profond (#1a3d2e) avec motif damier discret en pixels 2×2, bordure bois sombre sur les côtés courts, légère vignette aux extrémités. Ratio large (~2.5:1). Pas de cartes ni de personnages. Style Final Fantasy VI / Chrono Trigger table de jeu.

### `hud_panel_left.png` — 256×384 px
> Pixel art SNES, panneau HUD vertical pour colonne gauche (résilience, or, heat, reliques). Fond bleu nuit (#12102d) avec bordure dorée pixel 2 px, coins arrondis pixelisés, zone intérieure légèrement plus claire pour le texte. NinePatch compatible (marges ~8 px). Style menu RPG SNES, sans texte intégré.

---

## Cartes

### `card_frame_front.png` — 64×96 px
> Pixel art SNES, cadre de carte à jouer face visible. Fond bleu-violet (#1e1a3a), bordure dorée 2 px, petit ornement coin supérieur gauche (motif fleur de lys pixel). Zone centrale sombre pour le rang et la couleur. Ratio carte standard 2:3. Pas de chiffre ni symbole — cadre seul.

### `card_back.png` — 64×96 px
> Pixel art SNES, dos de carte. Motif géométrique symétrique (losanges entrelacés) en violet (#4a2a6a) et cyan (#5ec8e8) sur fond bleu nuit. Bordure dorée fine. Style deck roguelite fantasy SNES.

### `suit_heart.png` — 32×32 px
> Pixel art SNES, symbole cœur rouge (#e85d5d) centré, contour noir 1 px, fond transparent. Icône nette lisible à 32 px.

### `suit_diamond.png` — 32×32 px
> Pixel art SNES, symbole carreau rouge (#e85d5d) centré, contour noir 1 px, fond transparent.

### `suit_spade.png` — 32×32 px
> Pixel art SNES, symbole pique doré (#e8c97a) centré, contour noir 1 px, fond transparent.

### `suit_club.png` — 32×32 px
> Pixel art SNES, symbole trèfle doré (#e8c97a) centré, contour noir 1 px, fond transparent.

---

## Reliques

### `card_relique_temporaire.png` — 48×128 px
> Pixel art SNES, cadre vertical de relique (carte étroite type artefact). Fond violet profond, bordure dorée ornée, bande basse vide (~30 % hauteur) pour texte du nom de relique en surimpression Godot. Style objet magique SNES, sans texte dans l’image.

---

## Portraits (sièges + fin de manche)

Ratio cible **~50×64 px** affiché (source **64×82 px** recommandé).

### `personnage_player.png` — 64×82 px
> Pixel art SNES, buste portrait joueur (voyageur masqué ou rogue), cape sombre, regard déterminé. Fond dégradé bleu nuit. Style Fire Emblem SNES portrait.

### `personnage_comptable.png` — 64×82 px
> Pixel art SNES, buste « Accountant » — scribe élégant, lunettes pixel, plume et parchemins. Palette gris-bleu et or.

### `personnage_butcher.png` — 64×82 px
> Pixel art SNES, buste « Butcher » — boucher imposant, tablier taché, expression menaçante. Rouges et bruns.

### `personnage_widow.png` — 64×82 px
> Pixel art SNES, buste « Widow » — veuve en deuil, voile noir, yeux perçants violet. Palette violet et gris.

---

## Boutique

### `boutique_background.png` — 640×480 px
> Pixel art SNES, intérieur de boutique de reliques dans une taverne. Étagères latérales, comptoir central vide (zone centrale ~25–75 % × 25–55 % réservée aux reliques UI), lanternes, ambiance chaude mais sombre. Palette bleu nuit + or + cyan accent. Pas de texte, pas de personnage. Ratio 4:3.

---

## Notes techniques

| Fichier | Taille export | Usage Godot |
|---------|---------------|-------------|
| `table_felt.png` | 640×256 | `NinePatchRect` TableFelt |
| `hud_panel_left.png` | 256×384 | `NinePatchRect` HudPatch |
| `card_frame_front.png` | 64×96 | CardWidget frame |
| `card_back.png` | 64×96 | CardWidget dos / voile |
| `suit_*.png` | 32×32 each | Icônes couleur (pas d’atlas) |
| `card_relique_temporaire.png` | 48×128 | RelicWidget |
| `personnage_*.png` | 64×82 | Portraits sièges |
| `boutique_background.png` | 640×480 | ShopOverlay / RunModifierOverlay |

Remplacer les placeholders copiés depuis `gothic/sprites/` dans ce dossier, puis **Project → Reload** dans Godot.
