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
-- Key binding (Bindings.xml): a hidden secure button, SmartGroupBuffKeyButton,
-- carries the same action as the window's "next missing buff" button, so
-- each key press casts the next buff (one cast per press, explicit input).
-- Left = single target, Right = group variant. Macro: /click SmartGroupBuffKeyButton
-- "Next buff" action (window button + key): when at least db.groupMin members
-- reached by the group variant need the buff (and its reagent is in the bags),
-- the left click casts the group variant instead (AM.Configure(..., true)).

local _, ns = ...
local L = ns.L
local IsSecret, Val = ns.IsSecret, ns.Val
local DB, GM, BS, SM = ns.Database, ns.GroupManager, ns.BuffScanner, ns.SpellManager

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

-- Should the "next buff" action on (m, b) use the group variant?
-- Returns true and the number of members it would buff.
function AM.PreferGroup(m, b, members)
    local min = ns.db and ns.db.groupMin or 3
    if not (m and b) or b.party or not min or min < 1 or not GroupSpell(b) then return false end
    local item, count = SM.Reagent(b, true)
    if item and count == 0 then return false end
    local n = BS.GroupCount(m, b, members)
    return n >= min, n
end

-- Set (or clear, with m/b nil) the action of a secure button. Out of combat only.
-- asGroup: the left click casts the group variant ("next buff" action).
function AM.Configure(btn, m, b, asGroup)
    if InCombat() then return false end
    btn.sgbMember, btn.sgbBuff = m, b
    btn.sgbGroup = (m and b and asGroup and GroupSpell(b)) and true or nil
    local single = b and SingleSpell(b, m)
    if btn.sgbGroup then single = GroupSpell(b) end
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
    if b.rez then
        if status == "offline" then return false, string.format(L["%s is offline"], MemberName(m)) end
        if status ~= "dead" then return false, string.format(L["%s is alive"], MemberName(m)) end
        if BS.GetState(m, b) == "present" then
            return false, string.format(L["%s is already being resurrected"], MemberName(m))
        end
        local item, count, itemName = SM.Reagent(b, false)
        if item and count == 0 then return false, string.format(L["No reagent: %s"], itemName) end
        return true
    end
    if status == "dead" then return false, string.format(L["%s is dead"], MemberName(m)) end
    if status == "offline" then return false, string.format(L["%s is offline"], MemberName(m)) end
    local item, count, itemName = SM.Reagent(b, isGroup and not b.party)
    if item and count == 0 then return false, string.format(L["No reagent: %s"], itemName) end
    if isGroup then
        if not BS.AnyoneNeeds(b) then return false, string.format(L["%s: nobody needs it"], AM.SpellLabel(b, true)) end
    elseif BS.GetState(m, b) == "present" then
        return false, string.format(L["%s already active on %s"], AM.SpellLabel(b), MemberName(m))
    end
    return true
end

-- Watched buff of another class: tell the group who is missing it (party
-- or raid chat, explicit click, at most once per buff every 15 s).
local lastAnnounce = {}
function AM.Announce(b)
    if not b then return end
    local now = GetTime()
    if lastAnnounce[b.key] and now - lastAnnounce[b.key] < 15 then return end
    local names = {}
    for _, m in ipairs(GM.members) do
        if not m.isPet and BS.MemberStatus(m) == "ok" and ns.Config.AppliesTo(b, m.classFile)
            and BS.GetState(m, b) == "missing" then
            names[#names + 1] = MemberName(m)
        end
    end
    local label = AM.SpellLabel(b, false)
    if #names == 0 then ns.Out(string.format(L["%s: nobody needs it"], label)); return end
    local text = string.format(L["Missing %s: %s"], label, table.concat(names, ", "))
    local channel = (IsInRaid and IsInRaid()) and "RAID" or ((IsInGroup and IsInGroup()) and "PARTY" or nil)
    local locked = C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function"
        and C_ChatInfo.InChatMessagingLockdown()
    if channel and not locked and type(SendChatMessage) == "function" and pcall(SendChatMessage, text, channel) then
        lastAnnounce[b.key] = now
    else
        ns.Out(text) -- solo, or chat unavailable: only for you
    end
end

local function PreClick(self, mouse, down)
    -- Key button: a key press sends a down and an up click; only the down
    -- one casts (useOnKeyDown), the other must not validate/report twice.
    if self.sgbKeyButton and not down then return end
    if self.sgbWatch then AM.Announce(self.sgbBuff); return end
    local b = self.sgbBuff or {}
    local isGroup = b.party or self.sgbGroup or (mouse == "RightButton" and GroupSpell(b) ~= nil)
    if not InCombat() then
        local ok, why = Validate(self, isGroup)
        if not ok then
            -- Cancel this click only; PostClick restores the action.
            self.sgbBlocked = true
            self:SetAttribute("type1", nil)
            self:SetAttribute("type2", nil)
            if not ns.db or ns.db.explainBlocked ~= false then ns.Out("|cffffaa00" .. why .. "|r") end
            return
        end
    end
    if self.sgbMember and self.sgbBuff then
        pending = { buff = self.sgbBuff, member = self.sgbMember, group = isGroup, time = GetTime() }
    end
end

local function PostClick(self, _, down)
    if self.sgbKeyButton and not down then return end
    if self.sgbBlocked then
        self.sgbBlocked = nil
        AM.Configure(self, self.sgbMember, self.sgbBuff, self.sgbGroup)
    end
end

-- Prepare a SecureActionButtonTemplate button created by the Interface.
function AM.SetupButton(btn)
    btn:SetAttribute("useOnKeyDown", false) -- fire on release, like FDJ on Forever
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("PreClick", PreClick)
    btn:SetScript("PostClick", PostClick)
end

-- Hidden button for the key binding (created at load time: out of combat).
local keyBtn = CreateFrame("Button", "SmartGroupBuffKeyButton", UIParent, "SecureActionButtonTemplate")
keyBtn:Hide()
keyBtn.sgbKeyButton = true
keyBtn:SetAttribute("useOnKeyDown", true) -- bindings always send the key-down click
keyBtn:RegisterForClicks("AnyDown", "AnyUp")
keyBtn:SetScript("PreClick", PreClick)
keyBtn:SetScript("PostClick", PostClick)
AM.keyButton = keyBtn

AM.BINDING_NEXT = "CLICK SmartGroupBuffKeyButton:LeftButton"
AM.BINDING_GROUP = "CLICK SmartGroupBuffKeyButton:RightButton"
BINDING_HEADER_SMARTGROUPBUFF = "SmartGroupBuff"
_G["BINDING_NAME_" .. AM.BINDING_NEXT] = L["Cast the next missing buff"]
_G["BINDING_NAME_" .. AM.BINDING_GROUP] = L["Cast the next missing buff (group version)"]

-- Key bound to the "next buff" action, or nil.
function AM.BindingText()
    if type(GetBindingKey) ~= "function" then return nil end
    local ok, key = pcall(GetBindingKey, AM.BINDING_NEXT)
    key = ok and Val(key) or nil
    if type(key) ~= "string" then return nil end
    if type(GetBindingText) == "function" then
        local ok2, t = pcall(GetBindingText, key)
        if ok2 and type(t) == "string" then return t end
    end
    return key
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
