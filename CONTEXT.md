# Desktop Aquarium — Session Context (March 10, 2026)

Use this file to continue the conversation on a new account. Paste or reference it to give Claude full context.

---

## Project Overview
- **Path**: `C:\Users\USER-PC\Desktop\DesktopAquarium\godot`
- **Engine**: Godot 4.6.1, Vulkan, Forward+
- **Godot exe**: `C:\Users\USER-PC\OneDrive\Desktop\Godot_v4.6.1-stable_win64_console.exe`
- **GPU**: NVIDIA RTX 4070 SUPER, display 2560x1440
- **OS**: Windows 11 (build 26200)
- Interactive 3D aquarium desktop wallpaper. Two modes: App UI (management) + Wallpaper (desktop rendering).

## What We've Been Working On — UI Overhaul

### Architecture
- **Side navigation** (200px left panel) with 4 pages: Design, Shop, Collection, Settings
- All UI is built **programmatically in GDScript** — no .tscn scene files for UI
- Premium glass-themed dark UI with subtle aquarium feel
- Ocean color palette: deep navy backgrounds, teal accents, glass-edge borders
- **Inter font family** (OTF files renamed to .ttf) loaded at runtime via UITheme autoload

### Key UI Files
- `scripts/ui/app_ui.gd` — Side nav, page routing, water gradient shader background
- `scripts/ui/ui_theme.gd` — Central theme factory (fonts, colors, glass panels, buttons)
- `scripts/ui/pages/edit_page.gd` — **THE MAIN FILE WE'RE ACTIVELY EDITING**
- `scripts/ui/pages/shop_page.gd` — Shop with Fish/Decorations/Coins tabs
- `scripts/ui/pages/collection_page.gd` — Owned items display
- `scripts/ui/pages/settings_page.gd` — Performance, Wallpaper, Display, About
- `scripts/ui/components/item_card_system.gd` — 3D thumbnail card system
- `assets/shaders/ui_water_bg.gdshader` — Animated water gradient background

### Design Page (edit_page.gd) — Current State
The Design page has:
- **Left side (dominant)**: 3D tank preview with decorative frame border
- **Right panel (320px)**: Tank selector dropdown, Fish/Decor/Tank tabs, item cards with thumbnails

#### Tank Preview Architecture (current):
```
preview_outer (Control, fills left side)
  └─ bg (ColorRect, dark background)
  └─ tank_margin (MarginContainer, 40/40/28/50 padding)
      └─ aspect_container (AspectRatioContainer, 16:9, STRETCH_FIT, centered)
          └─ frame_panel (PanelContainer, dark walnut wood border, 10px thick)
              └─ inner_frame (PanelContainer, dark bevel edge, 2px border)
                  └─ preview_container (SubViewportContainer, stretch=true)
                      └─ sub_viewport (SubViewport, 1280x720)
                          └─ aquarium_3d instance (loaded at runtime)
                  └─ NoTankLabel
              └─ blocker (Control, MOUSE_FILTER_STOP)
  └─ name_lbl + badge (floating overlays)
  └─ actions (Feed/Tap Glass buttons, anchored below frame)
```

#### What's Working:
- 2D styled frame (dark walnut PanelContainer with inner bevel) around the viewport
- 16:9 AspectRatioContainer keeps preview landscape at any window size
- Camera parallax DISABLED in preview (only active in wallpaper mode)
  - `camera_controller.gd` has `@export var parallax_enabled: bool = true`
  - edit_page.gd sets `cam.parallax_enabled = false` after loading aquarium
- Mouse input fully blocked on preview (MOUSE_FILTER_IGNORE + MOUSE_FILTER_STOP blocker)
- SubViewport: `handle_input_locally = false`, `gui_disable_input = true`

#### What Still Needs Work:
- **The frame border might need tweaking** — user wanted a thinner, more premium look
- The frame is currently a simple StyleBoxFlat with dark wood colors. User originally wanted a 3D model border (downloaded `assets/models/tank_frame.glb` from Meshy AI) but we couldn't get it to align properly in 3D space, so switched to 2D styled panels
- User may want to revisit the 3D frame approach or try a different asset
- The old PNG frame (`assets/textures/tank_frame.png`, 525x350) is also still in the project

#### Camera Controller Changes:
```gdscript
# camera_controller.gd — added parallax_enabled flag
@export var parallax_enabled: bool = true

# In _process(): only reads mouse position if parallax_enabled
if parallax_enabled:
    # ... mouse parallax code
else:
    target_mouse_offset = Vector2.ZERO
```

### Autoloads
UITheme, SaveManager, TankConfig, ItemCards, GameManager, InputManager, TrayController, AudioManager, PerfManager

### Color Palette (from UITheme)
- BG_BASE: `Color(0.012, 0.025, 0.05)` — deepest navy
- GLASS_EDGE: `Color(0.2, 0.45, 0.65, 0.18)` — subtle glass border
- ACCENT_TEAL: `Color(0.08, 0.3, 0.35)` — primary accent
- Frame border: `Color(0.18, 0.12, 0.07)` — dark walnut highlight
- Frame bg: `Color(0.06, 0.04, 0.025)` — dark walnut base

### User Preferences
- Premium, minimalistic, sophisticated feel — NOT cluttered
- Subtle aquarium/fishtank theme (soft blue/teal, glass edges, water feel)
- Hover reactions on cards (glow effect)
- Desktop only — no mobile considerations
- Prefers the "full treatment" — go all out on polish
- Wants the tank preview to be the dominant visual element on the Design page
- Wants a thin, clean frame border around the preview (not too thick)

## Other Important Context

### Fish System
- 10 types: clownfish, blue_tang, goldfish, blowfish, anglerfish, puffer, trout, dory, angelfish, seahorse
- AI states: IDLE, CRUISING, DARTING, FLEEING, EATING, SCHOOLING
- 3D fish with skeletal animations from Blender
- fish_3d.gd auto-detects AnimationPlayer, plays swim animations

### Save System
- Multi-tank support (freshwater/saltwater)
- Tank settings: bubble_rate, fog_density, light_intensity
- `SaveManager.get_tank()`, `SaveManager.update_tank()`, `SaveManager.create_tank()`

### Running the Project
```bash
# Normal launch (app mode)
"/c/Users/USER-PC/OneDrive/Desktop/Godot_v4.6.1-stable_win64_console.exe" --path .

# Import new assets
"/c/Users/USER-PC/OneDrive/Desktop/Godot_v4.6.1-stable_win64_console.exe" --path . --headless --import --quit
```

### Git
- Local repo at `C:\Users\USER-PC\Desktop\DesktopAquarium`
- Branch: `main`
- Remote: `https://github.com/ZaanKerel/Aquarium.git`

## Files Modified This Session
1. `scripts/ui/pages/edit_page.gd` — Major rework of preview area (frame, aspect ratio, layout)
2. `scripts/camera_controller.gd` — Added `parallax_enabled` flag
3. `assets/models/tank_frame.glb` — Downloaded from Meshy AI (3D frame, unused currently)
4. `assets/textures/tank_frame.png` — Wooden frame PNG (unused currently)
5. `scripts/inspect_glb.gd` — Deleted (was temp inspection script)
