# Sprites gothiques — Queen Godot UI

Pack pixel-art du thème **gothic** (`assets/themes/gothic/sprites/`). All textures use **Filter = Nearest** and **Repeat = Disabled**.

Global default is set in `project.godot` (`textures/canvas_textures/default_texture_filter=0`). Individual `TextureRect` / `NinePatchRect` nodes also set `texture_filter = 0`.

## Asset map

| File | Size (px) | Usage |
|------|-----------|--------|
| `hud_panel_left.png` | 1024×1536 | Left HUD panel — `NinePatchRect` margins 16 / 12 / 16 / 12 |
| `table_felt.png` | 2007×783 | Trick table background (`TrickPanel` → `TableFelt`) |
| `card_frame_front.png` | 1024×1536 | Card face frame (`card_widget.tscn`) |
| `card_back.png` | 1024×1536 | Reserved for face-down cards (not wired yet) |
| `suit_spade.png` | 1024×1536 | Suit icon — S |
| `suit_heart.png` | 1024×1536 | Suit icon — H |
| `suit_diamond.png` | 1024×1536 | Suit icon — D |
| `suit_club.png` | 1024×1536 | Suit icon — C |
| `suits_sheet.png` | 1536×1024 | Backup atlas (prefer individual suit PNGs) |
| `buttons_ui_sheet.png` | 1536×1024 | 3 horizontal states: normal / hover / pressed (512×1024 each) |
| `button_9slice.png` | 1774×887 | Optional single-button 9-slice (not used; sheet preferred) |
| `boutique_background.png` | 1369×1149 | Shop overlay background — relics in central slot (~22–78% × 44–82%) |

## Display sizes

- **Card widget**: 96×144 (scaled from 1024×1536 source)
- **Top-bar buttons**: min ~120–140×40 with 9-slice margins ~48 px on sheet cells

## Card labels

Bridge sends labels like `7D`, `10H`, `AS` (rank + suit letter). `card_widget.gd` parses the last character as suit and the prefix as rank.

## Re-import

After replacing PNGs, open the project in Godot or run **Project → Reload Current Project** so `.import` files regenerate.
