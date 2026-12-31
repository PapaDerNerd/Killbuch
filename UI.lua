-- Killbuch: Fenster und Meldungen
local ADDON, ns = ...
local Data, L, Book = ns.Data, ns.L, ns.Book
local UI = {}
ns.UI = UI

local ROW = 22
local ROWS_PER_PAGE = 19
local PAGE_INNER = 430         -- beschriebene Breite der rechten Seite
local GOLD = { 0.88, 0.67, 0.25 }
local INK = { 0.17, 0.09, 0.03 }
local RED = { 0.52, 0.10, 0.05 }
local GREEN = { 0.10, 0.36, 0.08 }

local window, zoneList, summary, scopeButton, typeButton, stateButtons
local right, chapter, progress, bar, pageText, previousButton, nextButton
local help, helpButton, stats, statsButton, titles, titlesButton, worn
local rows, headers = {}, {}
local mobs = {}                -- gefilterte Gegner des Kapitels
local page = 1
local selected = 0             -- 0 = alle Zonen
local filterState = "alle"     -- alle / offen / erledigt
local filterType = 0           -- 0 alle, 1 Elite, 2 Selten, 3 Boss, 4 Event
local search = ""
local sortKey, sortDown = "level", false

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

-- Schrift wie mit Tinte: dunkel und ohne Schatten
local function ink(fs, color, alpha)
    fs:SetShadowOffset(0, 0)
    fs:SetTextColor(color[1], color[2], color[3], alpha or 1)
    return fs
end

local function line(parent, alpha)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(INK[1], INK[2], INK[3], alpha)
    t:SetHeight(1)
    return t
end

-- Anklickbarer Text auf dem Papier, aktiv = rot und unterstrichen
local function link(parent, width, onClick, justify)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 20)
    b.label = ink(text(b, "GameFontHighlight", justify or "CENTER"), INK)
    b.label:SetAllPoints()
    b.underline = line(b, 0.7)
    b.underline:SetPoint("BOTTOMLEFT", 6, 1)
    b.underline:SetPoint("BOTTOMRIGHT", -6, 1)
    b.underline:Hide()
    function b:SetCaption(caption)
        self.caption = caption
        self.label:SetText(caption)
    end
    function b:SetActive(active)
        self.active = active
        self.underline:SetShown(active)
        ink(self.label, active and RED or INK)
    end
    b:SetScript("OnEnter", function(self) ink(self.label, RED) end)
    b:SetScript("OnLeave", function(self) ink(self.label, self.active and RED or INK) end)
    b:SetScript("OnClick", onClick)
    return b
end

local function createArrow(parent, direction, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(30, 30)
    local path = "Interface\\Buttons\\UI-SpellbookIcon-" .. (direction > 0 and "Next" or "Prev") .. "Page-"
    b:SetNormalTexture(path .. "Up")
    b:SetPushedTexture(path .. "Down")
    b:SetDisabledTexture(path .. "Disabled")
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    b:SetScript("OnClick", onClick)
    return b
end

-- Lesezeichen, das oben aus dem Buch schaut
local function ribbon(width, r, g, b, onClick)
    local f = CreateFrame("Button", nil, window)
    f:SetSize(width, 26)
    local cloth = f:CreateTexture(nil, "BACKGROUND")
    cloth:SetAllPoints()
    cloth:SetColorTexture(r, g, b, 1)
    local seam = f:CreateTexture(nil, "BORDER")
    seam:SetPoint("TOPLEFT")
    seam:SetPoint("TOPRIGHT")
    seam:SetHeight(2)
    seam:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.9)
    local hover = f:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.12)
    local label = text(f, "GameFontHighlightSmall", "CENTER")
    label:SetAllPoints()
    function f:SetCaption(caption)
        self.caption = caption
        label:SetText(caption)
    end
    f:SetScript("OnClick", onClick)
    return f
end

-- Schlanker Scrollbalken in Tintenfarbe
local function createSlider(parent)
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetOrientation("VERTICAL")
    slider:SetWidth(10)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(6, 40)
    thumb:SetVertexColor(INK[1], INK[2], INK[3], 0.45)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:SetValue(0)
    return slider
end

-- Liste, die nur die sichtbaren Zeilen zeichnet
local function createList(parent, width, height, setupRow, updateRow)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(width, height)
    list.items, list.rows = {}, {}
    local visible = math.floor(height / ROW)

    local slider = createSlider(list)
    slider:SetPoint("TOPRIGHT")
    slider:SetPoint("BOTTOMRIGHT")

    for i = 1, visible do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(width - 18, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        row.mark = row:CreateTexture(nil, "BACKGROUND")
        row.mark:SetAllPoints()
        row.mark:SetColorTexture(RED[1], RED[2], RED[3], 0.16)
        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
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
-- Hilfe, Statistik und Titel sind eigene Kapitel auf der rechten Seite
local function closeChapters()
    help:Hide()
    stats:Hide()
    titles:Hide()
end

local function openZone(id, atEnd)
    selected = id
    page = atEnd and math.huge or 1
    closeChapters()
    UI.Refresh()
end

local function zoneIndex(id)
    for i, item in ipairs(zoneList.items) do
        if item.id == id then return i end
    end
    return 0
end

-- Zone wechseln = umblättern, je nach Reihenfolge im Inhaltsverzeichnis vor oder zurück
local function turnToZone(id, atEnd)
    local from, to = zoneIndex(selected), zoneIndex(id)
    if from == to and right:IsShown() then return end
    Book.Turn(to >= from and 1 or -1, function() openZone(id, atEnd) end)
end

local function setupZoneRow(row)
    row.name = text(row, "GameFontHighlight")
    row.name:SetPoint("LEFT", 6, 0)
    row.name:SetWidth(320)
    row.count = text(row, "GameFontHighlight", "RIGHT")
    row.count:SetPoint("RIGHT", -6, 0)
    row:SetScript("OnClick", function(self)
        if self.item and not self.item.header then turnToZone(self.item.id) end
    end)
end

local function updateZoneRow(row, item)
    row.mark:SetShown(item.id == selected)
    row:EnableMouse(not item.header)
    if item.header then
        row.name:SetText(item.header)
        ink(row.name, RED)
        row.count:SetText("")
        return
    end
    row.name:SetText(item.name)
    row.count:SetText(item.done .. "/" .. item.total)
    local complete = item.total > 0 and item.done == item.total
    local alpha = (complete or item.done > 0) and 1 or 0.62
    ink(row.name, complete and GREEN or INK, alpha)
    ink(row.count, complete and GREEN or INK, alpha)
end

local function buildZones()
    local fields, dungeons, events, foes, extras = {}, {}, {}, {}, {}
    for id, zone in pairs(Data.zones) do
        local done, total = ns.Progress(zone.entries)
        local target = zone.extra and extras or zone.foe and foes or zone.event and events or zone.dungeon and dungeons or fields
        target[#target + 1] = { id = id, name = zone.name, done = done, total = total }
    end
    local function byName(a, b)
        if a.name ~= b.name then return a.name < b.name end
        return tostring(a.id) < tostring(b.id)
    end
    table.sort(fields, byName)
    table.sort(dungeons, byName)
    table.sort(events, byName)
    local done, total = ns.Progress(Data.Counted())
    local items = { { id = 0, name = L.ALL_ENEMIES, done = done, total = total } }
    if #fields > 0 then items[#items + 1] = { header = L.ZONES } end
    for _, z in ipairs(fields) do items[#items + 1] = z end
    if #dungeons > 0 then items[#items + 1] = { header = L.DUNGEONS } end
    for _, z in ipairs(dungeons) do items[#items + 1] = z end
    if #events > 0 then items[#items + 1] = { header = L.EVENTS } end
    for _, z in ipairs(events) do items[#items + 1] = z end
    if #foes > 0 then items[#items + 1] = { header = L.FOES } end
    for _, z in ipairs(foes) do items[#items + 1] = z end
    if #extras > 0 then items[#items + 1] = { header = L.EXTRAS } end
    for _, z in ipairs(extras) do items[#items + 1] = z end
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

local COLUMNS = { -- x, Breite
    name = { 22, 170 }, level = { 196, 44 }, rank = { 242, 72 }, first = { 316, 68 }, count = { 384, 44 },
}

local function setupMobRow(row)
    row.check = row:CreateTexture(nil, "ARTWORK")
    row.check:SetSize(16, 16)
    row.check:SetPoint("LEFT", 2, 0)
    row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    for key, column in pairs(COLUMNS) do
        local fs = text(row, "GameFontHighlightSmall", key == "count" and "RIGHT" or "LEFT")
        fs:SetPoint("LEFT", column[1], 0)
        fs:SetWidth(column[2])
        row[key] = fs
    end
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
    local rule = line(row, 0.13)
    rule:SetPoint("BOTTOMLEFT")
    rule:SetPoint("BOTTOMRIGHT")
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
    row.check:SetShown(done)
    row.name:SetText(entry.name)
    row.level:SetText(levelText(entry))
    row.rank:SetText(ns.RANKS[entry.rank] or (entry.zone.event and L.TYPE_EVENT) or "")
    row.first:SetText(done and day(item.first) or "–")
    row.count:SetText(done and (item.n .. "×") or "–")
    local alpha = done and 1 or 0.58
    for key in pairs(COLUMNS) do ink(row[key], key == "rank" and RED or INK, alpha) end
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
local function pageCount() return math.max(1, math.ceil(#mobs / ROWS_PER_PAGE)) end

local function neighbourZone(step)
    local i = zoneIndex(selected) + step
    while zoneList.items[i] and zoneList.items[i].header do i = i + step end
    return zoneList.items[i] and zoneList.items[i].id
end

local function drawPage()
    local pages = pageCount()
    page = math.max(1, math.min(page, pages))
    for i, row in ipairs(rows) do
        local item = mobs[(page - 1) * ROWS_PER_PAGE + i]
        row.item = item
        if item then updateMobRow(row, item) end
        row:SetShown(item ~= nil)
    end
    pageText:SetText(L.PAGE:format(page, pages))
    previousButton:SetEnabled(page > 1 or neighbourZone(-1) ~= nil)
    nextButton:SetEnabled(page < pages or neighbourZone(1) ~= nil)
end

-- Eine Seite weiter. Am Ende des Kapitels geht es mit der nächsten Zone weiter.
local function turnPage(step, stayInZone)
    local target = page + step
    if target >= 1 and target <= pageCount() then
        Book.Turn(step, function() page = target; drawPage() end)
    elseif not stayInZone then
        local id = neighbourZone(step)
        if id then
            turnToZone(id, step < 0)
            zoneList:ScrollTo(zoneIndex(id))
        end
    end
end

function UI.Refresh(toFirstPage)
    if not window or not window:IsShown() then return end
    if toFirstPage then page = 1 end
    zoneList:SetItems(buildZones())
    mobs = buildMobs()
    drawPage()

    local zone = Data.zones[selected]
    local done, total = ns.Progress(zone and zone.entries or Data.Counted())
    chapter:SetText(zone and zone.name or L.ALL_ENEMIES)
    local titleID = zone and selected or "all"
    if ns.Titles.IsEarned(titleID) then
        progress:SetText(L.PROGRESS_TITLE:format(done, total, ns.Titles.Name(titleID)))
    else
        progress:SetText(L.PROGRESS:format(done, total, ns.Decimal(total > 0 and done / total * 100 or 0)))
    end
    bar:SetMinMaxValues(0, math.max(1, total))
    bar:SetValue(done)

    local sum = 0
    for _, k in pairs(ns.Kills()) do sum = sum + k.n end
    if Data.ready then
        summary:SetText(sum == 1 and L.TOTAL_ONE or L.TOTAL:format(sum))
    else
        summary:SetText(L.LOADING)
    end

    local wornTitle = ns.Titles.Worn()
    worn:SetText(wornTitle and L.WORN:format(UnitName("player") or "", wornTitle) or "")

    ns.Stats.Refresh()
    ns.Titles.Refresh()
    scopeButton:SetCaption(ns.IsAccountScope() and L.SCOPE_ACCOUNT or L.SCOPE_CHAR)
    typeButton:SetCaption(L.TYPE:format(TYPES[filterType]))
    typeButton:SetActive(filterType ~= 0)
    for key, b in pairs(stateButtons) do b:SetActive(key == filterState) end
    for key, h in pairs(headers) do
        h.label:SetText(h.title .. (key == sortKey and (sortDown and " -" or " +") or ""))
    end
end

------------------------------------------------------------------ Hilfe
-- Eigenes Kapitel auf der rechten Seite
local function createHelp()
    help = CreateFrame("Frame", nil, window)
    help:SetPoint("TOPLEFT", Book.SPINE, -Book.PAGE_TOP)
    help:SetSize(Book.PAGE_WIDTH, Book.PAGE_HEIGHT)
    local title = ink(text(help, "QuestTitleFont", "CENTER"), RED)
    title:SetPoint("TOP", 6, -20)
    title:SetText(L.HELP_BUTTON)
    local scroll = CreateFrame("ScrollFrame", nil, help)
    scroll:SetPoint("TOPLEFT", 32, -52)
    scroll:SetPoint("BOTTOMRIGHT", -40, 52)
    local slider = createSlider(help)
    slider:SetPoint("TOPRIGHT", -22, -52)
    slider:SetPoint("BOTTOMRIGHT", -22, 52)
    slider:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)
    help:EnableMouseWheel(true)
    help:SetScript("OnMouseWheel", function(_, delta) slider:SetValue(slider:GetValue() - delta * 50) end)
    local reportButton = button(help, 160, L.REPORT_BUTTON, function() UI.ShowReport() end)
    reportButton:SetPoint("BOTTOM", 6, 18)
    local width = Book.PAGE_WIDTH - 32 - 40 - 8
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width, 10)
    scroll:SetScrollChild(content)

    local lines = {}
    for _, section in ipairs(L.HELP) do
        for i, font in ipairs({ "GameFontNormal", "GameFontHighlight" }) do
            local fs = ink(text(content, font), i == 1 and RED or INK)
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
        content:SetHeight(y)
        local hidden = math.max(0, y - (Book.PAGE_HEIGHT - 104))
        slider:SetMinMaxValues(0, hidden)
        slider:SetShown(hidden > 0)
        slider:SetValue(0)
        right:Hide()
        helpButton:SetCaption(L.HELP_BACK)
    end)
    help:SetScript("OnHide", function()
        right:Show()
        helpButton:SetCaption(L.HELP_BUTTON)
    end)
    help:Hide()
end

local function toggleChapter(chapterPage)
    local open = not chapterPage:IsShown()
    Book.Turn(open and 1 or -1, function()
        closeChapters()
        chapterPage:SetShown(open)
    end)
end

local function createStats()
    stats = ns.Stats.CreatePage(window, { ink = ink, text = text, line = line, link = link,
        arrow = createArrow, INK = INK, RED = RED })
    stats:SetScript("OnShow", function()
        right:Hide()
        ns.Stats.Reset()
        ns.Stats.Refresh()
        statsButton:SetCaption(L.HELP_BACK)
    end)
    stats:SetScript("OnHide", function()
        right:Show()
        statsButton:SetCaption(L.STATS)
    end)
    stats:Hide()
end

local function createTitles()
    titles = ns.Titles.CreatePage(window, { ink = ink, text = text, list = createList, INK = INK, RED = RED },
        function(id)
            turnToZone(id)
            zoneList:ScrollTo(zoneIndex(id))
        end)
    titles:SetScript("OnShow", function()
        right:Hide()
        ns.Titles.Refresh(true)
        titlesButton:SetCaption(L.HELP_BACK)
    end)
    titles:SetScript("OnHide", function()
        right:Show()
        titlesButton:SetCaption(L.TITLES)
    end)
    titles:Hide()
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
    report:SetSize(490, ns.CURSEFORGE_URL and 255 or 220)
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
local function createHeader(key, title)
    local column = COLUMNS[key]
    local h = CreateFrame("Button", nil, right)
    h:SetSize(column[2] + (key == "first" and 6 or 0), 18)
    h:SetPoint("TOPLEFT", column[1], -66)
    h.title = title
    h.label = ink(text(h, "GameFontNormalSmall", key == "count" and "RIGHT" or "LEFT"), RED)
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

-- Linke Seite: Titel, Suche, Filter und Inhaltsverzeichnis
local function createLeftPage()
    local left = CreateFrame("Frame", nil, window)
    left:SetPoint("TOPLEFT", 48, -Book.PAGE_TOP - 18)
    left:SetSize(406, Book.PAGE_HEIGHT - 36)

    local title = ink(text(left, "QuestTitleFont", "CENTER"), RED)
    title:SetPoint("TOP", 0, -2)
    title:SetText(L.TITLE)
    summary = ink(text(left, "GameFontHighlightSmall", "CENTER"), INK, 0.75)
    summary:SetPoint("TOP", 0, -25)
    worn = ink(text(left, "GameFontHighlightSmall", "CENTER"), RED, 0.9)
    worn:SetPoint("TOP", 0, -39)
    worn:SetWidth(400)

    local edit = CreateFrame("EditBox", nil, left)
    edit:SetFontObject("GameFontHighlight")
    edit:SetTextColor(INK[1], INK[2], INK[3])
    edit:SetShadowOffset(0, 0)
    edit:SetSize(250, 22)
    edit:SetPoint("TOPLEFT", 4, -52)
    edit:SetAutoFocus(false)
    local under = line(left, 0.5)
    under:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", -2, 0)
    under:SetPoint("TOPRIGHT", edit, "BOTTOMRIGHT", 0, 0)
    local hint = ink(text(edit, "GameFontHighlight"), INK, 0.45)
    hint:SetPoint("LEFT", 0, 0)
    hint:SetText(L.SEARCH)
    edit:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnTextChanged", function(self)
        local new = ns.Lower(self:GetText() or "")
        hint:SetShown(new == "")
        if new == search then return end
        search = new
        closeChapters()
        UI.Refresh(true)
    end)

    typeButton = link(left, 140, function()
        filterType = (filterType + 1) % 5
        closeChapters()
        -- In einer normalen Zone gibt es keine Event-Gegner: auf "Alle Gegner" springen
        local zone = Data.zones[selected]
        if filterType == TYPE_EVENT and selected ~= 0 and not (zone and zone.event) then
            turnToZone(0)
        else
            UI.Refresh(true)
        end
    end)
    typeButton:SetPoint("TOPRIGHT", 0, -52)
    stateButtons = {}
    for i, def in ipairs({ { "alle", L.STATE_ALL }, { "offen", L.STATE_OPEN }, { "erledigt", L.STATE_DONE } }) do
        local b = link(left, 130, function()
            filterState = def[1]
            closeChapters()
            UI.Refresh(true)
        end)
        b:SetPoint("TOPLEFT", (i - 1) * 138, -82)
        b:SetCaption(def[2])
        stateButtons[def[1]] = b
    end
    local rule = line(left, 0.35)
    rule:SetPoint("TOPLEFT", 0, -108)
    rule:SetPoint("TOPRIGHT", 0, -108)

    zoneList = createList(left, 406, 440, setupZoneRow, updateZoneRow)
    zoneList:SetPoint("TOPLEFT", 0, -116)
end

-- Rechte Seite: Kapitel mit den Gegnern der Zone
local function createRightPage()
    right = CreateFrame("Frame", nil, window)
    right:SetPoint("TOPLEFT", Book.SPINE + 30, -Book.PAGE_TOP - 18)
    right:SetSize(PAGE_INNER, Book.PAGE_HEIGHT - 36)

    chapter = ink(text(right, "QuestTitleFont", "CENTER"), RED)
    chapter:SetPoint("TOP", 0, -2)
    chapter:SetWidth(PAGE_INNER)
    progress = ink(text(right, "GameFontHighlightSmall", "CENTER"), INK, 0.8)
    progress:SetPoint("TOP", 0, -28)
    progress:SetWidth(PAGE_INNER)
    bar = CreateFrame("StatusBar", nil, right)
    bar:SetPoint("TOPLEFT", 90, -46)
    bar:SetPoint("TOPRIGHT", -90, -46)
    bar:SetHeight(6)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(RED[1], RED[2], RED[3], 0.85)
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(INK[1], INK[2], INK[3], 0.18)

    createHeader("name", L.HEAD_NAME)
    createHeader("level", L.HEAD_LEVEL)
    createHeader("first", L.HEAD_FIRST)
    createHeader("count", L.HEAD_COUNT)
    local rule = line(right, 0.45)
    rule:SetPoint("TOPLEFT", 0, -85)
    rule:SetPoint("TOPRIGHT", 0, -85)
    for i = 1, ROWS_PER_PAGE do
        local row = CreateFrame("Button", nil, right)
        row:SetSize(PAGE_INNER, ROW)
        row:SetPoint("TOPLEFT", 0, -88 - (i - 1) * ROW)
        setupMobRow(row)
        rows[i] = row
    end

    pageText = ink(text(right, "GameFontHighlightSmall", "CENTER"), INK, 0.75)
    pageText:SetPoint("BOTTOM", 0, 6)
    previousButton = createArrow(right, -1, function() turnPage(-1) end)
    previousButton:SetPoint("BOTTOMLEFT", 0, -4)
    nextButton = createArrow(right, 1, function() turnPage(1) end)
    nextButton:SetPoint("BOTTOMRIGHT", 0, -4)
    right:EnableMouseWheel(true)
    right:SetScript("OnMouseWheel", function(_, delta) turnPage(delta > 0 and -1 or 1, true) end)
end

local function createWindow()
    window = CreateFrame("Frame", "KillbuchFrame", UIParent)
    window:SetSize(Book.WIDTH, Book.HEIGHT)
    window:SetPoint("CENTER", 0, -10)
    window:SetFrameStrata("HIGH")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    tinsert(UISpecialFrames, "KillbuchFrame") -- Esc schließt
    Book.Create(window)

    scopeButton = ribbon(170, 0.42, 0.07, 0.05, function() ns.ToggleScope() end)
    scopeButton:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -70, -2)
    helpButton = ribbon(90, 0.10, 0.19, 0.34, function() toggleChapter(help) end)
    helpButton:SetPoint("RIGHT", scopeButton, "LEFT", -12, 0)
    helpButton:SetCaption(L.HELP_BUTTON)
    statsButton = ribbon(100, 0.10, 0.27, 0.12, function() toggleChapter(stats) end)
    statsButton:SetPoint("RIGHT", helpButton, "LEFT", -12, 0)
    statsButton:SetCaption(L.STATS)
    titlesButton = ribbon(80, 0.29, 0.12, 0.33, function() toggleChapter(titles) end)
    titlesButton:SetPoint("RIGHT", statsButton, "LEFT", -12, 0)
    titlesButton:SetCaption(L.TITLES)

    createLeftPage()
    createRightPage()
    createHelp()
    createStats()
    createTitles()

    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 4, 4)
    close:SetFrameLevel(window:GetFrameLevel() + 120)
    window:Hide()
end

function UI.Toggle()
    if not window then createWindow() end
    if window:IsShown() then window:Hide() return end
    local zone = Data.CurrentZone()
    if filterType ~= TYPE_EVENT and zone and Data.zones[zone] then selected = zone end
    closeChapters()
    window:Show()
    UI.Refresh(true)
    zoneList:ScrollTo(zoneIndex(selected))
end

function UI.ShowHelp()
    if not window or not window:IsShown() then UI.Toggle() end
    closeChapters()
    help:Show()
end

function UI.ShowStats()
    if not window or not window:IsShown() then UI.Toggle() end
    closeChapters()
    stats:Show()
end

function UI.ShowTitles()
    if not window or not window:IsShown() then UI.Toggle() end
    closeChapters()
    titles:Show()
end

------------------------------------------------------------------ Meldungen
local toast
local function showToast(heading, info, seconds, sound)
    if not toast then
        toast = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        toast:SetSize(390, 58)
        toast:SetPoint("TOP", 0, -150)
        toast:SetFrameStrata("HIGH")
        backdrop(toast, 0.09, 0.07, 0.05, 0.95)
        local icon = toast:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("LEFT", 12, 0)
        icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        toast.title = text(toast, "GameFontNormal")
        toast.title:SetPoint("TOPLEFT", 58, -13)
        toast.title:SetWidth(320)
        toast.info = text(toast, "GameFontHighlightSmall")
        toast.info:SetPoint("BOTTOMLEFT", 58, 13)
        toast.info:SetWidth(320)
        toast:SetScript("OnUpdate", function(self, elapsed)
            self.left = self.left - elapsed
            if self.left <= 0 then self:Hide() else self:SetAlpha(math.min(1, self.left)) end
        end)
    end
    toast.title:SetText(heading)
    toast.info:SetText(info)
    toast.left = seconds
    toast:SetAlpha(1)
    toast:Show()
    PlaySound(sound, "Master")
end

-- Erster Kill eines Gegners
function UI.Toast(entry, done, total)
    showToast(L.TOAST_NEW:format(entry.name), entry.zone.name .. "  " .. done .. "/" .. total, 4,
        878) -- Quest abgeschlossen
end

-- Gebiet komplett
function UI.TitleToast(name, place)
    showToast(name, L.TOAST_TITLE:format(place), 8, 888) -- Stufenaufstieg
end
