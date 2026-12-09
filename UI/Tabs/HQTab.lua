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
local titleSelectBtn = nil
local titleDropdown = nil
local frameSelectBtn = nil
local frameDropdown = nil
local bgSelectBtn = nil
local bgDropdown = nil
local modelBgTex = nil

local CLASS_LABELS = {
    WARRIOR = "Guerrero", PALADIN = "Paladín", HUNTER = "Cazador", ROGUE = "Pícaro",
    PRIEST = "Sacerdote", SHAMAN = "Chamán", MAGE = "Mago", WARLOCK = "Brujo", DRUID = "Druida",
}

local CLASS_COLORS = {
    WARRIOR = "FFC79C6E", PALADIN = "FFF58CBA", HUNTER = "FFABD473", ROGUE = "FFFFF569",
    PRIEST = "FFFFFFFF", SHAMAN = "FF0070DE", MAGE = "FF69CCF0", WARLOCK = "FF9482C9", DRUID = "FFFF7D0A",
}

local function HexToRGB(hex)
    if type(hex) ~= "string" or #hex < 6 then
        return 0.85, 0.70, 0.30
    end
    local raw = (#hex == 8) and hex:sub(3, 8) or hex:sub(1, 6)
    return (tonumber(raw:sub(1, 2), 16) or 220) / 255,
           (tonumber(raw:sub(3, 4), 16) or 180) / 255,
           (tonumber(raw:sub(5, 6), 16) or 75) / 255
end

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

local CONTRACT_BG_MEDIA = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\ContractBGs\\"
local CONTRACT_BG_MAP = {
    ZONE_HILLSBRAD     = CONTRACT_BG_MEDIA .. "cbg_hillsbrad.tga",
    ZONE_STV           = CONTRACT_BG_MEDIA .. "cbg_stv.tga",
    ZONE_ARATHI        = CONTRACT_BG_MEDIA .. "cbg_arathi.tga",
    ZONE_ASHENVALE     = CONTRACT_BG_MEDIA .. "cbg_ashenvale.tga",
    ZONE_TANARIS       = CONTRACT_BG_MEDIA .. "cbg_tanaris.tga",
    ZONE_BARRENS       = CONTRACT_BG_MEDIA .. "cbg_barrens.tga",
    ZONE_SEARING_GORGE = CONTRACT_BG_MEDIA .. "cbg_searing_gorge.tga",
    CLASS_MAGE         = CONTRACT_BG_MEDIA .. "cbg_mage.tga",
    CLASS_ROGUE        = CONTRACT_BG_MEDIA .. "cbg_rogue.tga",
    CLASS_WARLOCK      = CONTRACT_BG_MEDIA .. "cbg_warlock.tga",
    CLASS_WARRIOR      = CONTRACT_BG_MEDIA .. "cbg_warrior.tga",
    CLASS_PRIEST       = CONTRACT_BG_MEDIA .. "cbg_priest.tga",
}

function HQTab:RefreshContracts()
    if not ODD.Guild or not ODD.Guild.Contracts then return end
    local progress = ODD.Guild.Contracts:GetProgress()

    local palette = ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local accentHex = (palette and palette.accentHex) or "FFFFD100"
    local hl = (palette and palette.highlight) or { 0.80, 0.62, 0.25 }
    local lum = hl[1] * 0.299 + hl[2] * 0.587 + hl[3] * 0.114
    local barScale = (lum > 0.72) and 0.56 or ((lum > 0.55) and 0.74 or 0.88)
    local barR = math.max(0.08, hl[1] * barScale)
    local barG = math.max(0.08, hl[2] * barScale)
    local barB = math.max(0.08, hl[3] * barScale)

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
            if c.bgTex then
                local texPath = d.id and CONTRACT_BG_MAP[d.id]
                if texPath then
                    c.bgTex:SetTexture(texPath)
                    c.bgTex:SetTexCoord(0, 1, 0, 102 / 128)
                    c.bgTex:Show()
                else
                    c.bgTex:Hide()
                end
            end
            c.titleFs:SetText(string.format("|cFFFFFFFF%s|r", d.title or "Contrato"))
            c.badgeFs:SetText(it.kind == "TERRITORIAL" and ("|c" .. accentHex .. "[ZONA: " .. (d.zone or "") .. "]|r") or ("|c" .. accentHex .. "[CLASE: Gnomo " .. (d.className or "") .. "]|r"))

            local cur = d.current or 0
            local target = d.target or 20
            local pct = d.percent or 0
            local pStr = string.format("%d / %d (%d%%)", cur, target, pct)

            if d.isComplete then
                c.progBar:SetProgress(target, target, "|cFF00FF66COMPLETADO (" .. pStr .. ")|r", 0.14, 0.65, 0.22)
            else
                c.progBar:SetProgress(cur, target, "|cFFFFFFFF" .. pStr .. "|r", barR, barG, barB)
            end
        end
    end
end

local function CreateCleanCard(parent, width, height, x, y, bgRGBA, borderOverride)
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(width, height)
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local bg = bgRGBA or { 0.105, 0.098, 0.125, 0.94 }
    ODD.UI.Components:ApplyRoundedSurface(card, 8, {
        bgColor = bg,
        borderColor = borderOverride or { 0.30, 0.28, 0.35, 0.55 },
    })

    table.insert(registeredCards, { frame = card, bg = bg, borderOverride = borderOverride })
    return card
end

function HQTab:UpdateCardColors()
    local palette = ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local border = (palette and palette.cardBorder) or { 0.34, 0.30, 0.38, 0.55 }
    local nr = 0.25 * 0.72 + border[1] * 0.28
    local ng = 0.23 * 0.72 + border[2] * 0.28
    local nb = 0.29 * 0.72 + border[3] * 0.28

    for _, item in ipairs(registeredCards) do
        local f = item.frame
        if f and f.SetRoundedBorderColor then
            local b = item.borderOverride or { nr, ng, nb, 0.55 }
            f:SetRoundedBorderColor(b[1], b[2], b[3], b[4] or 0.55)
            local bg = item.bg
            f:SetRoundedColor(bg[1], bg[2], bg[3], bg[4] or 0.94)
        end
    end
end

function HQTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    local function CreateSelectorButton(parentBox, globalName, x, y, width, defaultText)
        local btn = CreateFrame("Button", globalName, parentBox)
        btn:SetSize(width, 22)
        btn:SetPoint("TOPLEFT", parentBox, "TOPLEFT", x, y)
        ODD.UI.Components:ApplyRoundedSurface(btn, 6, {
            corner = 5,
            withGloss = true,
            glossAlpha = 0.55,
            bgColor = { 0.06, 0.06, 0.09, 0.96 },
            borderColor = { 0.62, 0.48, 0.24, 0.85 },
        })

        local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", btn, "LEFT", 7, 0)
        fs:SetPoint("RIGHT", btn, "RIGHT", -18, 0)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        fs:SetText(defaultText)
        btn.fs = fs

        local arrowFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        arrowFs:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
        arrowFs:SetText("|cFFCCCCCCv|r")
        btn.arrowFs = arrowFs
        return btn
    end

    local function CreateSelectorDropdown(parentFrame, globalName, scrollName, anchorBtn, width, height, anchorMode)
        local dd = CreateFrame("Frame", globalName, parentFrame)
        dd:SetSize(width, height)
        if anchorMode == "ABOVE_RIGHT" then
            dd:SetPoint("BOTTOMRIGHT", anchorBtn, "TOPRIGHT", 0, 4)
            dd.tooltipAnchorLeft = true
        elseif anchorMode then
            dd:SetPoint("TOPRIGHT", anchorBtn, "BOTTOMRIGHT", 0, -4)
        else
            dd:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -4)
        end
        dd:SetFrameStrata("DIALOG")
        dd:SetFrameLevel(120)
        ODD.UI.Components:ApplyRoundedSurface(dd, 8, {
            bgColor = { 0.055, 0.050, 0.075, 1.0 },
            borderColor = { 0.64, 0.50, 0.24, 0.96 },
        })
        local solidBg = dd:CreateTexture(nil, "BACKGROUND", nil, -1)
        solidBg:SetPoint("TOPLEFT", dd, "TOPLEFT", 4, -4)
        solidBg:SetPoint("BOTTOMRIGHT", dd, "BOTTOMRIGHT", -4, 4)
        solidBg:SetColorTexture(0.055, 0.050, 0.075, 1.0)
        dd:EnableMouse(true)
        dd:Hide()

        local scroll = CreateFrame("ScrollFrame", scrollName, dd, "UIPanelScrollFrameTemplate")
        scroll:SetSize(width - 34, height - 16)
        scroll:SetPoint("TOPLEFT", dd, "TOPLEFT", 8, -8)
        scroll:SetFrameLevel(dd:GetFrameLevel() + 2)

        local child = CreateFrame("Frame", nil, scroll)
        child:SetSize(width - 38, 1)
        scroll:SetScrollChild(child)
        dd.child = child
        dd.rowWidth = width - 44
        dd.rows = {}
        return dd
    end

    -- ========================================================
    -- COLUMNA IZQUIERDA (506px): PERFIL + SELECTORES + 4 KPI + CONTRATOS
    -- ========================================================
    local profileBox = CreateCleanCard(frame, 506, 56, 0, 0, { 0.08, 0.07, 0.10, 0.84 })

    pLabel = profileBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pLabel:SetPoint("TOPLEFT", profileBox, "TOPLEFT", 14, -7)
    pLabel:SetPoint("RIGHT", profileBox, "RIGHT", -220, 0)
    pLabel:SetJustifyH("LEFT")
    pLabel:SetWordWrap(false)
    pLabel:SetText("Cargando perfil...")

    oLabel = profileBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    oLabel:SetPoint("TOPRIGHT", profileBox, "TOPRIGHT", -14, -8)
    oLabel:SetJustifyH("RIGHT")
    oLabel:SetText("Títulos: 1/25  •  Marcos: 0/10")

    local titleSelectLbl = profileBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    titleSelectLbl:SetPoint("TOPLEFT", profileBox, "TOPLEFT", 14, -33)
    titleSelectLbl:SetText("Título:")

    titleSelectBtn = CreateSelectorButton(profileBox, "ODD_HQTitleSelectBtn", 56, -28, 190, "Aspirante")
    titleDropdown = CreateSelectorDropdown(frame, "ODD_HQTitleDropdownFrame", "ODD_HQTitleDropdownScroll", titleSelectBtn, 276, 256)

    local frameSelectLbl = profileBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frameSelectLbl:SetPoint("TOPLEFT", profileBox, "TOPLEFT", 256, -33)
    frameSelectLbl:SetText("Marco:")

    local isDevPreview = (ODD.debug == true)
    frameSelectBtn = CreateSelectorButton(profileBox, "ODD_HQFrameSelectBtn", 298, -28, isDevPreview and 140 or 194, "Estándar (Auto)")
    frameDropdown = CreateSelectorDropdown(frame, "ODD_HQFrameDropdownFrame", "ODD_HQFrameDropdownScroll", frameSelectBtn, 276, 240, true)

    if isDevPreview then
        local testFrameBtn = ODD.UI.Components:CreateNativeButton(profileBox, "Probar", 50, 20)
        testFrameBtn:SetPoint("LEFT", frameSelectBtn, "RIGHT", 4, 0)
        local testIdx = 0
        testFrameBtn:SetScript("OnClick", function()
            local rankings = ODD.Achievements and ODD.Achievements.Rankings
            local catalog = rankings and rankings.GetFrameCatalog and rankings:GetFrameCatalog()
            if not catalog or #catalog == 0 then return end
            testIdx = (testIdx % #catalog) + 1
            local def = catalog[testIdx]
            if frameSelectBtn.label then
                frameSelectBtn.label:SetText(string.format("|c%s%s|r", def.hex or "FFFFFFFF", def.name))
            end
            if ODD.UI and ODD.UI.UnitBadge and ODD.UI.UnitBadge.PreviewFrame then
                ODD.UI.UnitBadge:PreviewFrame(def.id)
            end
            ODD:Log("|cFFFFD100[Marco %d/%d]|r |c%s%s|r (%s)", testIdx, #catalog, def.hex or "FFFFFFFF", def.name, def.id)
        end)
    end

    -- Fila de 4 tarjetas KPI (4 x 120px + 3 x 8px = 504px)
    local cardW = 120
    local cardH = 70
    local gap = 8

    local function MakeKPI(title, idx, bgTexture, useLarge)
        local card = CreateCleanCard(frame, cardW, cardH, (cardW + gap) * idx, -64, { 0.08, 0.07, 0.10, 0.84 }, nil)

        if bgTexture then
            local bg = card:CreateTexture(nil, "BORDER", nil, -1)
            bg:SetPoint("TOPLEFT", card, "TOPLEFT", 2, -2)
            bg:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -2, 2)
            bg:SetTexture(bgTexture)
            bg:SetAlpha(0.85)
        end

        local tFs = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tFs:SetPoint("TOP", card, "TOP", 0, -9)
        tFs:SetText(title)

        local vFs = card:CreateFontString(nil, "OVERLAY", useLarge and "GameFontHighlightLarge" or "GameFontHighlightHuge")
        vFs:SetPoint("CENTER", card, "CENTER", 0, -8)
        vFs:SetText("0")
        return vFs
    end

    statPersonalTotal = MakeKPI("Tus Bajas",       0, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\KPIBGs\\kpi_kills.tga", false)
    statGuildTotal    = MakeKPI("Hermandad",       1, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\KPIBGs\\kpi_guild.tga", false)
    statAchievePoints = MakeKPI("Puntos de Logro", 2, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\KPIBGs\\kpi_points.tga", false)
    statTodayWeek     = MakeKPI("Hoy / Semana",    3, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\KPIBGs\\kpi_today.tga", true)

    -- Sección de Contratos Semanales
    ODD.UI.Components:CreateSectionHeader(frame, "Contratos Semanales", -144, 0)

    contractTimerLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    contractTimerLabel:SetPoint("TOPRIGHT", frame, "TOPLEFT", 506, -144)
    contractTimerLabel:SetText("Reinicio: --")

    for i = 1, 2 do
        local yPos = (i == 1) and -168 or -284
        local cBox = CreateCleanCard(frame, 506, 106, 0, yPos, { 0.08, 0.07, 0.10, 0.84 })

        local bgTex = cBox:CreateTexture(nil, "BORDER", nil, -1)
        bgTex:SetPoint("TOPLEFT", cBox, "TOPLEFT", 2, -2)
        bgTex:SetPoint("BOTTOMRIGHT", cBox, "BOTTOMRIGHT", -2, 2)
        bgTex:SetTexCoord(0, 1, 0, 102 / 128)
        bgTex:SetAlpha(0.75)
        bgTex:Hide()
        cBox.bgTex = bgTex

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

    modelBgTex = modelContainer:CreateTexture(nil, "BORDER", nil, -1)
    modelBgTex:SetPoint("TOPLEFT", modelContainer, "TOPLEFT", 2, -2)
    modelBgTex:SetPoint("BOTTOMRIGHT", modelContainer, "BOTTOMRIGHT", -2, 2)
    modelBgTex:SetTexCoord(0, 1, 0, 910 / 1024)
    modelBgTex:Hide()

    local modelFrame = CreateFrame("PlayerModel", "ODD_HQPlayerModel", modelContainer)
    modelFrame:SetPoint("TOPLEFT", modelContainer, "TOPLEFT", 4, -4)
    modelFrame:SetPoint("BOTTOMRIGHT", modelContainer, "BOTTOMRIGHT", -4, 28)
    modelFrame:SetFrameLevel(modelContainer:GetFrameLevel() + 1)

    local modelUiOverlay = CreateFrame("Frame", nil, modelContainer)
    modelUiOverlay:SetAllPoints(modelContainer)
    modelUiOverlay:SetFrameLevel(modelFrame:GetFrameLevel() + 2)

    local mHint = modelUiOverlay:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    mHint:SetPoint("BOTTOM", modelContainer, "BOTTOM", 0, 30)
    mHint:SetText("|cFFA8A8B4Arrastra para rotar|r")

    bgSelectBtn = CreateFrame("Button", "ODD_HQModelBgSelectBtn", modelUiOverlay)
    bgSelectBtn:SetSize(214, 20)
    bgSelectBtn:SetPoint("BOTTOM", modelContainer, "BOTTOM", 0, 6)
    ODD.UI.Components:ApplyRoundedSurface(bgSelectBtn, 6, {
        corner = 5,
        withGloss = true,
        glossAlpha = 0.50,
        bgColor = { 0.06, 0.06, 0.09, 0.94 },
        borderColor = { 0.52, 0.42, 0.24, 0.85 },
    })

    local bgFs = bgSelectBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bgFs:SetPoint("LEFT", bgSelectBtn, "LEFT", 8, 0)
    bgFs:SetPoint("RIGHT", bgSelectBtn, "RIGHT", -18, 0)
    bgFs:SetJustifyH("LEFT")
    bgFs:SetWordWrap(false)
    bgFs:SetText("Fondo: Automático")
    bgSelectBtn.fs = bgFs

    local bgArrow = bgSelectBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bgArrow:SetPoint("RIGHT", bgSelectBtn, "RIGHT", -6, 0)
    bgArrow:SetText("|cFFCCCCCCv|r")

    bgDropdown = CreateSelectorDropdown(frame, "ODD_HQModelBgDropdownFrame", "ODD_HQModelBgDropdownScroll", bgSelectBtn, 268, 284, "ABOVE_RIGHT")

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

    local function RefreshIdentitySelectors()
        local rankings = ODD.Achievements and ODD.Achievements.Rankings
        if not rankings then return end

        local myInfo = rankings.GetPlayerHonoraryInfo and rankings:GetPlayerHonoraryInfo()
        local unlockedTitles, totalTitles = 1, 25
        if rankings.GetPlayerAvailableTitles then
            local _, uT, tT = rankings:GetPlayerAvailableTitles()
            unlockedTitles = uT or 1
            totalTitles = tT or 25
        end

        local unlockedFrames, totalFrames = 0, 10
        if rankings.GetPlayerAvailableFrames then
            local _, uF, tF = rankings:GetPlayerAvailableFrames()
            unlockedFrames = uF or 0
            totalFrames = tF or 10
        end

        if oLabel then
            oLabel:SetText(string.format("|cFF9999A6Títulos:|r |cFFFFD100%d/%d|r  •  |cFF9999A6Marcos:|r |cFF00FFCC%d/%d|r",
                unlockedTitles, totalTitles, unlockedFrames, totalFrames))
        end

        local selTid = rankings.GetSelectedTitleId and rankings:GetSelectedTitleId() or "auto"
        if titleSelectBtn and titleSelectBtn.fs then
            local tName = (myInfo and myInfo.title) or "Aspirante"
            local tHex = (myInfo and myInfo.colorHex) or "FF888888"
            if selTid == "auto" then
                titleSelectBtn.fs:SetText(string.format("|c%s%s|r |cFF888894(Auto)|r", tHex, tName))
            else
                titleSelectBtn.fs:SetText(string.format("|c%s%s|r", tHex, tName))
            end
            if titleSelectBtn.SetRoundedBorderColor then
                local r, g, b = HexToRGB(tHex)
                titleSelectBtn:SetRoundedBorderColor(r, g, b, 0.86)
            end
        end

        local selFid = rankings.GetSelectedFrameId and rankings:GetSelectedFrameId() or "auto"
        if frameSelectBtn and frameSelectBtn.fs then
            local fName = myInfo and myInfo.frameName
            local fHex = (myInfo and myInfo.frameHex) or "FF888894"
            if selFid == "none" then
                frameSelectBtn.fs:SetText("|cFF9999A6Ninguno (Estándar)|r")
                fHex = "FF6E6E78"
            elseif selFid == "auto" then
                if fName then
                    frameSelectBtn.fs:SetText(string.format("|c%s%s|r |cFF888894(Auto)|r", fHex, fName))
                else
                    frameSelectBtn.fs:SetText("|cFF888894Estándar (Auto)|r")
                    fHex = "FF6E6E78"
                end
            else
                frameSelectBtn.fs:SetText(string.format("|c%s%s|r", fHex, fName or "Estándar"))
            end
            if frameSelectBtn.SetRoundedBorderColor then
                local r, g, b = HexToRGB(fHex)
                frameSelectBtn:SetRoundedBorderColor(r, g, b, 0.86)
            end
        end

        if bgSelectBtn and rankings.ResolvePlayerModelBg then
            local rawClass = select(2, UnitClass("player"))
            local bgDef, selBgId = rankings:ResolvePlayerModelBg(rawClass)
            local bHex = (bgDef and bgDef.hex) or "FF6E6E78"
            if modelBgTex then
                if bgDef and bgDef.texture then
                    modelBgTex:SetTexture(bgDef.texture)
                    modelBgTex:SetTexCoord(0, 1, 0, bgDef.texRatioV or (910 / 1024))
                    modelBgTex:Show()
                else
                    modelBgTex:Hide()
                end
            end

            if selBgId == "none" then
                bgSelectBtn.fs:SetText("Fondo: |cFFB8B8C4Ninguno|r")
                bHex = "FF6E6E78"
            elseif selBgId == "auto" then
                if bgDef then
                    bgSelectBtn.fs:SetText(string.format("Fondo: |cFF00FFCCAuto|r (|c%s%s|r)", bgDef.hex or "FFFFFFFF", bgDef.classLabel or ""))
                else
                    bgSelectBtn.fs:SetText("Fondo: |cFF00FFCCAuto|r")
                    bHex = "FF556677"
                end
            else
                bgSelectBtn.fs:SetText(string.format("Fondo: |c%s%s|r", bHex, (bgDef and bgDef.name) or "Clase"))
            end

            if bgSelectBtn.SetRoundedBorderColor then
                local r, g, b = HexToRGB(bHex)
                bgSelectBtn:SetRoundedBorderColor(r, g, b, 0.82)
            end
        end
    end

    local function PopulateSelectorDropdown(dd, entries, selId, onSelect)
        for _, r in ipairs(dd.rows) do
            r:Hide()
        end

        local rowH = 24
        local yOff = 0
        for idx, item in ipairs(entries) do
            local row = dd.rows[idx]
            if not row then
                row = CreateFrame("Button", nil, dd.child)
                row:SetSize(dd.rowWidth, rowH - 2)
                local bg = row:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(row)
                row.bg = bg

                local icon = row:CreateTexture(nil, "ARTWORK")
                icon:SetSize(18, 18)
                icon:SetPoint("LEFT", row, "LEFT", 5, 0)
                icon:Hide()
                row.icon = icon

                local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetPoint("LEFT", row, "LEFT", 6, 0)
                fs:SetPoint("RIGHT", row, "RIGHT", -6, 0)
                fs:SetJustifyH("LEFT")
                fs:SetWordWrap(false)
                row.fs = fs

                row:SetScript("OnEnter", function(self)
                    local d = self.itemData
                    if not d then return end
                    if d.unlocked then
                        self.bg:SetColorTexture(0.24, 0.20, 0.14, 0.85)
                    end
                    GameTooltip:SetOwner(self, dd.tooltipAnchorLeft and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
                    GameTooltip:AddLine(d.name, 1, 0.82, 0)
                    GameTooltip:AddLine(d.desc or "", 1, 1, 1, true)
                    if d.unlocked then
                        GameTooltip:AddLine("Disponible — clic para aplicar", 0.2, 1, 0.4)
                    else
                        GameTooltip:AddLine("Bloqueado", 0.95, 0.3, 0.3)
                    end
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function(self)
                    if self.isSelected then
                        self.bg:SetColorTexture(0.18, 0.16, 0.22, 0.90)
                    else
                        self.bg:SetColorTexture(0.10, 0.09, 0.13, 0.45)
                    end
                    GameTooltip:Hide()
                end)
                row:SetScript("OnClick", function(self)
                    local d = self.itemData
                    if not d or not d.unlocked then return end
                    if self.onSelectFn then
                        self.onSelectFn(d.id)
                    end
                    dd:Hide()
                    RefreshIdentitySelectors()
                end)
                dd.rows[idx] = row
            end

            row.itemData = item
            row.onSelectFn = onSelect
            row.isSelected = (item.id == selId)
            row:SetPoint("TOPLEFT", dd.child, "TOPLEFT", 2, -yOff)
            yOff = yOff + rowH

            if item.texture then
                row.icon:SetTexture(item.texture)
                if item.texCoord then
                    row.icon:SetTexCoord(item.texCoord[1], item.texCoord[2], item.texCoord[3], item.texCoord[4])
                else
                    row.icon:SetTexCoord(0, 1, 0, 1)
                end
                row.icon:SetDesaturated(not item.unlocked)
                row.icon:SetVertexColor(1, 1, 1, item.unlocked and 1 or 0.45)
                row.icon:Show()
                row.fs:ClearAllPoints()
                row.fs:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
                row.fs:SetPoint("RIGHT", row, "RIGHT", -6, 0)
            else
                row.icon:Hide()
                row.fs:ClearAllPoints()
                row.fs:SetPoint("LEFT", row, "LEFT", 6, 0)
                row.fs:SetPoint("RIGHT", row, "RIGHT", -6, 0)
            end

            if row.isSelected then
                row.bg:SetColorTexture(0.18, 0.16, 0.22, 0.90)
            else
                row.bg:SetColorTexture(0.10, 0.09, 0.13, 0.45)
            end

            local mark = row.isSelected and "|cFF00FF66*|r " or ""
            if item.unlocked then
                row.fs:SetText(string.format("%s|c%s%s|r", mark, item.hex or "FFFFFFFF", item.name))
            else
                row.fs:SetText(string.format("|cFF66666D[Bloqueado] %s|r", item.name))
            end
            row:Show()
        end

        dd.child:SetHeight(math.max(1, yOff + 4))
    end

    local function PopulateTitleDropdown()
        local rankings = ODD.Achievements and ODD.Achievements.Rankings
        if not rankings or not rankings.GetPlayerAvailableTitles then return end

        local list = rankings:GetPlayerAvailableTitles()
        local selId = rankings:GetSelectedTitleId()
        local entries = {
            { id = "auto", name = "Automático (Mejor rango)", hex = "FF00FFCC", desc = "Equipa automáticamente tu título más prestigioso disponible.", unlocked = true },
        }
        for _, it in ipairs(list) do if it.unlocked then table.insert(entries, it) end end
        for _, it in ipairs(list) do if not it.unlocked then table.insert(entries, it) end end

        PopulateSelectorDropdown(titleDropdown, entries, selId, function(chosenId)
            if rankings.SetSelectedTitleId then
                rankings:SetSelectedTitleId(chosenId)
            end
        end)
    end

    local function PopulateFrameDropdown()
        local rankings = ODD.Achievements and ODD.Achievements.Rankings
        if not rankings or not rankings.GetPlayerAvailableFrames then return end

        local list = rankings:GetPlayerAvailableFrames()
        local selId = rankings:GetSelectedFrameId()
        local entries = {
            { id = "auto", name = "Automático (Mejor marco)", hex = "FF00FFCC", desc = "Equipa automáticamente tu marco de dragón más prestigioso desbloqueado.", unlocked = true },
            { id = "none", name = "Ninguno (Estándar)", hex = "FFB8B8C4", desc = "Muestra el marco clásico estándar sin dragón.", unlocked = true },
        }
        for _, it in ipairs(list) do if it.unlocked then table.insert(entries, it) end end
        for _, it in ipairs(list) do if not it.unlocked then table.insert(entries, it) end end

        PopulateSelectorDropdown(frameDropdown, entries, selId, function(chosenId)
            if rankings.SetSelectedFrameId then
                rankings:SetSelectedFrameId(chosenId)
            end
        end)
    end

    local function PopulateBgDropdown()
        local rankings = ODD.Achievements and ODD.Achievements.Rankings
        if not rankings or not rankings.GetModelBgCatalog then return end

        local list = rankings:GetModelBgCatalog()
        local selId = rankings:GetSelectedModelBgId()
        local rawClass = select(2, UnitClass("player")) or "WARRIOR"
        local cUpper = type(rawClass) == "string" and rawClass:upper() or "WARRIOR"
        local myClassLabel = CLASS_LABELS[cUpper] or rawClass

        local entries = {
            { id = "auto", name = string.format("Automático (%s)", myClassLabel), hex = "FF00FFCC", desc = "Usa automáticamente la temática, colores e ilustración de tu clase.", unlocked = true },
            { id = "none", name = "Sin fondo (Oscuro)", hex = "FFB8B8C4", desc = "Oculta las ilustraciones de fondo y conserva el color de tu clase.", unlocked = true },
        }
        for _, it in ipairs(list) do
            table.insert(entries, it)
        end

        PopulateSelectorDropdown(bgDropdown, entries, selId, function(chosenId)
            if rankings.SetSelectedModelBgId then
                rankings:SetSelectedModelBgId(chosenId)
            end
        end)
    end

    local function CloseAllDropdowns()
        if titleDropdown then titleDropdown:Hide() end
        if frameDropdown then frameDropdown:Hide() end
        if bgDropdown then bgDropdown:Hide() end
    end

    titleSelectBtn:SetScript("OnClick", function()
        local wasShown = titleDropdown and titleDropdown:IsShown()
        CloseAllDropdowns()
        if not wasShown and titleDropdown then
            PopulateTitleDropdown()
            titleDropdown:Show()
        end
    end)

    frameSelectBtn:SetScript("OnClick", function()
        local wasShown = frameDropdown and frameDropdown:IsShown()
        CloseAllDropdowns()
        if not wasShown and frameDropdown then
            PopulateFrameDropdown()
            frameDropdown:Show()
        end
    end)

    bgSelectBtn:SetScript("OnClick", function()
        local wasShown = bgDropdown and bgDropdown:IsShown()
        CloseAllDropdowns()
        if not wasShown and bgDropdown then
            PopulateBgDropdown()
            bgDropdown:Show()
        end
    end)

    local function Refresh()
        CloseAllDropdowns()
        if ODD.Network and ODD.Network.Sync then
            ODD.Network.Sync:RequestGuildSync()
        end

        local profile = ODD.Guild.Profiles:GetLocalProfile()
        local pName = profile.name or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Desconocido"
        local rawClass = profile.class or select(2, UnitClass("player")) or "WARRIOR"
        local cUpper = type(rawClass) == "string" and rawClass:upper() or "WARRIOR"
        local classLabel = CLASS_LABELS[cUpper] or rawClass
        local classHex = CLASS_COLORS[cUpper] or "FFFFD100"
        local pLvl = tostring(profile.level or UnitLevel("player") or "?")

        pLabel:SetText(string.format("|cFFFFFFFF%s|r  •  |c%s%s|r Nv. %s", pName, classHex, classLabel, pLvl))
        RefreshIdentitySelectors()

        HQTab:RefreshStats()
        HQTab:RefreshContracts()
        HQTab:UpdateCardColors()
        UpdatePlayerModel()
    end

    HQTab._modelBgTex = modelBgTex
    HQTab._bgSelectBtn = bgSelectBtn
    HQTab._bgDropdown = bgDropdown
    HQTab._contractCards = contractCards
    HQTab._contractBgMap = CONTRACT_BG_MAP
    HQTab.Refresh = Refresh
    frame:SetScript("OnShow", Refresh)
    frame:SetScript("OnHide", CloseAllDropdowns)
    Refresh()

    return frame
end
