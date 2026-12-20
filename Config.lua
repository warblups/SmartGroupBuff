-- SmartGroupBuff - Config
-- Settings (SavedVariables SmartGroupBuffDB, per character), accessors used
-- by the other modules, /sgb commands and the options window.
--
-- Per-buff settings: db.buffs[key] = { enabled, classes = { CLASS = bool }, rank }
--   enabled  nil = Database default (situational buffs start disabled)
--   classes  overrides of the Database target classes
--   rank     nil = highest, "auto" = by target level, number = fixed rank
-- Priority: db.order = list of buff keys (missing keys keep Database order).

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
    minimapButton = true, -- show the minimap button
    minimapAngle = 220,   -- its position around the minimap, in degrees
    width = 240,
    point = nil,         -- { point, relativePoint, x, y }
    buffs = {},
    order = {},
}
ns.DEFAULT_WIDTH = DEFAULTS.width

ns.On("READY", function()
    SmartGroupBuffDB = SmartGroupBuffDB or {}
    local db = SmartGroupBuffDB
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then db[k] = (type(v) == "table") and {} or v end
    end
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
    ns.db = db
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
function Config.Changed()
    Config.Invalidate()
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

for _, t in ipairs({
    { "missing", "hidePresent", L["Only buffs to apply"], "manquants" },
    { "popup", "autoPopup", L["Automatic popup"] },
    { "autohide", "autoHide", L["Automatic hide"] },
    { "solo", "showSolo", L["Solo mode"] },
    { "lock", "locked", L["Position locked"] },
    { "minimap", "minimapButton", L["Minimap button"] },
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

local WIN_W, WIN_H = 640, 580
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
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or c
end

local function ClassColor(c)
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
    r:SetSize(WIN_W - 32, ROW_H)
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
    r.name:SetWidth(150)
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
        r.selfText:SetText(L["Yourself only"])
    end
    r.selfText:SetShown(b.self and true or false)
    for _, cb in ipairs(r.classes) do
        cb:SetShown(not b.self)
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
    widgets.threshold.value:SetText(string.format("%g min", db.threshold / 60))
    widgets.scale.value:SetText(string.format("%d%%", math.floor(db.scale * 100 + 0.5)))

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
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            edgeSize = 24,
            insets = { left = 6, right = 6, top = 6, bottom = 6 },
        })
    end
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "SmartGroupBuffOptions") end

    body = CreateFrame("Frame", nil, win)
    body:SetSize(WIN_W, WIN_H)
    body:SetPoint("TOPLEFT")
    body:SetScript("OnShow", Options.Refresh)

    local title = Font(win, "GameFontNormal")
    title:SetPoint("TOP", 0, -14)
    title:SetText("SmartGroupBuff - Options")

    local close = Button(win, "X", 22, 20)
    close:SetPoint("TOPRIGHT", -12, -10)
    close:SetScript("OnClick", function() win:Hide() end)

    -- General settings: two columns of checkboxes.
    local general = Font(body, "GameFontNormalSmall")
    general:SetPoint("TOPLEFT", 18, -40)
    general:SetText(L["General"])

    widgets.checks = {}
    local left = {
        { "hidePresent", L["Only show buffs to apply"] },
        { "autoPopup", L["Open the window automatically"] },
        { "autoHide", L["Close the window when everyone is buffed"] },
        { "showSolo", L["Also work when solo (not in a group)"] },
        { "locked", L["Lock the window position"] },
    }
    local right = {
        { "notifySound", L["Sound when the window opens"] },
        { "notifyScreen", L["On-screen message when the window opens"] },
        { "notifyChat", L["Spell results in the chat"] },
        { "minimapButton", L["Show the minimap button"] },
    }
    for col, list in ipairs({ left, right }) do
        for i, t in ipairs(list) do
            local key = t[1]
            local c = CheckBox(body, t[2])
            c:SetPoint("TOPLEFT", col == 1 and 16 or 330, -54 - (i - 1) * 22)
            c:SetScript("OnClick", function(self)
                ns.db[key] = self:GetChecked() and true or false
                Config.Changed()
            end)
            widgets.checks[key] = c
        end
    end

    local th = Stepper(body, L["Refresh below"], 210)
    th:SetPoint("TOPLEFT", 334, -54 - 4 * 22 - 2)
    th.minus:SetScript("OnClick", function()
        ns.db.threshold = math.max(0, ns.db.threshold - 60); Config.Changed()
    end)
    th.plus:SetScript("OnClick", function()
        ns.db.threshold = math.min(3600, ns.db.threshold + 60); Config.Changed()
    end)
    Tooltip(th, L["The window reappears when a buff drops below this remaining time.\nFor short buffs, capped at a third of their duration."])
    widgets.threshold = th

    local sc = Stepper(body, L["Window size"], 210)
    sc:SetPoint("TOPLEFT", th, "BOTTOMLEFT", 0, -2)
    sc.minus:SetScript("OnClick", function()
        ns.db.scale = math.max(0.6, ns.db.scale - 0.1); Config.Changed()
    end)
    sc.plus:SetScript("OnClick", function()
        ns.db.scale = math.min(1.6, ns.db.scale + 0.1); Config.Changed()
    end)
    widgets.scale = sc

    local reset = Button(body, L["Recenter the window"], 140, 20)
    reset:SetPoint("TOPLEFT", 20, -54 - 5 * 22 - 4)
    reset:SetScript("OnClick", function()
        ns.db.point = nil
        ns.db.width = DEFAULTS.width
        if ns.Interface then ns.Interface.ResetPosition() end
    end)

    -- Buff list.
    local header = Font(body, "GameFontNormalSmall")
    header:SetPoint("TOPLEFT", 18, -200)
    header:SetText(L["Your buffs (order = priority)"])
    for _, c in ipairs({ { 0, L["Active"] }, { 52, L["Spell"] }, { 206, L["Order"] }, { 258, L["Rank (left-click)"] },
        { 386, L["Classes that receive it"] } }) do
        local fs = Font(body, "GameFontDisableSmall")
        fs:SetPoint("TOPLEFT", 16 + c[1], -216)
        fs:SetText(c[2])
    end

    win.list = CreateFrame("Frame", nil, body)
    win.list:SetPoint("TOPLEFT", 16, -232)
    win.list:SetSize(WIN_W - 32, WIN_H - 280)

    win.none = Font(body, "GameFontDisable")
    win.none:SetPoint("TOP", win.list, "TOP", 0, -20)
    win.none:SetText(L["No group buff known for this character."])

    local note = Font(body, "GameFontDisableSmall")
    note:SetPoint("BOTTOMLEFT", 18, 16)
    note:SetPoint("BOTTOMRIGHT", -18, 16)
    note:SetJustifyH("LEFT")
    note:SetText(L["Blessings (and Amplify/Dampen Magic): all are shown, the first one in the list for the class counts, the others are grey alternatives. Right-click = group version."])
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
            scale = math.min(1, w / WIN_W, h / (WIN_H - 30))
        end
        body:SetScale(scale)
        body:ClearAllPoints()
        body:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 30) -- skip the empty title area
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
