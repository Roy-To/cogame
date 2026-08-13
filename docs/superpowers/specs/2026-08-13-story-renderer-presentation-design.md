# Story Renderer Presentation

## Problem and outcome

Story pagination exists, but `main.gd` still owns story text selection, action gating,
page animation, and both desktop/mobile assignments. Pages appear mostly as static
text. Introduce one portrait-free, speaker-free Story Renderer that owns the shared
presentation state and adds restrained pacing without changing authored prose.

## Current paths

- `StoryPaginator` owns lossless page construction and the current page index.
- `main.gd::_scene_body_text()` and `_mobile_adventure_body()` duplicate body lookup.
- `main.gd::_build_actions()` gates choices, while `_animate_story_page()` fades text.
- `_refresh_background_image()` swaps story backgrounds immediately.

## Scope

1. Add `StoryRenderer`, retaining `StoryPaginator` as its page model.
2. Return one shared view model for desktop and mobile body text and page progress.
3. Reveal a newly entered page progressively. While revealing, expose a single
   `全文表示` action; confirm or that action completes the page immediately.
4. Show page navigation after reveal, and gameplay choices only after the final page
   is fully revealed.
5. Make reduced motion, animation speed zero, and assisted repeat events display
   immediately.
6. Keep the existing page fade and add a short background crossfade when a valid
   background changes.
7. Preserve thin compatibility methods and the `story_paginator` reference on the
   scene for existing checks.

## Non-goals

- No portraits, speaker labels, nameplates, dialogue parsing, auto-play, voice acting,
  prose rewrite, save-format change, or gameplay-rule change.
- No change to page segmentation or repeat-run automatic resolution.

## Compatibility and error handling

- Empty text is immediately complete so actions never become unreachable.
- Renderer presentation state is UI-only and restarts after reload.
- A missing background still clears safely and does not animate a stale image.
- At most one page/background tween is retained; a new transition cancels the old one.

## Verification

- Focused renderer check: identity reset, progressive reveal, immediate reveal,
  reveal action, final-page gating, backwards navigation, and empty text.
- Existing story pagination/UI, gamepad, reduced-motion, and phase checks.
- Full suite plus all adventure screenshots in landscape and portrait modes.
