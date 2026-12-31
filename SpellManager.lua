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
SM.rezSpell = nil    -- a known resurrection spell name (range to dead members)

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
    SM.rangeSpell, SM.rezSpell = nil, nil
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
            if b.rez then
                SM.rezSpell = SM.rezSpell or k.singleName
            else
                SM.rangeSpell = SM.rangeSpell or k.singleName
            end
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

---------------------------------------------------------------------------
-- Reagents (Wild Thornroot, Sacred Candle, Arcane Powder, Symbol of Kings...)
---------------------------------------------------------------------------

local function ItemCount(id)
    local f = (C_Item and C_Item.GetItemCount) or GetItemCount
    if type(f) ~= "function" then return nil end
    local ok, n = pcall(f, id)
    n = ok and Val(n) or nil
    return type(n) == "number" and n or nil
end

local function ItemName(id)
    local f = (C_Item and C_Item.GetItemNameByID) or GetItemInfo
    if type(f) ~= "function" then return nil end
    local ok, n = pcall(f, id)
    n = ok and Val(n) or nil
    return type(n) == "string" and n or nil
end

-- Reagent of the variant the player would cast: itemId, count, name.
-- nil when the spell needs no reagent (or the count can not be read).
function SM.Reagent(b, group)
    local k = b.known
    if not k then return nil end
    local id = group and k.groupId or k.singleId
    if not id then return nil end
    local item = DB.ReagentFor(b, id, group)
    if not item then return nil end
    local count = ItemCount(item)
    if count == nil then return nil end
    return item, count, ItemName(item) or ("item " .. item)
end

-- Low-stock warning in the chat: once when a reagent of an enabled buff
-- drops to the threshold or below (and again after a restock).
function SM.LowReagent() return (ns.db and ns.db.reagentLow) or 5 end
local warned = {}
function SM.CheckReagents()
    if not (ns.db and ns.Config) or ns.db.reagentWarn == false then return end
    local seen = {}
    for _, b in ipairs(SM.known) do
        if ns.Config.IsEnabled(b) then
            for _, group in ipairs({ false, true }) do
                local item, count, name = SM.Reagent(b, group)
                if item and not seen[item] then
                    seen[item] = true
                    if count <= SM.LowReagent() then
                        if not warned[item] then
                            warned[item] = true
                            ns.Out("|cffffaa00" .. string.format(ns.L["Reagent low: %s x%d"], name, count) .. "|r")
                        end
                    else
                        warned[item] = nil
                    end
                end
            end
        end
    end
end

ns.RegisterEvent("BAG_UPDATE_DELAYED", function()
    ns.Debounce("SpellManager.Reagents", 1, function()
        SM.CheckReagents()
        ns.Fire("REAGENTS_CHANGED")
    end)
end)
ns.On("SPELLS_UPDATED", function() ns.Debounce("SpellManager.ReagentsLogin", 3, SM.CheckReagents) end)
