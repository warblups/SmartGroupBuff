-- SmartGroupBuff - Minimap button
-- Left-click: buff window. Right-click: options. Drag: move around the
-- minimap (angle saved in SmartGroupBuffDB.minimapAngle). Hidden with the
-- "minimapButton" option. Plain button, no library: the only OnUpdate runs
-- while the button is being dragged.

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

local function ShowTooltip(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("SmartGroupBuff", 1, 1, 1)
    GameTooltip:AddLine(L["Left-click: buff window"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Right-click: options"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Drag: move this button"], 0.8, 0.8, 0.8)
    GameTooltip:Show()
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

    btn:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            if ns.Options then ns.Options.Toggle() end
        elseif ns.ToggleWindow then
            ns.ToggleWindow()
        end
    end)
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
    if ns.db.minimapButton then
        Create()
        if btn then Place(); btn:Show() end
    elseif btn then
        btn:Hide()
    end
end

ns.On("LOGIN", MB.Update)
