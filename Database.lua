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

DB.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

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
-- Only the spells the player actually knows are ever shown.
-- IDs cross-checked on questing.wiki/wow-forever/spells (2026-12-19): all match.
-- Blessings of Light and Salvation are listed there only for an earlier
-- Forever build (1.60.1.70170) and Blessing of Sanctuary not at all: they are
-- probably gone from the current client; kept (harmless: unknown = hidden).
DB.buffs = {
    -- Druid
    { key = "MOTW", caster = "DRUID", single = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, group = { 21849, 21850 } },
    { key = "THORNS", caster = "DRUID", single = { 467, 782, 1075, 8914, 9756, 9910 } },
    { key = "OMEN", caster = "DRUID", single = { 16864 }, self = true },
    -- Priest
    { key = "FORTITUDE", caster = "PRIEST", single = { 1243, 1244, 1245, 2791, 10937, 10938 }, group = { 21562, 21564 } },
    { key = "SPIRIT", caster = "PRIEST", single = { 14752, 14818, 14819, 27841 }, group = { 27681 }, targets = MANA },
    { key = "SHADOWPROT", caster = "PRIEST", single = { 976, 10957, 10958 }, group = { 27683 } },
    { key = "FEARWARD", caster = "PRIEST", single = { 6346 }, default = false },
    { key = "INNERFIRE", caster = "PRIEST", single = { 588, 7128, 602, 1006, 10951, 10952 }, self = true },
    -- Mage
    { key = "INTELLECT", caster = "MAGE", single = { 1459, 1460, 1461, 10156, 10157 }, group = { 23028 }, targets = MANA },
    { key = "AMPLIFY", caster = "MAGE", single = { 1008, 8455, 10169, 10170 }, exclusive = "MAGIC", default = false },
    { key = "DAMPEN", caster = "MAGE", single = { 604, 8450, 8451, 10173, 10174 }, exclusive = "MAGIC", default = false },
    -- Mage armors: one at a time (the first known one in priority order counts)
    { key = "ICEARMOR", caster = "MAGE", single = { 7302, 7320, 10219, 10220 }, exclusive = "MAGEARMOR", self = true },
    { key = "MAGEARMOR", caster = "MAGE", single = { 6117, 22782, 22783 }, exclusive = "MAGEARMOR", self = true },
    { key = "FROSTARMOR", caster = "MAGE", single = { 168, 7300, 7301 }, exclusive = "MAGEARMOR", self = true },
    -- Paladin (one blessing per paladin on a given target)
    { key = "MIGHT", caster = "PALADIN", single = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 },
        group = { 25782, 25916 }, targets = MELEE, exclusive = "BLESSING" },
    { key = "WISDOM", caster = "PALADIN", single = { 19742, 19850, 19852, 19853, 19854, 25290 },
        group = { 25894, 25918 }, targets = MANA, exclusive = "BLESSING" },
    { key = "KINGS", caster = "PALADIN", single = { 20217 }, group = { 25898 }, exclusive = "BLESSING" },
    { key = "LIGHT", caster = "PALADIN", single = { 19977, 19978, 19979 }, group = { 25890 },
        exclusive = "BLESSING", default = false },
    { key = "SANCTUARY", caster = "PALADIN", single = { 20911, 20912, 20913, 20914 }, group = { 25899 },
        exclusive = "BLESSING", default = false },
    { key = "SALVATION", caster = "PALADIN", single = { 1038 }, group = { 25895 }, exclusive = "BLESSING", default = false },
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
    { key = "WATERBREATHING", caster = "SHAMAN", single = { 131 }, default = false },
    { key = "WATERWALKING", caster = "SHAMAN", single = { 546 }, default = false },
    { key = "LIGHTNINGSHIELD", caster = "SHAMAN", single = { 324, 325, 905, 945, 8134, 10431, 10432 }, self = true },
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
    if b.self or not b.targets or classFile == nil then return true end
    return b.targets[classFile] and true or false
end
