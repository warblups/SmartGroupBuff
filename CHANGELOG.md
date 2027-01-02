# Changelog

## 0.10.0 (2027-01-02)

- **Blessing coordination between paladins**: paladins of the group who use SmartGroupBuff talk to each other (hidden addon messages) and split the blessings per class, so that the same blessing is never given twice to a class. Each paladin only sees the blessings left to them; preferences per class are respected, and the paladin who knows the fewest blessings chooses first. Chat message when coordination starts; the Blessings page shows who gives what. Option "Share the blessings with the other paladins" (on by default).

## 0.9.0 (2027-01-01)

- **Profiles**: share the settings between your characters (account-wide). New **Profiles** page in the options: choose the profile in use, create one from the current settings, copy a profile into the character's own settings, delete a profile. Window position, minimap button and debug log stay per character. Command `/sgb profile [name | -]`.
- **New look for the buff window**: header with logo and a progress bar that goes from red to green, rows tinted with the class colour (class icon, colour bar), sharper icon borders, "next buff" bar on two lines (spell, then target) with a soft pulsing halo. Class icons and the halo can be turned off in the Display page.
- Needs a full game restart after updating (new account-wide saved variables file).

## 0.8.1 (2026-12-31)

- Fix: "Action blocked" in combat (and the game's "Interface action failed" message). The range check fell back on `CheckInteractDistance`, which the game forbids in combat on friendly players; it is no longer used in combat.
- The "blocked action" chat line is shown once per combat instead of repeating; the debug log records where it came from.

## 0.8.0 (2026-12-31)

- **Resurrection on click**: a dead member shows your resurrection spell (druid Revive, priest Resurrection, paladin Redemption, shaman Ancestral Spirit) in place of their buffs; the "next buff" button and key resurrect first. Turns green while someone is already resurrecting them. Option in the General tab, `/sgb rez`.
- **Rebirth** can be enabled in the Buffs tab (off by default: combat resurrection with a cooldown and a seed per rank).
- **Other classes' buffs (read only)**: Fortitude, Arcane Intellect, Mark of the Wild… that a class in the group can cast and you can not are shown muted, with a blue border when missing. Click one to tell the group (party/raid chat) who is missing it. They never open the window nor count in the progress. Option in the Display page, `/sgb others`.
- **Paladin blessings**: every blessing is offered to every class; the one that counts is the one you gave, else the class's **preferred blessing**, set per class in the new **Blessings** page (Auto = Might for warriors and rogues, Wisdom for mana users; None = no blessing expected for that class). A blessing the player already has from another paladin is no longer offered. Both behaviours can be turned off in that page.
- **New options window**: a menu of pages on the left (General, Display, Automatic popup, Spells & key, Chat messages, Blessings, Buffs), larger text, the current key binding shown.
- Fix: releasing the window (move or resize) after combat had started could cause "Interface action failed because of an AddOn"; it now ends after combat.
- When the game blocks an action of SmartGroupBuff, the chat says which one (the game's message does not name the addon).

## 0.7.0 (2026-12-29)

- **Key binding**: *Options > Key Bindings > AddOns > SmartGroupBuff* casts the next missing buff with one key, even with the window closed (left = next buff, a second binding = group version).
- **Smart group version**: the "next buff" casts Gift of the Wild, Prayer of Fortitude, Arcane Brilliance or a Greater Blessing when enough players in range need it (3 by default, `/sgb group <n>`, 0 = never).
- **Reagents**: count shown in the tooltip, chat warning when you run low (threshold configurable), click refused with a message when the bags are empty.
- **Pets** shown under their owner (`/sgb pets`). Forever only accepts Thorns on pets, so that is the only buff offered for them.
- **Quiet mode**: no popup while mounted or on a flight path (and optionally in a rest area); an auto-opened window closes and comes back, without sound, when the condition ends.
- **Everything can be turned off**: timers, range tint, progress bar, "next buff" bar, tooltips, chat messages, login message. Options are now split into two tabs, **General** and **Buffs**.
- Buffs are rescanned when a member dies, is resurrected or releases.
- The window comes to the front when clicked; dragging a locked window explains how to unlock it.
- The minimap button joins button-bag addons (Leatrix Plus) when LibDBIcon is already loaded.

## 0.6.0 (2026-12-20)

- Minimap button: left-click toggles the window, right-click opens the options, drag moves it (`/sgb minimap` to hide).
- Full options inside *Options > AddOns > SmartGroupBuff* instead of a button opening a separate window.
- Addon icon made from the project logo.

## 0.5.1 (2026-12-19)

- Passive spells (Omen of Clarity) are no longer listed.

## 0.5.0 (2026-12-19)

- English and French localization (follows the client language); commands have English names with French aliases.
- Self buffs (mage and warlock armors, Inner Fire, Lightning Shield, Righteous Fury) shown on your own row only.
- Hunter Trueshot Aura, warlock Detect Invisibility (optional).
- Members with no buff for your class are hidden; clearer message when the window is empty outside a group.
- Debug log lists how every buff resolved on the client.

## 0.4.0 (2026-12-17)

- First CurseForge release: MIT license, packaging, opt-in debug log (`/sgb debug`).

## 0.3.0 (2026-12-16)

- First version: group tracking, buff detection (every rank, group variants), floating window with click-to-cast, "next buff" / "next player", progress bar, automatic popup under a threshold, options (buffs, classes, rank, priority, notifications, scale, lock), buffs for every buffing class.
