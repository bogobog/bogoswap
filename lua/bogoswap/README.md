# BogoSwap

BogoSwap swaps an item into one of your equipment slots depending on whether a buff is on you.
For example: equip one weapon while *Spirit of Wolf* is up, and a different one when it fades.
Instead of one item, it can switch between two of your bandolier sets (see [Swap methods](#swap-methods)).


It runs inside MacroQuest, one copy per character.

## Requirements

- MacroQuest with Lua.
- For the Direct Exchange method (the default): the **MQ2Exchange** plugin, which ships with MacroQuest: `/plugin mq2exchange`.
  BogoSwap warns you at startup and in its status if the plugin isn't loaded. The Bandolier Sets method doesn't need it.

## Starting and stopping

    /lua run bogoswap            starts PAUSED
    /lua run bogoswap pause=no   starts running
    /lua run bogoswap minimize   starts with only the BS button showing (see below)
    /bogoswap quit               stops it (or the window's Stop button, or /lua stop bogoswap)

BogoSwap **starts paused** so that it never swaps anything before you've checked its settings.
The startup message says so, and the window shows a **Resume** button.
`pause=` also accepts `false`, `off`, `0` and `n` (or `yes`, `true`, `on`, `1`, `y` to keep the default).

BogoSwap starts with the full window unless you give `minimize` (the same as `minimize=yes`), which starts it minimized to the BS button.
`minimize=` takes the same values as `pause=`, and the two can be combined in any order: `/lua run bogoswap pause=no minimize`.

## Settings

| Setting | Label in the window | Meaning |
|---|---|---|
| `TriggerEffectName` | Trigger Effect | The buff to watch for. Both the buff window and the song window count. |
| `SwapMethod` | Swap Method | `exchange` (Direct Exchange, the default) or `bandolier` (Bandolier Sets). See [Swap methods](#swap-methods). |
| `SwapEquipmentSlot` | Equipment Slot | Direct Exchange: the equipment slot to swap into, such as `mainhand`, `offhand`, `ranged` or `charm` (`primary` and `secondary` also work). |
| `MatchItemName` | Trigger Found Item | Direct Exchange: the item to equip while the effect is on you. |
| `NoMatchItemName` | Trigger Missing Item | Direct Exchange: the item to equip while it isn't. |
| `MatchBandolierSet` | Trigger Found Set | Bandolier Sets: the bandolier set to activate while the effect is on you. |
| `NoMatchBandolierSet` | Trigger Missing Set | Bandolier Sets: the bandolier set to activate while it isn't. |

Commands, the config file, chat messages and `${BogoSwap}` use the setting names. The window uses the labels, and hovering over a label or field shows its setting name.

Item and effect names must match exactly; capitalization doesn't matter.
Set them with `/bogoswap set` or in the window (press Enter after typing the effect name; the items and the slot are picked from lists).
Setting names aren't case-sensitive in the command.

    /bogoswap set TriggerEffectName Spirit of Wolf
    /bogoswap set SwapEquipmentSlot mainhand
    /bogoswap set MatchItemName Fine Steel Sword
    /bogoswap set NoMatchItemName Rusty Sword

`/bogoswap set <Setting>` with no value clears that setting (except `SwapMethod`, which always has a value). BogoSwap warns you if an item can't be worn in the chosen slot, or if a bandolier set name isn't one of your sets.

### Swap methods

MQ2Exchange can't reach items on your equipment key ring. To swap those, use bandolier sets.

- **Direct Exchange** (`exchange`, the default) swaps one item into `SwapEquipmentSlot` with MQ2Exchange. It needs Equipment Slot, Trigger Found Item and Trigger Missing Item.
- **Bandolier Sets** (`bandolier`) runs `/bandolier activate <set>` to switch to Trigger Found Set while the effect is on you and to Trigger Missing Set while it isn't. It needs only those two sets. Set them up in EverQuest's bandolier window first.

The window shows the settings for the chosen method only. Settings for the other method are kept, so switching back restores them.

    /bogoswap set SwapMethod bandolier          (also "Bandolier Sets"; exchange or "Direct Exchange" to go back)
    /bogoswap set MatchBandolierSet Burn
    /bogoswap set NoMatchBandolierSet Melee
    /bogoswap sets                              lists your bandolier sets

BogoSwap treats a set as in place when MacroQuest reports it active (`${Me.Bandolier[n].Active}`), and switches whenever the wanted set isn't active. The same guards apply as for Direct Exchange (casting, cursor, dead, `OnlyInCombat` and so on). The two-handed weapon handling below applies to Direct Exchange only, since a bandolier set swaps all of its slots itself.

### Options

Optional on/off settings, in the window's **Options** section or with `/bogoswap set <Option> on|off` (`yes`/`no`, `true`/`false` and `1`/`0` also work). They're off by default.

| Option | Meaning |
|---|---|
| `OnlyInCombat` | Only swap while you're in combat. Outside combat BogoSwap leaves the slot as it is, and doesn't take off or put back a remembered offhand item. |

For `OnlyInCombat`, you're in combat when `${Me.CombatState}` is `COMBAT`, or when it's `DEBUFFED` and at least one extended target slot holds an **Auto Hater**. `DEBUFFED` can last after a fight while a debuff is still on you; with no auto haters left, that doesn't count. Set up auto hater slots in your extended target window for this to work. `/bogoswap swapnow` swaps even outside combat.

    /bogoswap set OnlyInCombat on

Settings are saved per character in `<MQ config>/BogoSwap/<server>_<character>.lua`.
New characters start from `<MQ config>/BogoSwap/defaults.lua`, which BogoSwap creates the first time it runs.
That file also has timing settings you can edit:

- `TickMs`: how often BogoSwap checks (default 250 ms).
- `SettleMs`: how long it waits before checking a swap worked (default 750 ms).
- `RetryMs`: how long after a swap that didn't work before it tries again (default 3000 ms).

## What it does

While running, BogoSwap keeps the slot holding the right item (or, with Bandolier Sets, the right set active). If anything else ends up in the slot (because a swap failed, or because you swapped by hand), it swaps back. **Pause BogoSwap if you want to change that slot yourself.**

It does not swap:

- while you're casting (bards are exempt, since they're always singing),
- while you have something on your cursor,
- while you're dead, stunned or feigning death,
- while you're zoning or not in game,
- when the item isn't in your bags (it tells you if the item is in the bank instead), or the bandolier set doesn't exist,
- when the item can't be worn in that slot,
- outside combat, when `OnlyInCombat` is on.

After each swap it checks that the swap worked. If not, it tries again after `RetryMs`.

### Two-handed weapons

This applies to Direct Exchange only. When the slot is `mainhand` and the item to equip is two-handed, BogoSwap first takes off whatever is in your offhand and remembers it. When a one-hander goes back into mainhand, it puts the remembered offhand item back. The remembered item is saved, so this still works after a restart. BogoSwap forgets it if something else is already in your offhand, or if the item is no longer in your inventory.

Taking off the offhand item needs a free inventory slot. If you have none, BogoSwap waits and tells you why.

When the slot is `offhand` and a two-hander is in mainhand, BogoSwap can't swap, and says so.

## Commands

`/bogoswap` or `/bswap`:

| Command | Effect |
|---|---|
| `set <Setting> <value>` | Change a setting (no value clears it). Options take `on` or `off`. |
| `show` | Print settings, the current state and the config file path. |
| `sets` | List your bandolier sets, marking the active one and the ones BogoSwap is set to use. |
| `pause`, `resume`, `toggle` | Stop or start taking action. BogoSwap keeps watching while paused. |
| `swapnow` | Check and swap once right now, even while paused, waiting to retry, or out of combat with `OnlyInCombat` on. |
| `ui [on\|off\|min]` | `ui` alone shows or hides the window, and also restores it from minimized. `on` shows the full window, `off` hides everything, and `min` minimizes to the BS button. |
| `debug [<channel>\|all] [on\|off]` | List or switch debug channels. |
| `quit` | Stop BogoSwap. |
| `help` | List commands. |

## The window

The window has:

- a Pause/Resume button, green while BogoSwap is running and blue while it's paused,
- a `_` (minimize) button and a Stop button at the right of the same row. Stop ends BogoSwap entirely, like `/bogoswap quit`,
- a collapsible status section. Its header is the current status. Expanding it (the default) also shows the effect's state, what the slot holds, what BogoSwap wants there, your combat state (when `OnlyInCombat` is on), any remembered offhand item, and the last action. Collapsed, only the status line shows,
- a collapsible **Options** section below the status, collapsed by default, with a checkbox for each option (currently `OnlyInCombat`),
- the settings, one per row, with the label on the left and the field filling the rest of the row: Trigger Effect, then a Swap Method dropdown (Direct Exchange or Bandolier Sets), then the settings for that method only,
- with Bandolier Sets, Trigger Found Set and Trigger Missing Set are dropdowns listing your bandolier sets, read each time you open one. "(none)" clears the setting, the active set is tagged "(active)", and a chosen set that no longer exists shows "(not found)". The status details show the active set and the wanted one,
- with Direct Exchange, Equipment Slot is a dropdown and Trigger Found Item and Trigger Missing Item are item pickers:
  - Each lists the items in your bags, plus the item worn in the slot, that fit `SwapEquipmentSlot` and that your character can use.
  - Duplicates appear once, and two-handers are tagged "(2H)" when the slot is `mainhand`.
  - "(none)" at the top clears the setting.
  - Your bags are read each time you open a picker, so the list is always current.
  - If the chosen item isn't in your bags, can't be worn in the slot, or you can't use it, the picker says so next to its name.
  - Choose an Equipment Slot first; until then the pickers are greyed out and say so.
  - To set an item that isn't in your bags right now, use `/bogoswap set`.

Closing the window doesn't stop BogoSwap; `/bogoswap ui` brings it back.

`_` minimizes the window to a small **BS** button with no title bar. You can drag it anywhere, and it remembers where you put it. BS is green while BogoSwap is running and blue while it's paused. Click it to restore the full window, or right-click it to pause or resume without restoring the window. BogoSwap keeps working while minimized. Minimizing isn't saved: BogoSwap starts with the full window unless you start it with `minimize`.

## Debug log

Every decision and action BogoSwap takes is numbered, and every log line about it carries the same number (`#12`). That lets you follow a swap from the reason for it, through the command it sent, to the check that it worked. Each debug line starts with the local time it was logged, as `[hh:mm:ss]`. Channels are off by default, and their on/off settings are saved.

- `swap`: decisions, commands, verification
- `guard`: why a swap is being held back
- `config`: setting changes and config loading
- `cmd`: slash commands and pause changes
- `ui`: window events

Problems you need to act on, such as a missing item or MQ2Exchange not loaded, are always shown, once per change.

## `${BogoSwap}` TLO

For macros and other scripts. All members are read-only.

| Member | Type | Value |
|---|---|---|
| `Version` | string | BogoSwap version |
| `Paused` | bool | whether it's paused |
| `State` | string | `paused`, `ok`, `blocked`, `missing`, `idle`, `exchange`, `unequip`, `clearstash`, `bandolier` |
| `Status` | string | current status text |
| `TriggerEffectName`, `SwapMethod`, `SwapEquipmentSlot`, `MatchItemName`, `NoMatchItemName`, `MatchBandolierSet`, `NoMatchBandolierSet` | string | settings (`NULL` if blank) |
| `OnlyInCombat` | bool | whether the `OnlyInCombat` option is on |
| `EffectPresent` | bool | whether the effect is on you |
| `WantedItem` | string | the item BogoSwap wants in the slot right now (Direct Exchange; `NULL` with Bandolier Sets) |
| `WantedSet` | string | the bandolier set BogoSwap wants active right now (Bandolier Sets; `NULL` with Direct Exchange) |
| `LastAction` | string | `#n` and the reason for the last action |

`${BogoSwap}` itself returns `paused` or `running`.
