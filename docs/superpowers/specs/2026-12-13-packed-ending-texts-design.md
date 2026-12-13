# Endings in downloadable builds

The Web and itch builds from 9e63093 contain the ending catalog but none of the ten referenced texts. Running the packaged ending service produces a fallback for every route. A title screen smoke test and a source-tree playthrough both miss this.

- Export the ending texts with the Web preset. Keep the game rules, routes, save format and BGM configuration unchanged.
- Verify the catalog and every referenced text against the game files in the Web PCK and the Windows pack and executable. Reject absent, empty or stale text before distributing a ZIP.
- Include the existing credit files referenced by the distribution notices. Stage both Web archives from identical content and keep their current root layouts.
- Exercise the old and new packages in isolation. Resolve all ten endings from the packaged game, compare the actual text to the source after player-name substitution, and recheck launch in Chrome.
- Opening a Day 6 save in the packaged Web game exposed another missing resource. The collection checked the runtime texture but embedded the original PNG path in rich text. Use the same resolved path for both operations. Test the entire relic catalog in Web, desktop and pixel modes.
