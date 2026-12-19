-- SmartGroupBuff - SpellManager
-- Which tracked buffs the player can cast, with the highest known rank of the
-- single-target and group variants. Fires "SPELLS_UPDATED".
--
-- On Forever every rank is its own spellbook slot (subName = "Rang N") and
-- C_SpellBook.IsSpellBookItemLowRank errors on the highest rank, so the best
-- rank is found by parsing subName, with IsPlayerSpell/IsSpellKnown on the
-- Database IDs as a fallback.

local _, ns = ...
local CanReadTable, Val = ns.CanReadTable, ns.Val
local DB = ns.Database

local SM = {}
ns.SpellManager = SM
SM.known = {}        -- buff definitions the player can cast, in Database order
SM.rangeSpell = nil  -- a known friendly spell name, used for range checks

local function IsKnown(id)
    for _, fn in ipairs({ "IsPlayerSpell", "IsSpellKnown" }) do
        local f = _G[fn]
        if type(f) == "function" then
            local ok, r = pcall(f, id)
            if ok and Val(r) == true then return true end
        end
    end
    return false
end

-- Passive spells (talent auras...) are never something to click on.
local function IsPassive(id)
    if id and C_Spell and type(C_Spell.IsSpellPassive) == "function" then
        local ok, r = pcall(C_Spell.IsSpellPassive, id)
        return ok and Val(r) == true
    end
    return false
end

local function SpellSubtext(id)
    if C_Spell and type(C_Spell.GetSpellSubtext) == "function" then
        local ok, s = pcall(C_Spell.GetSpellSubtext, id)
        s = ok and Val(s) or nil
        if type(s) == "string" and s ~= "" then return s end
    end
end

-- name -> list of { id, rank (number), sub (text) } sorted by rank, for
-- tracked spell names only.
local function ScanSpellBook()
    local found = {}
    local SB = C_SpellBook
    if not (SB and type(SB.GetNumSpellBookSkillLines) == "function"
        and type(SB.GetSpellBookSkillLineInfo) == "function"
        and type(SB.GetSpellBookItemInfo) == "function") then
        return found
    end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local okN, n = pcall(SB.GetNumSpellBookSkillLines)
    n = okN and Val(n) or nil
    if type(n) ~= "number" then return found end
    for i = 1, n do
        local ok, line = pcall(SB.GetSpellBookSkillLineInfo, i)
        if ok and CanReadTable(line) then
            local offset, count = Val(line.itemIndexOffset), Val(line.numSpellBookItems)
            if type(offset) == "number" and type(count) == "number" then
                for slot = offset + 1, offset + count do
                    local ok2, info = pcall(SB.GetSpellBookItemInfo, slot, bank)
                    if ok2 and CanReadTable(info) then
                        local name, id, sub = Val(info.name), Val(info.spellID), Val(info.subName)
                        if type(name) == "string" and type(id) == "number" and DB.byName[name] then
                            local rank = (type(sub) == "string" and tonumber(sub:match("(%d+)"))) or 0
                            found[name] = found[name] or {}
                            table.insert(found[name], { id = id, rank = rank, sub = (sub ~= "" and sub) or nil })
                        end
                    end
                end
            end
        end
    end
    for _, list in pairs(found) do
        table.sort(list, function(a, b) return a.rank < b.rank end)
    end
    return found
end

-- Known ranks of one variant, lowest first: list of { id, rank, sub }.
local function KnownRanks(book, name, ids)
    if name and book[name] and #book[name] > 0 then return book[name] end
    local list = {}
    for i, id in ipairs(ids) do
        if IsKnown(id) then list[#list + 1] = { id = id, rank = i, sub = SpellSubtext(id) } end
    end
    return list
end

-- Highest known rank: id, name, rankText, all ranks.
local function BestRank(book, name, ids)
    local ranks = KnownRanks(book, name, ids)
    local top = ranks[#ranks]
    if not top then return nil end
    return top.id, name or DB.SpellName(top.id), top.sub or SpellSubtext(top.id), ranks
end

function SM.Refresh()
    DB.Init()
    local book = ScanSpellBook()
    for k in pairs(SM.known) do SM.known[k] = nil end
    SM.rangeSpell = nil
    for _, b in ipairs(DB.buffs) do
        local k = {}
        k.singleId, k.singleName, k.singleRank, k.singleRanks = BestRank(book, b.singleName, b.single)
        if b.group then
            k.groupId, k.groupName, k.groupRank = BestRank(book, b.groupName, b.group)
        end
        if IsPassive(k.singleId) then k.singleId = nil end
        if IsPassive(k.groupId) then k.groupId = nil end
        if k.singleId or k.groupId then
            b.known = k
            SM.known[#SM.known + 1] = b
            SM.rangeSpell = SM.rangeSpell or k.singleName
        else
            b.known = nil
        end
    end
    if ns.Config then ns.Config.Invalidate() end
    ns.Log("Sorts de buff connus : " .. #SM.known)
    if ns.db and ns.db.debug then ns.SafeCall(SM.DebugDump, book) end
end

-- Debug log (/sgb debug): how every Database buff resolved on this client.
function SM.DebugDump(book)
    for _, b in ipairs(DB.buffs) do
        local parts = {}
        for _, id in ipairs(b.single) do
            parts[#parts + 1] = id .. (IsKnown(id) and "+" or "-") .. "=" .. tostring(DB.SpellName(id) or "nil")
        end
        local inBook = {}
        for _, r in ipairs((b.singleName and book[b.singleName]) or {}) do
            inBook[#inBook + 1] = r.id .. "/" .. tostring(r.sub)
        end
        local k = b.known
        ns.Log(string.format("[spell] %s name=%s known=%s book={%s} ids={%s}", b.key, tostring(b.singleName),
            k and tostring(k.singleId) or "no", table.concat(inBook, ","), table.concat(parts, " ")))
    end
end

ns.On("LOGIN", function()
    SM.Refresh()
    ns.Fire("SPELLS_UPDATED")
end)

ns.RegisterEvent("SPELLS_CHANGED", function()
    ns.Debounce("SpellManager.Refresh", 1, function()
        SM.Refresh()
        ns.Fire("SPELLS_UPDATED")
    end)
end)
