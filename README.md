<p align="center"><img src="assets/banner.png" alt="organon. an instrument of intuition. open source, built from the source, forever."></p>

<p align="center"><b><a href="#organon-core">core</a></b> · <b><a href="#organon-synodía">synodía</a></b> · <b><a href="#organon-sýnthesis">sýnthesis</a></b> · <a href="#install">install</a></p>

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
| <img src="assets/synodia-logo.png" width="56" alt=""> | **[organon: synodía](#organon-synodía)** | a company of travellers | looking for group. the flagship | nothing |
| <img src="assets/synthesis-logo.png" width="56" alt=""> | **[organon: sýnthesis](#organon-sýnthesis)** | a putting together | skins modules and addons within the organon ecosystem | what it skins |

## organon: core

![organon. where every tool is forged, and every small wrong set right.](assets/banner-core.png)

the foundation, and the bench the rest is worked on. here live the small corrections, each too slight for an addon of its
own. `/organon` opens the settings, a window in the manner of blizzard's own.

- **make room overlay**: with a full bag, a small window lists your cheapest junk, so you needn't sift through it.
- **three item lists**: say once what is for destroy, for vendor or a keepsake. auto-vendor sells what you marked.
- **tooltips**: what a waylaid crate or a craftsman's writ asks for and what it costs, said on the item.
- **edit mode nudge**: exact positions for any frame that uses edit mode, blizzard's or another addon's.

<details>
<summary><b>make room overlay, item lists, auto-vendor</b></summary>

**the overlay** lists grey items, and white items marked for vendor. it never touches a keepsake.

- ctrl + click deletes a stack. delete on one click says which items go at once: grey items as it comes. any other turns
  red on the first click and goes on the second.
- middle click puts an item on marked for keepsake.
- an incinerate button sits above the overlay when something is marked for destroy. each click destroys one
  stack at once. you are asked only when you put an item on the list. the game allows one delete per click, so it
  can't be faster than that.
- scale, icon size, spacing, growth, fading and the rest are in edit mode, in the overlay's own settings.
- automatically destroy least valuable item when bags are full is its own switch. clicking loot then first destroys your
  cheapest grey or white stack listed, without asking, out of combat only, and only if it is worth less than the loot.
- include white items lists the unmarked ones too. green and better are never listed. quest items and equipment sets are left alone.
- if auctionator is loaded it can price by the last scan instead of the vendor.
- if polestar or ellesmereui is already deleting junk, organon asks before it switches that off, so only one is at work. say
  no, and nothing changes. turning the overlay off puts theirs back.

**the lists** say what each item is, in three ways:

- marked for destroy: destroyed with the overlay's incinerate button.
- marked for vendor: sold by auto-vendor. grey and white items are listed in the overlay too.
- marked for keepsake: never offered by the overlay, never destroyed, never auto-vendored.

an item goes on a list with a key click in your bags, loot or a chat link: pick the list in key click adds to. clicking
it again takes it off. you can also drop an item on the box in the list, and take one off with its
red cross.

**auto-vendor** sells everything marked for vendor when you open a vendor, up to 12 stacks per
visit, which is what the game's buyback holds. hold shift to skip it. grey items are sold only
if they are on that list too. the lists and auto-vendor work with the overlay off.

</details>

<details>
<summary><b>tooltips: waylaid crates, craftsman's writs</b></summary>

prices come from auctionator's last scan and need auctionator. the rest works without it.

**waylaid crates**

- crate price and favor: the merchant's favor a crate pays, and the cheapest item to fill it with. the favor amounts come
  from players' reports, as the game doesn't show them.
- hold shift for details: everything the crate takes with its price, cheapest first.
- mark crate items: a line on anything a crate can be filled with, so you keep it for later.

**craftsman's writs**

- writ prices: the price of the item a writ asks for.
- mark writ items: a line on the items writs ask for, either every writ or only the ones you carry.

> [craftman's helper](https://github.com/emsw0rth/craftmanshelper) by emsworth is an addon we love. it is a full suite
> for writs, and it does far more than we do. organon only means to tell you, at a glance, what one will cost. if you
> want the whole experience, and don't mind the full set of features, use craftman's helper.

<p align="center"><img src="assets/tooltip-writ.png" width="49%" alt="a craftsman's writ tooltip with the price of the item it asks for."></p>

**for both**

- show item marks: the lines from the two mark options always, or only while you hold shift.
- show how many you have: how many of the item you already have, such as (12). the price stays that of the full amount.
- show price age: how many days old the price is, while you hold shift.

</details>

<details>
<summary><b>edit mode nudge</b></summary>

select a frame in edit mode and the controls appear on it, or in a window you can move. the other frames dim meanwhile.

- x and y in pixels, where 0, 0 is the exact center of the screen.
- arrow keys move it 1 pixel, shift 10. the mouse wheel moves it 1 pixel up or down, with shift left or right.
- undo, one move at a time.

five extras, each its own option:

- **show gaps between frames**: the free space on each side while a frame moves, and the distance to any frame you point at.
- **show alignment lines**: a line when an edge or a center is level with another frame. nothing is pulled to it.
- **centering buttons**: center h, left to right, and center v, top to bottom.
- **slide to edge buttons**: left, right, up and down, until it touches the next frame, or the edge of the screen.
- **mirror button**: the same height as another frame, as far from the center, on the other side of the screen.

</details>

**good to know**

- `/organon help` lists the commands. `/organon junk reset` puts the overlay back where it started.
- settings are saved in `OrganonDB`.

## organon: synodía

![organon: synodía. looking for group.](assets/banner-synodia.png)

*synodía* (sin-oh-dee-ah), from the ancient greek συνοδία: *syn*, together, and *hodos*, the road. here it is whoever you
set out with, for a dungeon or a raid.

our flagship. blizzard's own group finder, given the room it needed: the same lists, the same rows, the same buttons.

![the group browser in the extended window: groups on the left, players on the right, filter toggles above them.](assets/lfg-group-browser.png)

- **extended window**: groups and players side by side, with the filters laid out above them.
- **standard window**: blizzard's layout as it was, with the same filters in one button.
- **the small things**: level range, matching your roles, hiding delisted listings.

player names in the pictures are blurred.

<details>
<summary><b>the extended window: group browser, create listing, who list</b></summary>

one wider window, on every tab.

- **group browser**: groups and players side by side, each with its own list. every listing shows once. send message
  and group invite move up beside the dropdowns.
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
- **only groups that need my role(s)**: groups with room for a role you ticked in create listing.
- **hide delisted listings**: leaves out groups and players whose listing was taken down since your search.
- **reset filters on login**: a clean start each time. left off, your filters are remembered.

</details>

**good to know**

- it works alone, or beside core.
- `/synodia` opens the options: in organon's settings when organon is there, in blizzard's options under addons when it
  isn't. `/synodia filters` prints what the filters are doing, for bug reports.
- there is no language filter. the game's search sends no language to filter on.
- settings are saved in `OrganonSynodiaDB`.

## organon: sýnthesis

![organon: sýnthesis. dressed for the interface you use.](assets/banner-synthesis.png)

*sýnthesis* (sin-thuh-sis), from the ancient greek σύνθεσις: *syn*, together, and *thesis*, a placing.

organon looks like blizzard's interface. if yours doesn't, sýnthesis skins the modules and addons within the organon
ecosystem to match it. it adds skins, and nothing else. so far it dresses the make room overlay, in one of three flavours:

- **blizzard**: organon as it comes. the default.
- **flareui**: round slots with a bronze rim.
- **ellesmereui**: its own item slots, in your theme and font.

and synodía's parts of the looking for group window, the filters, the players list and the categories, can match
ellesmereui's skin of that window.

**good to know**

- the overlay's flavours need core. a flavour applies only while the interface it is made for is loaded.
- the looking for group flavour needs synodía and ellesmereui. with synodía alone, installing sýnthesis turns it on.
- with core, pick them in `/organon`, under interface > synthesis. a change takes a reload.
- settings are saved in `OrganonSynthesisDB`.

## install

copy the folders you want into `Interface\AddOns\`, inside your `_forever_` folder, then restart the game.

- `Organon`: core
- `OrganonSynodia`: synodía
- `OrganonSynthesis`: sýnthesis, together with `Organon`, or with `OrganonSynodia` for ellesmereui's look

all three speak english, portuguese (brazil or portugal) and latin american spanish, and follow the language of your game
unless you pick another in the settings.

## on principle

everything is off until you turn it on. no telemetry: nothing leaves your machine. no custom art beyond our own logos: if
blizzard drew it, we use it. no other addon's files are touched.

## feedback

bugs and ideas are welcome as [issues](../../issues). before sending code, read [`CONTRIBUTING.md`](CONTRIBUTING.md): how we
decide what belongs, and when it is finished. coding agents have their own page, [`AGENTS.md`](AGENTS.md).

## credits

- [LibEditMode](https://github.com/p3lim-wow/LibEditMode) by p3lim is bundled unmodified, under its own license
  (`Organon/Libs/LibEditMode/LICENSE.txt`).
- craftsman's writs are new in forever, but nearly all of them ask for classic items. the ids of those items come from
  [wow-classic-items](https://github.com/Nakroma/wow-classic-items) by nakroma (mit). the list of writs comes from
  wowhead's forever writ guide.

## status

work in progress, and it moves quickly. core and synodía work in the game today. sýnthesis is new, and still to be tried
there. there are no releases yet. needs world of warcraft:
forever (interface 16001).

## license

mit. see [`LICENSE`](LICENSE). bundled libraries keep their own. made with claude.
