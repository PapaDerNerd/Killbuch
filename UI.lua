-- Killbuch: Fenster und Meldungen
local ADDON, ns = ...
local Data, L = ns.Data, ns.L
local UI = {}
ns.UI = UI

local WIDTH, HEIGHT = 780, 540
local ROW = 22
local GOLD = { 0.88, 0.67, 0.25 }

local window, zoneList, mobList, summary, bar, barText, scopeButton, typeButton, stateButtons
local help, helpButton
local selected = 0             -- 0 = alle Zonen
local filterState = "alle"     -- alle / offen / erledigt
local filterType = 0           -- 0 alle, 1 Elite, 2 Selten, 3 Boss, 4 Event
local search = ""
local sortKey, sortDown = "level", false
local headers = {}

local TYPES = { [0] = L.TYPE_ALL, L.RANK_ELITE, L.RANK_RARE, L.RANK_BOSS, L.TYPE_EVENT }
local TYPE_EVENT = 4
local TYPE_RANKS = { { [1] = true, [2] = true }, { [2] = true, [4] = true }, { [3] = true } }

------------------------------------------------------------------ Bausteine
local function backdrop(frame, r, g, b, a)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(r, g, b, a)
    frame:SetBackdropBorderColor(0.45, 0.35, 0.2, 1)
end

local function text(parent, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function button(parent, width, label, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
end

-- Liste, die nur die sichtbaren Zeilen zeichnet
local function createList(parent, width, height, setupRow, updateRow)
    local list = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    list:SetSize(width, height)
    backdrop(list, 0.04, 0.03, 0.02, 0.9)
    list.items, list.rows = {}, {}
    local visible = math.floor((height - 10) / ROW)

    local slider = CreateFrame("Slider", nil, list)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPRIGHT", -5, -6)
    slider:SetPoint("BOTTOMRIGHT", -5, 6)
    slider:SetWidth(10)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(8, 36)
    thumb:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.7)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:SetValue(0)

    for i = 1, visible do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(width - 26, ROW)
        row:SetPoint("TOPLEFT", 6, -5 - (i - 1) * ROW)
        row.mark = row:CreateTexture(nil, "BACKGROUND")
        row.mark:SetAllPoints()
        row.mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.22)
        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.08)
        setupRow(row)
        list.rows[i] = row
    end

    function list:Draw()
        local offset = math.floor(slider:GetValue() + 0.5)
        for i, row in ipairs(self.rows) do
            local item = self.items[i + offset]
            row.item = item
            if item then
                updateRow(row, item)
                row:Show()
            else
                row:Hide()
            end
        end
    end

    function list:SetItems(items, toTop)
        self.items = items
        local max = math.max(0, #items - visible)
        slider:SetMinMaxValues(0, max)
        if toTop then slider:SetValue(0) elseif slider:GetValue() > max then slider:SetValue(max) end
        slider:SetShown(max > 0)
        self:Draw()
    end

    function list:ScrollTo(index)
        local max = math.max(0, #self.items - visible)
        slider:SetValue(math.max(0, math.min(max, index - math.floor(visible / 2))))
    end

    slider:SetScript("OnValueChanged", function() list:Draw() end)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        slider:SetValue(slider:GetValue() - delta * 3)
    end)
    return list
end

local function levelText(entry)
    if not entry.lo and not entry.hi then return "??" end
    local lo, hi = entry.lo or entry.hi, entry.hi or entry.lo
    return lo == hi and tostring(lo) or (lo .. "-" .. hi)
end

local function day(stamp) return date(L.DATE, stamp) end

------------------------------------------------------------------ Zonenliste
local function setupZoneRow(row)
    row.name = text(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 6, 0)
    row.name:SetWidth(138)
    row.count = text(row, "GameFontHighlightSmall", "RIGHT")
    row.count:SetPoint("RIGHT", -4, 0)
    row:SetScript("OnClick", function(self)
        if not self.item or self.item.header then return end
        selected = self.item.id
        UI.Refresh(true)
    end)
end

local function updateZoneRow(row, item)
    row.mark:SetShown(item.id == selected)
    row:EnableMouse(not item.header)
    if item.header then
        row.name:SetText(item.header)
        row.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        row.count:SetText("")
        return
    end
    row.name:SetText(item.name)
    row.count:SetText(item.done .. "/" .. item.total)
    if item.total > 0 and item.done == item.total then
        row.name:SetTextColor(0.4, 0.9, 0.4)
        row.count:SetTextColor(0.4, 0.9, 0.4)
    else
        local shade = item.done > 0 and 1 or 0.6
        row.name:SetTextColor(shade, shade, shade)
        row.count:SetTextColor(shade, shade, shade)
    end
end

local function buildZones()
    local fields, dungeons, events = {}, {}, {}
    for id, zone in pairs(Data.zones) do
        local done, total = ns.Progress(zone.entries)
        local target = zone.event and events or zone.dungeon and dungeons or fields
        target[#target + 1] = { id = id, name = zone.name, done = done, total = total }
    end
    local function byName(a, b)
        if a.name ~= b.name then return a.name < b.name end
        return tostring(a.id) < tostring(b.id)
    end
    table.sort(fields, byName)
    table.sort(dungeons, byName)
    table.sort(events, byName)
    local done, total = ns.Progress(Data.entries)
    local items = { { id = 0, name = L.ALL_ENEMIES, done = done, total = total } }
    if #fields > 0 then items[#items + 1] = { header = L.ZONES } end
    for _, z in ipairs(fields) do items[#items + 1] = z end
    if #dungeons > 0 then items[#items + 1] = { header = L.DUNGEONS } end
    for _, z in ipairs(dungeons) do items[#items + 1] = z end
    if #events > 0 then items[#items + 1] = { header = L.EVENTS } end
    for _, z in ipairs(events) do items[#items + 1] = z end
    return items
end

------------------------------------------------------------------ Gegnerliste
local function showRowTooltip(row)
    local item = row.item
    if not item then return end
    local entry = item.entry
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(entry.name, 1, 1, 1)
    local rank = ns.RANKS[entry.rank]
    GameTooltip:AddLine(L.LEVEL:format(levelText(entry)) .. (rank and (", " .. rank) or ""), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(entry.zone.name, 0.8, 0.8, 0.8)
    if entry.place then GameTooltip:AddLine(entry.place, 0.8, 0.8, 0.8) end
    if item.n > 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(L.FIRST_KILL, date(L.DATETIME, item.first), 1, 1, 1, 0.4, 0.9, 0.4)
        GameTooltip:AddDoubleLine(L.LAST_KILL, date(L.DATETIME, item.last), 1, 1, 1, 0.4, 0.9, 0.4)
        GameTooltip:AddDoubleLine(L.KILLED, item.n .. "×", 1, 1, 1, 0.4, 0.9, 0.4)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.CLICK_WAYPOINT, GOLD[1], GOLD[2], GOLD[3])
    GameTooltip:AddLine(L.RIGHTCLICK_WAYPOINT, GOLD[1], GOLD[2], GOLD[3])
    GameTooltip:Show()
end

local function setupMobRow(row)
    row.check = row:CreateTexture(nil, "ARTWORK")
    row.check:SetSize(16, 16)
    row.check:SetPoint("LEFT", 4, 0)
    row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    row.name = text(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 26, 0)
    row.name:SetWidth(218)
    row.level = text(row, "GameFontHighlightSmall")
    row.level:SetPoint("LEFT", 250, 0)
    row.level:SetWidth(50)
    row.rank = text(row, "GameFontHighlightSmall")
    row.rank:SetPoint("LEFT", 304, 0)
    row.rank:SetWidth(72)
    row.first = text(row, "GameFontHighlightSmall")
    row.first:SetPoint("LEFT", 380, 0)
    row.first:SetWidth(72)
    row.count = text(row, "GameFontHighlightSmall", "RIGHT")
    row.count:SetPoint("LEFT", 454, 0)
    row.count:SetWidth(52)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then
            ns.ClearWaypoint()
        elseif self.item then
            ns.SetWaypoint(self.item.entry)
        end
    end)
    row:SetScript("OnEnter", showRowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function updateMobRow(row, item)
    local entry, done = item.entry, item.n > 0
    row.mark:Hide()
    row.check:SetShown(done)
    row.name:SetText(entry.name)
    row.level:SetText(levelText(entry))
    row.rank:SetText(ns.RANKS[entry.rank] or (entry.zone.event and L.TYPE_EVENT) or "")
    row.first:SetText(done and day(item.first) or "–")
    row.count:SetText(done and (item.n .. "×") or "–")
    local shade = done and 1 or 0.45
    row.name:SetTextColor(shade, shade, shade)
    row.level:SetTextColor(shade, shade, shade)
    row.first:SetTextColor(shade, shade, shade)
    row.count:SetTextColor(shade, shade, shade)
    if done then row.rank:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) else row.rank:SetTextColor(0.5, 0.42, 0.25) end
end

local SORT = {
    name = function(i) return i.entry.name end,
    level = function(i) return i.entry.lo or i.entry.hi or 99 end,
    first = function(i) return i.first or 0 end,
    count = function(i) return i.n end,
}

local function buildMobs()
    local kills = ns.Kills()
    local source = selected == 0 and Data.entries or (Data.zones[selected] and Data.zones[selected].entries) or {}
    local ranks = TYPE_RANKS[filterType]
    local items = {}
    for _, entry in ipairs(source) do
        if (not ranks or ranks[entry.rank]) and (filterType ~= TYPE_EVENT or entry.zone.event) and (search == "" or entry.search:find(search, 1, true)) then
            local n, first, last = ns.EntryKills(entry, kills)
            if filterState == "alle" or (filterState == "offen") == (n == 0) then
                items[#items + 1] = { entry = entry, n = n, first = first, last = last }
            end
        end
    end
    local value = SORT[sortKey]
    table.sort(items, function(a, b)
        local x, y = value(a), value(b)
        if x ~= y then
            if sortDown then return x > y end
            return x < y
        end
        if a.entry.name ~= b.entry.name then return a.entry.name < b.entry.name end
        return a.entry.ids[1] < b.entry.ids[1]
    end)
    return items
end

------------------------------------------------------------------ Auffrischen
function UI.Refresh(toTop)
    if not window or not window:IsShown() then return end
    zoneList:SetItems(buildZones())
    mobList:SetItems(buildMobs(), toTop)

    local zone = Data.zones[selected]
    local done, total = ns.Progress(zone and zone.entries or Data.entries)
    bar:SetMinMaxValues(0, math.max(1, total))
    bar:SetValue(done)
    local percent = total > 0 and done / total * 100 or 0
    barText:SetText(("%s: %d / %d (%.1f %%)"):format(zone and zone.name or L.ALL_ENEMIES, done, total, percent))

    local sum = 0
    for _, k in pairs(ns.Kills()) do sum = sum + k.n end
    if Data.ready then
        summary:SetText(sum == 1 and L.TOTAL_ONE or L.TOTAL:format(sum))
    else
        summary:SetText(L.LOADING)
    end

    scopeButton:SetText(ns.IsAccountScope() and L.SCOPE_ACCOUNT or L.SCOPE_CHAR)
    typeButton:SetText(L.TYPE:format(TYPES[filterType]))
    for key, b in pairs(stateButtons) do b:SetEnabled(key ~= filterState) end
    for key, h in pairs(headers) do
        h.label:SetText(h.title .. (key == sortKey and (sortDown and " |cffffffff-|r" or " |cffffffff+|r") or ""))
    end
end

------------------------------------------------------------------ Hilfe
-- Liegt über Suche und Listen, das Buch darunter bleibt, wie es war.
local function createHelp()
    help = CreateFrame("Frame", nil, window, "BackdropTemplate")
    help:SetPoint("TOPLEFT", 10, -44)
    help:SetPoint("BOTTOMRIGHT", -10, 10)
    help:SetFrameLevel(window:GetFrameLevel() + 50)
    help:EnableMouse(true)
    backdrop(help, 0.05, 0.04, 0.03, 1)
    local scroll = CreateFrame("ScrollFrame", nil, help, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -12)
    scroll:SetPoint("BOTTOMRIGHT", -34, 44)
    local reportButton = button(help, 160, L.REPORT_BUTTON, function() UI.ShowReport() end)
    reportButton:SetPoint("BOTTOM", 0, 12)
    local width = WIDTH - 20 - 16 - 34 - 10
    local page = CreateFrame("Frame", nil, scroll)
    page:SetSize(width, 10)
    scroll:SetScrollChild(page)

    local lines = {}
    for _, section in ipairs(L.HELP) do
        for i, font in ipairs({ "GameFontNormal", "GameFontHighlight" }) do
            local fs = text(page, font)
            fs:SetWordWrap(true)
            fs:SetWidth(width)
            fs:SetSpacing(2)
            fs:SetText(section[i])
            lines[#lines + 1] = { fs = fs, gap = i == 1 and 5 or 20 }
        end
    end
    -- Höhen stehen erst fest, wenn die Seite sichtbar ist
    help:SetScript("OnShow", function()
        local y = 0
        for _, line in ipairs(lines) do
            line.fs:ClearAllPoints()
            line.fs:SetPoint("TOPLEFT", 0, -y)
            y = y + line.fs:GetStringHeight() + line.gap
        end
        page:SetHeight(y)
        scroll:SetVerticalScroll(0)
        helpButton:SetText(L.HELP_BACK)
    end)
    help:SetScript("OnHide", function() helpButton:SetText(L.HELP_BUTTON) end)
    help:Hide()
end

------------------------------------------------------------------ Fehler melden
local report

-- Feld, dessen Inhalt man nur kopieren kann
local function createCopyField(parent)
    local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    edit:SetSize(440, 22)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEscapePressed", function() report:Hide() end)
    edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    edit:SetScript("OnTextChanged", function(self, byUser)
        if not byUser then return end
        self:SetText(self.value)
        self:HighlightText()
    end)
    function edit:SetValue(value)
        self.value = value
        self:SetText(value)
        self:SetCursorPosition(0)
    end
    return edit
end

local function createReport()
    report = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    report:SetSize(490, ns.CURSEFORGE_URL and 280 or 220)
    report:SetPoint("CENTER")
    report:SetFrameStrata("DIALOG")
    report:EnableMouse(true)
    backdrop(report, 0.09, 0.07, 0.05, 1)
    local title = text(report, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -18)
    title:SetText(L.REPORT_TITLE)
    local close = CreateFrame("Button", nil, report, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() report:Hide() end)

    local function paragraph(font, content, anchor, gap)
        local fs = text(report, font)
        fs:SetWordWrap(true)
        fs:SetWidth(450)
        fs:SetSpacing(3)
        fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -gap)
        fs:SetText(content)
        return fs
    end
    local steps = paragraph("GameFontHighlight", L.REPORT_STEPS, title, 12)
    report.link = createCopyField(report)
    report.link:SetPoint("TOPLEFT", steps, "BOTTOMLEFT", 6, -12)
    local privacy = paragraph("GameFontDisableSmall", L.REPORT_PRIVACY, report.link, 10)
    if ns.CURSEFORGE_URL then
        local other = paragraph("GameFontHighlight", L.REPORT_CURSEFORGE, privacy, 14)
        local field = createCopyField(report)
        field:SetPoint("TOPLEFT", other, "BOTTOMLEFT", 6, -6)
        field:SetValue(ns.CURSEFORGE_URL)
    end
end

function UI.ShowReport()
    if not report then createReport() end
    report.link:SetValue(ns.ReportURL())
    report:Show()
    report.link:SetFocus()
    report.link:HighlightText()
end

------------------------------------------------------------------ Fenster
local function createHeader(key, title, x, width, justify)
    local h = CreateFrame("Button", nil, window)
    h:SetSize(width, 18)
    h:SetPoint("TOPLEFT", mobList, "TOPLEFT", 6 + x, 18)
    h.title = title
    h.label = text(h, "GameFontNormalSmall", justify)
    h.label:SetAllPoints()
    h:SetScript("OnClick", function()
        if sortKey == key then
            sortDown = not sortDown
        else
            sortKey, sortDown = key, key == "first" or key == "count"
        end
        UI.Refresh(true)
    end)
    headers[key] = h
end

local function createWindow()
    window = CreateFrame("Frame", "KillbuchFrame", UIParent, "BackdropTemplate")
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER")
    window:SetFrameStrata("HIGH")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    backdrop(window, 0.09, 0.07, 0.05, 0.97)
    tinsert(UISpecialFrames, "KillbuchFrame") -- Esc schließt

    local icon = window:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 14, -10)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    local title = text(window, "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    title:SetText(L.TITLE)
    summary = text(window, "GameFontDisableSmall")
    summary:SetPoint("LEFT", title, "RIGHT", 12, -1)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    scopeButton = button(window, 160, "", function() ns.ToggleScope() end)
    scopeButton:SetPoint("TOPRIGHT", -40, -12)

    helpButton = button(window, 80, L.HELP_BUTTON, function() help:SetShown(not help:IsShown()) end)
    helpButton:SetPoint("RIGHT", scopeButton, "LEFT", -8, 0)

    -- Suche und Filter
    local edit = CreateFrame("EditBox", nil, window, "SearchBoxTemplate")
    edit:SetSize(190, 20)
    edit:SetPoint("TOPLEFT", 22, -48)
    edit:SetAutoFocus(false)
    edit:HookScript("OnTextChanged", function(self)
        local new = ns.Lower(self:GetText() or "")
        if new == search then return end
        search = new
        UI.Refresh(true)
    end)
    stateButtons = {}
    local x = 232
    for _, def in ipairs({ { "alle", L.STATE_ALL }, { "offen", L.STATE_OPEN }, { "erledigt", L.STATE_DONE } }) do
        local b = button(window, 80, def[2], function() filterState = def[1]; UI.Refresh(true) end)
        b:SetPoint("TOPLEFT", x, -47)
        stateButtons[def[1]] = b
        x = x + 84
    end
    typeButton = button(window, 120, "", function()
        filterType = (filterType + 1) % 5
        -- In einer normalen Zone gibt es keine Event-Gegner: auf "Alle Gegner" springen
        local zone = Data.zones[selected]
        if filterType == TYPE_EVENT and not (zone and zone.event) then selected = 0 end
        UI.Refresh(true)
    end)
    typeButton:SetPoint("TOPLEFT", x + 12, -47)

    -- Listen: 220 + 534 breit
    local listHeight = HEIGHT - 98 - 44
    zoneList = createList(window, 220, listHeight, setupZoneRow, updateZoneRow)
    zoneList:SetPoint("TOPLEFT", 10, -98)
    mobList = createList(window, 534, listHeight, setupMobRow, updateMobRow)
    mobList:SetPoint("TOPLEFT", 236, -98)
    createHeader("name", L.HEAD_NAME, 26, 218)
    createHeader("level", L.HEAD_LEVEL, 250, 50)
    createHeader("first", L.HEAD_FIRST, 380, 80)
    createHeader("count", L.HEAD_COUNT, 460, 46, "RIGHT")

    -- Fortschritt
    bar = CreateFrame("StatusBar", nil, window)
    bar:SetPoint("BOTTOMLEFT", 14, 14)
    bar:SetPoint("BOTTOMRIGHT", -14, 14)
    bar:SetHeight(18)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.25, 0.6, 0.2)
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0, 0, 0, 0.6)
    barText = text(bar, "GameFontHighlightSmall", "CENTER")
    barText:SetPoint("CENTER")
    createHelp()
    window:Hide()
end

function UI.Toggle()
    if not window then createWindow() end
    if window:IsShown() then window:Hide() return end
    local zone = Data.CurrentZone()
    if filterType ~= TYPE_EVENT and zone and Data.zones[zone] then selected = zone end
    help:Hide()
    window:Show()
    UI.Refresh(true)
    for i, item in ipairs(zoneList.items) do
        if item.id == selected then zoneList:ScrollTo(i) break end
    end
end

function UI.ShowHelp()
    if not window or not window:IsShown() then UI.Toggle() end
    help:Show()
end

------------------------------------------------------------------ Meldung beim ersten Kill
local toast
function UI.Toast(entry, done, total)
    if not toast then
        toast = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        toast:SetSize(340, 58)
        toast:SetPoint("TOP", 0, -150)
        toast:SetFrameStrata("HIGH")
        backdrop(toast, 0.09, 0.07, 0.05, 0.95)
        local icon = toast:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("LEFT", 12, 0)
        icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        toast.title = text(toast, "GameFontNormal")
        toast.title:SetPoint("TOPLEFT", 58, -13)
        toast.title:SetWidth(270)
        toast.info = text(toast, "GameFontHighlightSmall")
        toast.info:SetPoint("BOTTOMLEFT", 58, 13)
        toast.info:SetWidth(270)
        toast:SetScript("OnUpdate", function(self, elapsed)
            self.left = self.left - elapsed
            if self.left <= 0 then self:Hide() else self:SetAlpha(math.min(1, self.left)) end
        end)
    end
    local complete = done == total
    toast.title:SetText((complete and L.TOAST_COMPLETE or L.TOAST_NEW):format(entry.name))
    toast.info:SetText(entry.zone.name .. "  " .. done .. "/" .. total)
    toast.left = complete and 7 or 4
    toast:SetAlpha(1)
    toast:Show()
    PlaySound(complete and 888 or 878, "Master") -- Stufenaufstieg / Quest abgeschlossen
end
