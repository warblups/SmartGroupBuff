-- SmartGroupBuff - Diagnostics (temporary module for steps 1-2)
-- Probes the WoW Forever client API and logs everything to SavedVariables so
-- results can be read offline. Fully automatic (login, group join, new
-- members, combat transitions, aura changes) and strictly read-only: it never
-- casts, targets or changes anything. /sgb commands are optional extras.

local _, ns = ...
local GM = ns.GroupManager
local Str, IsSecret, CanReadTable = ns.Str, ns.IsSecret, ns.CanReadTable
local ListSpellBook -- defined further down, used by the login probe

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

-- Output to chat (verbose) or to SavedVariables only.
local function Printer(toChat) return toChat and ns.Out or ns.Log end

local function AurasSecret()
    if C_Secrets and type(C_Secrets.ShouldAurasBeSecret) == "function" then
        local ok, s = pcall(C_Secrets.ShouldAurasBeSecret)
        if not ok then return nil end
        if IsSecret(s) then return true end
        return s and true or false
    end
    return false
end

local function AuraIndexSecret(unit, index, filter)
    if C_Secrets and type(C_Secrets.ShouldUnitAuraIndexBeSecret) == "function" then
        local ok, s = pcall(C_Secrets.ShouldUnitAuraIndexBeSecret, unit, index, filter)
        if not ok then return false end
        if IsSecret(s) then return true end
        return s and true or false
    end
    return false
end

-- Best available "get buff by index" function: returns fn(unit, index) -> auraData
local function AuraGetter()
    if C_UnitAuras and type(C_UnitAuras.GetBuffDataByIndex) == "function" then
        return C_UnitAuras.GetBuffDataByIndex, "C_UnitAuras.GetBuffDataByIndex"
    end
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
        return function(unit, i) return C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL") end,
            "C_UnitAuras.GetAuraDataByIndex"
    end
    return nil, "aucune"
end

local function SpellName(id)
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok then return n end
    end
    if type(GetSpellInfo) == "function" then
        local ok, n = pcall(GetSpellInfo, id)
        if ok then return n end
    end
end

local function SpellSubtext(id)
    if id == nil or IsSecret(id) then return nil end
    local fn = (C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext
    if type(fn) ~= "function" then return nil end
    local ok, r = pcall(fn, id)
    if ok then return r end
end

local function SpellKnown(id)
    local res = {}
    for _, path in ipairs({ "IsSpellKnown", "IsPlayerSpell", "C_SpellBook.IsSpellKnown" }) do
        local fn = ns.Resolve(path)
        if type(fn) == "function" then
            local ok, r = pcall(fn, id)
            res[#res + 1] = path .. "=" .. (ok and Str(r) or "err")
        end
    end
    return table.concat(res, " ")
end

local function FormatAura(i, a)
    if not CanReadTable(a) then return "  #" .. i .. " <table d'aura secrète/inaccessible>" end
    local remaining = "?"
    local exp, dur = a.expirationTime, a.duration
    if type(exp) == "number" and not IsSecret(exp) and not IsSecret(dur) then
        if exp == 0 then
            remaining = "permanent"
        else
            remaining = string.format("%.0fs (durée %ss)", exp - GetTime(), tostring(dur))
        end
    end
    return string.format("  #%d %s id=%s rang=%s restant=%s source=%s stacks=%s instance=%s isRaid=%s canApply=%s fromPlayer=%s",
        i, Str(a.name), Str(a.spellId), Str(SpellSubtext(a.spellId)), remaining, Str(a.sourceUnit),
        Str(a.applications), Str(a.auraInstanceID), Str(a.isRaid), Str(a.canApplyAura),
        Str(a.isFromPlayerOrPlayerPet))
end

-- Scan helpful auras of a unit. Returns readable count, or -1 if auras are secret.
local function ScanUnitAuras(unit, toChat)
    local P = Printer(toChat)
    if not UnitExists(unit) then P(unit .. " : unité inexistante"); return 0 end
    P(string.format("Auras de %s (%s) :", unit, Str(UnitName(unit))))
    if AurasSecret() then P("  -> auras SECRÈTES (C_Secrets.ShouldAurasBeSecret = true)"); return -1 end
    local getter, mode = AuraGetter()
    if not getter then P("  -> aucune API d'aura disponible"); return 0 end

    local count, secretIdx = 0, 0
    for i = 1, 40 do
        if AuraIndexSecret(unit, i, "HELPFUL") then
            secretIdx = secretIdx + 1
        else
            local ok, aura = pcall(getter, unit, i)
            if not ok then P("  #" .. i .. " ERREUR " .. mode .. " : " .. Str(aura)); break end
            if aura == nil then break end
            count = count + 1
            P(FormatAura(i, aura))
        end
    end
    if secretIdx > 0 then P("  -> " .. secretIdx .. " index secrets (ShouldUnitAuraIndexBeSecret)") end
    P("  -> " .. count .. " buff(s) lisible(s) via " .. mode)
    return count
end

local function RangeInfo(unit, refSpell)
    local parts = {}
    if type(UnitInRange) == "function" then
        local ok, inRange, checked = pcall(UnitInRange, unit)
        parts[#parts + 1] = "UnitInRange=" .. (ok and (Str(inRange) .. "/" .. Str(checked)) or "err")
    end
    if refSpell and C_Spell and type(C_Spell.IsSpellInRange) == "function" then
        local ok, r = pcall(C_Spell.IsSpellInRange, refSpell, unit)
        parts[#parts + 1] = "C_Spell.IsSpellInRange(" .. refSpell .. ")=" .. (ok and Str(r) or ("err " .. Str(r)))
    end
    if type(CheckInteractDistance) == "function" then
        local ok, r = pcall(CheckInteractDistance, unit, 4)
        parts[#parts + 1] = "CheckInteractDistance(4)=" .. (ok and Str(r) or "err")
    end
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------
-- Probes
---------------------------------------------------------------------------

local API_LIST = {
    -- Environment / group
    "GetBuildInfo", "GetLocale", "IsInGroup", "IsInRaid", "GetNumGroupMembers", "GetNumSubgroupMembers",
    "UnitExists", "UnitName", "UnitFullName", "GetUnitName", "UnitClass", "UnitGUID", "UnitIsConnected",
    "UnitIsDeadOrGhost", "UnitIsVisible", "UnitIsUnit", "UnitInRange", "CheckInteractDistance", "InCombatLockdown",
    "RAID_CLASS_COLORS", "C_ClassColor.GetClassColor", "GetClassColor",
    -- Auras
    "UnitAura", "UnitBuff", "C_UnitAuras.GetAuraDataByIndex", "C_UnitAuras.GetBuffDataByIndex",
    "C_UnitAuras.GetAuraDataBySpellName", "C_UnitAuras.GetAuraDataByAuraInstanceID",
    "C_UnitAuras.GetPlayerAuraBySpellID", "C_UnitAuras.GetUnitAuraBySpellID", "C_UnitAuras.GetUnitAuras",
    "C_UnitAuras.GetAuraSlots", "AuraUtil.ForEachAura", "AuraUtil.FindAuraByName", "AuraUtil.UnpackAuraData",
    -- Secrets
    "C_Secrets.ShouldAurasBeSecret", "C_Secrets.ShouldUnitAuraIndexBeSecret",
    "C_Secrets.ShouldUnitAuraInstanceBeSecret", "issecretvalue", "canaccessvalue", "canaccesstable", "issecrettable",
    -- Spells
    "GetSpellInfo", "C_Spell.GetSpellInfo", "C_Spell.GetSpellName", "C_Spell.GetSpellTexture",
    "C_Spell.GetSpellSubtext", "GetSpellSubtext", "C_Spell.IsSpellInRange", "IsSpellInRange",
    "C_Spell.IsSpellUsable", "IsUsableSpell", "C_Spell.GetSpellCooldown", "GetSpellCooldown",
    "IsSpellKnown", "IsPlayerSpell", "C_SpellBook.IsSpellKnown", "C_SpellBook.GetNumSpellBookSkillLines",
    "C_SpellBook.GetSpellBookSkillLineInfo", "C_SpellBook.GetSpellBookItemInfo",
    "C_SpellBook.IsSpellBookItemLowRank", "C_SpellBook.FindSpellBookSlotForSpell", "GetNumSpellTabs",
    -- Actions / UI
    "CastSpellByName", "TargetUnit", "C_Timer.After", "C_Timer.NewTicker", "C_CVar.GetCVar", "GetCVar",
    "Settings.RegisterCanvasLayoutCategory", "Settings.RegisterAddOnCategory", "InterfaceOptions_AddCategory",
    "C_AddOns.GetAddOnMetadata", "GetAddOnMetadata",
}

local NAMESPACES = { "C_UnitAuras", "C_Secrets", "AuraUtil", "C_Spell", "C_SpellBook" }

-- Rank 1 IDs of classic group buffs (to check that IDs/names match on Forever).
local BUFF_CANDIDATES = {
    { 1126, "Druide: Mark of the Wild" }, { 21849, "Druide: Gift of the Wild" }, { 467, "Druide: Thorns" },
    { 1243, "Prêtre: Power Word: Fortitude" }, { 21562, "Prêtre: Prayer of Fortitude" },
    { 14752, "Prêtre: Divine Spirit" }, { 976, "Prêtre: Shadow Protection" },
    { 1459, "Mage: Arcane Intellect" }, { 23028, "Mage: Arcane Brilliance" },
    { 1008, "Mage: Amplify Magic" }, { 604, "Mage: Dampen Magic" },
    { 19740, "Paladin: Blessing of Might" }, { 19742, "Paladin: Blessing of Wisdom" },
    { 20217, "Paladin: Blessing of Kings" }, { 1038, "Paladin: Blessing of Salvation" },
    { 25782, "Paladin: Greater Blessing of Might" },
    { 6673, "Guerrier: Battle Shout" }, { 5697, "Démoniste: Unending Breath" },
}

local function ProbeEnvironment(P)
    local version, build, date_, toc = GetBuildInfo()
    P(string.format("Client %s build %s (%s) interface %s, locale %s",
        Str(version), Str(build), Str(date_), Str(toc), Str(GetLocale and GetLocale())))
    P(string.format("WOW_PROJECT_ID=%s WOW_PROJECT_CAMELOT=%s WOW_PROJECT_MAINLINE=%s WOW_PROJECT_CLASSIC=%s",
        Str(WOW_PROJECT_ID), Str(WOW_PROJECT_CAMELOT), Str(WOW_PROJECT_MAINLINE), Str(WOW_PROJECT_CLASSIC)))
    local getCVar = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(getCVar) == "function" then
        P("CVar ActionButtonUseKeyDown=" .. Str(getCVar("ActionButtonUseKeyDown"))
            .. " scriptErrors=" .. Str(getCVar("scriptErrors")))
    end
    P("En combat: " .. Str(InCombatLockdown and InCombatLockdown()))
end

local function ProbeAPI(toChat)
    local missing = {}
    for _, path in ipairs(API_LIST) do
        local v = ns.Resolve(path)
        ns.Log(string.format("API %-45s %s", path, type(v)))
        if v == nil then missing[#missing + 1] = path end
    end
    Printer(toChat)(string.format("API : %d/%d présentes. Absentes : %s", #API_LIST - #missing, #API_LIST,
        #missing > 0 and table.concat(missing, ", ") or "aucune"))

    for _, nsName in ipairs(NAMESPACES) do
        local t = _G[nsName]
        if type(t) == "table" then
            local keys = {}
            for k in pairs(t) do keys[#keys + 1] = tostring(k) end
            table.sort(keys)
            ns.Log(nsName .. " (" .. #keys .. " clés) :")
            for i = 1, #keys, 8 do
                ns.Log("  " .. table.concat(keys, ", ", i, math.min(i + 7, #keys)))
            end
        else
            ns.Log(nsName .. " : absent")
        end
    end

    for _, tpl in ipairs({ "SecureActionButtonTemplate", "BackdropTemplate", "SecureHandlerStateTemplate" }) do
        local ok, f = pcall(CreateFrame, "Button", nil, UIParent, tpl)
        if ok and f then f:Hide() end
        ns.Log("Template " .. tpl .. " : " .. (ok and "OK" or ("ÉCHEC " .. Str(f))))
    end

    -- Legacy UnitAura is reported as unreliable on Forever: check it.
    if type(UnitAura) == "function" then
        local ok, name = pcall(UnitAura, "player", 1, "HELPFUL")
        Printer(toChat)("UnitAura legacy (player,1) : " .. (ok and ("OK -> " .. Str(name)) or ("ERREUR " .. Str(name))))
    end
end

-- Returns the name of the first known candidate buff (used for range tests).
local function ProbeBuffSpells(toChat)
    local P = Printer(toChat)
    local firstKnown
    P("Sorts de buff candidats (id rang 1 classique) :")
    for _, c in ipairs(BUFF_CANDIDATES) do
        local id, label = c[1], c[2]
        local name = SpellName(id)
        local known = SpellKnown(id)
        ns.Log(string.format("  %d %s -> nom=%s rang=%s %s", id, label, Str(name), Str(SpellSubtext(id)), known))
        if not firstKnown and name and not IsSecret(name) and known:find("=true") then firstKnown = name end
    end
    P("  sort connu utilisé pour les tests de portée : " .. Str(firstKnown))
    return firstKnown
end

-- members: optional list (defaults to the whole roster)
local function ProbeGroup(toChat, members, refSpell)
    local P = Printer(toChat)
    members = members or GM.members
    P(string.format("Groupe : inGroup=%s inRaid=%s GetNumGroupMembers=%s, %d unité(s) suivie(s)",
        Str(IsInGroup and IsInGroup()), Str(IsInRaid and IsInRaid()),
        Str(GetNumGroupMembers and GetNumGroupMembers()), #members))
    P("Auras secrètes (global) : " .. Str(AurasSecret()))
    local readable = 0
    for _, m in ipairs(members) do
        P(GM.Describe(m))
        ns.Log("  portée : " .. RangeInfo(m.unit, refSpell))
        local n = ScanUnitAuras(m.unit, false) -- aura details always go to the log only
        if n >= 0 then readable = readable + 1 end
    end
    return readable, #members
end

local function FullProbe(reason, toChat)
    ns.BeginSession("probe: " .. reason)
    local P = Printer(toChat)
    P("=== Diagnostic (" .. reason .. ") ===")
    ProbeEnvironment(P)
    ProbeAPI(toChat)
    local refSpell = ProbeBuffSpells(toChat)
    GM.Rebuild()
    local readable, total = ProbeGroup(toChat, nil, refSpell)
    P(string.format("Diagnostic '%s' terminé : auras lisibles pour %d/%d membres. Détails : /reload puis fichier SavedVariables.",
        reason, readable, total))
end

ns.FullProbe = FullProbe

---------------------------------------------------------------------------
-- Automatic triggers
---------------------------------------------------------------------------

-- At login: full probe + spellbook ranks, silently (log only).
-- Shares the "autoprobe" debounce key with GROUP_JOINED so a login while
-- already grouped runs a single probe.
ns.On("LOGIN", function()
    if not ns.settings.autoProbe then return end
    ns.Debounce("autoprobe", 5, function()
        FullProbe("connexion", false)
        ListSpellBook("", false)
    end)
end)

ns.On("GROUP_JOINED", function()
    if not ns.settings.autoProbe then return end
    -- Give the client a moment to populate party units.
    ns.Debounce("autoprobe", 2, function() FullProbe("groupe rejoint", false) end)
end)

ns.On("MEMBERS_ADDED", function(added)
    if not ns.settings.autoProbe then return end
    ns.BeginSession("nouveaux membres")
    local readable, total = ProbeGroup(false, added, nil)
    ns.Log(string.format("%d nouveau(x) membre(s) analysé(s), auras lisibles : %d/%d.", total, readable, total))
end)

ns.On("GROUP_LEFT", function()
    ns.Log("Groupe quitté.")
end)

-- Combat transitions: are party auras hidden in combat?
local function CombatSample(label)
    ns.Log(string.format("%s : InCombatLockdown=%s ShouldAurasBeSecret=%s", label,
        Str(InCombatLockdown and InCombatLockdown()), Str(AurasSecret())))
    for _, m in ipairs(GM.members) do
        local idx1 = AuraIndexSecret(m.unit, 1, "HELPFUL")
        ns.Log(string.format("  %s index1 secret=%s", m.unit, Str(idx1)))
    end
end

ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if GM.inGroup then CombatSample("Entrée en combat") end
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if GM.inGroup then CombatSample("Sortie de combat") end
end)

---------------------------------------------------------------------------
-- UNIT_AURA trace (ring buffer in SavedVariables, group units only)
---------------------------------------------------------------------------

local MAX_TRACE = 1500

local function Trace(msg)
    if not ns.ready then return end
    local t = SmartGroupBuffDiag.trace
    if not t then t = {}; SmartGroupBuffDiag.trace = t end
    t[#t + 1] = date("%H:%M:%S ") .. msg
    while #t > MAX_TRACE do table.remove(t, 1) end
end

local function DescribeAuraList(list)
    if not CanReadTable(list) then return "<secret>" end
    local parts = {}
    for i = 1, #list do
        local a = list[i]
        if CanReadTable(a) then
            local helpful = a.isHelpful
            local harmful = not IsSecret(helpful) and helpful == false
            parts[#parts + 1] = Str(a.name) .. ":" .. Str(a.spellId) .. (harmful and "(d)" or "")
        else
            parts[#parts + 1] = "<secret>"
        end
    end
    return "[" .. table.concat(parts, ", ") .. "]"
end

ns.RegisterEvent("UNIT_AURA", function(_, unit, info)
    if not ns.ready or not ns.settings.traceAuras or not GM.inGroup then return end
    if type(unit) ~= "string" or IsSecret(unit) then return end
    if not (unit:find("^party%d") or unit:find("^raid%d") or unit == "player") then return end
    if CanReadTable(info) then
        local function n(l) return CanReadTable(l) and #l or (l and "?" or 0) end
        Trace(string.format("UNIT_AURA %s full=%s add=%s upd=%s rem=%s %s", unit, Str(info.isFullUpdate),
            n(info.addedAuras), n(info.updatedAuraInstanceIDs), n(info.removedAuraInstanceIDs),
            info.addedAuras and DescribeAuraList(info.addedAuras) or ""))
    else
        Trace("UNIT_AURA " .. unit .. " info=" .. (info == nil and "nil" or "<illisible>"))
    end
end)

---------------------------------------------------------------------------
-- Spellbook listing (ranks)
---------------------------------------------------------------------------

function ListSpellBook(filter, toChat)
    local SB = C_SpellBook
    if not (SB and type(SB.GetNumSpellBookSkillLines) == "function") then
        ns.Out("C_SpellBook indisponible."); return
    end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    filter = filter and filter:lower() or ""
    local n = 0
    ns.BeginSession("spells " .. filter)
    for i = 1, SB.GetNumSpellBookSkillLines() do
        local line = SB.GetSpellBookSkillLineInfo(i)
        if CanReadTable(line) and line.itemIndexOffset and line.numSpellBookItems then
            for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                local info = SB.GetSpellBookItemInfo(slot, bank)
                if CanReadTable(info) and not IsSecret(info.name) and info.name
                    and (filter == "" or info.name:lower():find(filter, 1, true)) then
                    local low
                    if type(SB.IsSpellBookItemLowRank) == "function" then
                        local ok, r = pcall(SB.IsSpellBookItemLowRank, slot, bank)
                        low = ok and r or "err"
                    end
                    n = n + 1
                    local msg = string.format("[%s] slot %d %s (%s) spellID=%s actionID=%s passif=%s bas_rang=%s",
                        Str(line.name), slot, Str(info.name), Str(info.subName), Str(info.spellID),
                        Str(info.actionID), Str(info.isPassive), Str(low))
                    if toChat then ns.Out(msg) else ns.Log(msg) end
                end
            end
        end
    end
    Printer(toChat)(n .. " sort(s) listé(s)" .. (toChat and "" or " (dans le log)") .. ".")
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------

ns.AddCommand("probe", "- diagnostic complet (détails dans le chat)", function()
    FullProbe("manuel", true)
end)

ns.AddCommand("group", "- liste les membres du groupe", function()
    GM.Rebuild()
    for _, m in ipairs(GM.members) do ns.Out(GM.Describe(m)) end
end)

ns.AddCommand("auras", "[unité] - buffs d'une unité (défaut : cible ou player)", function(arg)
    local unit = arg ~= "" and arg or (UnitExists("target") and "target" or "player")
    ns.BeginSession("auras " .. unit)
    ScanUnitAuras(unit, true)
end)

ns.AddCommand("spells", "[filtre] - sorts du grimoire avec rangs (sans filtre : dans le log)", function(arg)
    ListSpellBook(arg, arg ~= "")
end)

ns.AddCommand("auto", "- active/désactive le diagnostic automatique à l'entrée en groupe", function()
    ns.settings.autoProbe = not ns.settings.autoProbe
    ns.Out("Diagnostic automatique : " .. (ns.settings.autoProbe and "ON" or "OFF"))
end)

ns.AddCommand("trace", "- active/désactive la trace UNIT_AURA (log)", function()
    ns.settings.traceAuras = not ns.settings.traceAuras
    ns.Out("Trace UNIT_AURA : " .. (ns.settings.traceAuras and "ON" or "OFF"))
end)

ns.AddCommand("clear", "- efface les logs", function()
    SmartGroupBuffDiag.sessions = {}
    SmartGroupBuffDiag.trace = {}
    ns.Out("Logs effacés.")
end)
