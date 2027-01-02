-- SmartGroupBuff - Blessing coordination between paladins
-- Paladins of the group who use SmartGroupBuff exchange, through hidden
-- addon messages, the blessings they know and their preferred blessing per
-- class. Every client then computes the same split, so that two paladins
-- never give the same blessing to the same class:
--   * paladins with the fewest blessings choose first (a low-level paladin
--     who only knows Might gets it where it is useful), ties by GUID;
--   * each takes, for each class present in the group, the first blessing of
--     its own order (its preference for the class, then the blessings that
--     suit the class) that nobody took yet; "NONE" = no blessing for it.
-- BuffScanner then hides from a paladin the blessings assigned to the
-- others, and makes its own assignment the blessing that counts.
--
-- Messages (prefix "SGB1", PARTY/RAID/INSTANCE_CHAT):
--   B1;H|U;<guid>;<KEY,KEY>;<CLASS=KEY,...>   H = hello (asks for replies)
--   B1;H|U;<guid>;OFF                          coordination turned off

local _, ns = ...
local L = ns.L
local Val = ns.Val
local GM = ns.GroupManager

local Coord = {}
ns.Coord = Coord

local PREFIX = "SGB1"
local peers = {}      -- guid -> { known = { KEY = true }, nknown, prefs = { CLASS = KEY } }
local assign = {}     -- guid -> { CLASS = KEY } (me included)
local owner = {}      -- CLASS -> { KEY = guid }
local active = false  -- at least one other coordinated paladin in the group
local greeted = {}    -- guid -> true: chat notice already shown this session
local lastSent, lastSig
local registered = false

local function MyGuid() return Val(UnitGUID and UnitGUID("player")) end
local function IsPaladin()
    local _, c = UnitClass("player")
    return Val(c) == "PALADIN"
end
local function Enabled() return ns.db and ns.db.blessingCoord ~= false end

local function Split(s, sep)
    local out, start = {}, 1
    while true do
        local i = string.find(s, sep, start, true)
        if not i then out[#out + 1] = s:sub(start); return out end
        out[#out + 1] = s:sub(start, i - 1)
        start = i + 1
    end
end

local function Blessings()
    local out = {}
    for _, b in ipairs(ns.Database.buffs) do
        if b.exclusive == "BLESSING" and not b.self then out[#out + 1] = b end
    end
    return out
end

local function Channel()
    if type(IsInGroup) ~= "function" then return nil end
    if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if type(IsInRaid) == "function" and IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
    return nil
end

-- What this client announces: known (and enabled) blessings + preferences.
local function MyPayload(kind)
    local guid = MyGuid()
    if not guid then return nil end
    if not Enabled() then return "B1;" .. kind .. ";" .. guid .. ";OFF" end
    local known = {}
    for _, b in ipairs(ns.SpellManager.known) do
        if b.exclusive == "BLESSING" and not b.self and ns.Config.IsEnabled(b) then known[#known + 1] = b.key end
    end
    local prefs = {}
    for class, key in pairs(ns.db.blessingFor or {}) do
        if type(class) == "string" and type(key) == "string" then prefs[#prefs + 1] = class .. "=" .. key end
    end
    table.sort(prefs)
    return "B1;" .. kind .. ";" .. guid .. ";" .. table.concat(known, ",") .. ";" .. table.concat(prefs, ",")
end

-- Parse a payload: kind, guid, entry (nil when the sender is off).
local function Parse(text)
    local f = Split(text, ";")
    if f[1] ~= "B1" or (f[2] ~= "H" and f[2] ~= "U") or not f[3] or f[3] == "" then return nil end
    if f[4] == "OFF" then return f[2], f[3], nil end
    local e = { known = {}, nknown = 0, prefs = {} }
    for _, k in ipairs(Split(f[4] or "", ",")) do
        if k ~= "" and ns.Database.byKey[k] then e.known[k] = true; e.nknown = e.nknown + 1 end
    end
    for _, kv in ipairs(Split(f[5] or "", ",")) do
        local c, k = kv:match("^(%u+)=(%u+)$")
        if c then e.prefs[c] = k end
    end
    return f[2], f[3], e
end

-- Blessing order of one paladin for a class.
local function Order(e, class)
    local want = e.prefs[class]
    if want == "NONE" then return {} end
    local out, seen = {}, {}
    if want and e.known[want] then out[1] = want; seen[want] = true end
    for _, b in ipairs(Blessings()) do
        if e.known[b.key] and not seen[b.key] and ns.Database.SuitsClass(b, class) then
            out[#out + 1] = b.key
            seen[b.key] = true
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Split computation
---------------------------------------------------------------------------

local function Signature()
    local parts = {}
    for class, t in pairs(owner) do
        for key, guid in pairs(t) do parts[#parts + 1] = class .. key .. guid end
    end
    table.sort(parts)
    return (active and "1" or "0") .. table.concat(parts, "|")
end

function Coord.Recompute()
    local before = Signature()
    for k in pairs(assign) do assign[k] = nil end
    for k in pairs(owner) do owner[k] = nil end
    active = false
    local me = MyGuid()
    local inGroup, classes = {}, {}
    for _, m in ipairs(GM.members) do
        local g = Val(m.guid)
        if g then inGroup[g] = m end
        local c = Val(m.classFile)
        if c and not m.isPet then classes[c] = true end
    end
    for g in pairs(peers) do
        if not inGroup[g] then peers[g] = nil end
    end
    if Enabled() and IsPaladin() and me and next(peers) then
        local _, _, mine = Parse(MyPayload("U") or "")
        if mine then
            local pals = { { guid = me, e = mine } }
            for g, e in pairs(peers) do pals[#pals + 1] = { guid = g, e = e } end
            table.sort(pals, function(a, b)
                if a.e.nknown ~= b.e.nknown then return a.e.nknown < b.e.nknown end
                return a.guid < b.guid
            end)
            local list = {}
            for c in pairs(classes) do list[#list + 1] = c end
            table.sort(list)
            for _, class in ipairs(list) do
                owner[class] = {}
                for _, p in ipairs(pals) do
                    for _, key in ipairs(Order(p.e, class)) do
                        if not owner[class][key] then
                            owner[class][key] = p.guid
                            assign[p.guid] = assign[p.guid] or {}
                            assign[p.guid][class] = key
                            break
                        end
                    end
                end
            end
            active = true
        end
    end
    if Signature() ~= before then
        ns.Log("[coord] " .. Signature())
        ns.Fire("BUFF_STATES_CHANGED")
        if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    end
end

-- True while coordinating with at least one other paladin.
function Coord.Active() return active end

-- Blessing key assigned to the player for a class, or nil.
function Coord.Mine(classFile)
    local me = MyGuid()
    classFile = Val(classFile)
    return active and me and classFile and assign[me] and assign[me][classFile] or nil
end

-- GUID of the other paladin assigned this blessing for the class, or nil.
function Coord.Other(classFile, key)
    classFile = Val(classFile)
    local g = active and classFile and owner[classFile] and owner[classFile][key]
    if g and g ~= MyGuid() then return g end
    return nil
end

local function NameOf(guid)
    if guid == MyGuid() then return L["You"] end
    for _, m in ipairs(GM.members) do
        if Val(m.guid) == guid then return Val(m.name) or m.unit end
    end
    return "?"
end
Coord.NameOf = NameOf

local function BlessingName(key)
    local b = ns.Database.byKey[key]
    return b and (b.known and b.known.singleName or b.singleName) or key
end

-- Multi-line status for the options page.
function Coord.StatusText()
    if not IsPaladin() then return "|cff808080" .. L["For paladins only."] .. "|r" end
    if not Enabled() then return "|cff808080" .. L["Coordination off."] .. "|r" end
    if not active then return "|cff808080" .. L["No other paladin using SmartGroupBuff in the group."] .. "|r" end
    local lines = {}
    local guids = {}
    for g in pairs(assign) do guids[#guids + 1] = g end
    for g in pairs(peers) do if not assign[g] then guids[#guids + 1] = g end end
    table.sort(guids, function(a, b)
        if a == MyGuid() then return true elseif b == MyGuid() then return false end
        return a < b
    end)
    for _, g in ipairs(guids) do
        local byKey, keys = {}, {}
        for class, key in pairs(assign[g] or {}) do
            if not byKey[key] then byKey[key] = {}; keys[#keys + 1] = key end
            local cn = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
            table.insert(byKey[key], cn)
        end
        table.sort(keys)
        local parts = {}
        for _, key in ipairs(keys) do
            table.sort(byKey[key])
            parts[#parts + 1] = BlessingName(key) .. " |cffaaaaaa(" .. table.concat(byKey[key], ", ") .. ")|r"
        end
        lines[#lines + 1] = "|cfff58cba" .. NameOf(g) .. "|r : "
            .. (#parts > 0 and table.concat(parts, " ; ") or ("|cff808080" .. L["nothing"] .. "|r"))
    end
    return table.concat(lines, "\n")
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------

local function Register()
    if registered then return end
    local fn = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    if type(fn) == "function" and pcall(fn, PREFIX) then registered = true end
end

-- Send our state. kind "H" asks the others to answer; force sends even when
-- nothing changed since the last message.
local function Send(kind, force)
    if not IsPaladin() then return end
    local channel = Channel()
    if not channel then return end
    if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function" then
        local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
        if ok and Val(locked) then return end
    end
    local payload = MyPayload(kind)
    if not payload then return end
    local sig = payload:gsub("^B1;%u;", "")
    if not force and sig == lastSig then return end
    -- Nothing announced yet: the hello (login, group join) comes first.
    if not force and lastSig == nil then return end
    local fn = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
    if type(fn) ~= "function" then return end
    Register()
    if pcall(fn, PREFIX, payload, channel) then
        lastSig, lastSent = sig, GetTime()
        ns.Log("[coord] sent " .. payload .. " (" .. channel .. ")")
    end
end

function Coord.Hello() ns.Debounce("Coord.Hello", 3, function() Send("H", true) end) end
local function Reply() ns.Debounce("Coord.Reply", 2, function() Send("U", true) end) end

-- Settings, spells or roster may have changed: announce if our state moved.
function Coord.Check()
    ns.Debounce("Coord.Check", 2, function()
        Send("U", false)
        Coord.Recompute()
    end)
end

ns.RegisterEvent("CHAT_MSG_ADDON", function(_, prefix, text, channel)
    prefix, text, channel = Val(prefix), Val(text), Val(channel)
    if prefix ~= PREFIX or type(text) ~= "string" or channel == "WHISPER" then return end
    local kind, guid, e = Parse(text)
    if not kind or guid == MyGuid() then return end
    local isNew = peers[guid] == nil
    peers[guid] = e
    if e and isNew and not greeted[guid] and IsPaladin() and Enabled() then
        greeted[guid] = true
        ns.Debounce("Coord.Greet", 1, function()
            if ns.db.notifyChat ~= false and peers[guid] then
                ns.Out(string.format(L["Blessings coordinated with %s."], NameOf(guid)))
            end
        end)
    end
    if (kind == "H" or (isNew and e)) and IsPaladin() and Enabled() then Reply() end
    Coord.Recompute()
end)

ns.On("READY", function() Register() end)
ns.On("LOGIN", function() if GM.inGroup then Coord.Hello() end end)
ns.On("GROUP_JOINED", function() Coord.Hello() end)
ns.On("MEMBERS_ADDED", function() Coord.Hello() end)
ns.On("GROUP_LEFT", function()
    for k in pairs(peers) do peers[k] = nil end
    lastSig = nil
    Coord.Recompute()
end)
ns.On("ROSTER_CHANGED", function() Coord.Recompute() end)
ns.On("SPELLS_UPDATED", function() Coord.Check() end)
ns.On("BUFF_STATES_CHANGED", function() if IsPaladin() and GM.inGroup then Coord.Check() end end)
