# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project status

Greenfield project. Currently the only source of truth is `projet.txt` (French), the full specification for **SmartGroupBuff**: a personal Lua addon for the **WoW Forever** client that shows the buffs of each group member and lets the player apply missing buffs through clickable buttons. Read `projet.txt` before starting any task; it defines the scope, the step order, and the constraints below.

Git repository (branch `main`, remote `origin` = https://github.com/warblups/SmartGroupBuff). CurseForge project ID 1884260 (`CF_API_KEY` secret set on the repo). 0.4.0 was uploaded to CurseForge by hand (zip built locally, no git tag); the first tag-driven release will be v0.4.1 — watch the Actions run, the packager's game-version mapping for Forever (interface 16001) is untested.

## Non-negotiable constraints (from the spec)

- **Never assume the client version, Interface number, or Lua API.** WoW Forever must not be treated as identical to Retail or any Classic flavour. Step 1 of the plan is to identify the client version, the `## Interface:` TOC value, the available buff/aura functions, targeting and spell-casting mechanisms, and addon restrictions, *before* writing implementation code. Record findings (e.g. in a notes file or this CLAUDE.md) so later work doesn't redo them.
- **No invented API functions.** Check that a global exists before calling it (`if type(UnitAura) == "function" then ...`) and degrade gracefully when it doesn't.
- **Every spell cast must come from an explicit player click** via a mechanism the client allows (in standard WoW clients this means secure action buttons — verify on WoW Forever). No autonomous casting, no automation loops, no attempts to bypass combat lockdown. Protected/secure frames typically cannot be reconfigured during combat; plan UI updates around that.
- **Event-driven, not polling.** React to group/aura events rather than running a permanent `OnUpdate` scan; avoid redundant scans.

## WoW Forever client — findings (step 1, from the local install)

Client installed at `D:\MMO\World of Warcraft\_forever_\` (product `wowf`, `.flavor.info`). Sources: `.build.info` and the third-party addons in `_forever_\Interface\AddOns\` (Questie, Leatrix_Plus, ForeverDungeonJournal, Offhand… — good references for working Forever code; Questie's `Modules/QuestieCompat.lua` is especially useful).

- **Version 1.60.1 (build 71427; 71542 seen on 2026-12-19, interface unchanged), `## Interface: 16001`.** Forever = Vanilla content on the **modern (12.x/Midnight-era) engine**, not the 1.15 Classic Era client. TOC suffix `_Forever` is recognised (`MyAddon_Forever.toc`).
- **Detection:** `WOW_PROJECT_ID == WOW_PROJECT_CAMELOT` (value 18), or `select(4, GetBuildInfo())` in `[16000, 17000)`.
- **Secret values exist** (Midnight restriction system): `issecretvalue`, `canaccessvalue`, `canaccesstable`, `C_Secrets.ShouldAurasBeSecret()`, `C_Secrets.ShouldUnitAuraIndexBeSecret(unit, index, filter)`. Auras can be hidden from addons (combat/encounters); **reading them when secret is an error** — check `C_Secrets` first and treat secret values as "unknown", never compare/do arithmetic on them. Unit names/GUIDs can also be secret.
- **Auras:** use `C_UnitAuras.GetAuraDataByIndex` / `GetBuffDataByIndex` / `GetPlayerAuraBySpellID` (+ `AuraUtil.UnpackAuraData`). Questie notes the legacy `UnitAura` global "can fail internally" on Forever — avoid it.
- **Spells:** modern namespaces present: `C_Spell.GetSpellInfo/GetSpellName/GetSpellTexture/GetSpellSubtext` (rank text), `C_SpellBook.*` including `IsSpellBookItemLowRank` → **spell ranks exist**. `IsSpellKnown`, `IsPlayerSpell` also used.
- **Casting:** `SecureActionButtonTemplate` with `RegisterForClicks("AnyUp", "AnyDown")` (needed with the `ActionButtonUseKeyDown` CVar); attributes (`type`, `spell`, `unit`) may only be changed outside `InCombatLockdown()`.
- **Names:** Forever uses surnames where other clients use realm names (Leatrix note) — don't parse `Name-Realm` assumptions.
- **In-game results (2026-12-16, a druid (frFR client) + 1 hunter in party, out of combat):**
  - Party auras are **readable out of combat**: `ShouldAurasBeSecret()=false`, no secret index, `C_UnitAuras.GetBuffDataByIndex` returns full tables (name, spellId, expirationTime, duration, sourceUnit, auraInstanceID…). **In combat too** (63 combats in party, 2026-12-16 21:18–23:09): `ShouldAurasBeSecret()` and `ShouldUnitAuraIndexBeSecret` stayed false for player and party1 (open world; dungeons/raids not measured). Note `InCombatLockdown()` is still false inside the `PLAYER_REGEN_DISABLED` handler.
  - Absent globals: `UnitAura`, `UnitBuff`, `GetSpellInfo`, `GetSpellSubtext`, `IsSpellInRange`, `IsUsableSpell`, `GetSpellCooldown`, `GetNumSpellTabs`, `InterfaceOptions_AddCategory`, `GetAddOnMetadata` → use `C_Spell.*`, `C_SpellBook.*`, `C_AddOns.*`, `Settings.*`.
  - **Aura `spellId` = the rank's own spell ID** (e.g. Mark of the Wild R4 → 5234, Thorns R4 → 8914, Fortitude seen as 2791). Detection must accept every rank ID of a buff (or match by localized name from `C_Spell.GetSpellName(baseId)`).
  - Spell ID reference: https://questing.wiki/wow-forever/spells/ (per ID: `/spells/<id>/`, per class: `/spells/<class>/`; English names only). Every Database.lua ID was cross-checked there on 2026-12-19 and matched. Blessings of Light/Salvation appear only under an earlier build (1.60.1.70170), Blessing of Sanctuary 20911/25899 is 404 → likely removed from the current client.
  - Spell names are localized (frFR: "Marque du fauve"…). Blessing of Salvation 1038 does not exist on Forever (`GetSpellName` → nil). `C_Spell.GetSpellSubtext` can return "" until spell data is cached — don't rely on it for rank detection.
  - Spellbook: each rank is its own slot (`GetSpellBookItemInfo` → name, `subName`="Rang N", spellID). `IsSpellBookItemLowRank` returns true for lower ranks but **raises an error on the highest rank** — wrap in pcall; highest known rank = max "Rang N"/spellID per name.
  - Range: `UnitInRange` returns **secret** values → unusable. `C_Spell.IsSpellInRange(spellName, unit)` and `CheckInteractDistance(unit, 4)` work.
  - `UNIT_AURA` payload: `(unit, updateInfo)` with `isFullUpdate`, `addedAuras` (readable aura tables), `updatedAuraInstanceIDs`, `removedAuraInstanceIDs`. Fires often (stance/form auras like "Chef de la meute" flicker) → keep the handler cheap, filter to group units.
  - Unit names come without realm (bare character name); GUIDs readable (`Player-6945-…`). CVar `ActionButtonUseKeyDown=1`, `scriptErrors=0`.

## Planned architecture

Independent Lua modules (names fixed by the spec), all loaded via the addon's `.toc`:

| File | Responsibility |
|---|---|
| `Core.lua` | Addon init, event frame, dispatching events to modules |
| `Locales.lua` | UI strings: English keys = default, `frFR` overrides via `GetLocale()`; modules use `local L = ns.L` (0.5.0) |
| `GroupManager.lua` | Tracking party/raid members and roster changes; pets (0.7.0) follow their owner as members with `isPet`, `owner`, pseudo-class `"PET"` (`DB.PET`), key `pet:<ownerKey>`, option `db.trackPets`; `UNIT_PET` triggers a rebuild. Confirmed in game 2026-12-28 (party hunter's pet `partypet1` listed under its owner). **Forever rejects class buffs on pets** ("Invalid target", by design: forever-bugs #27/#149 closed NAB; user confirmed MOTW and other buffs fail) — Thorns confirmed castable on a hunter pet in game (2026-12-28), so only `pet = true` buffs (Thorns) can target "PET", enforced in `Config.AppliesTo` and the options column |
| `BuffScanner.lua` | Reading auras on units; matches **any rank** of a buff spell; present/missing/not-applicable state and remaining duration |
| `SpellManager.lua` | Which buff spells the player knows, ranks, group vs. single-target variants; reagents (0.7.0): `SM.Reagent(b, group)` from `reagent`/`groupReagent` in Database (vanilla item IDs, not yet verified on Forever: test needs a group spell, e.g. Gift of the Wild, which the test druid doesn't have yet), low-stock chat warning on `BAG_UPDATE_DELAYED` |
| `ActionManager.lua` | Click handling and secure casting; re-checks unit still in group, buff still needed and reagent in bags before casting; "next missing buff" / "next player" actions. Key binding (0.7.0): `Bindings.xml` → hidden `SmartGroupBuffKeyButton` (useOnKeyDown=true, AnyDown/AnyUp, PreClick ignores the up click) configured by `Interface.UpdateNext` even when the window is hidden. Confirmed working in game (2026-12-29): binding listed under Options > Raccourcis > AddOns, casts the next missing buff with the window closed. `AM.PreferGroup` (0.7.0): the "next buff" left click casts the group variant when `BS.GroupCount` ≥ `db.groupMin` (default 3; scope from `DB.GroupScope`: target's subgroup, or target's class for greater blessings; pets not counted, in range only) and the reagent is in the bags |
| `Interface.lua` | Movable, resizable floating window: name, class colour, buff icon, state, duration, tooltips, group progress indicator. Quiet conditions (0.7.0, `UI.Quiet`): `db.quietMounted`/`quietTaxi`/`quietResting` block the popup and close an auto-opened window; it reopens without sound when the condition ends. `IsMounted` not seen in other Forever addons → used only if present, plus `PLAYER_MOUNT_DISPLAY_CHANGED` and player `UNIT_AURA` (debounced) as triggers; mount hide/reopen confirmed working in game (2026-12-28) |
| `Minimap.lua` | Minimap button (0.6.0); uses LibDataBroker-1.1 + LibDBIcon-1.0 via LibStub only if another addon already loaded them (Leatrix Plus button bag needs LibDBIcon buttons), else a plain button: left = window, right = options, drag = angle (`db.minimapAngle`), `db.minimapButton` / `/sgb minimap`; icon `Media/icon.tga` (64×64 TGA from `docs/logo.png`) |
| `Config.lua` | Options UI and SavedVariables (enabled buffs, buff↔class mapping, rank selection, priority order, show present vs. missing only, notifications, window size/position). The options frame `body` lives in the standalone window and is reparented into the Settings > AddOns canvas page while that page is shown (0.6.0). Two tabs since 0.7.0 ("General": data-driven `Section`/`Step` helpers, `widgets.checks`/`widgets.steppers`; "Buffs": the per-buff list). Rule: every user-visible feature gets a `db` toggle (default on) in DEFAULTS + the General tab. |
| `Database.lua` | Static data: buff definitions, spell IDs/names per rank, which classes each buff applies to |

Data flows one way: events → `GroupManager`/`BuffScanner` update state → `Interface` redraws; `ActionManager` reads that state and `Database`/`SpellManager` to configure click actions. Buffs that don't apply to a character's class must not be displayed.

## Development workflow

There is no build, lint, or test tooling: the addon is loaded directly by the game client. The spec requires incremental delivery — each step must be functional and testable in-game before moving to the next:

1. Client/API analysis → 2. minimal addon detecting the group → 3. buff present/missing detection → 4. UI → 5. buff-apply buttons → 6. whole-group processing → 7. config + SavedVariables → 8. real-condition tests.

The addon files live at the **repo root** (moved there in 0.4.0 so the BigWigs packager finds `SmartGroupBuff.toc`); the repo root is junctioned as `AddOns\SmartGroupBuff`. 0.4.0 removed the diagnostic module (recoverable from git history: commit 6a7e512, `SmartGroupBuff/Diagnostics.lua`) and replaced its log with an opt-in debug log (`/sgb debug` → `SmartGroupBuffDB.log`). Release: push a `vX.Y.Z` tag → `.github/workflows/release.yml` (BigWigs packager, `.pkgmeta`) → GitHub release + CurseForge (needs `CF_API_KEY` secret and `## X-Curse-Project-ID` in the TOC). Public repo: https://github.com/warblups/SmartGroupBuff (MIT). Build history: 0.3.0: 0.2.0 (window, click-to-cast, auto-popup) confirmed working in game; 0.3.0 adds step 7, not yet tested in game: options window (`/sgb config`, gear icon, Settings > AddOns entry) with per-buff enable, target classes, rank mode (Max / Auto by target level / fixed "Name(Rang N)" — fixed-rank syntax unverified on Forever), priority order, notifications, scale/lock; buffs for every buffing class (druid, priest, mage, paladin incl. exclusive blessings, warrior Battle Shout as party buff, warlock, shaman; situational ones disabled by default). Window auto-pops when a member/buff pair becomes missing or drops under the refresh threshold (default 5 min, capped at 1/3 of the buff duration) and auto-hides when all is buffed. Outside the client, files can be syntax/smoke tested with `lupa` (pip, Lua 5.5) and a mock of the WoW API. Debug log and settings are written to SavedVariables (`SmartGroupBuffDB`, per character) under `D:\MMO\World of Warcraft\_forever_\WTF\Account\<account>\<realm>\<character>\SavedVariables\SmartGroupBuff.lua` — read that file to get in-game findings (written on /reload or logout).

Testing happens in the client: the repo root is linked (directory junction named `SmartGroupBuff`) into `D:\MMO\World of Warcraft\_forever_\Interface\AddOns\` and use `/reload` to pick up changes (a new `.toc` or new files require a full client restart, not just `/reload`).
