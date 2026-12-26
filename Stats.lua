-- Killbuch: Statistik für Tag, Woche und Monat
local ADDON, ns = ...
local Data, L, Book = ns.Data, ns.L, ns.Book
local Stats = {}
ns.Stats = Stats

local WIDTH = 430
local CHART_HEIGHT, CHART_TOP = 92, 192
local MAX_BARS, TOP = 31, 5

local mode = "day"      -- day / week / month
local anchor            -- Zeitpunkt (mittags) im gezeigten Zeitraum
local page, paper

------------------------------------------------------------------ Aufzeichnen
local function dayKey(stamp) return date("%Y-%m-%d", stamp) end

local function dayOf(store, stamp)
    local key = dayKey(stamp)
    local day = store.days[key]
    if not day then
        day = { n = 0, new = 0, ids = {}, hours = {} }
        store.days[key] = day
    end
    return day
end

function Stats.Record(store, id, stamp, isNew)
    local day = dayOf(store, stamp)
    day.n = day.n + 1
    if isNew then day.new = day.new + 1 end
    day.ids[id] = (day.ids[id] or 0) + 1
    local hour = tonumber(date("%H", stamp))
    day.hours[hour] = (day.hours[hour] or 0) + 1
end

-- Ältere Kills haben nur ersten und letzten Zeitpunkt. Was daraus sicher ist, übernehmen.
function Stats.Prepare(store)
    if store.days then return end
    store.days = {}
    store.daysSince = time()
    for id, k in pairs(store.kills) do
        local first = dayOf(store, k.first)
        local sameDay = dayKey(k.first) == dayKey(k.last)
        local n = sameDay and k.n or 1
        first.n, first.new = first.n + n, first.new + 1
        first.ids[id] = (first.ids[id] or 0) + n
        if not sameDay then
            local last = dayOf(store, k.last)
            last.n = last.n + 1
            last.ids[id] = (last.ids[id] or 0) + 1
        end
    end
end

------------------------------------------------------------------ Rechnen
-- Immer mittags rechnen, damit die Zeitumstellung keinen Tag verschluckt
local function noon(year, month, day) return time({ year = year, month = month, day = day, hour = 12 }) end

local function fromKey(key)
    local y, m, d = key:match("(%d+)-(%d+)-(%d+)")
    return noon(tonumber(y), tonumber(m), tonumber(d))
end

local function addDays(stamp, n)
    local d = date("*t", stamp)
    return noon(d.year, d.month, d.day + n)
end

local function today() return addDays(time(), 0) end

-- Erster Tag und Anzahl der Tage des Zeitraums
local function range(which, stamp)
    local d = date("*t", stamp)
    if which == "week" then return noon(d.year, d.month, d.day - (d.wday + 5) % 7), 7 end
    if which == "month" then
        return noon(d.year, d.month, 1), date("*t", noon(d.year, d.month + 1, 0)).day
    end
    return noon(d.year, d.month, d.day), 1
end

local function shift(which, stamp, step)
    local first = range(which, stamp)
    if which == "month" then
        local d = date("*t", first)
        return noon(d.year, d.month + step, 1)
    end
    return addDays(first, step * (which == "week" and 7 or 1))
end

local function describe(id)
    local entry = Data.byId[id]
    if entry then return entry, entry.name, entry.zone.name end
    local info = KillbuchDB.learned[id]
    return id, info and info.name or L.UNKNOWN_ENEMY:format(id), L.UNKNOWN_ZONE
end

local function ranking(counts)
    local list = {}
    for name, n in pairs(counts) do list[#list + 1] = { name = name, n = n } end
    table.sort(list, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.name < b.name
    end)
    return list
end

function Stats.Summary(store, which, stamp)
    local first, count = range(which, stamp)
    local result = { first = first, days = count, n = 0, new = 0, kinds = 0, bars = {} }
    local kinds, mobs, zones = {}, {}, {}
    for i = 1, count do
        local dayStamp = addDays(first, i - 1)
        local day = store.days[dayKey(dayStamp)]
        if which ~= "day" then
            result.bars[i] = { n = day and day.n or 0, new = day and day.new or 0, stamp = dayStamp }
        end
        if day then
            result.n, result.new = result.n + day.n, result.new + day.new
            for id, n in pairs(day.ids) do
                local kind, name, zone = describe(id)
                if not kinds[kind] then
                    kinds[kind] = true
                    result.kinds = result.kinds + 1
                end
                mobs[name] = (mobs[name] or 0) + n
                zones[zone] = (zones[zone] or 0) + n
            end
        end
        if which == "day" then
            for hour = 0, 23 do result.bars[hour + 1] = { n = day and day.hours[hour] or 0, hour = hour } end
        end
    end
    result.mobs, result.zones = ranking(mobs), ranking(zones)
    return result
end

function Stats.Records(store)
    local keys, total = {}, 0
    local best
    for key, day in pairs(store.days) do
        if day.n > 0 then
            keys[#keys + 1] = key
            total = total + day.n
            if not best or day.n > best.n or (day.n == best.n and key < best.key) then best = { n = day.n, key = key } end
        end
    end
    table.sort(keys)
    local streak, longest, previous = 0, 0
    for _, key in ipairs(keys) do
        local stamp = fromKey(key)
        streak = previous and dayKey(addDays(previous, 1)) == key and streak + 1 or 1
        longest = math.max(longest, streak)
        previous = stamp
    end
    -- Die Serie läuft noch, wenn du heute oder gestern gejagt hast
    if previous and previous < addDays(today(), -1) then streak = 0 end
    return { best = best, bestStamp = best and fromKey(best.key),
        average = #keys > 0 and total / #keys or 0, streak = streak, longest = longest }
end

------------------------------------------------------------------ Texte
local function isoWeek(monday)
    local thursday = date("*t", addDays(monday, 3))
    return math.floor((thursday.yday - 1) / 7) + 1
end

local function periodText(which, summary)
    local d = date("*t", summary.first)
    if which == "month" then return L.MONTHS[d.month] .. " " .. d.year end
    if which == "week" then
        return L.WEEK_OF:format(isoWeek(summary.first), date(L.DATE_SHORT, summary.first),
            date(L.DATE, addDays(summary.first, 6)))
    end
    return L.WEEKDAYS[(d.wday + 5) % 7 + 1] .. ", " .. date(L.DATE, summary.first)
end

local function barLabel(which, bar, i)
    if which == "week" then return L.WEEKDAYS_SHORT[i] end
    if which == "month" then return (i == 1 or i % 5 == 0) and tostring(i) or "" end
    return bar.hour % 6 == 0 and L.HOUR:format(bar.hour) or ""
end

------------------------------------------------------------------ Seite
local function isCurrent() return range(mode, anchor) == range(mode, time()) end

local function draw()
    local store = ns.Store()
    local summary = Stats.Summary(store, mode, anchor)
    local before = Stats.Summary(store, mode, shift(mode, anchor, -1))
    page.period:SetText(periodText(mode, summary))
    for key, tab in pairs(page.tabs) do tab:SetActive(key == mode) end
    page.next:SetEnabled(not isCurrent())

    for key, figure in pairs(page.figures) do
        figure.value:SetText(summary[key])
        figure.before:SetText(L.BEFORE[mode]:format(before[key]))
    end

    local highest = 1
    for _, bar in ipairs(summary.bars) do highest = math.max(highest, bar.n) end
    local step = WIDTH / #summary.bars
    for i, column in ipairs(page.bars) do
        local bar = summary.bars[i]
        column.bar = bar
        column:SetShown(bar ~= nil)
        if bar then
            column:ClearAllPoints()
            column:SetPoint("TOPLEFT", page.inner, "TOPLEFT", (i - 1) * step, -CHART_TOP)
            column:SetSize(step, CHART_HEIGHT + 16)
            column.fill:SetSize(math.max(2, step * 0.7), math.max(1, bar.n / highest * (CHART_HEIGHT - 14)))
            local empty = bar.n == 0
            column.fill:SetAlpha(empty and 0.25 or 0.85)
            -- Zahlen nur, wenn sie nebeneinander Platz haben
            column.count:SetText(not empty and mode == "week" and bar.n or "")
            column.label:SetText(barLabel(mode, bar, i))
        end
    end
    page.highest:SetText(mode ~= "week" and summary.n > 0 and L.PEAK:format(highest) or "")

    for i = 1, TOP do
        for key, rows in pairs(page.top) do
            local item = summary[key][i]
            rows[i].name:SetText(item and (i .. ". " .. item.name) or "")
            rows[i].count:SetText(item and (item.n .. "×") or "")
        end
    end
    page.empty:SetShown(summary.n == 0)

    local records = Stats.Records(store)
    page.records[1]:SetText(records.best and L.RECORD_DAY:format(date(L.DATE, records.bestStamp), records.best.n) or "")
    page.records[2]:SetText(records.best and L.RECORD_AVERAGE:format(ns.Decimal(records.average)) or "")
    page.records[3]:SetText(records.best and L.RECORD_STREAK:format(records.streak, records.longest) or "")
    local partial = dayKey(before.first) < dayKey(store.daysSince)
    page.note:SetText(partial and L.STATS_PARTIAL:format(date(L.DATE, store.daysSince)) or "")
end

function Stats.Refresh()
    if page and page:IsShown() then draw() end
end

-- Beim Öffnen immer der heutige Tag
function Stats.Reset()
    mode, anchor = "day", today()
end

local function go(step)
    if step > 0 and isCurrent() then return end
    Book.Turn(step, function()
        anchor = shift(mode, anchor, step)
        draw()
    end)
end

local function showBar(column)
    local bar = column.bar
    if not bar then return end
    GameTooltip:SetOwner(column, "ANCHOR_TOP")
    if bar.hour then
        GameTooltip:AddLine(L.HOUR_RANGE:format(bar.hour, bar.hour + 1), 1, 1, 1)
    else
        GameTooltip:AddLine(periodText("day", { first = bar.stamp }), 1, 1, 1)
    end
    GameTooltip:AddLine(L.BAR_KILLS:format(bar.n), 0.8, 0.8, 0.8)
    if bar.new and bar.new > 0 then GameTooltip:AddLine(L.BAR_NEW:format(bar.new), 0.4, 0.9, 0.4) end
    if bar.stamp and bar.n > 0 then GameTooltip:AddLine(L.BAR_CLICK, 0.88, 0.67, 0.25) end
    GameTooltip:Show()
end

local function createBar(i)
    local column = CreateFrame("Button", nil, page.inner)
    column.fill = column:CreateTexture(nil, "ARTWORK")
    column.fill:SetPoint("BOTTOM", 0, 16)
    column.fill:SetColorTexture(paper.RED[1], paper.RED[2], paper.RED[3], 1)
    column.count = paper.ink(paper.text(column, "GameFontHighlightSmall", "CENTER"), paper.INK)
    column.count:SetPoint("BOTTOM", column.fill, "TOP", 0, 1)
    column.label = paper.ink(paper.text(column, "GameFontHighlightSmall", "CENTER"), paper.INK, 0.75)
    column.label:SetPoint("BOTTOM", 0, 0)
    local hover = column:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(paper.INK[1], paper.INK[2], paper.INK[3], 0.08)
    column:SetScript("OnEnter", showBar)
    column:SetScript("OnLeave", function() GameTooltip:Hide() end)
    column:SetScript("OnClick", function(self)
        local bar = self.bar
        if not bar or not bar.stamp or bar.n == 0 then return end
        GameTooltip:Hide()
        Book.Turn(1, function()
            mode, anchor = "day", bar.stamp
            draw()
        end)
    end)
    page.bars[i] = column
end

function Stats.CreatePage(window, tools)
    paper = tools
    local ink, text, line, link = paper.ink, paper.text, paper.line, paper.link
    page = CreateFrame("Frame", nil, window)
    page:SetPoint("TOPLEFT", Book.SPINE, -Book.PAGE_TOP)
    page:SetSize(Book.PAGE_WIDTH, Book.PAGE_HEIGHT)
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function(_, delta) go(delta > 0 and -1 or 1) end)
    local inner = CreateFrame("Frame", nil, page)
    inner:SetPoint("TOPLEFT", 30, -18)
    inner:SetSize(WIDTH, Book.PAGE_HEIGHT - 36)
    page.inner = inner

    local title = ink(text(inner, "QuestTitleFont", "CENTER"), paper.RED)
    title:SetPoint("TOP", 0, -2)
    title:SetText(L.STATS)

    page.tabs = {}
    for i, key in ipairs({ "day", "week", "month" }) do
        local tab = link(inner, 130, function()
            mode = key
            if anchor > today() then anchor = today() end
            draw()
        end)
        tab:SetPoint("TOPLEFT", 8 + (i - 1) * 142, -34)
        tab:SetCaption(L.PERIODS[key])
        page.tabs[key] = tab
    end
    page.previous = paper.arrow(inner, -1, function() go(-1) end)
    page.previous:SetPoint("TOPLEFT", 0, -58)
    page.next = paper.arrow(inner, 1, function() go(1) end)
    page.next:SetPoint("TOPRIGHT", 0, -58)
    page.period = ink(text(inner, "GameFontHighlight", "CENTER"), paper.INK)
    page.period:SetPoint("TOP", 0, -66)

    page.figures = {}
    for i, key in ipairs({ "n", "new", "kinds" }) do
        local figure = {}
        local x = (i - 1) * WIDTH / 3
        for part, spec in pairs({ value = { "QuestTitleFont", -96, 1 }, label = { "GameFontHighlightSmall", -120, 1 },
            before = { "GameFontHighlightSmall", -135, 0.6 } }) do
            local fs = ink(text(inner, spec[1], "CENTER"), part == "value" and paper.RED or paper.INK, spec[3])
            fs:SetPoint("TOPLEFT", x, spec[2])
            fs:SetWidth(WIDTH / 3)
            figure[part] = fs
        end
        figure.label:SetText(L.FIGURES[key])
        page.figures[key] = figure
    end

    page.highest = ink(text(inner, "GameFontHighlightSmall", "RIGHT"), paper.INK, 0.6)
    page.highest:SetPoint("TOPRIGHT", 0, -CHART_TOP + 14)
    local axis = line(inner, 0.45)
    axis:SetPoint("TOPLEFT", 0, -CHART_TOP - CHART_HEIGHT)
    axis:SetPoint("TOPRIGHT", 0, -CHART_TOP - CHART_HEIGHT)
    page.bars = {}
    for i = 1, MAX_BARS do createBar(i) end
    page.empty = ink(text(inner, "GameFontHighlight", "CENTER"), paper.INK, 0.6)
    page.empty:SetPoint("TOP", 0, -CHART_TOP - 34)
    page.empty:SetText(L.STATS_EMPTY)

    page.top = { mobs = {}, zones = {} }
    for i, key in ipairs({ "mobs", "zones" }) do
        local x = (i - 1) * 222
        local head = ink(text(inner, "GameFontNormal"), paper.RED)
        head:SetPoint("TOPLEFT", x, -318)
        head:SetText(L.TOP[key])
        for row = 1, TOP do
            local name = ink(text(inner, "GameFontHighlightSmall"), paper.INK)
            name:SetPoint("TOPLEFT", x, -320 - row * 18)
            name:SetWidth(164)
            local count = ink(text(inner, "GameFontHighlightSmall", "RIGHT"), paper.INK)
            count:SetPoint("TOPLEFT", x + 166, -320 - row * 18)
            count:SetWidth(42)
            page.top[key][row] = { name = name, count = count }
        end
    end

    local rule = line(inner, 0.35)
    rule:SetPoint("TOPLEFT", 0, -442)
    rule:SetPoint("TOPRIGHT", 0, -442)
    page.records = {}
    for i = 1, 3 do
        local fs = ink(text(inner, "GameFontHighlight"), paper.INK)
        fs:SetPoint("TOPLEFT", 0, -434 - i * 20)
        page.records[i] = fs
    end
    page.note = ink(text(inner, "GameFontHighlightSmall"), paper.INK, 0.6)
    page.note:SetPoint("TOPLEFT", 0, -524)
    page.note:SetWidth(WIDTH)

    Stats.Reset()
    return page
end
