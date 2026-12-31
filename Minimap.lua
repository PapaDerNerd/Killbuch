-- Killbuch: Knopf an der Minimap
local ADDON, ns = ...
local Data, L = ns.Data, ns.L
local button

local function place()
    local angle = math.rad(KillbuchDB.minimap.angle)
    local radius = Minimap:GetWidth() / 2 + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function followCursor()
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local x, y = GetCursorPosition()
    KillbuchDB.minimap.angle = math.deg(math.atan2(y / scale - my, x / scale - mx)) % 360
    place()
end

local function showTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(L.TITLE, 1, 0.82, 0)
    if Data.ready then
        local zone = Data.zones[Data.CurrentZone() or -1]
        if zone then
            GameTooltip:AddDoubleLine(zone.name, ("%d/%d"):format(ns.Progress(zone.entries)), 1, 1, 1, 0.4, 0.9, 0.4)
        end
        GameTooltip:AddDoubleLine(ns.IsAccountScope() and L.MM_PROGRESS_ACCOUNT or L.MM_PROGRESS_CHAR,
            ("%d/%d"):format(ns.Progress(Data.Counted())),
            1, 1, 1, 0.4, 0.9, 0.4)
    else
        GameTooltip:AddLine(L.LOADING, 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.MM_LEFT, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L.MM_RIGHT, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L.MM_DRAG, 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

function ns.CreateMinimapButton()
    KillbuchDB.minimap = KillbuchDB.minimap or { angle = 200 }
    button = CreateFrame("Button", "KillbuchMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetSize(24, 24)
    back:SetPoint("CENTER")
    back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    button:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then
            ns.ToggleScope()
            showTooltip(self)
        else
            GameTooltip:Hide()
            ns.UI.Toggle()
        end
    end)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", followCursor)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    place()
    button:SetShown(not KillbuchDB.minimap.hide)
end

function ns.ToggleMinimapButton()
    KillbuchDB.minimap.hide = not KillbuchDB.minimap.hide
    button:SetShown(not KillbuchDB.minimap.hide)
    ns.Chat(KillbuchDB.minimap.hide and L.MM_HIDDEN or L.MM_SHOWN)
end
