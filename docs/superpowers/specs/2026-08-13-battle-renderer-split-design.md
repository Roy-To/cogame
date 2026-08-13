# Desktop / Mobile Battle Renderer Split

## Goal

Separate battle rendering by output surface without changing battle rules, input,
layout, or visible copy. `main.gd` remains the scene owner and keeps its existing
entry-point method names so callers do not change.

## Boundary

- `DesktopBattleRenderer` owns the desktop detail panel, battle stage, and desktop
  enemy-slot rendering.
- `MobileBattleRenderer` owns mobile/landscape-pixel battle visibility, header and
  resource rendering, mobile enemy rendering, and mobile hand rendering.
- Layout, animation, input, selection mutation, and shared visual helpers remain on
  the scene host. Renderers call those helpers through the host boundary.
- `main.gd` retains thin `_refresh_battle_panel`, `_refresh_battle_stage`,
  `_refresh_enemy_slots`, `_render_mobile_battle`, `_render_mobile_battle_enemies`,
  and `_render_mobile_battle_cards` compatibility methods.

## Verification

- A focused boundary check verifies ownership and delegation.
- Existing battle, gamepad, accessibility, and phase checks must pass.
- Pixel QA must pass all normal, portrait, and landscape battle captures.

