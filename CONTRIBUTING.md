# contributing

organon is a quiet set of corrections to world of warcraft: forever. each one starts as a single small irritation, and is
built only from blizzard's own ui atlas. it is finished when it looks like something the game always had. if it still
looks added, we keep working.

that is the whole of it. the rest of this page is how we hold ourselves to it.

aristotle's *organon* is six works, and they run in a sensible order: name the thing, say it plainly, reason it through,
prove it, talk it over, and beware the argument that only sounds right. we borrow the order.

## 1. categories: what kind of thing is it

before anything else, decide where a change belongs.

| | what lives there | may depend on |
|:--|:--|:--|
| `Organon` (core) | small corrections to the game's own interface | nothing |
| `OrganonSynodia` | looking for group | nothing. it works beside core, never because of it |
| `OrganonEpibole` | mouseover casting | nothing. it works beside core, never because of it |
| `OrganonAkos` | debuff removal | nothing. it works beside core, never because of it |

organon modules look like blizzard's. synthesis is how they match another interface: a skin goes in the `Synthesis`
folder of the module it dresses, and changes only how it looks.

a change that fits none of them may still be a good addon. it just isn't this one.

## 2. on interpretation: say it plainly

- an option's label says what it does. its description says what will change on screen, and what won't.
- a player should never have to ask which feature an option belongs to.
- no jargon, no cleverness, and no option that needs another option explained first.
- every word a player reads goes through `L["..."]`, so it can be translated.

## 3. prior analytics: from the irritation to the fix

reason in this order, and stop as soon as you have an answer.

1. **what is the irritation?** one sentence, about something that happens in the game. if it takes two, it may be two
   changes.
2. **does the game already have the answer?** a template, an atlas, a menu, a place where players would look. use that.
3. **what is the least that corrects it?** build that, and nothing beside it.
4. **does it look added?** if so, it isn't finished.

what follows from it:

- blizzard's own art, fonts, sounds and templates. no custom art.
- everything is off until the player turns it on, and leaves nothing behind when turned off.
- rearrange what is there before adding something new.
- no telemetry, and no messages to other players' addons.
- never edit another addon. where one offers a public api, use it.

## 4. posterior analytics: knowing that it works

to know a thing is to be able to show it. tests show the logic, from the repo's root:

```bash
for t in tools/tests/*.lua; do case "$t" in */helpers.lua) continue;; esac; luajit "$t" || echo "FAILED: $t"; done
```

- a fix comes with a test, when the fault can be reproduced outside the game.
- the tests stand in for the game. they can't see how a thing looks, or what the game blocks. only the game can.
- say what you checked in the game, and what you didn't. "not tested in combat" is a useful sentence.

## 5. topics: talk first

open an issue before you build. say what bothers you, and what you would expect to see. it costs a paragraph, and may
save a weekend.

you needn't ask first for a bug fix, a translation, or a correction to these pages.

then, for the pull request:

- one idea in each. leave code you weren't there to change as you found it.
- say what bothered you, what you changed, and how you checked it. a picture helps when something looks different.
- leave the version number alone.
- if you used an ai tool, have it read [`AGENTS.md`](AGENTS.md) first, and say that you used one. read the result
  yourself. it is your name on it.

## 6. sophistical refutations: arguments that only sound right

we have caught ourselves making most of these.

- *"it's only one more option."* every option is a question put to the player. ask fewer.
- *"another addon has it."* then players have it already. what is the irritation?
- *"it looks better this way."* better than blizzard's is still not blizzard's.
- *"nobody will notice."* good. that's the aim, but only if it also works.
- *"the tests pass."* they do. now open the game.

## license

organon is under the [mit license](LICENSE), and so is anything you add to it. bring in other people's code or data only
where their license allows it under mit, and credit them in the readme. gpl code can't come in, and many addons are "all
rights reserved."
