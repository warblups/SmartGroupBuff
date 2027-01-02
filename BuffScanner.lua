-- SmartGroupBuff - BuffScanner
-- Reads the helpful auras of group units and keeps, per unit, the tracked
-- buffs found (any rank, single or group variant) with their expiration.
--
-- Event driven: a unit is rescanned only when UNIT_AURA concerns a tracked
-- buff (or cannot be read), and once per roster change. A single timer fires
-- when the next buff crosses the refresh threshold, so the window can pop up
-- without any polling. Fires "BUFF_STATES_CHANGED" (coalesced).
--
-- Buff states: "present", "expiring" (below the threshold), "missing",
-- "unknown" (auras hidden by the secret-value system, e.g. in combat).

local _, ns = ...
local IsSecret, CanReadTable, Val = ns.IsSecret, ns.CanReadTable, ns.Val
local DB, SM, GM = ns.Database, ns.SpellManager, ns.GroupManager

local BS = {}
ns.BuffScanner = BS
BS.units = {}   -- unit -> { auras = { buffKey -> info }, instances = { id -> true }, secret = bool }
BS.byUnit = {}  -- unit -> member
local playerUnit = "player" -- the player's own token in the roster (raidN in a raid)
local playerPetUnit = "pet" -- the player's pet token in the roster (raidpetN in a raid)

-- Roster token for an event unit ("player"/"pet" may be raidN/raidpetN).
local function RosterUnit(unit)
    if unit == "player" then return playerUnit end
    if unit == "pet" then return playerPetUnit end
    return unit
end
local INF = math.huge

---------------------------------------------------------------------------
-- Aura reading
---------------------------------------------------------------------------

local function AurasSecret()
    if C_Secrets and type(C_Secrets.ShouldAurasBeSecret) == "function" then
        local ok, s = pcall(C_Secrets.ShouldAurasBeSecret)
        if not ok or IsSecret(s) then return true end
        return s and true or false
    end
    return false
end

local function IndexSecret(unit, i)
    if C_Secrets and type(C_Secrets.ShouldUnitAuraIndexBeSecret) == "function" then
        local ok, s = pcall(C_Secrets.ShouldUnitAuraIndexBeSecret, unit, i, "HELPFUL")
        if not ok or IsSecret(s) then return true end
        return s and true or false
    end
    return false
end

local function Getter()
    if C_UnitAuras and type(C_UnitAuras.GetBuffDataByIndex) == "function" then
        return C_UnitAuras.GetBuffDataByIndex
    end
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
        return function(unit, i) return C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL") end
    end
end

-- Seconds left; INF for permanent or unknown duration.
local function Remaining(info)
    local exp = info.expiration
    if not exp or exp == 0 then return INF end
    return exp - GetTime()
end
BS.Remaining = Remaining

function BS.ScanUnit(unit)
    local res = { auras = {}, instances = {}, mine = {} }
    BS.units[unit] = res
    if AurasSecret() then res.secret = true; return res end
    local get = Getter()
    if not get then res.secret = true; return res end

    for i = 1, 40 do
        if not IndexSecret(unit, i) then
            local ok, a = pcall(get, unit, i)
            if not ok then break end
            if not IsSecret(a) then
                if a == nil then break end
                local b = DB.MatchAura(a)
                if b then
                    local exp, dur, inst = Val(a.expirationTime), Val(a.duration), Val(a.auraInstanceID)
                    if inst ~= nil then res.instances[inst] = true end
                    local info = {
                        expiration = type(exp) == "number" and exp or nil,
                        duration = type(dur) == "number" and dur or nil,
                        spellId = Val(a.spellId),
                    }
                    local prev = res.auras[b.key]
                    if not prev or Remaining(info) > Remaining(prev) then res.auras[b.key] = info end
                    -- Cast by the player? (exclusive families: which blessing is "mine")
                    if Val(a.isFromPlayerOrPlayerPet) == true or Val(a.sourceUnit) == "player" then
                        res.mine[b.key] = true
                    end
                end
            end
        end
    end
    return res
end

-- Does this UNIT_AURA payload concern a tracked buff? (avoids useless rescans)
local function NeedsRescan(unit, info)
    local cur = BS.units[unit]
    if not cur or cur.secret or not CanReadTable(info) then return true end
    local full = info.isFullUpdate
    if IsSecret(full) or full == true then return true end
    local added = info.addedAuras
    if IsSecret(added) then return true end
    if added ~= nil then
        if not CanReadTable(added) then return true end
        for i = 1, #added do
            local b, unreadable = DB.MatchAura(added[i])
            if b or unreadable then return true end
        end
    end
    for _, field in ipairs({ "updatedAuraInstanceIDs", "removedAuraInstanceIDs" }) do
        local list = info[field]
        if IsSecret(list) then return true end
        if list ~= nil then
            if not CanReadTable(list) then return true end
            for i = 1, #list do
                local id = Val(list[i])
                if id == nil or cur.instances[id] then return true end
            end
        end
    end
    return false
end

---------------------------------------------------------------------------
-- States
---------------------------------------------------------------------------

-- Refresh threshold for one aura: the configured value, but never more than
-- a third of the buff's duration (5-minute blessings would otherwise always
-- be "expiring").
function BS.Threshold(info)
    local t = (ns.db and ns.db.threshold) or 300
    if info and info.duration and info.duration > 0 then t = math.min(t, info.duration / 3) end
    return t
end

local function Call(fn, unit)
    if type(fn) ~= "function" then return nil end
    local ok, r = pcall(fn, unit)
    if not ok then return nil end
    return Val(r)
end

-- state, remaining seconds (nil when not present)
-- Resurrection: "missing" while the member is dead, "present" once alive or
-- while someone is already resurrecting them.
function BS.GetState(m, b)
    if b.rez then
        if Call(UnitIsDeadOrGhost, m.unit) ~= true then return "present" end
        if Call(UnitHasIncomingResurrection, m.unit) == true then return "present" end
        return "missing"
    end
    local u = BS.units[m.unit]
    if not u then return "unknown" end
    local info = u.auras[b.key]
    if info then
        local rem = Remaining(info)
        if rem ~= INF and rem <= BS.Threshold(info) then return "expiring", rem end
        return "present", rem
    end
    if u.secret then return "unknown" end
    return "missing"
end

-- "ok", "dead", "offline" or "gone"
function BS.MemberStatus(m)
    if Call(UnitExists, m.unit) ~= true then return "gone" end
    -- A pet's connection is its owner's.
    if Call(UnitIsConnected, m.isPet and m.owner and m.owner.unit or m.unit) == false then return "offline" end
    if Call(UnitIsDeadOrGhost, m.unit) == true then return "dead" end
    return "ok"
end

-- UnitInRange returns secret values on Forever: use the spell range instead.
function BS.InRange(m)
    if m.isPlayer then return true end
    local spell = SM.rangeSpell
    -- A buff spell is not valid on a dead unit: use the resurrection spell.
    if SM.rezSpell and Call(UnitIsDeadOrGhost, m.unit) == true then spell = SM.rezSpell end
    if spell and C_Spell and type(C_Spell.IsSpellInRange) == "function" then
        local ok, r = pcall(C_Spell.IsSpellInRange, spell, m.unit)
        if ok then
            r = Val(r)
            if r ~= nil then return r == true or r == 1 end
        end
    end
    -- CheckInteractDistance is protected in combat on friendly units (hotfix
    -- 2023-11-16): calling it then is an ADDON_ACTION_BLOCKED. Unknown = in range.
    if type(CheckInteractDistance) == "function" and not (InCombatLockdown and InCombatLockdown()) then
        local ok, r = pcall(CheckInteractDistance, m.unit, 4)
        if ok then
            r = Val(r)
            if r ~= nil then return r and true or false end
        end
    end
    return true
end

-- Party-wide buffs (Battle Shout) only reach the caster's own subgroup.
local function SameSubgroup(m)
    if m.isPlayer or not m.subgroup then return true end
    local me = BS.byUnit[playerUnit]
    return not (me and me.subgroup) or me.subgroup == m.subgroup
end

-- All buffs to show for a member, in priority order (known by the player,
-- enabled, useful for the member's class), and their role:
--   "main" the buff counts: progress, "next buff", popup
--   "alt"  exclusive family (paladin blessings, amplify/dampen): another
--          member of the family is the one that counts; clicking an alt
--          replaces the player's current one.
-- In an exclusive family the main one is the player's own active buff if
-- any, else the first one (priority order) the member has from nobody; if
-- the member already has all of them from other casters, none is main.
-- Paladin blessings: a blessing the member already has from another paladin
-- is not offered (db.blessingHideTaken); the main one is the class's
-- preferred blessing (Config.PreferredBlessing) when free; the others are
-- listed only with db.blessingAlts.
-- Resurrection spells replace the buffs of a dead member (other than the
-- player and pets) when the option is on and one is known and enabled.
function BS.BuffRoles(m)
    local list, roles, families = {}, {}, {}
    local Config = ns.Config
    local rezTarget = ns.db and ns.db.showRez ~= false and not m.isPlayer and not m.isPet
        and BS.MemberStatus(m) == "dead"
    local candidates, hasRez = {}, false
    for _, b in ipairs(Config.OrderedKnown()) do
        if Config.IsEnabled(b) and Config.AppliesTo(b, m.classFile)
            and (not b.party or SameSubgroup(m)) and (not b.self or m.isPlayer)
            and (not b.rez or rezTarget) then
            candidates[#candidates + 1] = b
            if b.rez then hasRez = true end
        end
    end
    for _, b in ipairs(candidates) do
        if b.rez or not hasRez then
            list[#list + 1] = b
            if b.exclusive then
                local f = families[b.exclusive]
                if not f then f = {}; families[b.exclusive] = f end
                f[#f + 1] = b
            else
                roles[b] = "main"
            end
        end
    end
    local u = BS.units[m.unit]
    local db = ns.db or {}
    local drop = {}
    for fam, f in pairs(families) do
        local bless = fam == "BLESSING"
        local function Free(b) return not u or u.secret or not u.auras[b.key] or u.mine[b.key] end
        if bless and db.blessingHideTaken ~= false then
            local kept = {}
            for _, b in ipairs(f) do
                if Free(b) then kept[#kept + 1] = b else drop[b] = true end
            end
            f = kept
        end
        -- Coordination: blessings assigned to another paladin for this
        -- class are theirs to give (unless ours is already on the member).
        local Coord = bless and ns.Coord
        local coord = Coord and Coord.Active()
        if coord then
            local kept = {}
            for _, b in ipairs(f) do
                if Coord.Other(m.classFile, b.key) and not (u and u.mine[b.key]) then
                    drop[b] = true
                else
                    kept[#kept + 1] = b
                end
            end
            f = kept
        end
        local main
        if u then
            for _, b in ipairs(f) do
                if u.mine[b.key] then main = b; break end
            end
        end
        if not main then
            local free = {}
            for _, b in ipairs(f) do
                if not u or u.secret or not u.auras[b.key] then free[#free + 1] = b end
            end
            if coord then
                -- Our assigned blessing; if someone else already put it
                -- on, our usual preference among what is left.
                local want = Coord.Mine(m.classFile)
                for _, b in ipairs(free) do if b.key == want then main = b end end
                if not main and want then main = Config.PreferredBlessing(m.classFile, free) end
            elseif bless then
                main = Config.PreferredBlessing(m.classFile, free)
            else
                main = free[1]
            end
        end
        for _, b in ipairs(f) do
            roles[b] = (b == main) and "main" or "alt"
            if bless and b ~= main and db.blessingAlts == false then drop[b] = true end
        end
    end
    if next(drop) then
        local kept = {}
        for _, b in ipairs(list) do
            if drop[b] then roles[b] = nil else kept[#kept + 1] = b end
        end
        list = kept
    end
    return list, roles
end

-- Buffs of other classes, read only (db.showOthers): the raid-wide buffs
-- (those with a group variant, blessings excepted) that the player can not
-- cast but another member's class can. Never counted for the progress, the
-- popup or "next buff". List for the current roster, in Database order.
function BS.WatchList(members)
    if not ns.db or ns.db.showOthers == false then return {} end
    local classes = {}
    for _, m in ipairs(members or GM.members) do
        local c = Val(m.classFile)
        if c and not m.isPlayer and not m.isPet then classes[c] = true end
    end
    local out = {}
    for _, b in ipairs(DB.buffs) do
        if b.group and not b.exclusive and not b.known and classes[b.caster] then out[#out + 1] = b end
    end
    return out
end

-- Watched buffs shown for a member (from BS.WatchList).
function BS.WatchedFor(m, watch)
    local out = {}
    if m.isPet then return out end
    for _, b in ipairs(watch) do
        if ns.Config.AppliesTo(b, m.classFile) then out[#out + 1] = b end
    end
    return out
end

-- Buffs that count for a member (role "main"), in priority order.
function BS.BuffsFor(m)
    local list, roles = BS.BuffRoles(m)
    local out = {}
    for _, b in ipairs(list) do
        if roles[b] == "main" then out[#out + 1] = b end
    end
    return out
end

-- The player's own active buff of b's exclusive family on m (other than b).
function BS.MyActiveInFamily(m, b)
    local u = BS.units[m.unit]
    if not (u and b.exclusive) then return nil end
    for _, x in ipairs(ns.Config.OrderedKnown()) do
        if x ~= b and x.exclusive == b.exclusive and u.mine[x.key] then return x end
    end
end

local function NeedsAction(state) return state == "missing" or state == "expiring" end
BS.NeedsAction = NeedsAction

-- Can the player act on (m, b) now? Living members; dead ones for resurrection.
function BS.Usable(m, b)
    local st = BS.MemberStatus(m)
    return st == "ok" or (b.rez and st == "dead") or false
end

-- Does anyone usable in the group need this buff? (group variant clicks)
function BS.AnyoneNeeds(b, members)
    for _, m in ipairs(members or GM.members) do
        if BS.MemberStatus(m) == "ok" then
            for _, mb in ipairs(BS.BuffsFor(m)) do
                if mb == b and NeedsAction(BS.GetState(m, b)) then return true end
            end
        end
    end
    return false
end

-- done, total (member x buff pairs, usable members only)
function BS.Progress(members)
    local done, total = 0, 0
    for _, m in ipairs(members) do
        for _, b in ipairs(BS.BuffsFor(m)) do
            if BS.Usable(m, b) then
                total = total + 1
                if BS.GetState(m, b) == "present" then done = done + 1 end
            end
        end
    end
    return done, total
end

-- First (member, buff) needing action, starting from the member whose key is
-- startKey; resurrections first, then members in range are preferred.
function BS.FindNext(members, startKey)
    local n = #members
    if n == 0 then return nil end
    local start = 1
    if startKey then
        for i, m in ipairs(members) do
            if m.key == startKey then start = i; break end
        end
    end
    -- Passes: rez in range, rez anywhere, buffs in range, buffs anywhere.
    for pass = 1, 4 do
        local rezOnly, rangeOnly = pass <= 2, pass % 2 == 1
        for k = 0, n - 1 do
            local m = members[(start - 1 + k) % n + 1]
            if not rangeOnly or BS.InRange(m) then
                for _, b in ipairs(BS.BuffsFor(m)) do
                    if (b.rez or not rezOnly) and BS.Usable(m, b) then
                        local st = BS.GetState(m, b)
                        if NeedsAction(st) then return m, b, st end
                    end
                end
            end
        end
    end
end

-- Members (pets excluded) that a group cast of b on m would reach, that are
-- usable, in range and need b (b counts for them): the count, used to pick
-- the group variant for the "next buff" action.
function BS.GroupCount(m, b, members)
    local scope = DB.GroupScope(b)
    local n = 0
    for _, x in ipairs(members or GM.members) do
        local reached
        if scope == "class" then
            reached = not x.isPet and Val(x.classFile) ~= nil and Val(x.classFile) == Val(m.classFile)
        else
            reached = not x.isPet and (x.subgroup or 0) == (m.subgroup or 0)
        end
        if reached and BS.MemberStatus(x) == "ok" and BS.InRange(x) then
            for _, xb in ipairs(BS.BuffsFor(x)) do
                if xb == b and NeedsAction(BS.GetState(x, b)) then n = n + 1; break end
            end
        end
    end
    return n
end

---------------------------------------------------------------------------
-- Change notification and threshold timer
---------------------------------------------------------------------------

local deadlineGen = 0

-- Schedule one timer at the moment the next tracked buff crosses its threshold.
function BS.ScheduleDeadline()
    deadlineGen = deadlineGen + 1
    local gen, best = deadlineGen, nil
    for _, u in pairs(BS.units) do
        for _, info in pairs(u.auras) do
            local rem = Remaining(info)
            if rem ~= INF then
                local t = rem - BS.Threshold(info)
                if t > 0 and (not best or t < best) then best = t end
            end
        end
    end
    if best and C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(best + 0.25, function()
            if gen ~= deadlineGen then return end -- superseded by a newer schedule
            ns.Fire("BUFF_STATES_CHANGED")
            BS.ScheduleDeadline()
        end)
    end
end

function BS.Changed()
    ns.Debounce("BuffScanner.Changed", 0.1, function()
        BS.ScheduleDeadline()
        ns.Fire("BUFF_STATES_CHANGED")
    end)
end

function BS.ScanAll()
    for unit in pairs(BS.byUnit) do BS.ScanUnit(unit) end
    BS.Changed()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

ns.On("ROSTER_CHANGED", function(members)
    for k in pairs(BS.byUnit) do BS.byUnit[k] = nil end
    for k in pairs(BS.units) do BS.units[k] = nil end
    playerUnit, playerPetUnit = "player", "pet"
    for _, m in ipairs(members) do
        BS.byUnit[m.unit] = m
        if m.isPlayer then playerUnit = m.unit end
        if m.isPet and m.owner and m.owner.isPlayer then playerPetUnit = m.unit end
    end
    BS.ScanAll()
end)

ns.On("SPELLS_UPDATED", BS.ScanAll)

ns.RegisterEvent("UNIT_AURA", function(_, unit, info)
    if IsSecret(unit) or type(unit) ~= "string" then return end
    unit = RosterUnit(unit)
    if not BS.byUnit[unit] then return end
    if NeedsRescan(unit, info) then
        BS.ScanUnit(unit)
        BS.Changed()
    end
end)

-- Auras may have been hidden during combat: read everything again.
ns.RegisterEvent("PLAYER_REGEN_ENABLED", BS.ScanAll)

-- Death / resurrection: a dead member is skipped, so coming back to life
-- must trigger a new evaluation (no aura event when nothing changes then).
ns.RegisterEvent("PLAYER_ALIVE", BS.ScanAll)
ns.RegisterEvent("PLAYER_UNGHOST", BS.ScanAll)

-- Other members: UNIT_HEALTH, filtered to an actual dead <-> alive change
-- (cheap check, the event fires often in combat).
local deadState = {}
ns.RegisterEvent("UNIT_HEALTH", function(_, unit)
    if IsSecret(unit) or type(unit) ~= "string" then return end
    unit = RosterUnit(unit)
    if not BS.byUnit[unit] then return end
    local dead = Call(UnitIsDeadOrGhost, unit)
    if dead == nil then return end
    if deadState[unit] ~= nil and deadState[unit] ~= dead then
        ns.Log("[aura] " .. unit .. (dead and " died" or " alive again"))
        BS.ScanUnit(unit)
        BS.Changed()
    end
    deadState[unit] = dead
end)

-- Someone started or stopped resurrecting a member: the rez icon changes.
ns.RegisterEvent("INCOMING_RESURRECT_CHANGED", function(_, unit)
    if IsSecret(unit) or type(unit) ~= "string" then return end
    if BS.byUnit[RosterUnit(unit)] then BS.Changed() end
end)
