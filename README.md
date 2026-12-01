# Hamal

*Hamal* is Turkish for "porter": someone who carries other people's loads. This addon carries your
materials to your bank alts.

Open a mailbox and type your bank alt's name in **To:** (or click it in the Hamal panel). Hamal fills
the mail with everything in your bags that belongs to that alt. One click on **Send** mails it all,
12 items per mail, batch after batch.

Built for **World of Warcraft: Forever** (1.60.1, interface 16001). Hamal stands on its own: no
libraries, no other addons needed, and it reads no other addon's data.

> Status: early. Tried in the game on Forever, and the mailing flow is covered by offline tests
> against a fake client.

## Setup (in game)

Type `/hamal` (or use the minimap addon menu, or **Settings** in the mailbox panel) to open the settings window.

**Bank alts tab**

- Your characters are listed on the left. Each one appears after you log in on it once with Hamal
  installed, so log in on your bank alts once first.
- Tick the ones that are bank alts. You can have as many as you like.
- Select a bank alt and tick the **item types** it gets: cloth for one, herbs and leather for another, and so on.
  A grey name next to a type shows which other alt already takes it.
- **Always send these items**: drag a single item from your bags onto the slot.
- **Shortcut for To:**: a one-word alias, e.g. `vk` for Vault Keeper.
- Unticking a bank alt keeps its rules for later; **Forget** deletes them.

**Realms and rulesets.** Forever has one realm per ruleset (PvE, PvP, RP, ...) and mail does not
cross realms. Each character records its realm and ruleset when you log in on it, and then:

- the list shows the characters on your current realm; characters on other realms sit behind
  **Show other realms and hidden**;
- items only go to bank alts on your current realm (a cloth alt on another realm is skipped and the
  next matching alt on this realm gets the cloth);
- **Hide** a character you no longer play: it leaves the list and gets no mail. Logging in on it
  shows it again.

**Items tab**

Every item in your bags, every item your characters carried before, and every item with a rule,
with where it goes right now. Click one to choose: *Follow item types*, *Always send to (bank alt)*, or *Never send*.
For an item that goes, the same menu sets how much of it stays in your bags: *Keep 1 stack (20)*,
2, 3 or 5 stacks (see **Keep some, send the rest** below).
Items are grouped by type (Cloth, Herb, Metal & Stone, Potion, Weapon, ...), trade goods first,
so ore and bars sit together. The **Show** buttons at the top narrow the list: **Going** (a rule
sends it to a bank alt), **Staying** (it could go, but no rule sends it yet: handy for finding
what to add) and **Never** (your never-send list). The list can get long: tick **Only items in my
bags** at the bottom to see just what you carry now. Hamal remembers both choices.

**Options tab**

- Fill the mail when you type a bank alt's name.
- Send every batch with one click.
- Send to every bank alt as soon as you open a mailbox (off by default).
- The never-send list.
- Say which bank alt gets an item in its tooltip (on by default).
- At the mailbox, Alt-click (Option-click on a Mac) an item in your bags to keep it there this
  time (on by default).
- Leave the items your open quests ask for in your bags (on by default).
- At the bottom: the version and the address of the source code and bug reports, in a box you can
  copy from.

Everything can also be done with slash commands (see below), e.g.:

```
/hamal add Vault Keeper
/hamal cat Vault Keeper cloth leather herb
/hamal preview vault
```

Names can be shortened in commands as long as they stay unique (`vault` instead of `Vault Keeper`).
With a single bank alt you can leave the name out.

## At the mailbox

**Everything at once:** press **Send all** at the top of the Hamal panel. Hamal mails each bank alt
its items, one after another. With "send as soon as I open a mailbox" on, this happens by itself.
The button shows what it will take before you press it, e.g. `Send all: 6 mail(s), ~21s 60c`;
hover it for the count per bank alt.

**What's going.** Hover an item in your bags, at the mailbox or anywhere else, and its tooltip
says which bank alt gets it (`Hamal: goes to Vault Keeper`); switch this off under Options. While
the mailbox is open, stacks about to be mailed also look greyed out in the game's own bags, and a
stack you leave out of the mail isn't. Bag addons such as Bagnon draw bags of their own, so they
show no grey marks, but the tooltip line works there too.

**Keep something this time.** At the mailbox, **Alt-click** an item in your bags (on a Mac:
**Option-click**, the game's Alt key there; Hamal's texts say Option): every stack of
it stays in your bags for this visit (its grey mark goes, and Hamal takes it out of a mail it is
filling). Alt-click it again to send it after all. Closing the mailbox forgets it. This works in
bag addons too. A plain click stays the game's own (a left-click picks the item up, a right-click
puts it into the mail), so Hamal uses Alt. Another addon that also does something on Alt-click at
the mailbox would do it at the same time; switch Hamal's Alt-click off under Options then.

**Keep some, send the rest.** Mining Tin Ore but still smelting some? Click the item on the Items
tab and choose *Keep 1 stack (20)* (or 2, 3, 5 stacks), or type `/hamal keep [item] 30` for any
amount (`/hamal keep [item] off` to send every stack again, `/hamal keep` to list). At the mailbox
at least that much stays in your bags and the rest goes. Hamal never splits a stack: whole stacks
stay, as few items as possible, so "keep 5" with stacks of 20 keeps one stack of 20. The kept
stacks aren't greyed out, and their tooltip says `Hamal: stays in your bags (you keep 20)`. An
item you keep some of is combined before mailing only when the amount is whole stacks, because one
combined stack could keep more than you asked.

**What your quests need stays.** A quest wants 10 Linen Cloth, or some meat for a cooking turn-in?
At the mailbox Hamal reads your quest log and leaves that many in your bags; the rest goes. Once
the quest is turned in or dropped, the item goes again. It works like a keep amount (whole stacks,
added to any keep amount you set): the tooltip says `Hamal: stays in your bags (a quest needs 10)`
and the Items tab says `10 for a quest`. The quest log names items rather than numbering them, so
Hamal matches them by name. Switch it off under Options; `/hamal status` lists what your open
quests ask for.

**How many items per mail.** A mail takes 12 stacks (Hamal reads the limit from the game). Hamal
queues every outgoing stack, fills a mail, sends it, and fills the next one when the server confirms,
until the queue is empty: 100 stacks go as 12 + 12 + ... + 4. Before that, partial stacks of the
outgoing items are combined (7 + 12 + 5 Linen Cloth become 20 + 4), which means fewer mails and less
postage. Only items that are being mailed are moved; switch it off under Options if you prefer.
Postage is checked before every mail.

**Cost.** Postage is charged per attached stack (and possibly per mail). Hamal measures the game's
own price while it fills a mail, works out the per-stack and per-mail parts, and uses them for the
estimate on the Send all button (`/hamal status` shows the measured prices). Because partial stacks
are combined and every mail is filled to the limit, Hamal sends the fewest stacks and the fewest
mails possible for what you're mailing, so the postage is the lowest it can be.

**One bank alt, with a final check:**

1. Open the **Send Mail** tab. The Hamal panel next to it lists your bank alts and how many stacks are waiting for each.
2. Type a bank alt's full name or alias in **To:**, or click its button. Hamal attaches the first 12 stacks
   and shows every stack it is about to send as an icon. Dimmed icons wait for a later mail.
3. Changed your mind about one? **Click** its icon to leave it out this time, **Shift-click** to never send that item.
4. Press **Send mail 1/N** (Hamal's button or the game's own Send). Hamal sends the remaining batches one after another.

If the game insists on a click for every mail, Hamal notices, turns chaining off and lets you press
Send once per batch. `/hamal chain on` tries chaining again.

Writing to someone else after Hamal filled the mail? Change the name in **To:** and Hamal takes its items back out.

## Your items never go to anyone else

Hamal mails a character only when it is certainly one of yours and on the realm you are on:

- it has logged in on this account with Hamal installed, on this realm and in this region, and you
  haven't hidden it;
- there is no way to type in another name: bank alts are picked from your own characters;
- characters on other realms or in another region are refused (the same name there can belong to a
  stranger here),
  and so are characters Hamal has not seen log in yet;
- the recipient is checked again right before every mail, and the exact name of your character is used;
- if the **To:** field changes to anything else after Hamal filled the mail, Hamal takes its items back out;
- money and C.O.D. are always set to zero on Hamal's mails.

The one thing Hamal cannot know: if you delete a character, its name becomes free for others.
Use **Forget** on a bank alt before you delete it.

## Getting to Hamal

Several ways in, so no UI suite can take them all away:

- **Minimap button.** Click: settings. Right-click at a mailbox: send all. Drag it around the
  minimap's edge (round or square); Shift-drag puts it anywhere on screen. Like other addons'
  buttons it sits on the minimap, so UI suites that gather minimap buttons into a box of their own
  (DaylightUI's addon drawer, for one) take it in too. `/hamal minimap off|on|reset`, or the
  Options tab.
- **Key bindings.** Game menu > Options > Keybindings > AddOns > Hamal: open the settings, and
  send all (a key press counts as a click).
- **`/hamal`** and the game's addon menu on the minimap.
- **The mailbox panel**, which shows with any mailbox window (see below).

The panel and the settings window sit above ordinary windows and come to the front when clicked.

## Look

Two looks, switched under Options or with `/hamal look dark|game`, applied at once to every open
Hamal window:

- **Game** (default): the game's dialog frames and red buttons.
- **Dark**: a flat dark background, a thin border and plain buttons with white text, to sit well
  next to UI suites such as DaylightUI or ElvUI. Hamal doesn't depend on them; it draws this
  look itself.

## With other mailbox addons

UI suites such as DaylightUI (and TradeSkillMaster's mailing) keep the game's mail window open but
hidden and show their own window instead. Hamal reads none of their data and works the same:

- its panel is a window of its own: docked beside the game's mail window when that is on screen,
  otherwise on its own; drag it where you like and it stays there;
- while the game's window is hidden, Hamal never leaves items in the game's mail form (another
  window's Send button could mail them to any name typed there): it attaches them and sends in
  the same moment, and takes them back out if the mail doesn't leave.

Typing a bank alt's name only works in the game's own To: field; with another mail window, use
the panel's buttons.

## Light and quiet

- Nothing runs every frame, and nothing runs while you play away from a mailbox: looting and
  moving items cost Hamal nothing. The one exception is the tooltip line: hovering an item in
  your bags makes Hamal read that one slot.
- At the mailbox, bursts of bag and attachment events are merged into one refresh.
- The grey bag marks work only while a mailbox is open.
- Item names for the Items tab are asked from the server only for the rows on screen, and item
  events are only listened to while that tab is open.
- No chat messages at login. If something in Hamal ever breaks, you get one short line per session
  instead of error popups; `/hamal status` shows the details for a bug report.

## What is never sent

- Soulbound and locked items
- Hearthstone, Thieves' Tools and profession tools (mining pick, skinning knife, hammer, rods, ...)
- Anything on your exclude list: `/hamal exclude [item]`
- Quest items, unless you pick one for a bank alt yourself. Some unbound ones are worth mailing,
  such as Torn Bear Pelt (a Darkmoon Faire turn-in): choose it on the Items tab or drag it onto
  **Always send these items**. Item types never send them.

If two bank alts want the same item:

1. A single-item rule beats any type rule.
2. A specific type beats a broad one: the alt with `cloth` gets Linen Cloth even if another alt takes `tradegoods`.
3. Between equal rules, the alphabetically first bank alt gets it (the settings window warns you).

## Item types

| key | what |
| --- | --- |
| `cloth`, `leather`, `metal`, `herb`, `meat`, `elemental`, `enchanting` | the matching trade goods |
| `engineering` | parts, explosives and devices |
| `tradegoods` | all trade goods |
| `gems`, `recipes`, `potions`, `scrolls`, `food`, `bandages` | as named |
| `boe` | unbound weapons and armor, green or better |

## Commands

| command | does |
| --- | --- |
| `/hamal` | open the settings window |
| `/hamal add Name` / `remove Name` | add or forget a bank alt |
| `/hamal cat Name type...` | toggle item types |
| `/hamal item Name [item]` | toggle one item |
| `/hamal exclude [item]` | never send an item |
| `/hamal keep [item] 20` | keep at least 20 of an item in your bags (`off`: send every stack) |
| `/hamal alias word Name` | one-word shortcut for To: |
| `/hamal list` | bank alts and their rules |
| `/hamal preview Name` | what would be sent now |
| `/hamal send Name` | fill the mail (at a mailbox) |
| `/hamal auto on\|off` | fill the mail when you type a bank alt's name |
| `/hamal chain on\|off` | send every batch with one click |

`/ham` works as a short form of `/hamal`.

## Support Hamal

Hamal is free, and it never asks for anything inside the game. If it saves you time and you'd like
to say thanks, gold tips are welcome: mail them to **Buyme Coffee** on WoW: Forever (EU, PvP realm,
Horde). Bug reports and ideas in the GitHub issues help just as much.

## Development

```
lua tests/run.lua        # offline tests (Lua 5.1 or newer)
luacheck .               # lint
```

To try it in the game, link the repository into the AddOns folder:

```
ln -s "$PWD" "/Applications/World of Warcraft/_forever_/Interface/AddOns/Hamal"
```

Then `/reload` in the game after each change.

Releases are packaged by the BigWigs packager when a `v*` tag is pushed (see `.github/workflows/release.yml`).

## Contributing

Bugs and ideas go in the [issues](https://github.com/fehmialtinbas/Hamal/issues), and pull requests are
welcome. Read the [contributing guide](https://github.com/fehmialtinbas/Hamal/blob/main/.github/CONTRIBUTING.md)
first: it has the four rules every change keeps.
