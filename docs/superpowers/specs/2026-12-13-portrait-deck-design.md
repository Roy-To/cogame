# Inspecting cards after a reward

After taking a card and resuming at 390 × 844, the deck's two occupied cost columns used only about a third of the width. Cards were 55 pixels wide, the close control only 17 pixels tall, and swiping across a card could open its preview.

- Keep the existing sort, per-card identity, cost counts and filters. In portrait, use non-overlapping rows below cost headings. Keep the desktop stacks. Resize the current buttons in place so rotation preserves filters, focus and the selected original deck index.
- Fit readable labels and touch targets in the available area, including long upgrade and removal captions, piles, no matches and maximum text scale. Vertical scrolling must reach the last card.
- Share the reward tap cancellation logic with deck controls. Scrolling, rotation, loss of focus and touch cancellation must never commit a pending choice or change the run. Keep the existing separate comparison and confirmation.
- In the browser, dragging from a card did not scroll the list. Follow the finger throughout a swipe and leave scrollbar gestures to the native scrollbars. Cancel held mouse, keyboard and gamepad confirmation on rotation as well as touch.
- Test mouse, touch, keyboard and controller events in both art modes, including preview during rotation, scroll position, filter changes, card piles and destructive actions on isolated test saves. Recheck the release Web build with browser touch input.
