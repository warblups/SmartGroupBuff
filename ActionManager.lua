-- SmartGroupBuff - ActionManager
-- Secure click-to-cast buttons. Every cast comes from an explicit player
-- click on a SecureActionButtonTemplate (type "spell" + unit attributes), the
-- mechanism the client allows. Attributes can only be changed out of combat.
--
-- Left click: single-target spell on the member, rank chosen in the options
-- (highest by default; a fixed rank, or "auto" = highest rank the target's
-- level allows, using the vanilla rule spell level <= target level + 10).
-- Right click: group / greater variant, when known.
-- Party buffs without target (Battle Shout) are cast on the player.
-- Specific ranks use the "Name(Rang N)" syntax; the highest rank uses the
-- plain name (verified in game).
-- Before each click (out of combat) the member and the need for the buff are
-- checked again; an obsolete click is cancelled by clearing the action for
-- that click only. The cast result is reported in the chat.

local _, ns = ...
local L = ns.L
local IsSecret, Val = ns.IsSecret, ns.Val
local DB, GM, BS = ns.Database, ns.GroupManager, ns.BuffScanner

local AM = {}
ns.ActionManager = AM

local pending -- last click: { buff, member, group = bool, time }

local function InCombat() return InCombatLockdown and InCombatLockdown() end

local function MemberName(m) return Val(m.name) or m.unit end

local function LevelLearned(id)
    if C_Spell and type(C_Spell.GetSpellLevelLearned) == "function" then
        local ok, l = pcall(C_Spell.GetSpellLevelLearned, id)
        l = ok and Val(l) or nil
        if type(l) == "number" and l > 0 then return l end
    end
end

-- Rank entry to cast on member m, or nil for the highest rank.
local function ChooseRank(b, m)
    local ranks = b.known and b.known.singleRanks
    local mode = ns.Config and ns.Config.RankMode(b)
    if not mode or not ranks or #ranks < 2 then return nil end
    local pick
    if mode == "auto" then
        local level = m and Val(UnitLevel(m.unit))
        if type(level) ~= "number" or level <= 0 then return nil end
        for i = #ranks, 1, -1 do
            local learned = LevelLearned(ranks[i].id)
            if not learned or learned <= level + 10 then pick = ranks[i]; break end
        end
        pick = pick or ranks[1]
    else
        for _, r in ipairs(ranks) do
            if r.rank == mode then pick = r end
        end
    end
    if not pick or pick == ranks[#ranks] or not pick.sub then return nil end
    return pick
end
AM.ChooseRank = ChooseRank

local function SingleSpell(b, m)
    local k = b.known
    if not k then return nil end
    local name = k.singleName
    if name then
        local r = ChooseRank(b, m)
        if r then return name .. "(" .. r.sub .. ")" end
        return name
    end
    return k.singleId or k.groupName or k.groupId
end

local function GroupSpell(b)
    local k = b.known
    return k and (k.groupName or k.groupId) or nil
end

function AM.SpellLabel(b, group)
    local k = b.known or {}
    if group and (k.groupName or b.groupName) then return k.groupName or b.groupName end
    return k.singleName or b.singleName or k.groupName or b.key
end

-- Set (or clear, with m/b nil) the action of a secure button. Out of combat only.
function AM.Configure(btn, m, b)
    if InCombat() then return false end
    btn.sgbMember, btn.sgbBuff = m, b
    local single = b and SingleSpell(b, m)
    if m and single then
        btn:SetAttribute("unit", (b.party or b.self) and "player" or m.unit)
        btn:SetAttribute("type1", "spell")
        btn:SetAttribute("spell1", single)
        local group = GroupSpell(b)
        btn:SetAttribute("type2", group and "spell" or nil)
        btn:SetAttribute("spell2", group)
    else
        btn:SetAttribute("unit", nil)
        btn:SetAttribute("type1", nil)
        btn:SetAttribute("spell1", nil)
        btn:SetAttribute("type2", nil)
        btn:SetAttribute("spell2", nil)
    end
    return true
end

-- Is the click still meaningful? Returns ok, reason.
local function Validate(btn, isGroup)
    local m, b = btn.sgbMember, btn.sgbBuff
    if not (m and b) then return false, L["nothing to cast"] end
    local guidNow, guidKnown = Val(UnitGUID(m.unit)), Val(m.guid)
    if Val(UnitExists(m.unit)) ~= true or (guidNow and guidKnown and guidNow ~= guidKnown) then
        if GM.RequestRebuild then GM.RequestRebuild() end
        return false, string.format(L["%s is no longer in the group"], MemberName(m))
    end
    local status = BS.MemberStatus(m)
    if status == "dead" then return false, string.format(L["%s is dead"], MemberName(m)) end
    if status == "offline" then return false, string.format(L["%s is offline"], MemberName(m)) end
    if isGroup then
        if not BS.AnyoneNeeds(b) then return false, string.format(L["%s: nobody needs it"], AM.SpellLabel(b, true)) end
    elseif BS.GetState(m, b) == "present" then
        return false, string.format(L["%s already active on %s"], AM.SpellLabel(b), MemberName(m))
    end
    return true
end

local function PreClick(self, mouse)
    local b = self.sgbBuff or {}
    local isGroup = b.party or (mouse == "RightButton" and GroupSpell(b) ~= nil)
    if not InCombat() then
        local ok, why = Validate(self, isGroup)
        if not ok then
            -- Cancel this click only; PostClick restores the action.
            self.sgbBlocked = true
            self:SetAttribute("type1", nil)
            self:SetAttribute("type2", nil)
            ns.Out("|cffffaa00" .. why .. "|r")
            return
        end
    end
    if self.sgbMember and self.sgbBuff then
        pending = { buff = self.sgbBuff, member = self.sgbMember, group = isGroup, time = GetTime() }
    end
end

local function PostClick(self)
    if self.sgbBlocked then
        self.sgbBlocked = nil
        AM.Configure(self, self.sgbMember, self.sgbBuff)
    end
end

-- Prepare a SecureActionButtonTemplate button created by the Interface.
function AM.SetupButton(btn)
    btn:SetAttribute("useOnKeyDown", false) -- fire on release, like FDJ on Forever
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("PreClick", PreClick)
    btn:SetScript("PostClick", PostClick)
end

---------------------------------------------------------------------------
-- Cast results
---------------------------------------------------------------------------

local function PendingMatches(unit, spellID)
    if not pending or IsSecret(unit) or unit ~= "player" then return false end
    if GetTime() - pending.time > 10 then pending = nil; return false end
    return DB.MatchSpell(spellID) == pending.buff
end

local function Target(p)
    return p.group and L["group"] or MemberName(p.member)
end

local function Report(prefix, spellID)
    if ns.db and ns.db.notifyChat == false then return end
    local rank = ""
    if C_Spell and type(C_Spell.GetSpellSubtext) == "function" then
        local ok, sub = pcall(C_Spell.GetSpellSubtext, spellID)
        sub = ok and Val(sub) or nil
        if type(sub) == "string" and sub ~= "" then rank = " (" .. sub .. ")" end
    end
    ns.Out(prefix .. " " .. AM.SpellLabel(pending.buff, pending.group) .. rank .. " -> " .. Target(pending))
end

ns.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
    if not PendingMatches(unit, spellID) then return end
    Report("|cff40ff40OK|r", spellID)
    pending = nil
end)

local function Failed(_, unit, _, spellID)
    if not PendingMatches(unit, spellID) then return end
    Report("|cffff4040" .. L["Failed"] .. "|r", spellID)
    pending = nil
end
ns.RegisterEvent("UNIT_SPELLCAST_FAILED", Failed)
ns.RegisterEvent("UNIT_SPELLCAST_INTERRUPTED", Failed)
