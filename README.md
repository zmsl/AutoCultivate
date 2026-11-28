# AutoCultivate

For WoW Forever Tauren: right-click a herb to cast **Cultivation** (spell 20552) while it is off cooldown.

- **Shift**+right-click a herb casts Cultivation; a plain right-click still gathers. In Options you can make it a
  plain right-click instead, or the automatic choice (right-click without Herbalism, shift+right-click with it).
- Options > AddOns > AutoCultivate > Herbs: tick the herbs Cultivation is cast on (all by default), with
  Select all / Deselect all.
- Cultivation casts on release of a short click. Holding the button still turns the camera.
- Herb tooltips show "Cultivation: Ready" or the time left on its cooldown.
- The button is rebound only while the mouse is on a herb, Cultivation is ready, and you are out of combat.
  The click is always yours: nothing is cast without it.

`/autocultivate` opens the settings; `/autocultivate debug` toggles debug messages and prints the current state.

## Install

From CurseForge, or link this folder (`AutoCultivate`) into the Forever `Interface\AddOns` folder.
It needs only the `.toc` and `.lua`.

## Development

`make bootstrap` once, then `make check` (luacheck, syntax, upload-tool tests) before a push. `make package-check`
builds and checks the zip locally. Releases: push a `vX.Y.Z` tag; the `release` workflow drafts a GitHub release with
the zip, and publishing that draft uploads it to CurseForge (`publish` workflow, `CF_API_KEY` secret).
