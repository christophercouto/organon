# notes for coding agents

read this before you change anything. it holds for people too. why we work this way is in
[`CONTRIBUTING.md`](CONTRIBUTING.md). this page is the short, literal version.

## the measure

organon is a quiet set of corrections to world of warcraft: forever. each one starts as a single small irritation, and is
built only from blizzard's own ui atlas. it is finished when it looks like something the game always had. if it still
looks added, keep working.

when two solutions both work, take the one that adds less.

## the game

- world of warcraft: forever only, interface 16001. it is neither retail nor classic, and its api differs from both.
- don't guess an api or an atlas name. look it up in blizzard's own code for forever: the `forever` branch of
  [wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever). if you can't confirm it, say so.
- the game runs lua 5.1: no `goto`, no `//`, no bitwise operators. luajit accepts some of these, so a passing test is not
  proof. `tools/tests/lua51.lua` looks for them.

## the map

| path | what it is |
|:--|:--|
| `Organon/` | core. depends on no other addon |
| `OrganonSynodia/` | looking for group. runs alone, or as a page of core's settings |
| `OrganonEpibole/` | mouseover casting. runs alone, or as a page of core's settings |
| `OrganonAkos/` | debuff removal. runs alone, or as a page of core's settings |
| `*/Core/` | startup, saved settings and their defaults |
| `*/Modules/` | the features |
| `*/Settings/` | the options and their previews |
| `*/Synthesis/` | synthesis: skins that match another interface, in the addons that have one |
| `*/Locales/` | every word a player reads. `enUS.lua` is the source, the others translate it |
| `*/Libs/` | other people's libraries. don't edit them |
| `tools/tests/` | the tests, and `helpers.lua`, which stands in for the game |

- a new lua file must be listed in its addon's `.toc`.
- a look that matches another interface goes in the `Synthesis/` folder of the addon it dresses. code outside that folder
  doesn't name another interface for the sake of its looks. `tools/tests/skin-names.lua` checks.

## working with blizzard's interface

- use `hooksecurefunc` and `HookScript`. never replace a blizzard function, and don't write over
  blizzard's own fields. `OrganonSynodia/Modules/SearchGuard.lua` does it once, to free a stuck search. don't add another.
- don't press blizzard's buttons or set its choices from our code. the game can then refuse its own next step. picking a
  category for the player on create listing once blocked the search that follows.
- don't move, show or hide protected frames in combat. check `InCombatLockdown()` first.
- some values are secret in combat. don't compare them, calculate with them or branch on them.
- the game deletes an item only on a real click, one for each. don't look for a way around it.
- take art from blizzard's atlases and templates. add no image files. the logos are the only ones.

## options

- every feature is off by default. set the default in the addon's `Core/Database.lua`.
- turning a feature off puts back what it changed. if that takes a reload, the option says so.
- options that belong to a feature sit under it, and are greyed out while it is off.
- where a frame sits and how big it is belong in edit mode, not in the settings window.
- every option has a label, a description and a preview in the info panel. the preview shows what the player will see.
- player-facing text goes through `L["..."]`, with the english in `Locales/enUS.lua`. a new or reworded line also needs its
  translations, and its old one removed. `tools/tests/locales.lua` checks. use blizzard's own translation of its terms.
  `ptPT.lua` and `esES.lua` hold only the lines that differ from `ptBR.lua` and `esMX.lua`.

core's settings pages are made with `ns.SettingsUI.AddPage(name, build, section)`. each other addon adds its page to them in
its `Settings/OrganonPage.lua`, and shows its options by itself when core isn't there. change both.

## writing code

- change only what the task needs. no reformatting, no renaming, no tidying on the way past.
- when you remove a feature, remove all of it: settings, strings, defaults, tests and its place in the readme.
- comments say why, briefly. the code already says what.
- save nothing outside the addon's own saved variables. send nothing anywhere.
- don't change the version number.

## tests

run all of them from the repo's root before you call anything done:

```bash
for t in tools/tests/*.lua; do case "$t" in */helpers.lua) continue;; esac; luajit "$t" || echo "FAILED: $t"; done
```

- test the real files, loaded with `Helpers.load("Organon")`. don't copy code into a test.
- a bug fix comes with a test that fails without it, when the bug can be reproduced outside the game.
- never weaken or skip a test to make it pass.

## saying what you know

keep these apart when you report your work:

- **seen**: it was checked in the game.
- **tested**: the tests cover it, and nobody has looked at it in the game.
- **assumed**: neither. say what would settle it.

how a thing looks, and what the game blocks, can't be tested outside it. until someone has looked, call those assumed.

## docs and licenses

- the readme lists only what is built. never what is planned. update it with the change.
- readme style: lowercase, quiet, short. pictures are current captures from the game, with other players' names blurred.
- the project is mit. don't copy code, data or art from another addon unless its license allows it under mit, and then
  credit it in the readme. gpl and "all rights reserved" are both a no.
