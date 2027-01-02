-- SmartGroupBuff - Interface
-- Small floating window: one row per group member (class-coloured name) with
-- one clickable icon per buff the player can give them.
--
-- Combat rule: the window contains secure buttons, so while in combat it can
-- not be shown, hidden, moved, resized or re-laid out, and click actions can
-- not change. Only colours/texts are refreshed in combat; layout, show and
-- hide requests are applied as soon as combat ends.
--
-- Popup: the window opens by itself when a member/buff pair newly needs
-- action (missing, or under the refresh threshold) and closes once
-- everything is buffed, unless it was opened by hand (/sgb).
-- Quiet conditions (options): no popup while mounted, on a flight path or
-- resting (city/inn); an automatically opened window closes then, and comes
-- back (without sound) when the condition ends.

local _, ns = ...
local L = ns.L
local Val = ns.Val
local GM, BS, SM, AM = ns.GroupManager, ns.BuffScanner, ns.SpellManager, ns.ActionManager

local UI = {}
ns.Interface = UI

local PAD, GAP, NAME_W = 8, 3, 96
local HEADER_H, HEADER_SHORT_H, FOOTER_H, ROW_MIN_H = 42, 28, 40, 22
local CLASS_ICON_W = 14
local NEXT_W, SKIP_W = 28, 84
local MIN_W, MAX_W = 190, 560
local INF = math.huge

local frame
local rowNames = {}  -- fontstrings, one per displayed row
local iconPool = {}  -- secure icon buttons (created out of combat only)
local active = {}    -- icon buttons in use, in display order
local pendingLayout, pendingShow, pendingHide = false, false, false
local pendingStop = false -- a move/resize ended during combat: finish it after
local manualOpen = false
local lastNeeds = {}
local anyNeeds = false
local ticker
local cursorKey     -- "next player": member key the search starts from
local nextMember, nextBuff

local function InCombat() return InCombatLockdown and InCombatLockdown() end
local ShowTooltip, HideTooltip -- defined below, used by Decorate

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function FormatTime(s)
    if not s or s == INF then return "" end
    if s >= 3600 then return string.format("%dh", math.floor(s / 3600)) end
    if s >= 600 then return string.format("%dm", math.floor(s / 60)) end
    if s >= 60 then return string.format("%d:%02d", math.floor(s / 60), math.floor(s % 60)) end
    return string.format("%ds", math.max(0, math.floor(s)))
end

local function ClassColor(classFile)
    classFile = Val(classFile)
    if classFile == ns.Database.PET then return 0.6, 0.85, 0.6 end
    local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local function MemberName(m)
    local name = Val(m.name) or m.unit
    -- Pets: "Name (Owner)" would not fit; a leading marker is enough.
    if m.isPet then return "  > " .. name end
    return name
end

local function MakeFont(parent, size, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    if size and STANDARD_TEXT_FONT then fs:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE") end
    return fs
end

-- Class emblem (round icons of the default UI); false when unavailable.
local CLASS_ICONS = "Interface\\TargetingFrame\\UI-Classes-Circles"
local function SetClassIcon(tex, classFile)
    classFile = Val(classFile)
    local c = classFile and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
    if not c then return false end
    tex:SetTexture(CLASS_ICONS)
    tex:SetTexCoord(c[1], c[2], c[3], c[4])
    return true
end

-- Horizontal fade from a colour to transparent; flat colour on a client
-- without SetGradient/CreateColor.
local function Fade(tex, r, g, b, a)
    tex:SetColorTexture(1, 1, 1, 1)
    if tex.SetGradient and type(CreateColor) == "function"
        and pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(r, g, b, a), CreateColor(r, g, b, 0)) then
        return
    end
    tex:SetColorTexture(r, g, b, a * 0.5)
end

-- Progress bar colour: red, yellow at half, green when complete.
local function ProgressColor(f)
    if f >= 1 then return 0.2, 0.8, 0.3 end
    if f < 0.5 then return 0.85, 0.2 + 1.2 * f, 0.15 end
    return 0.85 - 0.9 * (f - 0.5), 0.8, 0.15
end

-- Shared look of the icon buttons (row icons and "next buff").
local function Decorate(b, timeSize)
    b.border = b:CreateTexture(nil, "BACKGROUND")        -- state ring
    b.border:SetPoint("TOPLEFT", -2, 2)
    b.border:SetPoint("BOTTOMRIGHT", 2, -2)
    b.edge = b:CreateTexture(nil, "BACKGROUND", nil, 1)  -- thin dark line inside it
    b.edge:SetPoint("TOPLEFT", -1, 1)
    b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    b.edge:SetColorTexture(0, 0, 0, 0.9)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.time = MakeFont(b, timeSize or 9)
    b.time:SetPoint("BOTTOM", b, "BOTTOM", 0, 1)
    b.mark = MakeFont(b, 13)
    b.mark:SetPoint("CENTER")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")
    AM.SetupButton(b)
    b:SetScript("OnEnter", ShowTooltip)
    b:SetScript("OnLeave", HideTooltip)
end

local function RankText(r)
    return (type(r) == "string" and r ~= "") and (" (" .. r .. ")") or ""
end

-- Members shown: the roster when grouped (or solo if enabled).
function UI.VisibleMembers()
    if GM.inGroup or (ns.db and ns.db.showSolo) then return GM.members end
    return {}
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------

local STATE_TEXT = {
    present = { L["Active"], 0.3, 1, 0.3 },
    expiring = { L["To refresh"], 1, 0.85, 0.1 },
    missing = { L["Missing"], 1, 0.3, 0.3 },
    unknown = { L["Unknown (auras hidden)"], 0.6, 0.6, 0.6 },
}
local MEMBER_TEXT = { dead = L["Dead"], offline = L["Offline"], gone = L["Gone"] }
local REZ_NEEDED = { L["Dead: click to resurrect"], 1, 0.3, 0.3 }
local REZ_PENDING = { L["Being resurrected"], 0.3, 1, 0.3 }

function ShowTooltip(btn)
    local m, b = btn.sgbMember, btn.sgbBuff
    if not (m and b and GameTooltip) or ns.db.showTooltips == false then return end
    local k = b.known or {}
    GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    GameTooltip:SetText(AM.SpellLabel(b), 1, 1, 1)
    GameTooltip:AddLine(MemberName(m), ClassColor(m.classFile))
    if btn.sgbWatch then
        local st, rem = BS.GetState(m, b)
        local s = STATE_TEXT[st] or STATE_TEXT.unknown
        GameTooltip:AddLine(s[1] .. ((rem and rem ~= INF) and (" - " .. FormatTime(rem)) or ""), s[2], s[3], s[4])
        local cls = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[b.caster] or b.caster
        GameTooltip:AddLine(string.format(L["Buff of another class (%s): shown for information"], cls), 0.6, 0.75, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Click: tell the group who is missing it"], 0.8, 0.8, 0.8)
        GameTooltip:Show()
        return
    end
    if m.isPet and m.owner then
        GameTooltip:AddLine(string.format(L["Pet of %s"], Val(m.owner.name) or m.owner.unit), 0.7, 0.7, 0.7)
    end
    local st, rem = BS.GetState(m, b)
    local s = STATE_TEXT[st] or STATE_TEXT.unknown
    if b.rez then s = (st == "present") and REZ_PENDING or REZ_NEEDED end
    local time = (rem and rem ~= INF) and (" - " .. FormatTime(rem)) or ""
    GameTooltip:AddLine(s[1] .. time, s[2], s[3], s[4])
    local _, roles = BS.BuffRoles(m)
    if roles[b] == "alt" and btn ~= frame.nextBtn then
        local mineActive = BS.MyActiveInFamily(m, b)
        if mineActive then
            GameTooltip:AddLine(string.format(L["Option: will replace your %s"], AM.SpellLabel(mineActive)), 0.7, 0.7, 1, true)
        else
            GameTooltip:AddLine(L["Option, not counted (another choice has priority for this player)"], 0.7, 0.7, 1, true)
        end
    end
    if roles[b] == "main" and b.exclusive == "BLESSING" and ns.Coord and ns.Coord.Active() then
        GameTooltip:AddLine(L["Coordination: this blessing is yours for this class"], 0.96, 0.55, 0.73, true)
    end
    local ms = BS.MemberStatus(m)
    if MEMBER_TEXT[ms] and not (b.rez and ms == "dead") then GameTooltip:AddLine(MEMBER_TEXT[ms], 0.6, 0.6, 0.6) end
    if not BS.InRange(m) then GameTooltip:AddLine(L["Out of range"], 1, 0.3, 0.3) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Left-click: "] .. AM.SpellLabel(b) .. RankText(k.singleRank), 0.8, 0.8, 0.8)
    if k.groupName then
        GameTooltip:AddLine(L["Right-click: "] .. k.groupName .. RankText(k.groupRank) .. L[" (group)"], 0.8, 0.8, 0.8)
    end
    for _, group in ipairs({ false, true }) do
        local item, count, name = SM.Reagent(b, group)
        if item then
            local low = count <= SM.LowReagent()
            GameTooltip:AddLine(string.format(L["Reagent: %s x%d"], name, count),
                low and 1 or 0.6, low and 0.3 or 0.8, low and 0.3 or 0.6)
        end
    end
    if btn == frame.nextBtn then
        if btn.sgbGroup then
            GameTooltip:AddLine(string.format(L["Click: %s (%d players need it)"], AM.SpellLabel(b, true),
                select(2, AM.PreferGroup(m, b, UI.VisibleMembers())) or 0), 0.4, 1, 0.4, true)
        end
        local key = AM.BindingText()
        if key then
            GameTooltip:AddLine(string.format(L["Key: %s"], key), 0.5, 0.8, 1)
        else
            GameTooltip:AddLine(L["Tip: bind a key in Options > Keybindings > AddOns"], 0.5, 0.8, 1, true)
        end
    end
    if InCombat() then GameTooltip:AddLine(L["In combat: updated after combat"], 1, 0.5, 0) end
    GameTooltip:Show()
end

function HideTooltip()
    if GameTooltip then GameTooltip:Hide() end
end

---------------------------------------------------------------------------
-- Icon buttons
---------------------------------------------------------------------------

local function CreateIcon()
    local b = CreateFrame("Button", "SmartGroupBuffIcon" .. (#iconPool + 1), frame, "SecureActionButtonTemplate")
    Decorate(b)
    iconPool[#iconPool + 1] = b
    return b
end

-- Colours/texts only: allowed in combat.
-- role "alt": option of an exclusive family (grey unless present).
local function PaintIcon(btn, m, b, inRange, status, role)
    btn.icon:SetTexture(b.icon)
    local st, rem = BS.GetState(m, b)
    if ns.db.showRange == false then inRange = true end
    if ns.db.showTimers == false then rem = nil end
    if btn.sgbWatch then
        -- Another class's buff: muted, blue border when missing.
        btn.icon:SetDesaturated(true)
        btn.icon:SetVertexColor(1, 1, 1)
        btn.mark:SetText(st == "unknown" and "?" or "")
        if st == "missing" then
            btn.icon:SetAlpha(0.8)
            btn.border:SetColorTexture(0.25, 0.45, 1, 1)
            btn.time:SetText("")
        else
            btn.icon:SetAlpha(0.3)
            btn.border:SetColorTexture(0, 0, 0, 0.4)
            btn.time:SetText(st == "present" and FormatTime(rem) or "")
            btn.time:SetTextColor(0.6, 0.6, 0.6)
        end
        return
    end
    if role == "alt" then
        if st == "expiring" then st = "present" end -- not ours to refresh
        if st ~= "present" then
            btn.icon:SetDesaturated(true)
            btn.icon:SetAlpha(0.45)
            btn.icon:SetVertexColor(1, 1, 1)
            btn.border:SetColorTexture(0, 0, 0, 0.5)
            btn.time:SetText("")
            btn.mark:SetText("")
            return
        end
    end
    btn.icon:SetDesaturated(st == "unknown" or (status ~= "ok" and not (b.rez and status == "dead")))
    btn.icon:SetAlpha(st == "present" and 0.55 or 1)
    if inRange then btn.icon:SetVertexColor(1, 1, 1) else btn.icon:SetVertexColor(1, 0.35, 0.35) end
    btn.mark:SetText(st == "unknown" and "?" or "")
    if st == "present" then
        btn.border:SetColorTexture(0, 0, 0, 0.6)
        btn.time:SetText(FormatTime(rem))
        btn.time:SetTextColor(0.4, 1, 0.4)
    elseif st == "expiring" then
        btn.border:SetColorTexture(1, 0.8, 0, 1)
        btn.time:SetText(FormatTime(rem))
        btn.time:SetTextColor(1, 0.85, 0.1)
    elseif st == "missing" then
        btn.border:SetColorTexture(0.9, 0.1, 0.1, 1)
        btn.time:SetText("")
    else
        btn.border:SetColorTexture(0.3, 0.3, 0.3, 0.8)
        btn.time:SetText("")
    end
end

---------------------------------------------------------------------------
-- Refresh (combat-safe) and layout (out of combat)
---------------------------------------------------------------------------

function UI.Refresh()
    if not frame or not frame:IsShown() then return end
    local memberInfo = {}
    local function Info(m)
        local i = memberInfo[m]
        if not i then
            local _, roles = BS.BuffRoles(m)
            i = { status = BS.MemberStatus(m), inRange = BS.InRange(m), roles = roles }
            memberInfo[m] = i
        end
        return i
    end
    for _, btn in ipairs(active) do
        local m, b = btn.sgbMember, btn.sgbBuff
        if m and b then
            local i = Info(m)
            PaintIcon(btn, m, b, i.inRange, i.status, i.roles[b])
        end
    end
    for _, fs in ipairs(rowNames) do
        if fs:IsShown() and fs.member then
            local i = Info(fs.member)
            local dim = i.status ~= "ok" or (not i.inRange and ns.db.showRange ~= false)
            local a = dim and 0.45 or 1
            fs:SetAlpha(a)
            fs.cls:SetAlpha(a)
            fs.accent:SetAlpha(dim and 0.3 or 0.9)
        end
    end

    local done, total = BS.Progress(UI.VisibleMembers())
    frame.progress:SetText(string.format("%d/%d", done, total))
    frame.combat:SetText(InCombat() and "(combat)" or "")
    frame.bar:SetMinMaxValues(0, math.max(total, 1))
    frame.bar:SetValue(total == 0 and 1 or done)
    frame.bar:SetStatusBarColor(ProgressColor(total == 0 and 1 or done / total))

    local nb = frame.nextBtn
    if nb.sgbMember and nb.sgbBuff then
        local i = Info(nb.sgbMember)
        PaintIcon(nb, nb.sgbMember, nb.sgbBuff, i.inRange, i.status)
    end
end

function UI.UpdateNext()
    if not frame then return end
    if InCombat() then pendingLayout = true; return end
    local members = UI.VisibleMembers()
    nextMember, nextBuff = BS.FindNext(members, cursorKey)
    local nb = frame.nextBtn
    local asGroup, n = AM.PreferGroup(nextMember, nextBuff, members)
    AM.Configure(nb, nextMember, nextBuff, asGroup)
    AM.Configure(AM.keyButton, nextMember, nextBuff, asGroup) -- key binding, even with the window hidden
    if frame.skip.SetEnabled then frame.skip:SetEnabled(nextMember ~= nil) end
    if nextMember then
        nb.icon:SetTexture(nextBuff.icon)
        nb:SetAlpha(1)
        local target = Val(nextMember.name) or nextMember.unit
        if asGroup then target = string.format(L["%s +%d (group)"], target, n - 1) end
        frame.nextText:ClearAllPoints()
        frame.nextText:SetPoint("TOPLEFT", nb, "TOPRIGHT", 7, -2)
        frame.nextText:SetText(AM.SpellLabel(nextBuff, asGroup))
        frame.nextText:SetTextColor(1, 1, 1)
        frame.nextTarget:SetText("\194\187 " .. target) -- "» target"
        frame.nextTarget:SetTextColor(ClassColor(nextMember.classFile))
        if nb.pulse and ns.db.pulseNext ~= false then
            nb.glow:Show()
            if not nb.pulse:IsPlaying() then nb.pulse:Play() end
        elseif nb.pulse then
            nb.pulse:Stop()
            nb.glow:Hide()
        end
    else
        nb.icon:SetTexture(nil)
        nb.border:SetColorTexture(0, 0, 0, 0.4)
        nb.time:SetText("")
        nb.mark:SetText("")
        nb:SetAlpha(0.4)
        -- Single line: centred on the button.
        frame.nextText:ClearAllPoints()
        frame.nextText:SetPoint("LEFT", nb, "RIGHT", 7, 0)
        frame.nextText:SetText(L["Nothing to do"])
        frame.nextText:SetTextColor(0.6, 0.6, 0.6)
        frame.nextTarget:SetText("")
        if nb.pulse then nb.pulse:Stop(); nb.glow:Hide() end
    end
end

function UI.SkipPlayer()
    if InCombat() then ns.Out(L["Not possible in combat."]); return end
    local members = UI.VisibleMembers()
    if not nextMember or #members == 0 then return end
    for i, m in ipairs(members) do
        if m.key == nextMember.key then
            cursorKey = members[i % #members + 1].key
            break
        end
    end
    UI.UpdateNext()
    UI.Refresh()
end

function UI.Layout()
    if not frame then return end
    if InCombat() then pendingLayout = true; UI.Refresh(); return end
    pendingLayout = false

    -- Rows to display.
    local rows, maxN = {}, 1
    local hidePresent = ns.db.hidePresent
    local members = UI.VisibleMembers()
    local watch = BS.WatchList(members)
    for _, m in ipairs(members) do
        local buffs, watched = {}, {}
        local list, roles = BS.BuffRoles(m)
        for _, b in ipairs(list) do
            -- "Missing only" mode: hide present buffs and the alternatives.
            if not (hidePresent and (roles[b] ~= "main" or BS.GetState(m, b) == "present")) then
                buffs[#buffs + 1] = b
            end
        end
        -- Other classes' buffs (read only), after the player's own; not on
        -- dead members (they show their resurrection instead).
        if BS.MemberStatus(m) ~= "dead" then
            for _, b in ipairs(BS.WatchedFor(m, watch)) do
                if not (hidePresent and BS.GetState(m, b) ~= "missing") then
                    buffs[#buffs + 1] = b
                    watched[b] = true
                end
            end
        end
        if #buffs > 0 or (not hidePresent and #list > 0) then
            rows[#rows + 1] = { m = m, buffs = buffs, watched = watched }
            if #buffs > maxN then maxN = #buffs end
        end
    end

    -- Icon size follows the window width (the user resizes horizontally).
    local width = frame:GetWidth()
    local size = math.floor((width - NAME_W - PAD * 2 - (maxN - 1) * GAP) / maxN)
    size = math.max(16, math.min(32, size))
    local rowH = math.max(ROW_MIN_H, size + 6)
    local showProgress = ns.db.showProgress ~= false
    local headerH = showProgress and HEADER_H or HEADER_SHORT_H
    local showIcons = ns.db.showClassIcons ~= false

    for _, btn in ipairs(active) do
        AM.Configure(btn, nil, nil)
        btn.sgbWatch = nil
        btn:Hide()
    end
    for k in pairs(active) do active[k] = nil end

    local used = 0
    for i, row in ipairs(rows) do
        local y = -(headerH + (i - 1) * rowH)
        local fs = rowNames[i]
        if not fs then
            fs = MakeFont(frame, nil, "GameFontHighlightSmall")
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(false)
            fs.bg = frame:CreateTexture(nil, "BACKGROUND", nil, 2)     -- zebra stripe
            fs.fade = frame:CreateTexture(nil, "BACKGROUND", nil, 3)   -- class tint behind the name
            fs.accent = frame:CreateTexture(nil, "ARTWORK")            -- class bar on the left edge
            fs.cls = frame:CreateTexture(nil, "ARTWORK")               -- class emblem
            rowNames[i] = fs
        end
        local r, g, bl = ClassColor(row.m.classFile)
        fs.bg:ClearAllPoints()
        fs.bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, y)
        fs.bg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, y)
        fs.bg:SetHeight(rowH)
        fs.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.035 or 0)
        fs.bg:Show()
        fs.fade:ClearAllPoints()
        fs.fade:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, y)
        fs.fade:SetSize(NAME_W, rowH)
        Fade(fs.fade, r, g, bl, row.m.isPet and 0.1 or 0.2)
        fs.fade:Show()
        fs.accent:ClearAllPoints()
        fs.accent:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, y - 1)
        fs.accent:SetSize(2, rowH - 2)
        fs.accent:SetColorTexture(r, g, bl, 0.9)
        fs.accent:SetShown(not row.m.isPet)
        local x = PAD + 1
        fs.cls:ClearAllPoints()
        if showIcons and not row.m.isPet and SetClassIcon(fs.cls, row.m.classFile) then
            fs.cls:SetSize(CLASS_ICON_W, CLASS_ICON_W)
            fs.cls:SetPoint("LEFT", frame, "TOPLEFT", x, y - rowH / 2)
            fs.cls:Show()
        else
            fs.cls:Hide()
        end
        if showIcons then x = x + CLASS_ICON_W + 4 end
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", frame, "TOPLEFT", x, y - rowH / 2)
        fs:SetWidth(PAD + NAME_W - x - 4)
        -- Pets: small marker under their owner's name.
        fs:SetText(row.m.isPet and ("\194\187 " .. (Val(row.m.name) or row.m.unit)) or MemberName(row.m))
        fs:SetTextColor(r, g, bl)
        fs.member = row.m
        fs:Show()
        for j, b in ipairs(row.buffs) do
            used = used + 1
            local btn = iconPool[used] or CreateIcon()
            btn:ClearAllPoints()
            btn:SetSize(size, size)
            btn:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + NAME_W + (j - 1) * (size + GAP), y - (rowH - size) / 2)
            if row.watched[b] then
                -- No spell: the click announces instead (ActionManager PreClick).
                AM.Configure(btn, nil, nil)
                btn.sgbMember, btn.sgbBuff, btn.sgbWatch = row.m, b, true
            else
                AM.Configure(btn, row.m, b)
            end
            btn:Show()
            active[#active + 1] = btn
        end
    end
    for i = #rows + 1, #rowNames do
        local fs = rowNames[i]
        fs:Hide(); fs.bg:Hide(); fs.fade:Hide(); fs.accent:Hide(); fs.cls:Hide()
        fs.member = nil
    end
    frame.empty:ClearAllPoints()
    frame.empty:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(headerH + 4))
    frame.empty:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -(headerH + 4))
    frame.head:SetHeight(headerH - 4)

    if #rows == 0 then
        local msg = L["All buffs are up."]
        if #SM.known == 0 then
            msg = L["No group buff known."]
        elseif not GM.inGroup and not ns.db.showSolo then
            msg = L["Not in a group. Enable \"Also work when solo\" in the options (/sgb solo)."]
        end
        frame.empty:SetText(msg)
        frame.empty:Show()
    else
        frame.empty:Hide()
    end

    local bodyH = math.max(1, #rows) * rowH
    if #rows == 0 then
        local h = frame.empty:GetStringHeight()
        if type(h) == "number" then bodyH = math.max(bodyH, math.ceil(h) + 8) end
    end
    -- Optional parts (out of combat: the footer holds a secure button).
    local showNext = ns.db.showNextBar ~= false
    frame.nextBtn:SetShown(showNext)
    frame.skip:SetShown(showNext)
    frame.nextText:SetShown(showNext)
    frame.nextTarget:SetShown(showNext)
    frame.footLine:SetShown(showNext)
    frame.nextText:SetWidth(math.max(20, width - PAD * 2 - NEXT_W - 6 - SKIP_W - 18))
    frame.nextTarget:SetWidth(math.max(20, width - PAD * 2 - NEXT_W - 6 - SKIP_W - 18))
    frame.bar:SetShown(showProgress)
    frame:SetHeight(headerH + bodyH + (showNext and FOOTER_H or 10))
    UI.UpdateNext()
    UI.Refresh()
end

---------------------------------------------------------------------------
-- Show / hide / popup
---------------------------------------------------------------------------

function UI.Show(manual)
    if manual then manualOpen = true end
    if not frame then UI.Create() end
    if not frame then pendingShow = true; return end
    if InCombat() then pendingShow, pendingHide = true, false; return end
    frame:Show()
    if frame.Raise then frame:Raise() end
    UI.Layout()
end

function UI.Hide()
    manualOpen = false
    if not frame then return end
    if InCombat() then pendingHide, pendingShow = true, false; return end
    frame:Hide()
end

function ns.ToggleWindow()
    if frame and frame:IsShown() then UI.Hide() else UI.Show(true) end
end

-- Sound / on-screen message when something new needs a buff.
local lastNotify = 0
function UI.Notify()
    if GetTime() - lastNotify < 30 then return end -- no spam when several buffs expire together
    lastNotify = GetTime()
    if ns.db.notifySound and type(PlaySound) == "function" then
        local kit = SOUNDKIT and (SOUNDKIT.RAID_WARNING or SOUNDKIT.READY_CHECK) or 8959
        pcall(PlaySound, kit, "Master")
    end
    if ns.db.notifyScreen and UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(L["SmartGroupBuff: buffs to apply"], 1, 0.82, 0)
    end
end

-- Quiet condition in effect ("mounted", "taxi", "resting") or nil.
local function Check(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, r = pcall(fn, ...)
    return ok and Val(r) and true or false
end
function UI.Quiet()
    local db = ns.db
    if not db then return nil end
    if db.quietTaxi and Check(UnitOnTaxi, "player") then return "taxi" end
    if db.quietMounted and Check(IsMounted) then return "mounted" end
    if db.quietResting and Check(IsResting) then return "resting" end
    return nil
end
local wasQuiet = false

-- Decide whether the window must pop up or can close.
function UI.Evaluate()
    local needs, new = {}, false
    anyNeeds = false
    for _, m in ipairs(UI.VisibleMembers()) do
        for _, b in ipairs(BS.BuffsFor(m)) do
            if BS.Usable(m, b) and BS.NeedsAction(BS.GetState(m, b)) then
                local k = m.key .. ":" .. b.key
                needs[k] = true
                anyNeeds = true
                if not lastNeeds[k] then new = true end
            end
        end
    end
    lastNeeds = needs
    local quiet = UI.Quiet() ~= nil
    local resumed = wasQuiet and not quiet
    wasQuiet = quiet
    if quiet then
        if not manualOpen and frame and frame:IsShown() then UI.Hide() end
        return
    end
    if new or (resumed and anyNeeds) then
        if ns.db.autoPopup then UI.Show(false) end
        if new then UI.Notify() end
    end
    if not anyNeeds and ns.db.autoHide and not manualOpen and frame and frame:IsShown() then
        -- Leave the completed state visible for a moment.
        ns.Debounce("Interface.AutoHide", 2, function()
            if not anyNeeds and not manualOpen then UI.Hide() end
        end)
    end
end

---------------------------------------------------------------------------
-- Window creation
---------------------------------------------------------------------------

local function SavePosition()
    local p, _, rp, x, y = frame:GetPoint(1)
    if p then ns.db.point = { p, rp, x, y } end
end

local function RestorePosition()
    frame:ClearAllPoints()
    local pt = ns.db.point
    if pt then
        frame:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
    end
    frame:SetWidth(math.max(MIN_W, math.min(MAX_W, ns.db.width or ns.DEFAULT_WIDTH)))
end

function UI.ResetPosition()
    if not frame then return end
    if InCombat() then ns.Out(L["Not possible in combat."]); return end
    RestorePosition()
    UI.Layout()
end

local function SmallButton(parent, text, w)
    local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
    if not ok or not b then b = CreateFrame("Button", nil, parent) end
    b:SetSize(w, 18)
    b:SetText(text)
    local fs = b:GetFontString()
    if fs and STANDARD_TEXT_FONT then fs:SetFont(STANDARD_TEXT_FONT, 10, "") end
    return b
end

function UI.Create()
    if frame then return end
    if InCombat() then return end -- secure children: create out of combat only

    frame = CreateFrame("Frame", "SmartGroupBuffFrame", UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetFrameStrata("MEDIUM")
    if frame.SetToplevel then frame:SetToplevel(true) end -- comes above other MEDIUM frames when shown/clicked
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(MIN_W, 40, MAX_W, 2000)
    elseif frame.SetMinResize then
        frame:SetMinResize(MIN_W, 40)
        frame:SetMaxResize(MAX_W, 2000)
    end
    frame:SetHeight(HEADER_H + ROW_MIN_H + FOOTER_H)
    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        frame:SetBackdropColor(0.06, 0.06, 0.07, 0.9)
        frame:SetBackdropBorderColor(0.45, 0.45, 0.5, 1)
    end
    RestorePosition()

    -- Move (out of combat only).
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    -- A refused drag says why (combat / locked) instead of doing nothing.
    local lastRefusal = 0
    frame:SetScript("OnDragStart", function(self)
        local combat, locked = InCombat(), ns.db.locked
        ns.Log(string.format("[drag] start combat=%s locked=%s protected=%s",
            tostring(combat), tostring(locked), tostring(self.IsProtected and self:IsProtected())))
        if combat or locked then
            if GetTime() - lastRefusal > 3 then
                lastRefusal = GetTime()
                ns.Out(combat and L["Not possible in combat."] or L["Window locked: /sgb lock to unlock it."])
            end
            return
        end
        self.sgbMoving = true
        self:StartMoving()
    end)
    -- Stop only a move we started: StopMovingOrSizing on this frame (secure
    -- children) is a blocked action once combat has begun.
    frame:SetScript("OnDragStop", function(self)
        if not self.sgbMoving then return end
        self.sgbMoving = nil
        if InCombat() then pendingStop = true; return end
        self:StopMovingOrSizing()
        SavePosition()
    end)

    -- Header.
    -- Header: darker band with logo, title, combat marker and progress bar.
    frame.head = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    frame.head:SetPoint("TOPLEFT", 3, -3)
    frame.head:SetPoint("TOPRIGHT", -3, -3)
    frame.head:SetHeight(HEADER_H - 4)
    frame.head:SetColorTexture(0, 0, 0, 0.35)
    local headLine = frame:CreateTexture(nil, "BORDER")
    headLine:SetPoint("TOPLEFT", frame.head, "BOTTOMLEFT", 0, 0)
    headLine:SetPoint("TOPRIGHT", frame.head, "BOTTOMRIGHT", 0, 0)
    headLine:SetHeight(1)
    headLine:SetColorTexture(1, 0.82, 0, 0.25)

    frame.logo = frame:CreateTexture(nil, "ARTWORK")
    frame.logo:SetSize(16, 16)
    frame.logo:SetPoint("TOPLEFT", PAD - 2, -5)
    frame.logo:SetTexture("Interface\\AddOns\\" .. ns.name .. "\\Media\\icon")
    frame.title = MakeFont(frame, nil, "GameFontNormal")
    frame.title:SetPoint("LEFT", frame.logo, "RIGHT", 4, 0)
    frame.title:SetText("Buffs")
    frame.combat = MakeFont(frame, nil, "GameFontHighlightSmall")
    frame.combat:SetPoint("LEFT", frame.title, "RIGHT", 4, 0)
    frame.combat:SetTextColor(1, 0.5, 0)

    local close = CreateFrame("Button", nil, frame)
    close:SetSize(16, 16)
    close:SetPoint("TOPRIGHT", -5, -5)
    close:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
    close:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    close:SetScript("OnClick", function() UI.Hide() end)

    local gear = CreateFrame("Button", nil, frame)
    gear:SetSize(16, 16)
    gear:SetPoint("TOPRIGHT", close, "TOPLEFT", -2, 0)
    gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    gear:SetScript("OnClick", function() if ns.Options then ns.Options.Toggle() end end)
    gear:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Options")
        GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", HideTooltip)

    frame.filter = SmallButton(frame, "", 62)
    frame.filter:SetPoint("TOPRIGHT", gear, "TOPLEFT", -4, 1)
    frame.filter:SetScript("OnClick", function()
        ns.db.hidePresent = not ns.db.hidePresent
        UI.UpdateFilterText()
        UI.Layout()
    end)

    frame.bar = CreateFrame("StatusBar", nil, frame)
    frame.bar:SetPoint("TOPLEFT", PAD, -25)
    frame.bar:SetPoint("TOPRIGHT", -PAD, -25)
    frame.bar:SetHeight(11)
    frame.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    frame.bar:SetStatusBarColor(0.2, 0.8, 0.3)
    local barBg = frame.bar:CreateTexture(nil, "BACKGROUND")
    barBg:SetPoint("TOPLEFT", -1, 1)
    barBg:SetPoint("BOTTOMRIGHT", 1, -1)
    barBg:SetColorTexture(0, 0, 0, 0.6)
    frame.progress = MakeFont(frame.bar, 9)
    frame.progress:SetPoint("CENTER", frame.bar, "CENTER", 0, 0)

    frame.empty = MakeFont(frame, nil, "GameFontDisableSmall")
    frame.empty:SetJustifyH("CENTER")
    frame.empty:SetWordWrap(true)

    -- Footer: "next missing buff" (secure) and "next player".
    frame.footLine = frame:CreateTexture(nil, "BORDER")
    frame.footLine:SetPoint("BOTTOMLEFT", 4, FOOTER_H - 3)
    frame.footLine:SetPoint("BOTTOMRIGHT", -4, FOOTER_H - 3)
    frame.footLine:SetHeight(1)
    frame.footLine:SetColorTexture(1, 1, 1, 0.08)

    local nb = CreateFrame("Button", "SmartGroupBuffNextButton", frame, "SecureActionButtonTemplate")
    nb:SetSize(NEXT_W, NEXT_W)
    nb:SetPoint("BOTTOMLEFT", PAD, 6)
    Decorate(nb, 10)
    -- Soft pulsing halo while there is something to cast (option pulseNext).
    nb.glow = nb:CreateTexture(nil, "OVERLAY")
    nb.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    nb.glow:SetBlendMode("ADD")
    nb.glow:SetVertexColor(1, 0.82, 0.2)
    nb.glow:SetSize(NEXT_W * 1.9, NEXT_W * 1.9)
    nb.glow:SetPoint("CENTER")
    nb.glow:Hide()
    if nb.glow.CreateAnimationGroup then
        local ok, ag = pcall(nb.glow.CreateAnimationGroup, nb.glow)
        if ok and ag then
            ag:SetLooping("BOUNCE")
            local a = ag:CreateAnimation("Alpha")
            a:SetFromAlpha(0.15)
            a:SetToAlpha(0.8)
            a:SetDuration(0.9)
            nb.pulse = ag
        end
    end
    frame.nextBtn = nb

    frame.skip = SmallButton(frame, L["Next player"], SKIP_W)
    frame.skip:SetPoint("BOTTOMRIGHT", -PAD - 10, 11)
    frame.skip:SetScript("OnClick", UI.SkipPlayer)

    -- Two lines: spell, then "» target" in the target's class colour.
    frame.nextText = MakeFont(frame, nil, "GameFontHighlightSmall")
    frame.nextText:SetPoint("TOPLEFT", nb, "TOPRIGHT", 7, -2)
    frame.nextText:SetJustifyH("LEFT")
    frame.nextText:SetWordWrap(false)
    frame.nextTarget = MakeFont(frame, nil, "GameFontHighlightSmall")
    frame.nextTarget:SetPoint("TOPLEFT", frame.nextText, "BOTTOMLEFT", 0, -3)
    frame.nextTarget:SetJustifyH("LEFT")
    frame.nextTarget:SetWordWrap(false)

    -- Horizontal resize grip; icon size follows the width.
    local grip = CreateFrame("Button", nil, frame)
    frame.grip = grip
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function()
        if not InCombat() and not ns.db.locked then
            frame.sgbSizing = true
            frame:StartSizing("RIGHT")
        end
    end)
    grip:SetScript("OnMouseUp", function()
        if not frame.sgbSizing then return end
        frame.sgbSizing = nil
        if InCombat() then pendingStop = true; return end
        frame:StopMovingOrSizing()
        ns.db.width = frame:GetWidth()
        SavePosition()
        UI.Layout()
    end)
    local lastW = frame:GetWidth()
    frame:SetScript("OnSizeChanged", function(self, w)
        if math.abs((w or 0) - lastW) >= 1 then
            lastW = w
            ns.Debounce("Interface.Resize", 0.05, UI.Layout)
        end
    end)

    -- Countdown texts: refreshed every second while visible (cached data only).
    frame:SetScript("OnShow", function()
        if not ticker and C_Timer and type(C_Timer.NewTicker) == "function" then
            ticker = C_Timer.NewTicker(1, UI.Refresh)
        end
    end)
    frame:SetScript("OnHide", function(self)
        -- Hidden in the middle of a drag (auto-hide): end the move cleanly.
        if self.sgbMoving then
            self:StopMovingOrSizing()
            self.sgbMoving = nil
            SavePosition()
        end
        if ticker then ticker:Cancel(); ticker = nil end
        HideTooltip()
    end)

    UI.UpdateFilterText()
    UI.ApplySettings()
end

-- Scale and lock (scale changes are protected in combat: applied after).
function UI.ApplySettings()
    if not frame then return end
    UI.UpdateFilterText()
    frame.grip:SetShown(not ns.db.locked)
    if InCombat() then pendingLayout = true; return end
    local scale = ns.db.scale or 1
    if math.abs(frame:GetScale() - scale) > 0.001 then frame:SetScale(scale) end
end

function UI.UpdateFilterText()
    if frame then frame.filter:SetText(ns.db.hidePresent and L["Needed"] or L["All"]) end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

ns.On("LOGIN", function() UI.Create() end)

ns.On("BUFF_STATES_CHANGED", function()
    if not frame then UI.Create() end
    if frame then
        UI.UpdateFilterText()
        if frame:IsShown() then UI.Layout() else UI.UpdateNext() end
    end
    UI.Evaluate()
end)

ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() UI.Refresh() end)

-- Quiet conditions: re-evaluate only when one actually changes.
local function CheckQuiet()
    ns.Debounce("Interface.Quiet", 0.5, function()
        if (UI.Quiet() ~= nil) ~= wasQuiet then UI.Evaluate() end
    end)
end
ns.RegisterEvent("PLAYER_UPDATE_RESTING", CheckQuiet)
ns.RegisterEvent("PLAYER_CONTROL_LOST", CheckQuiet)
ns.RegisterEvent("PLAYER_CONTROL_GAINED", CheckQuiet)
ns.RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED", CheckQuiet)
-- Mounts are auras: covers clients without the mount event (cheap, debounced).
ns.RegisterEvent("UNIT_AURA", function(_, unit)
    if unit == "player" and ns.db and ns.db.quietMounted then CheckQuiet() end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if not frame then UI.Create() end
    if not frame then return end
    if pendingStop then
        pendingStop = false
        frame:StopMovingOrSizing()
        ns.db.width = frame:GetWidth()
        SavePosition()
        pendingLayout = true
    end
    if pendingShow then
        pendingShow = false
        frame:Show()
        pendingLayout = true
    elseif pendingHide then
        pendingHide = false
        frame:Hide()
    end
    UI.ApplySettings()
    if pendingLayout and frame:IsShown() then UI.Layout() else UI.UpdateNext() end
    pendingLayout = false
end)
