-- SmartGroupBuff - Minimap button
-- Left-click: buff window. Right-click: options. Drag: move around the
-- minimap (angle saved in SmartGroupBuffDB.minimapAngle). Hidden with the
-- "minimapButton" option.
-- If another addon already loaded LibDataBroker-1.1 + LibDBIcon-1.0 (Leatrix
-- Plus, Questie...), the button is registered through them, so minimap button
-- collectors (Leatrix "combine addon buttons"...) handle it like any other.
-- Otherwise: plain button, no library; its only OnUpdate runs while dragged.

local ADDON_NAME, ns = ...
local L = ns.L

local MB = {}
ns.MinimapButton = MB

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local ICON = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\icon"
local btn

local function Place()
    if not btn then return end
    local a = math.rad(ns.db.minimapAngle or 220)
    local r = (Minimap:GetWidth() or 140) / 2 + 5
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function DragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    if not (mx and cx and scale and scale > 0) then return end
    ns.db.minimapAngle = math.floor(math.deg(atan2(cy / scale - my, cx / scale - mx)) + 0.5) % 360
    Place()
end

local function FillTooltip(tt)
    tt:AddLine("SmartGroupBuff", 1, 1, 1)
    tt:AddLine(L["Left-click: buff window"], 0.8, 0.8, 0.8)
    tt:AddLine(L["Right-click: options"], 0.8, 0.8, 0.8)
    tt:AddLine(L["Drag: move this button"], 0.8, 0.8, 0.8)
end

local function ShowTooltip(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    FillTooltip(GameTooltip)
    GameTooltip:Show()
end

local function OnClick(_, mouse)
    if mouse == "RightButton" then
        if ns.Options then ns.Options.Toggle() end
    elseif ns.ToggleWindow then
        ns.ToggleWindow()
    end
end

---------------------------------------------------------------------------
-- LibDBIcon path (only when the libraries are already loaded by another addon)
---------------------------------------------------------------------------

local dbIcon -- LibDBIcon-1.0 when used

local function LibIcon()
    if dbIcon ~= nil then return dbIcon or nil end
    dbIcon = false
    if type(LibStub) ~= "table" and type(LibStub) ~= "function" then return nil end
    local ok1, ldb = pcall(LibStub, "LibDataBroker-1.1", true)
    local ok2, icon = pcall(LibStub, "LibDBIcon-1.0", true)
    if not (ok1 and ldb and ok2 and icon and type(icon.Register) == "function") then return nil end
    local obj = ldb:NewDataObject(ADDON_NAME, {
        type = "launcher",
        text = "SmartGroupBuff",
        icon = ICON,
        OnClick = OnClick,
        OnTooltipShow = FillTooltip,
    })
    if not obj then return nil end
    -- LibDBIcon keeps its position (degrees) in this table.
    ns.db.minimapIcon = ns.db.minimapIcon or { minimapPos = ns.db.minimapAngle or 220 }
    ns.db.minimapIcon.hide = not ns.db.minimapButton
    local ok = pcall(icon.Register, icon, ADDON_NAME, obj, ns.db.minimapIcon)
    if not ok then return nil end
    ns.Log("[minimap] LibDBIcon button")
    dbIcon = icon
    return icon
end

local function Create()
    if btn or not Minimap then return end
    btn = CreateFrame("Button", "SmartGroupBuffMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 6, -5)
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    btn:SetScript("OnClick", OnClick)
    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", DragUpdate)
        if GameTooltip then GameTooltip:Hide() end
    end)
    btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    btn:SetScript("OnEnter", ShowTooltip)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

-- Show/hide and place according to the settings.
function MB.Update()
    if not ns.db then return end
    local icon = LibIcon()
    if icon then
        ns.db.minimapIcon.hide = not ns.db.minimapButton
        if ns.db.minimapButton then icon:Show(ADDON_NAME) else icon:Hide(ADDON_NAME) end
        return
    end
    if ns.db.minimapButton then
        Create()
        if btn then Place(); btn:Show() end
    elseif btn then
        btn:Hide()
    end
end

ns.On("LOGIN", MB.Update)
