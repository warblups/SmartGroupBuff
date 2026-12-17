-- SmartGroupBuff - GroupManager
-- Tracks group members (player/party/raid units) and fires internal callbacks:
--   "GROUP_JOINED"    ()                 player went from solo to grouped
--   "GROUP_LEFT"      ()                 player is solo again
--   "MEMBERS_ADDED"   (list of members)  new members since last roster
--   "ROSTER_CHANGED"  (members)          any roster rebuild

local _, ns = ...

local GM = {}
ns.GroupManager = GM

GM.members = {}   -- array of member tables, in unit order
GM.inGroup = false
local knownKeys = {} -- key -> true for members seen in the previous roster

local function InGroup()
    return type(IsInGroup) == "function" and IsInGroup() or false
end

local function InRaid()
    return type(IsInRaid) == "function" and IsInRaid() or false
end

-- Unit tokens for the current group. In a raid, raidN already includes the player.
function GM.BuildUnitList()
    local units = {}
    if InRaid() then
        local n = (type(GetNumGroupMembers) == "function" and GetNumGroupMembers()) or 0
        for i = 1, n do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        if InGroup() then
            local n
            if type(GetNumSubgroupMembers) == "function" then
                n = GetNumSubgroupMembers()
            else
                n = ((type(GetNumGroupMembers) == "function" and GetNumGroupMembers()) or 1) - 1
            end
            for i = 1, n do units[#units + 1] = "party" .. i end
        end
    end
    return units
end

-- Read one unit. Every value may be secret on this client: keep raw values,
-- never compare them unless ns.IsSecret() is false.
function GM.ReadMember(unit)
    if not UnitExists(unit) then return nil end
    local m = { unit = unit }
    m.name, m.realm = UnitName(unit)
    m.className, m.classFile = UnitClass(unit)
    m.guid = type(UnitGUID) == "function" and UnitGUID(unit) or nil
    local guid, playerGuid = ns.Val(m.guid), ns.Val(UnitGUID("player"))
    m.isPlayer = unit == "player" or (guid ~= nil and guid == playerGuid)
    m.connected = type(UnitIsConnected) == "function" and UnitIsConnected(unit)
    m.dead = type(UnitIsDeadOrGhost) == "function" and UnitIsDeadOrGhost(unit)
    m.visible = type(UnitIsVisible) == "function" and UnitIsVisible(unit)
    -- Stable key: GUID when readable, else name, else unit token.
    local name = ns.Val(m.name)
    if guid then
        m.key = guid
    elseif name then
        m.key = "name:" .. name
    else
        m.key = "unit:" .. unit
    end
    return m
end

function GM.Describe(m)
    return string.format("%s = %s [%s] guid=%s co=%s mort=%s visible=%s",
        m.unit, ns.Str(m.name), ns.Str(m.classFile), ns.Str(m.guid),
        ns.Str(m.connected), ns.Str(m.dead), ns.Str(m.visible))
end

function GM.Rebuild()
    local wasInGroup = GM.inGroup
    GM.inGroup = InGroup()

    local members, added, newKeys = {}, {}, {}
    for _, unit in ipairs(GM.BuildUnitList()) do
        local m = GM.ReadMember(unit)
        if m and InRaid() and type(GetRaidRosterInfo) == "function" then
            local idx = tonumber(unit:match("^raid(%d+)$"))
            local ok, _, _, subgroup = pcall(GetRaidRosterInfo, idx)
            m.subgroup = ok and ns.Val(subgroup) or nil
        end
        if m then
            members[#members + 1] = m
            newKeys[m.key] = true
            if not knownKeys[m.key] then added[#added + 1] = m end
        end
    end
    GM.members = members
    knownKeys = newKeys

    if GM.inGroup and not wasInGroup then
        ns.Fire("GROUP_JOINED", members)
    elseif wasInGroup and not GM.inGroup then
        ns.Fire("GROUP_LEFT")
    elseif GM.inGroup and #added > 0 then
        ns.Fire("MEMBERS_ADDED", added)
    end
    ns.Fire("ROSTER_CHANGED", members)
end

-- Roster events can fire in bursts: rebuild once, shortly after.
local function RequestRebuild()
    ns.Debounce("GroupManager.Rebuild", 0.5, GM.Rebuild)
end
GM.RequestRebuild = RequestRebuild

ns.RegisterEvent("GROUP_ROSTER_UPDATE", RequestRebuild)
ns.RegisterEvent("GROUP_JOINED", RequestRebuild)
ns.RegisterEvent("GROUP_LEFT", RequestRebuild)
ns.RegisterEvent("PLAYER_ENTERING_WORLD", RequestRebuild)
ns.RegisterEvent("UNIT_CONNECTION", RequestRebuild)
