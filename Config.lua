-- SmartGroupBuff - Config
-- Settings (SavedVariables SmartGroupBuffDB, per character), accessors used
-- by the other modules, /sgb commands and the options window.
--
-- Per-buff settings: db.buffs[key] = { enabled, classes = { CLASS = bool }, rank }
--   enabled  nil = Database default (situational buffs start disabled)
--   classes  overrides of the Database target classes
--   rank     nil = highest, "auto" = by target level, number = fixed rank
-- Priority: db.order = list of buff keys (missing keys keep Database order).
--
-- Profiles (0.9.0): SmartGroupBuffProfiles (account-wide) = { profiles =
-- { [name] = settings } }. A character using a profile (charDB.profile)
-- reads and writes its settings there; ns.db is a proxy that routes the
-- per-character keys (CHAR_KEYS: window position, minimap, debug log) to
-- the character's own table and everything else to the active profile, or
-- to the character's own table when it uses no profile.

local _, ns = ...
local L = ns.L
local Val = ns.Val

local Config = {}
ns.Config = Config

local DEFAULTS = {
    threshold = 300,     -- seconds left under which a buff must be refreshed
    autoPopup = true,    -- show the window when a buff becomes missing/expiring
    autoHide = true,     -- hide it again once everything is buffed
    hidePresent = false, -- show only buffs that need action
    showSolo = false,    -- also track the player when not grouped
    locked = false,      -- window position locked
    scale = 1,
    notifySound = true,  -- sound when the window pops up
    notifyScreen = true, -- on-screen message when the window pops up
    notifyChat = true,   -- cast results in the chat
    trackPets = true,    -- show hunter/warlock pets (after their owner)
    reagentWarn = true,  -- chat warning when a reagent runs low
    quietMounted = true, -- no automatic popup while mounted
    quietTaxi = true,    -- ... on a flight path
    quietResting = false, -- ... in a city / inn
    groupMin = 3,        -- "next buff" uses the group variant from this many players (0 = never)
    reagentLow = 5,      -- reagent warning threshold
    showTimers = true,   -- remaining time on the icons
    showRange = true,    -- red tint when out of range
    showProgress = true, -- progress bar and count in the header
    showNextBar = true,  -- "next buff" button + "next player" at the bottom
    showTooltips = true, -- icon tooltips
    showClassIcons = true, -- class emblem before the names
    pulseNext = true,    -- pulsing halo on the "next buff" button
    explainBlocked = true, -- chat message when a click is cancelled
    loginMessage = true, -- "vX loaded" line at login
    showRez = true,      -- resurrection icon on dead members
    showOthers = true,   -- other classes' raid buffs, read only
    blessingAlts = true, -- also show the other blessings (click = give that one instead)
    blessingHideTaken = true, -- hide a blessing the member already has from another paladin
    blessingCoord = true, -- share blessings with the other paladins using the addon
    blessingFor = {},    -- preferred blessing per class: { CLASS = buff key or "NONE" }, nil = automatic
    minimapButton = true, -- show the minimap button
    minimapAngle = 220,   -- its position around the minimap, in degrees
    width = 240,
    point = nil,         -- { point, relativePoint, x, y }
    buffs = {},
    order = {},
}
ns.DEFAULT_WIDTH = DEFAULTS.width

local CHAR_KEYS = { point = true, width = true, minimapAngle = true, minimapIcon = true,
    log = true, debug = true, profile = true }
local charDB, store

local function FillDefaults(t, charOnly)
    for k, v in pairs(DEFAULTS) do
        if t[k] == nil and (charOnly == nil or (CHAR_KEYS[k] and true or false) == charOnly) then
            t[k] = (type(v) == "table") and {} or v
        end
    end
end

-- Table holding the shared settings: the active profile, else the character's.
local function Shared()
    local p = charDB.profile and store.profiles[charDB.profile]
    return p or charDB
end

local proxy = setmetatable({}, {
    __index = function(_, k)
        if CHAR_KEYS[k] then return charDB[k] end
        return Shared()[k]
    end,
    __newindex = function(_, k, v)
        if CHAR_KEYS[k] then charDB[k] = v else Shared()[k] = v end
    end,
})

local function CopyTable(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = CopyTable(v) end
    return out
end

-- Copy of the shared settings currently in use (no per-character keys).
local function SharedSnapshot()
    local out = {}
    for k, v in pairs(Shared()) do
        if not CHAR_KEYS[k] then out[k] = CopyTable(v) end
    end
    return out
end

function Config.ProfileName() return charDB and charDB.profile or nil end

function Config.ProfileNames()
    local out = {}
    for name in pairs(store and store.profiles or {}) do out[#out + 1] = name end
    table.sort(out)
    return out
end

local function SettingsSwapped() Config.Changed() end

-- Use a profile (nil = this character's own settings). False if unknown.
function Config.UseProfile(name)
    if name ~= nil and not store.profiles[name] then return false end
    charDB.profile = name
    if name then FillDefaults(store.profiles[name], false) end
    SettingsSwapped()
    return true
end

-- New profile from the settings in use, then use it. False if the name is taken.
function Config.CreateProfile(name)
    name = name and name:match("^%s*(.-)%s*$")
    if not name or name == "" or store.profiles[name] then return false end
    store.profiles[name] = SharedSnapshot()
    return Config.UseProfile(name)
end

-- Delete a profile; characters using it go back to their own settings.
function Config.DeleteProfile(name)
    if not (name and store.profiles[name]) then return false end
    store.profiles[name] = nil
    if charDB.profile == name then charDB.profile = nil end
    SettingsSwapped()
    return true
end

-- Copy a profile's settings into this character's own settings.
function Config.CopyProfileToCharacter(name)
    local p = name and store.profiles[name]
    if not p then return false end
    for k, v in pairs(p) do
        if not CHAR_KEYS[k] then charDB[k] = CopyTable(v) end
    end
    charDB.profile = nil
    SettingsSwapped()
    return true
end

ns.On("READY", function()
    SmartGroupBuffDB = SmartGroupBuffDB or {}
    SmartGroupBuffProfiles = SmartGroupBuffProfiles or {}
    store = SmartGroupBuffProfiles
    store.profiles = store.profiles or {}
    charDB = SmartGroupBuffDB
    local db = charDB
    FillDefaults(db)
    -- A profile deleted by another character: back to the own settings.
    if db.profile and not store.profiles[db.profile] then db.profile = nil end
    if db.profile then FillDefaults(store.profiles[db.profile], false) end
    -- 0.2.0 stored disabled buffs in db.disabled.
    if type(db.disabled) == "table" then
        for key, off in pairs(db.disabled) do
            if off then
                db.buffs[key] = db.buffs[key] or {}
                db.buffs[key].enabled = false
            end
        end
        db.disabled = nil
    end
    ns.db = proxy
end)

---------------------------------------------------------------------------
-- Accessors
---------------------------------------------------------------------------

local function BuffSettings(key, create)
    local t = ns.db and ns.db.buffs[key]
    if not t and create then
        t = {}
        ns.db.buffs[key] = t
    end
    return t
end

function Config.IsEnabled(b)
    local s = BuffSettings(b.key)
    if s and s.enabled ~= nil then return s.enabled end
    return b.default ~= false
end

function Config.SetEnabled(b, v) BuffSettings(b.key, true).enabled = v and true or false end

function Config.AppliesTo(b, classFile)
    if b.self then return true end -- player's row only, filtered by BuffScanner
    classFile = Val(classFile)
    if classFile == nil then return true end
    -- Pets: only buffs the client lets you cast on them (Database pet flag).
    if classFile == ns.Database.PET and not b.pet then return false end
    local s = BuffSettings(b.key)
    if s and s.classes and s.classes[classFile] ~= nil then return s.classes[classFile] end
    return ns.Database.AppliesToClass(b, classFile)
end

function Config.SetClass(b, classFile, v)
    local s = BuffSettings(b.key, true)
    s.classes = s.classes or {}
    s.classes[classFile] = v and true or false
end

function Config.RankMode(b)
    local s = BuffSettings(b.key)
    return s and s.rank or nil
end

function Config.SetRankMode(b, mode) BuffSettings(b.key, true).rank = mode end

-- Preferred blessing for a class among the candidates (list in priority
-- order): the one chosen in the Blessings page, else the first that suits the
-- class (Database targets), else the first. "NONE": no blessing counts for
-- the class (all shown as options; one the player gives still counts).
function Config.PreferredBlessing(classFile, candidates)
    classFile = Val(classFile)
    local want = ns.db and classFile and ns.db.blessingFor[classFile]
    if want == "NONE" then return nil end
    if want then
        for _, b in ipairs(candidates) do if b.key == want then return b end end
    end
    for _, b in ipairs(candidates) do
        if ns.Database.SuitsClass(b, classFile) then return b end
    end
    return candidates[1]
end

-- Blessings offered in the Blessings page: the known ones (priority order),
-- or every blessing when the character knows none.
function Config.BlessingChoices()
    local out = {}
    for _, b in ipairs(Config.OrderedKnown()) do
        if b.exclusive == "BLESSING" and not b.self then out[#out + 1] = b end
    end
    if #out == 0 then
        for _, b in ipairs(ns.Database.buffs) do
            if b.exclusive == "BLESSING" and b.singleName then out[#out + 1] = b end
        end
    end
    return out
end

-- Sort a list of buff definitions by the configured priority.
function Config.Ordered(list)
    local pos, base = {}, {}
    for i, k in ipairs(ns.db and ns.db.order or {}) do pos[k] = i end
    for i, b in ipairs(ns.Database.buffs) do base[b.key] = i end
    local out = {}
    for i, b in ipairs(list) do out[i] = b end
    table.sort(out, function(a, c)
        return (pos[a.key] or (1000 + base[a.key])) < (pos[c.key] or (1000 + base[c.key]))
    end)
    return out
end

-- Known buffs in priority order (cached: used for every icon refresh).
local orderedCache
function Config.OrderedKnown()
    if not orderedCache then orderedCache = Config.Ordered(ns.SpellManager.known) end
    return orderedCache
end

function Config.Invalidate() orderedCache = nil end

-- Move a buff up (-1) or down (+1) among the known buffs.
function Config.Move(b, delta)
    local visible = Config.OrderedKnown()
    local vi
    for i, x in ipairs(visible) do if x == b then vi = i end end
    local other = vi and visible[vi + delta]
    if not other then return end
    local full = Config.Ordered(ns.Database.buffs)
    local i1, i2
    for i, x in ipairs(full) do
        if x == b then i1 = i elseif x == other then i2 = i end
    end
    full[i1], full[i2] = full[i2], full[i1]
    ns.db.order = {}
    for i, x in ipairs(full) do ns.db.order[i] = x.key end
    Config.Invalidate()
end

-- Re-evaluate everything after a settings change.
local lastTrackPets
ns.On("READY", function() lastTrackPets = ns.db.trackPets end)
function Config.Changed()
    Config.Invalidate()
    -- Pets on/off changes the roster itself.
    if ns.db and ns.db.trackPets ~= lastTrackPets then
        if ns.GroupManager then ns.GroupManager.RequestRebuild() end
        lastTrackPets = ns.db.trackPets
    end
    if ns.Interface and ns.Interface.ApplySettings then ns.Interface.ApplySettings() end
    if ns.MinimapButton then ns.MinimapButton.Update() end
    if ns.BuffScanner then ns.BuffScanner.ScheduleDeadline() end
    ns.Fire("BUFF_STATES_CHANGED")
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------

local function OnOff(v) return v and "|cff40ff40ON|r" or "|cffff4040OFF|r" end

ns.AddCommand("config", L["- open the options"], function()
    if ns.Options then ns.Options.Toggle() end
end)

ns.AddCommand("threshold", L["<minutes> - the window reappears when a buff drops below this time (default 5)"], function(arg)
    local s = (arg or ""):gsub(",", ".")
    local n = tonumber(s)
    if not n or n < 0 or n > 120 then
        ns.Out(string.format(L["Current threshold: %g min. Usage: /sgb threshold 5"], ns.db.threshold / 60))
        return
    end
    ns.db.threshold = math.floor(n * 60 + 0.5)
    ns.Out(string.format(L["Refresh threshold: %g min (capped at a third of short buffs' duration)."], n))
    Config.Changed()
end, "seuil")

ns.AddCommand("profile", L["[name | -] - profiles: list, use (created from the current settings if new), - = this character's own settings"], function(arg)
    arg = (arg or ""):match("^%s*(.-)%s*$")
    local function Current()
        return Config.ProfileName() or L["this character's own settings"]
    end
    if arg == "" then
        local names = Config.ProfileNames()
        ns.Out(string.format(L["Profile in use: %s. Profiles: %s"], Current(),
            #names > 0 and table.concat(names, ", ") or L["none"]))
        return
    end
    if arg == "-" then
        Config.UseProfile(nil)
    elseif not Config.UseProfile(arg) then
        Config.CreateProfile(arg)
        ns.Out(string.format(L["Profile %s created from the current settings."], arg))
    end
    ns.Out(string.format(L["Profile in use: %s."], Current()))
end, "profil")

for _, t in ipairs({
    { "missing", "hidePresent", L["Only buffs to apply"], "manquants" },
    { "popup", "autoPopup", L["Automatic popup"] },
    { "autohide", "autoHide", L["Automatic hide"] },
    { "solo", "showSolo", L["Solo mode"] },
    { "lock", "locked", L["Position locked"] },
    { "minimap", "minimapButton", L["Minimap button"] },
    { "pets", "trackPets", L["Pets"], "familiers" },
    { "rez", "showRez", L["Resurrection"] },
    { "others", "showOthers", L["Other classes' buffs"], "autres" },
}) do
    local cmd, key, label, frCmd = t[1], t[2], t[3], t[4]
    ns.AddCommand(cmd, "- " .. label:lower() .. " (on/off)", function()
        ns.db[key] = not ns.db[key]
        ns.Out(label .. L[": "] .. OnOff(ns.db[key]))
        Config.Changed()
    end, frCmd)
end

ns.AddCommand("buff", L["[key] - list your buffs / toggle a buff"], function(arg)
    local DB = ns.Database
    local key = (arg or ""):upper()
    if key ~= "" then
        local b = DB.byKey[key]
        if not b then ns.Out(string.format(L["Unknown buff: %s"], key)); return end
        Config.SetEnabled(b, not Config.IsEnabled(b))
        ns.Out(key .. L[": "] .. OnOff(Config.IsEnabled(b)))
        Config.Changed()
        return
    end
    local any = false
    for _, b in ipairs(Config.OrderedKnown()) do
        any = true
        ns.Out(string.format("  %s - %s %s", b.key, b.singleName or "?", OnOff(Config.IsEnabled(b))))
    end
    if not any then ns.Out(L["No known buff for this character."]) end
end)

ns.AddCommand("group", L["<n> - \"next buff\" casts the group version from n players needing it (0 = never)"], function(arg)
    local n = tonumber(arg or "")
    if not n or n < 0 or n > 40 then
        ns.Out(string.format(L["Group version from: %d players. Usage: /sgb group 3"], ns.db.groupMin))
        return
    end
    ns.db.groupMin = math.floor(n)
    ns.Out(string.format(L["Group version from: %d players."], ns.db.groupMin))
    Config.Changed()
end, "groupe")

ns.AddCommand("debug", L["- debug log in the SavedVariables (on/off)"], function()
    ns.db.debug = not ns.db.debug
    if not ns.db.debug then ns.db.log = nil end
    ns.Out(L["Debug log: "] .. OnOff(ns.db.debug)
        .. (ns.db.debug and L[" (written on /reload to WTF\\...\\SavedVariables\\SmartGroupBuff.lua)"] or ""))
end)

ns.AddCommand("reset", L["- move the window back to the centre"], function()
    ns.db.point = nil
    ns.db.width = DEFAULTS.width
    ns.db.scale = 1
    if ns.Interface then ns.Interface.ResetPosition() end
end)

---------------------------------------------------------------------------
-- Options window (plain frames only: can be used in combat; changes that
-- touch the buff window are applied after combat by the Interface)
---------------------------------------------------------------------------

local Options = {}
ns.Options = Options

local WIN_W, WIN_H = 860, 560
local SIDE_W = 200              -- left menu
local CONTENT_W = WIN_W - SIDE_W -- pages
local HEADER_H = 82             -- logo, name, page intro
local ROW_H = 26
local CLASS_ABBR = ns.CLASS_ABBR

local win   -- standalone window (title bar, close button)
local body  -- the options themselves: in win, or in the game's AddOns settings page
local rows = {}
local widgets = {} -- general controls, refreshed by Options.Refresh

local function Font(parent, template, size)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    if size and STANDARD_TEXT_FONT then fs:SetFont(STANDARD_TEXT_FONT, size, "") end
    return fs
end

local function ClassName(c)
    if c == ns.Database.PET then return L["Pets"] end
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or c
end

local function ClassColor(c)
    if c == ns.Database.PET then return 0.6, 0.85, 0.6 end
    local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
    if col then return col.r, col.g, col.b end
    return 1, 1, 1
end

local function Button(parent, text, w, h)
    local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
    if not ok or not b then b = CreateFrame("Button", nil, parent) end
    b:SetSize(w, h or 20)
    b:SetText(text)
    local fs = b:GetFontString()
    if fs and STANDARD_TEXT_FONT then fs:SetFont(STANDARD_TEXT_FONT, 10, "") end
    return b
end

local function Tooltip(frame, text)
    frame:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(text) == "function" and text(self) or text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function CheckBox(parent, label)
    local ok, c = pcall(CreateFrame, "CheckButton", nil, parent, "UICheckButtonTemplate")
    if not ok or not c then
        c = CreateFrame("CheckButton", nil, parent)
        c:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
        c:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
        c:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
        c:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    end
    c:SetSize(22, 22)
    if label then
        c.label = Font(parent, "GameFontHighlightSmall")
        c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
        c.label:SetText(label)
    end
    return c
end

-- [-] value [+]
local function Stepper(parent, label, w)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w or 220, 22)
    f.label = Font(f, "GameFontHighlightSmall")
    f.label:SetPoint("LEFT")
    f.label:SetText(label)
    f.plus = Button(f, "+", 22, 20)
    f.plus:SetPoint("RIGHT")
    f.value = Font(f, "GameFontNormalSmall")
    f.value:SetPoint("RIGHT", f.plus, "LEFT", -4, 0)
    f.value:SetWidth(54)
    f.minus = Button(f, "-", 22, 20)
    f.minus:SetPoint("RIGHT", f.value, "LEFT", -4, 0)
    return f
end

-- Rank modes offered for a buff: nil (highest), "auto", then each known rank.
local function RankModes(b)
    local modes = { false, "auto" }
    local ranks = b.known and b.known.singleRanks or {}
    for _, r in ipairs(ranks) do
        if r.sub then modes[#modes + 1] = r.rank end
    end
    return modes, #ranks
end

local function RankLabel(mode)
    if not mode then return "Max" end
    if mode == "auto" then return L["Auto (level)"] end
    return string.format(L["Rank %s"], tostring(mode))
end

local function CycleRank(b, dir)
    local modes = RankModes(b)
    local cur = Config.RankMode(b) or false
    local idx = 1
    for i, m in ipairs(modes) do if m == cur then idx = i end end
    idx = (idx - 1 + dir) % #modes + 1
    Config.SetRankMode(b, modes[idx] or nil)
    Config.Changed()
end

local function CreateRow(parent, i)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(CONTENT_W - 32, ROW_H)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)

    r.check = CheckBox(r)
    r.check:SetPoint("LEFT", 0, 0)
    r.check:SetScript("OnClick", function(self)
        Config.SetEnabled(r.buff, self:GetChecked())
        Config.Changed()
    end)
    Tooltip(r.check, L["Track this buff"])

    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", r.check, "RIGHT", 4, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    r.name = Font(r, "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWidth(130)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)

    r.up = Button(r, "^", 20, 18)
    r.up:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
    r.up:SetScript("OnClick", function() Config.Move(r.buff, -1); Config.Changed() end)
    Tooltip(r.up, L["Move up (higher priority)"])
    r.down = Button(r, "v", 20, 18)
    r.down:SetPoint("LEFT", r.up, "RIGHT", 2, 0)
    r.down:SetScript("OnClick", function() Config.Move(r.buff, 1); Config.Changed() end)
    Tooltip(r.down, L["Move down"])

    r.rankPrev = Button(r, "<", 18, 18)
    r.rankPrev:SetPoint("LEFT", r.down, "RIGHT", 10, 0)
    r.rankPrev:SetScript("OnClick", function() CycleRank(r.buff, -1) end)
    r.rank = Font(r, "GameFontNormalSmall")
    r.rank:SetPoint("LEFT", r.rankPrev, "RIGHT", 2, 0)
    r.rank:SetWidth(78)
    r.rankNext = Button(r, ">", 18, 18)
    r.rankNext:SetPoint("LEFT", r.rank, "RIGHT", 2, 0)
    r.rankNext:SetScript("OnClick", function() CycleRank(r.buff, 1) end)
    Tooltip(r.rankNext, L["Rank cast on left-click:\nMax = highest rank\nAuto = based on the target's level\nRank N = fixed rank"])

    r.classes = {}
    local prev = r.rankNext
    for ci, c in ipairs(ns.Database.CLASSES) do
        local cb = CreateFrame("Button", nil, r)
        cb:SetSize(22, 20)
        cb:SetPoint("LEFT", prev, "RIGHT", ci == 1 and 10 or 1, 0)
        cb.bg = cb:CreateTexture(nil, "BACKGROUND")
        cb.bg:SetAllPoints()
        cb.text = Font(cb, "GameFontNormalSmall")
        cb.text:SetPoint("CENTER")
        cb.text:SetText(CLASS_ABBR[c])
        cb.class = c
        cb:SetScript("OnClick", function(self)
            Config.SetClass(r.buff, c, not Config.AppliesTo(r.buff, c))
            Config.Changed()
        end)
        Tooltip(cb, function()
            return ClassName(c) .. " : " .. (Config.AppliesTo(r.buff, c) and L["receives this buff"] or L["ignored"])
                .. L["\nClick to change"]
        end)
        r.classes[ci] = cb
        prev = cb
    end
    return r
end

local function PaintRow(r, b)
    r.buff = b
    r.check:SetChecked(Config.IsEnabled(b))
    r.icon:SetTexture(b.icon)
    local k = b.known or {}
    local name = k.singleName or b.singleName or b.key
    if k.groupName then name = name .. " |cff808080/ " .. k.groupName .. "|r" end
    r.name:SetText(name)
    local enabled = Config.IsEnabled(b)
    r.name:SetAlpha(enabled and 1 or 0.5)
    r.icon:SetDesaturated(not enabled)

    local _, nRanks = RankModes(b)
    r.rank:SetText(RankLabel(Config.RankMode(b)))
    local canRank = nRanks > 1 and not b.party
    r.rankPrev:SetEnabled(canRank)
    r.rankNext:SetEnabled(canRank)
    r.rank:SetAlpha(canRank and 1 or 0.4)

    if not r.selfText then
        r.selfText = Font(r, "GameFontDisableSmall")
        r.selfText:SetPoint("LEFT", r.classes[1], "LEFT", 0, 0)
    end
    r.selfText:SetText(b.rez and L["Dead members"] or L["Yourself only"])
    r.selfText:SetShown((b.self or b.rez) and true or false)
    for _, cb in ipairs(r.classes) do
        cb:SetShown(not b.self and not b.rez and (cb.class ~= ns.Database.PET or b.pet))
        local on = Config.AppliesTo(b, cb.class)
        local cr, cg, cbb = ClassColor(cb.class)
        if on then
            cb.bg:SetColorTexture(cr * 0.5, cg * 0.5, cbb * 0.5, 0.9)
            cb.text:SetTextColor(cr, cg, cbb)
        else
            cb.bg:SetColorTexture(0.1, 0.1, 0.1, 0.6)
            cb.text:SetTextColor(0.35, 0.35, 0.35)
        end
    end
    r:Show()
end

function Options.Refresh()
    if not body or not body:IsVisible() then return end
    local db = ns.db
    for key, c in pairs(widgets.checks) do c:SetChecked(db[key] and true or false) end
    for key, st in pairs(widgets.steppers) do st.value:SetText(st.fmt(db[key])) end
    if widgets.keyText then
        local key = ns.ActionManager and ns.ActionManager.BindingText()
        if key then
            widgets.keyText:SetText(string.format(L["Current key: %s"], "|cffffffff" .. key .. "|r"))
        else
            widgets.keyText:SetText(L["Tip: bind a key in Options > Keybindings > AddOns"])
        end
    end
    if widgets.profiles then
        local w, name = widgets.profiles, Config.ProfileName()
        w.cycle:SetText(name or ("|cff808080" .. L["this character's own settings"] .. "|r"))
        w.info:SetText(name and string.format(L["The settings you change apply to every character using %s."], name)
            or L["This character has its own settings. Create a profile to share them."])
        w.copy:SetEnabled(name ~= nil)
        w.delete:SetEnabled(name ~= nil)
        w.delete.armed = nil
        w.delete:SetText(L["Delete the profile"])
    end
    if widgets.coordText and ns.Coord then widgets.coordText:SetText(ns.Coord.StatusText()) end
    if widgets.blessings then
        local choices = Config.BlessingChoices()
        for _, b in ipairs(widgets.blessings) do
            local want = db.blessingFor[b.class]
            local pick, auto = nil, want ~= "NONE"
            for _, cb in ipairs(choices) do if cb.key == want then pick, auto = cb, false end end
            if auto then pick = Config.PreferredBlessing(b.class, choices) end
            local label = pick and (pick.known and pick.known.singleName or pick.singleName or pick.key) or "-"
            if want == "NONE" then label = "|cff808080" .. L["None"] .. "|r"
            elseif auto then label = L["Auto"] .. " |cff808080(" .. label .. ")|r" end
            b:SetText("      " .. label)
            b.icon:SetTexture(pick and pick.icon or nil)
        end
    end

    local list = Config.OrderedKnown()
    for i, b in ipairs(list) do
        local r = rows[i] or CreateRow(win.list, i)
        rows[i] = r
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", win.list, "TOPLEFT", 0, -(i - 1) * ROW_H)
        PaintRow(r, b)
        r.up:SetEnabled(i > 1)
        r.down:SetEnabled(i < #list)
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    win.none:SetShown(#list == 0)
end

-- Pages of the options window (left menu). Items:
--   { "check", dbKey, label, tooltip }
--   { "step", dbKey, label, tooltip, step, min, max, format }
--   { "button", label, onClick }
--   { "key" }  current key binding of the "next buff" action
--   { "blessings" }  preferred blessing of each class
--   { "profiles" }   profile choice and management
local function Minutes(v) return string.format("%g min", v / 60) end
local PAGES = {
    { id = "general", label = L["General"], intro = L["The essentials; the other pages are in the menu on the left."], sections = {
        { L["Window"], L["who is listed"], {
            { "check", "hidePresent", L["Only show buffs to apply"] },
            { "check", "showSolo", L["Also work when solo (not in a group)"] },
            { "check", "trackPets", L["Show pets (hunter, warlock)"] },
        } },
        { L["Position"], nil, {
            { "check", "locked", L["Lock the window position"] },
            { "check", "minimapButton", L["Show the minimap button"] },
            { "step", "scale", L["Window size"], nil, 0.1, 0.6, 1.6,
                function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end },
            { "button", L["Recenter the window"], function()
                ns.db.point = nil
                ns.db.width = DEFAULTS.width
                if ns.Interface then ns.Interface.ResetPosition() end
            end },
        } },
    } },
    { id = "display", label = L["Display"], intro = L["What the buff window shows."], sections = {
        { L["Icons"], nil, {
            { "check", "showTimers", L["Remaining time on the icons"] },
            { "check", "showRange", L["Red tint when out of range"] },
            { "check", "showTooltips", L["Tooltips on the icons"] },
            { "check", "showClassIcons", L["Class icon before the names"] },
            { "check", "showOthers", L["Buffs from other classes in the group (read only)"],
                L["Fortitude, Arcane Intellect, Mark of the Wild... when a class in the group can cast them and you can not: muted icon, blue border when missing. Click it to tell the group who is missing it. Never opens the window."] },
        } },
        { L["Window parts"], nil, {
            { "check", "showProgress", L["Progress bar"] },
            { "check", "showNextBar", L["\"Next buff\" bar at the bottom"],
                L["The key binding keeps working when the bar is hidden."] },
            { "check", "pulseNext", L["Pulsing halo on the \"next buff\" button"] },
        } },
    } },
    { id = "popup", label = L["Automatic popup"], intro = L["When the window opens and closes by itself."], sections = {
        { L["Automatic popup"], nil, {
            { "check", "autoPopup", L["Open the window automatically"] },
            { "check", "autoHide", L["Close the window when everyone is buffed"] },
            { "step", "threshold", L["Refresh below"], L["The window reappears when a buff drops below this remaining time.\nFor short buffs, capped at a third of their duration."],
                60, 0, 3600, Minutes },
        } },
        { L["Notifications"], L["when the window opens"], {
            { "check", "notifySound", L["Sound when the window opens"] },
            { "check", "notifyScreen", L["On-screen message when the window opens"] },
        } },
        { L["Stay quiet"], L["no automatic popup in these cases"], {
            { "check", "quietMounted", L["No automatic popup while mounted"] },
            { "check", "quietTaxi", L["... nor on a flight path"] },
            { "check", "quietResting", L["... nor in a city or an inn"] },
        } },
    } },
    { id = "casting", label = L["Spells & key"], intro = L["What a click or the key casts."], sections = {
        { L["Key binding"], L["Options > Keybindings > AddOns"], {
            { "key" },
        } },
        { L["Next buff"], L["button and key"], {
            { "step", "groupMin", L["Group version from"], L["The \"next buff\" button and key cast the group version (Gift of the Wild, Prayer of Fortitude, greater blessings...) when at least this many players in range need it. 0 = never."],
                1, 0, 40, function(v) return v > 0 and tostring(v) or L["never"] end },
            { "check", "showRez", L["Resurrect dead members on click"],
                L["Your resurrection spell replaces the buffs of a dead member, and the \"next buff\" key resurrects first. Rebirth can be enabled in the Buffs page. In combat the icon appears when combat ends."] },
        } },
        { L["Reagents"], nil, {
            { "check", "reagentWarn", L["Warn when a reagent runs low"] },
            { "step", "reagentLow", L["Reagent warning at"], L["Chat warning and red count when this many reagents or fewer are left."],
                1, 0, 100, tostring },
        } },
    } },
    { id = "chat", label = L["Chat messages"], intro = L["Lines the addon writes in the chat."], sections = {
        { L["Chat messages"], nil, {
            { "check", "notifyChat", L["Spell results in the chat"] },
            { "check", "explainBlocked", L["Explain cancelled clicks"],
                L["E.g. \"Mark of the Wild already active on X\". The check itself always happens."] },
            { "check", "loginMessage", L["Message at login"] },
        } },
    } },
    { id = "blessings", label = L["Blessings"], intro = L["Paladins: which blessing each player gets."], sections = {
        { L["Blessings"], L["paladins only"], {
            { "check", "blessingAlts", L["Also show the other blessings"],
                L["Grey icons next to the blessing that counts: click one to give that blessing instead. The one you gave then counts for that player."] },
            { "check", "blessingHideTaken", L["Hide the blessings given by another paladin"],
                L["A blessing the player already has from another paladin is not offered: you can only give a different one."] },
        } },
        { L["Preferred blessing per class"], L["left-click: next, right-click: previous"], {
            { "blessings" },
        } },
        { L["Coordination"], L["between paladins using SmartGroupBuff"], {
            { "check", "blessingCoord", L["Share the blessings with the other paladins"],
                L["Paladins of the group who use SmartGroupBuff split the blessings between them: never twice the same one on a class. Each one only sees the blessings left to them. The preferences above are taken into account; the paladin who knows the fewest blessings chooses first."] },
            { "coord" },
        } },
    } },
    { id = "profiles", label = L["Profiles"], intro = L["Share the settings between your characters."], sections = {
        { L["Profiles"], L["window position and minimap stay per character"], {
            { "profiles" },
        } },
    } },
    { id = "buffs", label = L["Buffs"], intro = L["Your buffs: order = priority, and the classes that receive each one."] },
}

local GOLD = { 1, 0.82, 0 }

-- One option page from its sections (see PAGES).
local function BuildPage(pg, sections)
    local y = 0
    for _, sec in ipairs(sections) do
        local title = Font(pg, "GameFontNormal", 13)
        title:SetPoint("TOPLEFT", 0, y)
        title:SetText(sec[1])
        if sec[2] then
            local hint = Font(pg, "GameFontDisableSmall")
            hint:SetPoint("LEFT", title, "RIGHT", 10, 0)
            hint:SetText(sec[2])
        end
        local line = pg:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.25)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", 0, y - 18)
        line:SetPoint("TOPRIGHT", -16, y - 18)
        y = y - 26
        for _, it in ipairs(sec[3]) do
            local kind = it[1]
            if kind == "check" then
                local key = it[2]
                local c = CheckBox(pg)
                c:SetSize(24, 24)
                c:SetPoint("TOPLEFT", 6, y)
                c.label = Font(pg, "GameFontHighlight", 12)
                c.label:SetPoint("LEFT", c, "RIGHT", 4, 0)
                c.label:SetText(it[3])
                c:SetScript("OnClick", function(self)
                    ns.db[key] = self:GetChecked() and true or false
                    Config.Changed()
                end)
                if it[4] then Tooltip(c, it[4]) end
                widgets.checks[key] = c
                y = y - 26
            elseif kind == "step" then
                local key, step, min, max = it[2], it[5], it[6], it[7]
                local st = Stepper(pg, it[3], 330)
                st.label:SetFontObject("GameFontHighlight")
                st:SetPoint("TOPLEFT", 12, y - 2)
                st.minus:SetScript("OnClick", function()
                    ns.db[key] = math.max(min, ns.db[key] - step); Config.Changed()
                end)
                st.plus:SetScript("OnClick", function()
                    ns.db[key] = math.min(max, ns.db[key] + step); Config.Changed()
                end)
                if it[4] then Tooltip(st, it[4]) end
                st.fmt = it[8]
                widgets.steppers[key] = st
                y = y - 28
            elseif kind == "button" then
                local b = Button(pg, it[2], 160, 22)
                b:SetPoint("TOPLEFT", 12, y - 2)
                b:SetScript("OnClick", it[3])
                y = y - 30
            elseif kind == "blessings" then
                widgets.blessings = {}
                local col = 0
                for _, c in ipairs(ns.Database.CLASSES) do
                    if c ~= ns.Database.PET then
                        local x, yy = 12 + col * 320, y
                        local name = Font(pg, "GameFontHighlight", 12)
                        name:SetPoint("TOPLEFT", x, yy - 5)
                        name:SetWidth(90)
                        name:SetJustifyH("LEFT")
                        name:SetText(ClassName(c))
                        name:SetTextColor(ClassColor(c))
                        local b = Button(pg, "", 190, 22)
                        b:SetPoint("TOPLEFT", x + 96, yy - 1)
                        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                        b.icon = b:CreateTexture(nil, "OVERLAY")
                        b.icon:SetSize(16, 16)
                        b.icon:SetPoint("LEFT", 5, 0)
                        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                        b:SetScript("OnClick", function(_, button)
                            -- Auto, each blessing, then "NONE".
                            local keys = { false }
                            for _, cb in ipairs(Config.BlessingChoices()) do keys[#keys + 1] = cb.key end
                            keys[#keys + 1] = "NONE"
                            local cur, idx = ns.db.blessingFor[c] or false, 1
                            for i, k in ipairs(keys) do if k == cur then idx = i end end
                            idx = (idx - 1 + (button == "RightButton" and -1 or 1)) % #keys + 1
                            ns.db.blessingFor[c] = keys[idx] or nil
                            Config.Changed()
                        end)
                        Tooltip(b, L["Blessing cast on this class by the \"next buff\" button and key, and shown in color. Auto = Might for warriors and rogues, Wisdom for mana users (Kings if you lack it). None = no blessing counts for this class: they stay as grey options and never open the window."])
                        b.class = c
                        widgets.blessings[#widgets.blessings + 1] = b
                        col = col + 1
                        if col == 2 then col = 0; y = y - 28 end
                    end
                end
                if col ~= 0 then y = y - 28 end
            elseif kind == "profiles" then
                local w = {}
                widgets.profiles = w
                local lbl = Font(pg, "GameFontHighlight", 12)
                lbl:SetPoint("TOPLEFT", 12, y - 5)
                lbl:SetText(L["Profile in use"])
                w.cycle = Button(pg, "", 260, 22)
                w.cycle:SetPoint("TOPLEFT", 160, y - 1)
                w.cycle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                w.cycle:SetScript("OnClick", function(_, button)
                    local names = { false }
                    for _, n in ipairs(Config.ProfileNames()) do names[#names + 1] = n end
                    local cur, idx = Config.ProfileName() or false, 1
                    for i, n in ipairs(names) do if n == cur then idx = i end end
                    idx = (idx - 1 + (button == "RightButton" and -1 or 1)) % #names + 1
                    Config.UseProfile(names[idx] or nil)
                end)
                Tooltip(w.cycle, L["Left-click: next profile, right-click: previous. The change is immediate."])
                y = y - 28
                w.info = Font(pg, "GameFontDisableSmall")
                w.info:SetPoint("TOPLEFT", 12, y - 2)
                w.info:SetPoint("RIGHT", pg, "RIGHT", -16, 0)
                w.info:SetJustifyH("LEFT")
                y = y - 30

                local lbl2 = Font(pg, "GameFontHighlight", 12)
                lbl2:SetPoint("TOPLEFT", 12, y - 5)
                lbl2:SetText(L["New profile"])
                local ok, eb = pcall(CreateFrame, "EditBox", nil, pg, "InputBoxTemplate")
                if not ok or not eb then eb = CreateFrame("EditBox", nil, pg) end
                eb:SetSize(180, 20)
                eb:SetPoint("TOPLEFT", 166, y - 1)
                eb:SetAutoFocus(false)
                eb:SetMaxLetters(32)
                if eb.SetFontObject then eb:SetFontObject("ChatFontNormal") end
                local create = Button(pg, L["Create"], 80, 22)
                create:SetPoint("LEFT", eb, "RIGHT", 8, 0)
                local function Create()
                    local name = (eb:GetText() or ""):match("^%s*(.-)%s*$")
                    if name == "" then return end
                    if Config.CreateProfile(name) then
                        eb:SetText("")
                        eb:ClearFocus()
                    else
                        ns.Out("|cffffaa00" .. string.format(L["The profile %s already exists."], name) .. "|r")
                    end
                end
                create:SetScript("OnClick", Create)
                eb:SetScript("OnEnterPressed", Create)
                eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
                Tooltip(create, L["Creates a profile from the current settings and uses it for this character."])
                y = y - 40

                w.copy = Button(pg, L["Copy into this character"], 200, 22)
                w.copy:SetPoint("TOPLEFT", 12, y - 2)
                w.copy:SetScript("OnClick", function() Config.CopyProfileToCharacter(Config.ProfileName()) end)
                Tooltip(w.copy, L["This character stops using the profile and keeps a copy of its settings as its own."])
                w.delete = Button(pg, L["Delete the profile"], 200, 22)
                w.delete:SetPoint("LEFT", w.copy, "RIGHT", 12, 0)
                w.delete:SetScript("OnClick", function(self)
                    -- Two clicks: the first one asks for confirmation.
                    if not self.armed then
                        self.armed = true
                        self:SetText(L["Click again to delete"])
                        return
                    end
                    self.armed = nil
                    Config.DeleteProfile(Config.ProfileName())
                end)
                Tooltip(w.delete, L["Deletes the profile for every character; those using it go back to their own settings."])
                y = y - 30
            elseif kind == "coord" then
                local fs = Font(pg, "GameFontHighlightSmall")
                fs:SetPoint("TOPLEFT", 12, y - 4)
                fs:SetPoint("RIGHT", pg, "RIGHT", -16, 0)
                fs:SetJustifyH("LEFT")
                fs:SetSpacing(3)
                widgets.coordText = fs
                y = y - 70
            elseif kind == "key" then
                local fs = Font(pg, "GameFontHighlight", 12)
                fs:SetPoint("TOPLEFT", 12, y - 4)
                fs:SetPoint("RIGHT", pg, "RIGHT", -16, 0)
                fs:SetJustifyH("LEFT")
                widgets.keyText = fs
                y = y - 26
            end
        end
        y = y - 12
    end
end

local function BuildBuffsPage(buffs)
    for _, c in ipairs({ { 0, L["Active"] }, { 52, L["Spell"] }, { 186, L["Order"] }, { 238, L["Rank (left-click)"] },
        { 366, L["Classes that receive it"] } }) do
        local fs = Font(buffs, "GameFontNormalSmall")
        fs:SetPoint("TOPLEFT", c[1], 0)
        fs:SetText(c[2])
    end
    local line = buffs:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.25)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", 0, -15)
    line:SetPoint("TOPRIGHT", -16, -15)

    win.list = CreateFrame("Frame", nil, buffs)
    win.list:SetPoint("TOPLEFT", 0, -20)
    win.list:SetSize(CONTENT_W - 32, 380)

    win.none = Font(buffs, "GameFontDisable")
    win.none:SetPoint("TOP", win.list, "TOP", 0, -20)
    win.none:SetText(L["No group buff known for this character."])

    local note = Font(buffs, "GameFontDisableSmall")
    note:SetPoint("BOTTOMLEFT", 0, 16)
    note:SetPoint("BOTTOMRIGHT", -16, 16)
    note:SetJustifyH("LEFT")
    note:SetText(L["Blessings: the one chosen for the class in the Blessings page counts, the others are grey alternatives. Amplify/Dampen Magic: the first one in the list counts. Right-click = group version."])
end

function Options.Create()
    if win then return end
    win = CreateFrame("Frame", "SmartGroupBuffOptions", UIParent, "BackdropTemplate")
    win:Hide()
    win:SetSize(WIN_W, WIN_H)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    if win.SetBackdrop then
        win:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        win:SetBackdropColor(0.06, 0.06, 0.07, 0.96)
        win:SetBackdropBorderColor(0.45, 0.45, 0.5, 1)
    end
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "SmartGroupBuffOptions") end

    body = CreateFrame("Frame", nil, win)
    body:SetSize(WIN_W, WIN_H)
    body:SetPoint("TOPLEFT")
    body:SetScript("OnShow", Options.Refresh)

    local ok, close = pcall(CreateFrame, "Button", nil, win, "UIPanelCloseButton")
    if not ok or not close then close = Button(win, "X", 22, 20) end
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() win:Hide() end)

    -- Left menu.
    local side = body:CreateTexture(nil, "BACKGROUND", nil, 1)
    side:SetColorTexture(0, 0, 0, 0.35)
    side:SetPoint("TOPLEFT", 4, -4)
    side:SetPoint("BOTTOMLEFT", 4, 4)
    side:SetWidth(SIDE_W - 4)
    local sep = body:CreateTexture(nil, "ARTWORK")
    sep:SetColorTexture(1, 1, 1, 0.08)
    sep:SetPoint("TOPLEFT", SIDE_W, -4)
    sep:SetPoint("BOTTOMLEFT", SIDE_W, 4)
    sep:SetWidth(1)

    -- Header of the content area: logo, name, version, page intro.
    local logo = body:CreateTexture(nil, "ARTWORK")
    logo:SetSize(32, 32)
    logo:SetPoint("TOPLEFT", SIDE_W + 18, -16)
    logo:SetTexture("Interface\\AddOns\\" .. ns.name .. "\\Media\\icon")
    local title = Font(body, "GameFontNormalLarge", 18)
    title:SetPoint("LEFT", logo, "RIGHT", 10, 2)
    title:SetText("SmartGroupBuff")
    local version = Font(body, "GameFontDisableSmall")
    version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 1)
    version:SetText("v" .. tostring(ns.version))
    local intro = Font(body, "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -8)
    intro:SetPoint("RIGHT", body, "RIGHT", -24, 0)
    intro:SetJustifyH("LEFT")

    local pages, navs = {}, {}
    local function SelectTab(id)
        Options.tab = id
        for pid, pg in pairs(pages) do pg:SetShown(pid == id) end
        for pid, nb in pairs(navs) do
            local on = pid == id
            nb.sel:SetShown(on)
            nb.bar:SetShown(on)
            if on then nb.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) else nb.text:SetTextColor(0.85, 0.85, 0.85) end
            if on then
                intro:SetText(nb.intro .. "  |cff808080" .. L["Hover an option to see what it does."] .. "|r")
            end
        end
        Options.Refresh()
    end
    Options.SelectTab = SelectTab

    widgets.checks, widgets.steppers = {}, {}
    for i, p in ipairs(PAGES) do
        local nb = CreateFrame("Button", nil, body)
        nb:SetSize(SIDE_W - 20, 26)
        nb:SetPoint("TOPLEFT", 12, -14 - (i - 1) * 30)
        nb.sel = nb:CreateTexture(nil, "BACKGROUND")
        nb.sel:SetAllPoints()
        nb.sel:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.12)
        nb.bar = nb:CreateTexture(nil, "ARTWORK")
        nb.bar:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.9)
        nb.bar:SetPoint("TOPLEFT")
        nb.bar:SetPoint("BOTTOMLEFT")
        nb.bar:SetWidth(2)
        local hl = nb:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.06)
        nb.text = Font(nb, "GameFontHighlight", 13)
        nb.text:SetPoint("LEFT", 12, 0)
        nb.text:SetText(p.label)
        nb.intro = p.intro
        nb:SetScript("OnClick", function() SelectTab(p.id) end)
        navs[p.id] = nb

        local pg = CreateFrame("Frame", nil, body)
        pg:SetPoint("TOPLEFT", SIDE_W + 18, -HEADER_H)
        pg:SetSize(CONTENT_W - 18, WIN_H - HEADER_H)
        pages[p.id] = pg
        if p.sections then BuildPage(pg, p.sections) else BuildBuffsPage(pg) end
    end

    SelectTab(Options.tab or "general")
end

-- Put the options back into the standalone window.
local function DockInWindow()
    if not body or body:GetParent() == win then return end
    body:SetParent(win)
    body:SetScale(1)
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT")
    body:Show()
end

function Options.Toggle()
    if not win then Options.Create() end
    if win:IsShown() then
        win:Hide()
    else
        DockInWindow()
        win:Show()
    end
end

-- The same options inside the game's settings (Options > AddOns >
-- SmartGroupBuff): the options frame is moved into that page while it is
-- shown, scaled down if the page is smaller, and moved back afterwards.
local settingsCategory
ns.On("LOGIN", function()
    if not (Settings and type(Settings.RegisterCanvasLayoutCategory) == "function"
        and type(Settings.RegisterAddOnCategory) == "function") then
        return
    end
    local panel = CreateFrame("Frame")
    panel:SetScript("OnShow", function(self)
        Options.Create()
        if win:IsShown() then win:Hide() end
        body:SetParent(self)
        local w, h = self:GetWidth(), self:GetHeight()
        local scale = 1
        if type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then
            scale = math.min(1, w / WIN_W, h / WIN_H)
        end
        body:SetScale(scale)
        body:ClearAllPoints()
        body:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
        body:Show()
        Options.Refresh()
    end)
    panel:SetScript("OnHide", DockInWindow)
    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "SmartGroupBuff")
    if ok and category then
        settingsCategory = category
        pcall(Settings.RegisterAddOnCategory, category)
    end
end)

-- Open the game's settings on this addon's page; false if unavailable.
function Options.OpenSettings()
    if settingsCategory and Settings and type(Settings.OpenToCategory) == "function" then
        local id = type(settingsCategory.GetID) == "function" and settingsCategory:GetID() or settingsCategory.ID
        if id ~= nil and pcall(Settings.OpenToCategory, id) then return true end
    end
    return false
end
