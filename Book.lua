-- Killbuch: aufgeschlagenes Buch und umblätternde Seite
local ADDON, ns = ...
local Book = {}
ns.Book = Book

local MEDIA = "Interface\\AddOns\\Killbuch\\Textures\\"

Book.WIDTH, Book.HEIGHT = 1000, 640
Book.PAGE_WIDTH, Book.PAGE_HEIGHT = 478, 596
Book.PAGE_TOP = 20              -- Abstand Einband - Seite
Book.SPINE = 500                -- Buchmitte

local DURATION, FADE = 0.55, 0.12
local LIFT = 30                 -- so weit hebt sich die freie Kante
local SOUND_TURN = 836          -- Umblättern

local sheet, paper, shade, shadow
local job                       -- laufendes Umblättern

local function shape(texture, side, width, lift)
    texture:ClearAllPoints()
    if side > 0 then
        texture:SetPoint("TOPLEFT", Book.SPINE, -Book.PAGE_TOP)
    else
        texture:SetPoint("TOPRIGHT", sheet, "TOPLEFT", Book.SPINE, -Book.PAGE_TOP)
    end
    texture:SetSize(math.max(1, width), Book.PAGE_HEIGHT)
    if texture.SetVertexOffset then
        -- Ecken: 1 oben links, 2 unten links, 3 oben rechts, 4 unten rechts
        local left, right = side < 0 and lift or 0, side > 0 and lift or 0
        texture:SetVertexOffset(1, 0, left)
        texture:SetVertexOffset(2, 0, -left)
        texture:SetVertexOffset(3, 0, right)
        texture:SetVertexOffset(4, 0, -right)
    end
end

-- turn: 0 = Blatt liegt rechts, 1 = Blatt liegt links
local function pose(turn)
    local angle = turn * math.pi
    local side = angle < math.pi / 2 and 1 or -1
    local flat = math.abs(math.cos(angle))
    local width, lift = Book.PAGE_WIDTH * flat, LIFT * math.sin(angle)
    shape(paper, side, width, lift)
    shape(shade, side, width, lift)
    shape(shadow, side, math.min(Book.PAGE_WIDTH, width * 1.12 + 10), 0)
    if side > 0 then paper:SetTexCoord(0, 1, 0, 1) else paper:SetTexCoord(1, 0, 0, 1) end
    shade:SetColorTexture(0.12, 0.06, 0, 0.42 * (1 - flat))
    shadow:SetColorTexture(0, 0, 0, 0.28 * math.sin(angle))
end

local function finish()
    local done = job
    job = nil
    sheet:Hide()
    if done and done.change then done.change() end
end

local function onUpdate(_, elapsed)
    job.time = job.time + elapsed
    local t = math.min(1, job.time / DURATION)
    local eased = t * t * (3 - 2 * t)
    pose(job.direction > 0 and eased or 1 - eased)
    if t < 1 then return end
    -- Rückwärts verdeckt das Blatt die rechte Seite erst jetzt ganz: Inhalt tauschen
    if job.change then
        local change = job.change
        job.change = nil
        change()
    end
    local fade = (job.time - DURATION) / FADE
    if fade >= 1 then finish() else sheet:SetAlpha(1 - fade) end
end

function Book.Create(window)
    local cover = window:CreateTexture(nil, "BACKGROUND")
    cover:SetAllPoints()
    cover:SetTexture(MEDIA .. "Book.tga")

    sheet = CreateFrame("Frame", nil, window)
    sheet:SetAllPoints()
    sheet:SetFrameLevel(window:GetFrameLevel() + 100)
    sheet:EnableMouse(true) -- während des Blätterns keine Klicks auf die Seiten
    shadow = sheet:CreateTexture(nil, "BACKGROUND")
    paper = sheet:CreateTexture(nil, "ARTWORK")
    paper:SetTexture(MEDIA .. "Page.tga")
    shade = sheet:CreateTexture(nil, "OVERLAY")
    sheet:SetScript("OnUpdate", onUpdate)
    sheet:SetScript("OnHide", function() if job then finish() end end)
    sheet:Hide()
end

-- direction: 1 = vorblättern, -1 = zurückblättern. change ändert den Seiteninhalt.
function Book.Turn(direction, change)
    if job then finish() end
    PlaySound(SOUND_TURN, "Master")
    if KillbuchDB.noAnimation then
        change()
        return
    end
    job = { time = 0, direction = direction }
    if direction > 0 then change() else job.change = change end
    pose(direction > 0 and 0 or 1)
    sheet:SetAlpha(1)
    sheet:Show()
end
