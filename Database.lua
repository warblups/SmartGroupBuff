-- SmartGroupBuff - Database
-- Static buff definitions. Spell IDs are the vanilla ones reused by WoW
-- Forever (verified in game: an aura carries the spell ID of the rank that
-- was cast, e.g. Mark of the Wild rank 4 = 5234). Localized names are read at
-- runtime with C_Spell.GetSpellName and used as a fallback so that a rank or
-- variant missing from these lists is still recognised.

local _, ns = ...
local IsSecret, CanReadTable, Val = ns.IsSecret, ns.CanReadTable, ns.Val

local DB = {}
ns.Database = DB

DB.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "PET" }
-- "PET" is a pseudo-class for hunter/warlock pets (GroupManager sets it on
-- pet members); only buffs flagged pet = true can apply to it.
DB.PET = "PET"

local function Set(...)
    local t = {}
    for _, c in ipairs({ ... }) do t[c] = true end
    return t
end

-- Default target classes (classFile tokens); editable in the options.
local MANA = Set("DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "SHAMAN", "WARLOCK")
local MELEE = Set("WARRIOR", "ROGUE")
local SHOUT = Set("WARRIOR", "ROGUE", "PALADIN", "SHAMAN", "DRUID")
local RANGED = Set("HUNTER")

-- Order = default priority (display order and "next buff" order).
--   caster    class that casts it (informative, used to group the options)
--   single    rank IDs of the single-target spell, rank 1 first
--   group     rank IDs of the group / greater variant (optional)
--   targets   default classes the buff is useful for (nil = every class)
--   exclusive buffs sharing this tag do not stack from the same caster
--             (paladin blessings, amplify/dampen magic): only the first
--             applicable one, in priority order, is shown for a member
--   party     no target: the caster's whole party gets it (Battle Shout)
--   self      self-only buff (armors, Inner Fire...): shown on the player's
--             own row only, cast on "player", class targets ignored
--   default   false = situational buff, disabled until enabled in options
--   pet       true = castable on pets. On Forever pets reject class buffs
--             ("Invalid target", by design: forever-bugs #27/#149, closed NAB);
--             only Thorns still works (confirmed in game; forever-bugs #149,
--             Wildly #41, Good-to-Go #43)
--   Blessings (exclusive = "BLESSING") are offered to every class; their
--   targets only give the default preferred blessing of each class
--   (Config.PreferredBlessing, set per class in the Blessings page).
--   Group variants reach the target's party (subgroup), except the greater
--   blessings (exclusive = "BLESSING"), which reach every member of the
--   target's class: see DB.GroupScope.
--   rez       resurrection spell: shown only on dead members (not yourself,
--             not pets), in place of their buffs; "missing" while the member
--             is dead and nobody is already resurrecting them (no aura)
--   reagent   item ID consumed by the single-target spell, or { [rankId] = itemId }
--   groupReagent item ID consumed by the group variant, or { [rankId] = itemId }
--             (vanilla items; the name/count is read from the client and an
--             unknown item is simply ignored)
-- Only the spells the player actually knows are ever shown.
-- IDs cross-checked on questing.wiki/wow-forever/spells (2026-12-19): all match.
-- Blessings of Light and Salvation are listed there only for an earlier
-- Forever build (1.60.1.70170) and Blessing of Sanctuary not at all: they are
-- probably gone from the current client; kept (harmless: unknown = hidden).
DB.buffs = {
    -- Druid
    { key = "MOTW", caster = "DRUID", single = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, group = { 21849, 21850 },
        groupReagent = { [21849] = 17021, [21850] = 17026 } }, -- Wild Berries / Wild Thornroot
    { key = "THORNS", caster = "DRUID", single = { 467, 782, 1075, 8914, 9756, 9910 }, pet = true },
    -- Priest
    { key = "FORTITUDE", caster = "PRIEST", single = { 1243, 1244, 1245, 2791, 10937, 10938 }, group = { 21562, 21564 },
        groupReagent = { [21562] = 17028, [21564] = 17029 } }, -- Holy / Sacred Candle
    { key = "SPIRIT", caster = "PRIEST", single = { 14752, 14818, 14819, 27841 }, group = { 27681 }, targets = MANA, groupReagent = 17029 },
    { key = "SHADOWPROT", caster = "PRIEST", single = { 976, 10957, 10958 }, group = { 27683 }, groupReagent = 17029 },
    { key = "FEARWARD", caster = "PRIEST", single = { 6346 }, default = false },
    { key = "INNERFIRE", caster = "PRIEST", single = { 588, 7128, 602, 1006, 10951, 10952 }, self = true },
    -- Mage
    { key = "INTELLECT", caster = "MAGE", single = { 1459, 1460, 1461, 10156, 10157 }, group = { 23028 }, targets = MANA, groupReagent = 17020 }, -- Arcane Powder
    { key = "AMPLIFY", caster = "MAGE", single = { 1008, 8455, 10169, 10170 }, exclusive = "MAGIC", default = false },
    { key = "DAMPEN", caster = "MAGE", single = { 604, 8450, 8451, 10173, 10174 }, exclusive = "MAGIC", default = false },
    -- Mage armors: one at a time (the first known one in priority order counts)
    { key = "ICEARMOR", caster = "MAGE", single = { 7302, 7320, 10219, 10220 }, exclusive = "MAGEARMOR", self = true },
    { key = "MAGEARMOR", caster = "MAGE", single = { 6117, 22782, 22783 }, exclusive = "MAGEARMOR", self = true },
    { key = "FROSTARMOR", caster = "MAGE", single = { 168, 7300, 7301 }, exclusive = "MAGEARMOR", self = true },
    -- Paladin (one blessing per paladin on a given target)
    { key = "MIGHT", caster = "PALADIN", single = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 },
        group = { 25782, 25916 }, targets = MELEE, exclusive = "BLESSING", groupReagent = 21177 },
    { key = "WISDOM", caster = "PALADIN", single = { 19742, 19850, 19852, 19853, 19854, 25290 },
        group = { 25894, 25918 }, targets = MANA, exclusive = "BLESSING", groupReagent = 21177 },
    { key = "KINGS", caster = "PALADIN", single = { 20217 }, group = { 25898 }, exclusive = "BLESSING",
        groupReagent = 21177 }, -- Symbol of Kings (every greater blessing)
    { key = "LIGHT", caster = "PALADIN", single = { 19977, 19978, 19979 }, group = { 25890 },
        exclusive = "BLESSING", default = false, groupReagent = 21177 },
    { key = "SANCTUARY", caster = "PALADIN", single = { 20911, 20912, 20913, 20914 }, group = { 25899 },
        exclusive = "BLESSING", default = false, groupReagent = 21177 },
    { key = "SALVATION", caster = "PALADIN", single = { 1038 }, group = { 25895 }, exclusive = "BLESSING", default = false, groupReagent = 21177 },
    { key = "RIGHTEOUSFURY", caster = "PALADIN", single = { 25780 }, self = true, default = false },
    -- Warrior
    { key = "BATTLESHOUT", caster = "WARRIOR", single = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 },
        targets = SHOUT, party = true },
    -- Hunter (talent; ranks 1-2 are Forever-specific IDs, per questing.wiki)
    { key = "TRUESHOT", caster = "HUNTER", single = { 1299346, 1299348, 19506, 20905, 20906 },
        targets = RANGED, party = true },
    -- Warlock
    { key = "BREATH", caster = "WARLOCK", single = { 5697 }, default = false },
    { key = "DETECTINVIS", caster = "WARLOCK", single = { 132, 2970, 11743 }, default = false },
    -- Demon Armor replaces Demon Skin (one at a time)
    { key = "DEMONARMOR", caster = "WARLOCK", single = { 706, 1086, 11733, 11734, 11735 }, exclusive = "WLARMOR", self = true },
    { key = "DEMONSKIN", caster = "WARLOCK", single = { 687, 696 }, exclusive = "WLARMOR", self = true },
    -- Shaman
    { key = "WATERBREATHING", caster = "SHAMAN", single = { 131 }, default = false, reagent = 17057 }, -- Shiny Fish Scales
    { key = "WATERWALKING", caster = "SHAMAN", single = { 546 }, default = false, reagent = 17058 }, -- Fish Oil
    { key = "LIGHTNINGSHIELD", caster = "SHAMAN", single = { 324, 325, 905, 945, 8134, 10431, 10432 }, self = true },
    -- Resurrection (questing.wiki, 2026-12-30). One per member: the first
    -- known one in priority order counts, the others are alternatives.
    -- Revive is a Forever addition (druid, no reagent); Rebirth works in
    -- combat but has a 30 min cooldown and a seed per rank: off by default.
    { key = "REVIVE", caster = "DRUID", single = { 437138, 1237948, 1237949, 1237950, 1237951 }, rez = true, exclusive = "REZ" },
    { key = "RESURRECTION", caster = "PRIEST", single = { 2006, 2010, 10880, 10881, 20770 }, rez = true, exclusive = "REZ" },
    { key = "REDEMPTION", caster = "PALADIN", single = { 7328, 10322, 10324, 20772, 20773 }, rez = true, exclusive = "REZ" },
    { key = "ANCESTRALSPIRIT", caster = "SHAMAN", single = { 2008, 20609, 20610, 20776, 20777 }, rez = true, exclusive = "REZ" },
    { key = "REBIRTH", caster = "DRUID", single = { 20484, 20739, 20742, 20747, 20748 }, rez = true, exclusive = "REZ",
        default = false, reagent = { [20484] = 17034, [20739] = 17035, [20742] = 17036, [20747] = 17037, [20748] = 17038 } },
        -- Maple / Stranglethorn / Ashwood / Hornbeam / Ironwood Seed
}

DB.byKey, DB.byId, DB.byName = {}, {}, {}

function DB.SpellName(id)
    if id and C_Spell and type(C_Spell.GetSpellName) == "function" then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        n = ok and Val(n) or nil
        if type(n) == "string" and n ~= "" then return n end
    end
end

function DB.SpellTexture(id)
    if id and C_Spell and type(C_Spell.GetSpellTexture) == "function" then
        local ok, t = pcall(C_Spell.GetSpellTexture, id)
        if ok then return Val(t) end
    end
end

-- Resolve names/icons and build lookup tables. Safe to call again (names can
-- be missing before spell data is cached).
function DB.Init()
    for _, b in ipairs(DB.buffs) do
        DB.byKey[b.key] = b
        for _, id in ipairs(b.single) do DB.byId[id] = b end
        for _, id in ipairs(b.group or {}) do DB.byId[id] = b end
        b.singleName = b.singleName or DB.SpellName(b.single[1])
        if b.group then b.groupName = b.groupName or DB.SpellName(b.group[1]) end
        b.icon = b.icon or DB.SpellTexture(b.single[1])
        if b.singleName then DB.byName[b.singleName] = b end
        if b.groupName then DB.byName[b.groupName] = b end
    end
end

-- Which tracked buff an aura (table from C_UnitAuras) belongs to.
-- Returns buff or nil; second value true when the aura could not be read.
function DB.MatchAura(a)
    if not CanReadTable(a) then return nil, true end
    local id, name = Val(a.spellId), Val(a.name)
    if id ~= nil and DB.byId[id] then return DB.byId[id] end
    if name ~= nil and DB.byName[name] then return DB.byName[name] end
    if id == nil and name == nil then return nil, true end
    return nil
end

-- Same for a spell ID (cast results).
function DB.MatchSpell(id)
    id = Val(id)
    if id == nil then return nil end
    if DB.byId[id] then return DB.byId[id] end
    local name = DB.SpellName(id)
    return name and DB.byName[name] or nil
end

function DB.AppliesToClass(b, classFile)
    classFile = Val(classFile)
    if classFile == DB.PET then return (b.pet and not b.self and not b.party) and true or false end
    if b.self or b.rez or not b.targets or classFile == nil then return true end
    if b.exclusive == "BLESSING" then return true end -- targets = default preference
    return b.targets[classFile] and true or false
end

-- Is b a sensible default blessing for this class? (Might for melee, Wisdom
-- for mana users, Kings and the others for everyone)
function DB.SuitsClass(b, classFile)
    classFile = Val(classFile)
    return not b.targets or classFile == nil or b.targets[classFile] and true or false
end

-- What the group variant of b reaches: "class" (greater blessings) or "party".
function DB.GroupScope(b)
    return b.exclusive == "BLESSING" and "class" or "party"
end

-- Reagent item ID of a spell of buff b (single or group variant), or nil.
function DB.ReagentFor(b, spellId, group)
    local r = group and b.groupReagent or b.reagent
    if type(r) == "table" then return spellId and r[spellId] or nil end
    return r
end
