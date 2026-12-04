local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local HQTab = {}
ODD.UI.HQTab = HQTab

local pLabel = nil
local oLabel = nil
local statPersonalTotal = nil
local statGuildTotal = nil
local statAchievePoints = nil
local statTodayWeek = nil
local contractCards = {}
local contractTimerLabel = nil
local registeredCards = {}

function HQTab:RefreshPresence()
end

-- Calcula eliminaciones locales (totales, hoy, esta semana) y de hermandad
function HQTab:CalculateStats()
    local charDB = ODD.Database:GetChar()
    local gnomes = charDB and charDB.observations and charDB.observations.gnomes
    local records = (gnomes and gnomes.records) or {}
    local personalTotal = (gnomes and gnomes.kills) or 0

    local now = time()
    local nowDate = date("*t", now)

    local startOfToday = time({
        year = nowDate.year,
        month = nowDate.month,
        day = nowDate.day,
        hour = 0,
        min = 0,
        sec = 0
    })

    local daysSinceMonday = (nowDate.wday == 1) and 6 or (nowDate.wday - 2)
    local startOfWeek = startOfToday - (daysSinceMonday * 86400)

    local todayCount = 0
    local weekCount = 0

    for _, r in ipairs(records) do
        local stamp = r.timestamp or 0
        if stamp >= startOfToday then todayCount = todayCount + 1 end
        if stamp >= startOfWeek then weekCount = weekCount + 1 end
    end

    local guildTotal = personalTotal
    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
    local myFullName, myRealm = UnitFullName("player")
    local myCombinedName = (myFullName and myRealm and myRealm ~= "") and (myFullName .. "-" .. myRealm) or (myFullName or myName)

    local function IsMe(name)
        if not name then return false end
        if ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer then
            if ODD.API.Forever:IsSamePlayer(name, myName) or ODD.API.Forever:IsSamePlayer(name, myCombinedName) then
                return true
            end
        end
        local cName = Ambiguate(name, "none"):lower()
        local cMyName = Ambiguate(myName, "none"):lower()
        local cComb = myCombinedName:lower()
        return (cName == cMyName) or (name:lower() == cComb) or (name:lower():find("^" .. cMyName)) or (cMyName:find("^" .. cName))
    end

    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.profiles then
        for name, profile in pairs(globalDB.profiles) do
            if not IsMe(name) and profile.gnomeKills and profile.gnomeKills > 0 then
                guildTotal = guildTotal + profile.gnomeKills
            end
        end
    end

    return {
        personalTotal = personalTotal,
        guildTotal = guildTotal,
        todayCount = todayCount,
        weekCount = weekCount,
    }
end

function HQTab:RefreshStats()
    local stats = self:CalculateStats()

    if statPersonalTotal then
        statPersonalTotal:SetText(string.format("|cFFFFD100%d|r", stats.personalTotal))
    end
    if statGuildTotal then
        statGuildTotal:SetText(string.format("|cFF00FFCC%d|r", stats.guildTotal))
    end
    if statTodayWeek then
        statTodayWeek:SetText(string.format("|cFF00FF66%d|r |cFF666666/|r |cFFFF8000%d|r", stats.todayCount, stats.weekCount))
    end
    if statAchievePoints then
        local myPts = 0
        if ODD.Achievements and ODD.Achievements.Medals then
            myPts = ODD.Achievements.Medals:GetPlayerAchievementPoints()
        end
        statAchievePoints:SetText(string.format("|cFFFFB830%d|r", myPts))
    end
end

function HQTab:RefreshContracts()
    if not ODD.Guild or not ODD.Guild.Contracts then return end
    local progress = ODD.Guild.Contracts:GetProgress()

    if contractTimerLabel then
        contractTimerLabel:SetText(string.format("Reinicio: |cFFFFD100%s|r", progress.timeRemaining or "--"))
    end

    local items = {
        { card = contractCards[1], data = progress.zone, kind = "TERRITORIAL" },
        { card = contractCards[2], data = progress.class, kind = "ESPECIALISTA" },
    }

    for _, it in ipairs(items) do
        local c = it.card
        local d = it.data
        if c and d then
            c.titleFs:SetText(string.format("|cFFFFFFFF%s|r", d.title or "Contrato"))
            c.badgeFs:SetText(it.kind == "TERRITORIAL" and ("|cFF00FFCC[ZONA: " .. (d.zone or "") .. "]|r") or ("|cFFFF8000[CLASE: Gnomo " .. (d.className or "") .. "]|r"))

            local cur = d.current or 0
            local target = d.target or 20
            local pct = d.percent or 0
            local pStr = string.format("%d / %d (%d%%)", cur, target, pct)

            if d.isComplete then
                c.progBar:SetProgress(target, target, "|cFF00FF66COMPLETADO (" .. pStr .. ")|r", 0.14, 0.65, 0.22)
            else
                local fillR, fillG, fillB = 0.78, 0.44, 0.14
                if it.kind == "TERRITORIAL" then
                    fillR, fillG, fillB = 0.16, 0.62, 0.68
                end
                c.progBar:SetProgress(cur, target, "|cFFFFFFFF" .. pStr .. "|r", fillR, fillG, fillB)
            end
        end
    end
end

local function CreateCleanCard(parent, width, height, x, y, bgRGBA, borderOverride)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetSize(width, height)
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    card:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    local bg = bgRGBA or { 0.09, 0.08, 0.10, 0.92 }
    card:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.92)
    card:SetBackdropBorderColor(0.28, 0.22, 0.20, 0.90)

    table.insert(registeredCards, { frame = card, bg = bg, borderOverride = borderOverride })
    return card
end

function HQTab:UpdateCardColors()
    local palette = ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local border = (palette and palette.cardBorder) or { 0.30, 0.22, 0.18, 0.90 }

    for _, item in ipairs(registeredCards) do
        local f = item.frame
        if f and f.SetBackdropBorderColor then
            local b = item.borderOverride or border
            f:SetBackdropBorderColor(b[1], b[2], b[3], b[4] or 0.90)
            local bg = item.bg
            f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.92)
        end
    end
end

function HQTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    -- ========================================================
    -- COLUMNA IZQUIERDA (506px): PERFIL + 4 KPI CARDS + CONTRATOS
    -- ========================================================
    local profileBox = CreateCleanCard(frame, 506, 44, 0, 0, { 0.09, 0.08, 0.11, 0.94 })

    pLabel = profileBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pLabel:SetPoint("TOPLEFT", profileBox, "TOPLEFT", 14, -7)
    pLabel:SetText("Cargando perfil...")

    oLabel = profileBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    oLabel:SetPoint("BOTTOMLEFT", profileBox, "BOTTOMLEFT", 14, 7)
    oLabel:SetText(L["STATUS_LOCAL_OBSERVED"])

    -- Fila de 4 tarjetas KPI (4 x 120px + 3 x 8px = 504px)
    local cardW = 120
    local cardH = 78
    local gap = 8

    local function MakeKPI(title, idx, bgTint, borderTint, useLarge)
        local card = CreateCleanCard(frame, cardW, cardH, (cardW + gap) * idx, -54, bgTint, borderTint)
        local tFs = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tFs:SetPoint("TOP", card, "TOP", 0, -10)
        tFs:SetText(title)

        local vFs = card:CreateFontString(nil, "OVERLAY", useLarge and "GameFontHighlightLarge" or "GameFontHighlightHuge")
        vFs:SetPoint("CENTER", card, "CENTER", 0, -9)
        vFs:SetText("0")
        return vFs
    end

    statPersonalTotal = MakeKPI("Tus Bajas",       0, { 0.10, 0.08, 0.09, 0.94 }, nil, false)
    statGuildTotal    = MakeKPI("Hermandad",       1, { 0.06, 0.13, 0.16, 0.94 }, { 0.16, 0.42, 0.50, 0.92 }, false)
    statAchievePoints = MakeKPI("Puntos de Logro", 2, { 0.11, 0.09, 0.06, 0.94 }, nil, false)
    statTodayWeek     = MakeKPI("Hoy / Semana",    3, { 0.07, 0.12, 0.09, 0.94 }, { 0.18, 0.38, 0.22, 0.92 }, true)

    -- Sección de Contratos Semanales
    ODD.UI.Components:CreateSectionHeader(frame, "Contratos Semanales", -152, 0)

    contractTimerLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    contractTimerLabel:SetPoint("TOPRIGHT", frame, "TOPLEFT", 506, -152)
    contractTimerLabel:SetText("Reinicio: --")

    for i = 1, 2 do
        local yPos = (i == 1) and -178 or -296
        local cBox = CreateCleanCard(frame, 506, 106, 0, yPos, { 0.09, 0.08, 0.10, 0.94 })

        local badgeFs = cBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        badgeFs:SetPoint("TOPLEFT", cBox, "TOPLEFT", 14, -12)
        badgeFs:SetText(i == 1 and "|cFF00FFCC[ZONA]|r" or "|cFFFF8000[CLASE]|r")
        cBox.badgeFs = badgeFs

        local titleFs = cBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        titleFs:SetPoint("TOPLEFT", badgeFs, "BOTTOMLEFT", 0, -6)
        titleFs:SetPoint("RIGHT", cBox, "RIGHT", -14, 0)
        titleFs:SetJustifyH("LEFT")
        titleFs:SetText("Cargando contrato...")
        cBox.titleFs = titleFs

        local progBar = ODD.UI.Components:CreateProgressBar(cBox, 478, 20)
        progBar:SetPoint("BOTTOMLEFT", cBox, "BOTTOMLEFT", 14, 14)
        progBar:SetPoint("BOTTOMRIGHT", cBox, "BOTTOMRIGHT", -14, 14)
        cBox.progBar = progBar

        contractCards[i] = cBox
    end

    -- ========================================================
    -- COLUMNA DERECHA (230px): MODELO 3D DEL PERSONAJE
    -- ========================================================
    local modelContainer = CreateCleanCard(frame, 230, 402, 522, 0, { 0.06, 0.05, 0.07, 0.95 })

    local modelFrame = CreateFrame("PlayerModel", "ODD_HQPlayerModel", modelContainer)
    modelFrame:SetPoint("TOPLEFT", modelContainer, "TOPLEFT", 4, -4)
    modelFrame:SetPoint("BOTTOMRIGHT", modelContainer, "BOTTOMRIGHT", -4, 24)
    modelFrame:SetFrameLevel(modelContainer:GetFrameLevel() + 1)

    local mHint = modelContainer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    mHint:SetPoint("BOTTOM", modelContainer, "BOTTOM", 0, 7)
    mHint:SetText("|cFF888888Arrastra para rotar|r")

    local function UpdatePlayerModel()
        modelFrame:ClearModel()
        modelFrame:SetUnit("player")
        modelFrame:SetPortraitZoom(0)
        modelFrame:SetRotation(0)
    end

    modelFrame:EnableMouse(true)
    local isDragging = false
    local prevMouseX = 0
    modelFrame:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            isDragging = true
            prevMouseX = GetCursorPosition()
        end
    end)
    modelFrame:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" then
            isDragging = false
        end
    end)
    modelFrame:SetScript("OnUpdate", function(self)
        if isDragging then
            local currentX = GetCursorPosition()
            local diff = (currentX - prevMouseX) * 0.02
            self:SetRotation(self:GetFacing() + diff)
            prevMouseX = currentX
        end
    end)

    if ODD.UI.Dashboard and ODD.UI.Dashboard.EnableFrameDrag then
        ODD.UI.Dashboard:EnableFrameDrag(profileBox)
    end

    local function Refresh()
        if ODD.Network and ODD.Network.Sync then
            ODD.Network.Sync:RequestGuildSync()
        end

        local profile = ODD.Guild.Profiles:GetLocalProfile()
        local pName = profile.name or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Desconocido"
        local pClass = profile.class or select(2, UnitClass("player")) or "Guerrero"
        local pLvl = tostring(profile.level or UnitLevel("player") or "?")
        local pTitle = (ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals.GetPlayerTitle and ODD.Achievements.Medals:GetPlayerTitle()) or ""
        if pTitle ~= "" then
            pLabel:SetText(string.format("|cFFFFFFFF%s|r  •  |cFFFFD100%s|r Nv. %s  •  |cFF00FFCC%s|r", pName, pClass, pLvl, pTitle))
        else
            pLabel:SetText(string.format("|cFFFFFFFF%s|r  •  |cFFFFD100%s|r Nv. %s", pName, pClass, pLvl))
        end

        HQTab:RefreshStats()
        HQTab:RefreshContracts()
        HQTab:UpdateCardColors()
        UpdatePlayerModel()
    end

    frame:SetScript("OnShow", Refresh)
    Refresh()

    return frame
end
