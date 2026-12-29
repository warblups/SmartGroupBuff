# Changelog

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
