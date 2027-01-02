<p align="center"><img src="assets/banner.png" alt="organon. instruments of intuition. open source, built from the source, forever."></p>

<p align="center"><b><a href="#organon-core">core</a></b> · <b><a href="#organon-synodía">synodía</a></b> · <b><a href="#organon-epibolḗ">epibolḗ</a></b> · <b><a href="#organon-ákos">ákos</a></b> · <a href="#install">install</a></p>

## what is organon

*organon* (/ˈɔːr.ɡə.nɒn/ · or-guh-non), from the ancient greek ὄργανον: "instrument," "tool," "organ of sense." it is
the title given to aristotle's works on logic, which were never a doctrine so much as the apparatus for thinking clearly.

here it is a quiet set of corrections to world of warcraft: forever. each one starts as a single small irritation, and is
built only from blizzard's own ui atlas. it is finished when it looks like something the game always had. if it still
looks added, we keep working.

aristotle's organon was several works under one name. ours is too. organon is the core, and the others are made in its
manner. each is an addon in its own folder, and everything in it is yours to turn on.

| | | what the name means | what it does | needs |
|:-:|:--|:--|:--|:--|
| <img src="assets/logo.png" width="56" alt=""> | **[organon: core](#organon-core)** | the instrument | the foundation, and the small corrections | nothing |
| <img src="assets/synodia-logo.png" width="56" alt=""> | **[organon: synodía](#organon-synodía)** | a company of travellers | looking for group | nothing |
| <img src="assets/epibole-logo.png" width="56" alt=""> | **[organon: epibolḗ](#organon-epibolḗ)** | a casting upon | mouseover casting | nothing |
| <img src="assets/akos-logo.png" width="56" alt=""> | **[organon: ákos](#organon-ákos)** | a remedy | debuff removal | nothing |

inside them works *sýnthesis* (sin-thuh-sis), a putting together: if you use another interface, it dresses organon to match.
so far it does so for the make room overlay, for what synodía adds to looking for group, and for ákos's squares.

## organon: core

![organon. where every tool is forged, and every small wrong set right.](assets/banner-core.png)

the foundation, and the bench the rest is worked on. here live the small corrections, each too slight for an addon of its
own.

- **make room overlay**: as your bags fill, a small window lists your cheapest junk, so you needn't sift through it.
- **three item lists**: say once what is for destroy, for vendor or a keepsake. auto-vendor sells what you marked.
- **tooltips**: what a waylaid crate pays and the cheapest way to fill it, and what a craftsman's writ should earn or cost you.
- **color item stats**: a color for each kind of stat on an item, so they are quicker to tell apart.
- **sync action bars**: with dual specialization, both sets of talents keep the same action buttons. a recap lists what
  changed.
- **count macros in the spellbook**: a spell that a macro on your bars casts no longer glows there as missing.
- **edit mode nudge**: exact positions for any frame that uses edit mode, blizzard's or another addon's.
- **one settings window**: organon, synodía, epibolḗ and ákos in one place, in the manner of blizzard's own.

<details>
<summary><b>make room overlay, item lists, auto-vendor</b></summary>

**the overlay** lists grey items, and white and green items marked for vendor. it never touches a keepsake.

- it shows once you have few free bag slots left, 3 or fewer unless you pick another number, and stays while they are full.
  so you can make room before you have to. or always, only out of combat, or only under your mouse.
- ctrl + click deletes a stack. delete on one click says which items go at once: grey items as it comes. any other turns
  red on the first click and goes on the second.
- middle click puts an item on marked for keepsake.
- an incinerate button sits above the overlay when something is marked for destroy. each click destroys one
  stack at once. you are asked only when you put an item on the list. the game allows one delete per click, so it
  can't be faster than that.
- scale, icon size, spacing, growth, fading and the rest are in edit mode, in the overlay's own settings.
- include white items lists the unmarked ones too. nothing above green is ever listed. quest items and equipment sets are
  left alone, and a quest item is never incinerated, even if it is marked for destroy.
- if auctionator is loaded it can price by the last scan instead of the vendor.
- if polestar or ellesmereui is already deleting junk, organon asks before it switches that off, so only one is at work. say
  no, and nothing changes. turning the overlay off puts theirs back.
- it looks like blizzard's own. if you use ellesmereui or flareui, sýnthesis matches it to that: ellesmereui's item
  slots in your theme and font, or flareui's round slots with a bronze rim. to keep blizzard's look, set overlay
  appearance to blizzard. that takes a reload.

**the lists** say what each item is, in three ways:

- marked for destroy: destroyed with the overlay's incinerate button.
- marked for vendor: sold by auto-vendor. grey, white and green items are listed in the overlay too.
- marked for keepsake: never offered by the overlay, never destroyed, never auto-vendored.

an item goes on a list with a key click in your bags, loot or a chat link. each list has keys of its own, off until
you pick them. clicking it again takes it off. you can also drop an item on the box in the list, and take one off with its
red cross.

**auto-vendor** sells everything marked for vendor when you open a vendor, up to 12 stacks per
visit, which is what the game's buyback holds. hold shift to skip it. grey items are sold only
if they are on that list too. the lists and auto-vendor work with the overlay off.

**with baganator**, if you turn it on, what you drag into its junk category counts as marked for vendor. to have that category
follow your list in turn, pick organon as the junk plugin in baganator's settings.

</details>

<details>
<summary><b>tooltips: waylaid crates, craftsman's writs, item stats</b></summary>

prices come from auctionator's last scan and need auctionator. the rest works without it.

**waylaid crates**

- crate price and favor: the merchant's favor a crate pays, and the cheapest item to fill it with. the favor amounts come
  from players' reports, as the game doesn't show them.
- hold shift for details: everything the crate takes with its price, cheapest first.
- show how many you have: how many of the item you already have, such as (12). the price stays that of the full amount.
- show price age: how many days old the price is, while you hold shift.
- mark crate items: a line on anything a crate can be filled with, so you keep it for later.
- show item marks: the line from mark crate items always, or only while you hold shift.

**craftsman's writs**

- writ profit or loss: the average of a writ's coin pouch, less the auction price of the item it asks for. hold shift to
  see how it was worked out. the averages are players' estimates, as blizzard gives only the most a pouch can hold.

**item stats**

- color item stats: each kind of stat has its own color, so they are quicker to tell apart. the five main stats, attack,
  spell and defense stats, and each school of magic. the rest of the tooltip keeps its colors.

</details>

<details>
<summary><b>sync action bars</b></summary>

change a button with one set of talents, and the other has the change when you switch to it.

- turning it on asks whose buttons to keep. the other set's are replaced, and organon keeps a copy of them. turn it off, and
  it asks whether to put them back.
- where a set can't use the shared spell, it keeps what it has on that button.
- the last change wins. a spell both sets can use replaces what the other had on that button, even a spell of its own.
- macros carry over too.
- **recap**: after a switch, a window lists the buttons that were replaced or emptied, what each held and what it holds now.
  spells left on none of your bars come first. it can be turned off.
- **missing spells**: the recap also lists the class spells on none of your bars, by themselves or in a macro, and macros that
  name a spell you haven't learned. if no button changed, it opens only when there is something new to list.
- it is set for each character.

</details>

<details>
<summary><b>count macros in the spellbook</b></summary>

blizzard's spellbook makes a spell glow while it isn't on your action bars, even when a macro on them casts it.

- with this on, such a spell doesn't glow, and its tooltip names the macro.
- the spellbook's own options menu gets a tick for it, count spells in macros, beside hide passives.
- all the spells a macro can cast count, whatever its conditions. a macro that names a rank counts for that rank only.
- the spellbook's search for "missing from action bar" still lists them.

</details>

<details>
<summary><b>edit mode nudge</b></summary>

select a frame in edit mode and the controls appear on it, or in a window you can move. the other frames dim meanwhile.

- x and y in units, where 0, 0 is the exact center of the screen.
- arrow keys move it 1 unit, shift 10. the mouse wheel moves it 1 unit up or down, with shift left or right.
- undo, one move at a time. reset puts the frame back where it was when you opened edit mode.
- organon's own frames always have these controls, even with this off.

five extras, each its own option:

- **show gaps between frames**: the free space on each side while a frame moves, and the distance to any frame you point at.
- **show alignment lines**: a line when an edge or a center is level with another frame. nothing is pulled to it.
- **centering buttons**: center h, left to right, and center v, top to bottom.
- **slide to edge buttons**: left, right, up and down, until it touches the next frame, or the edge of the screen.
- **mirror button**: the same height as another frame, as far from the center, on the other side of the screen.

</details>

<details>
<summary><b>the settings window</b></summary>

`/organon` opens it. organon, synodía, epibolḗ and ákos each have a header there, and one list under it.

- click a name to jump to its options, or fold away the ones you don't need.
- search goes straight to the option you mean, and lights it up for a moment.
- point at an option to see what it does, with a preview beside it.
- defaults resets the list you are in. it asks first, and your item lists and key bindings stay.

</details>

**good to know**

- `/organon help` lists the commands. `/organon junk reset` puts the overlay back where it started.
- settings are saved in `OrganonDB`.

## organon: synodía

![organon: synodía. looking for group.](assets/banner-synodia.png)

*synodía* (sin-oh-dee-ah), from the ancient greek συνοδία: *syn*, together, and *hodos*, the road. here it is whoever you
set out with, for a dungeon or a raid.

blizzard's own group finder, given the room it needed: the same lists, the same rows, the same buttons.

![the group browser in the extended window: groups on the left, players on the right, filter toggles above them.](assets/lfg-group-browser.png)

- **extended window**: groups and players side by side, with the filters laid out above them.
- **standard window**: blizzard's layout as it was, with the same filters in one button.
- **the small things**: level range, and hiding delisted listings.

player names in the pictures are blurred.

<details>
<summary><b>the extended window: group browser, create listing, who list</b></summary>

one wider window, on every tab.

- **group browser**: groups and players side by side, each with its own list. every listing shows once. send message
  and group invite move up beside the dropdowns. a player's tooltip also says which zone they are in.
- **inline filter toggles**: a quiet row above the lists. for groups, the roles still open, and whether there is
  already a tank or a healer. for players, their roles and their class.
- **create listing**: the categories stay in view on the left while you fill in the right.
- **who list**: the same list, with room to read it.

groups can sit on the left or the right, and the whole window scales from 70 to 130 percent.

<p>
  <img src="assets/lfg-create-listing.png" width="49%" alt="create listing in the extended window, with the categories kept on the left.">
  <img src="assets/lfg-who-list.png" width="49%" alt="the who list in the extended window.">
</p>

</details>

<details>
<summary><b>the standard window: the filter button, create listing</b></summary>

leave the extended window off and blizzard's layout stays as it was, buttons at the bottom and all. there is less
room here, so the same filters fold into one filter button beside the activity dropdown. a red x appears on it when a
filter is on, and clears them.

<p align="center"><img src="assets/lfg-standard-filter.png" width="75%" alt="the group browser in the standard window, with the filter button open and one filter ticked."></p>

<p align="center"><img src="assets/lfg-standard-categories.png" width="49%" alt="create listing in the standard window."></p>

</details>

<details>
<summary><b>every option, in either window</b></summary>

- **gear menu filters**: playstyle, and no bosses defeated (only groups on a fresh run). they sit under
  `show all level ranges`, where you would look for them.
- **player level range**: only players within 3, 5 or 10 levels of yours.
- **hide delisted listings**: leaves out groups and players whose listing was taken down since your search.
- **reset filters on login**: a clean start each time. left off, your filters are remembered.
- **window appearance**: works only while ellesmereui skins the looking for group window. what synodía adds to it then
  matches. blizzard puts synodía's own parts back, after a reload. ellesmereui's skin of the window is switched off in
  ellesmereui.

</details>

**good to know**

- it works alone, or beside core.
- `/synodia` opens the options: in organon's settings when organon is there, in blizzard's options under addons when it
  isn't. `/synodia filters` prints what the filters are doing, for bug reports.
- there is no language filter. the game's search sends no language to filter on.
- settings are saved in `OrganonSynodiaDB`.

## organon: epibolḗ

![organon: epibolḗ. mouseover casting.](assets/banner-epibole.png)

*epibolḗ* (eh-pee-boh-lay), from the ancient greek ἐπιβολή: *epi*, upon, and *bolḗ*, a throw. a casting upon someone. for
epicurus it was also the mind turned toward a thing, so as to grasp it directly. aristotle's word for that thing would be
*tóde ti*: this one, here.

point at a unit frame, a nameplate or a character in the world, and press a key. the spell goes to whoever is under your
pointer, and your target stays as it was. away from them, the same keys do what they always do.

- **one list**: every binding on one page, in the manner of blizzard's own key bindings. two keys for each.
- **any unit frame**: your own, your target, party, raid and boss, blizzard's or another addon's.
- **nameplates and the world**: the same keys work on a nameplate, or on the character itself.
- **quick bind**: open your spellbook, point at a spell, press its key, and go on to the next.

<details>
<summary><b>what you can bind</b></summary>

- **spells**: cast at the highest rank you know, or at the one rank you choose.
- **dispel and resurrect**: bound once for all your characters. each casts its own class's spell.
- **macros and trinkets**: write `[@mouseover]` in a macro to have it act on the one you point at.
- **target and menu**: left and right click as they come, and free to move elsewhere.

keys, mouse buttons and the mouse wheel all work, with alt, ctrl and shift.

</details>

<details>
<summary><b>when you change talents</b></summary>

your spells belong to the character and stay in the list. one your current talents don't have turns grey and gives up its
key until you change back. a binding can also be kept to one set of talents.

</details>

**good to know**

- it works alone, or beside core. `/epibole` opens the page: in organon's settings when organon is there, in a window of its
  own when it isn't.
- blizzard's own click cast bindings come first, if you have set any. run one click casting addon at a time.
- bindings can't be changed in combat. the game doesn't allow it.
- on nameplates and characters, healing spells leave their keys alone over enemies, and attacks leave theirs alone over
  friends. plain left and right clicks there stay the game's own.
- settings are saved in `OrganonEpiboleDB`.

## organon: ákos

![organon: ákos. debuff removal.](assets/banner-akos.png)

*ákos* (ah-koss), from the ancient greek ἄκος: a cure, a remedy. heraclitus is said to have given the name to the rites
that heal the soul.

each member of your group has a place in a small block. when they carry something you can remove, its icon lights up
there, one for each kind, so two or more can show at once. a click casts the cure. what you can't remove stays dark.

- **only what you can lift**: magic, curse, poison or disease, by the spells, items and racials you have.
- **click to cure**: you needn't change your target.
- **the ones that matter**: a gold glow on the icon when it takes away their control, and a bright edge around their
  place when it comes from a boss.
- **your enemy target**: a square of its own, lit when they have a buff you can take off. it is an option by itself.

<details>
<summary><b>choosing your clicks</b></summary>

- **yours to set**: left, right and middle click, each also with shift, and left and right with control. give each one a
  spell, an item, a racial, or nothing.
- **automatic**: until you choose, each click follows your class. the settings show what it casts.
- **the icon follows the click**: it sits on the side of the mouse button that removes it.
- **a lighter cast**: a priest's rank 1 dispel magic, or a weaker anti-venom, can have a click of its own.
- **for each class**: your choices are kept for every class you play.
- potions and racials only work on yourself.

</details>

<details>
<summary><b>the target square</b></summary>

- for priests and warlocks with a felhunter: magic. for shamans: magic, with purge. for hunters: enrage, with tranquilizing shot.
- left click casts it, and shift + left click the lighter cast, where there is one. right click is free.
  with core installed, you can change all three.
- it shows only while you have a living enemy target, and has a place of its own in edit mode.

</details>

**good to know**

- it works alone, and needs no other addon. `/akos` turns it on and off. `/akos solo` keeps your own place up
  outside a group.
- its settings are in organon's settings when organon is there, and in blizzard's options under addons when it isn't.
- move the block in edit mode. members out of range fade.
- if you use ellesmereui or flareui, the squares match it. to keep blizzard's look, set square appearance to blizzard. that
  takes a reload.
- the game itself decides what lights up, in a fight and out of it. new spells and items are taken up once the fight ends.
- settings are saved in `OrganonAkosDB`.

## install

copy the folders you want into `Interface\AddOns\`, inside your `_forever_` folder, then restart the game.

- `Organon`: core
- `OrganonSynodia`: synodía
- `OrganonEpibole`: epibolḗ
- `OrganonAkos`: ákos

all four speak english, portuguese (brazil or portugal) and spanish (latin america or spain), and follow the language of your
game unless you pick another in the settings.

## on principle

everything is off until you turn it on. no telemetry: nothing leaves your machine. no custom art beyond our own logos: if
blizzard drew it, we use it. no other addon's files are touched.

## feedback

bugs and ideas are welcome as [issues](../../issues). before sending code, read [`CONTRIBUTING.md`](CONTRIBUTING.md): how we
decide what belongs, and when it is finished. coding agents have their own page, [`AGENTS.md`](AGENTS.md).

## credits

in the addons:

- [LibEditMode](https://github.com/p3lim-wow/LibEditMode) by p3lim is bundled unmodified, under its own license
  (`Libs/LibEditMode/LICENSE.txt`, in core and in ákos).
- writ profit or loss: the ids of the items come from [wow-classic-items](https://github.com/Nakroma/wow-classic-items) by
  nakroma (mit), and the coin pouch averages from
  [craftsman forever](https://www.curseforge.com/wow/addons/craftsmanforever) by thetobber.
- the ids of the waylaid crates come from [wowhead](https://www.wowhead.com/forever), and the names of the writs were checked there.
- the prices are [auctionator](https://www.curseforge.com/wow/addons/auctionator)'s, read from your own last scan. our tooltip
  lines are laid out to sit beside its own.

in the making:

- ideas: ellesmereui and polestar for the make room overlay, lfg forever and lfg: how it should be for synodía, ellesmereui's
  hovercast and clique for epibolḗ, and decursive for ákos.
- blizzard's own code and words, as kept by gethe in [wow-ui-source](https://github.com/Gethe/wow-ui-source) and by ketho in
  [BlizzardInterfaceResources](https://github.com/Ketho/BlizzardInterfaceResources).
- the lettering on the banners is marcellus and barlow condensed, both under the open font license.

## status

work in progress, and it moves quickly. core and synodía work in the game today. epibolḗ and ákos are new, and so are the
looks that match ellesmereui and flareui, and the newest options of core. they are not fully tried there yet. there are no
releases yet. needs world of warcraft: forever (interface 16001).

## license

mit. see [`LICENSE`](LICENSE). bundled libraries keep their own. made with claude.
