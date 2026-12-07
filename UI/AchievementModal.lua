local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Modal = {}
ODD.UI = ODD.UI or {}
ODD.UI.AchievementModal = Modal

local modalFrame = nil

local function EnsureModalFrame()
    if modalFrame then return modalFrame end

    modalFrame = CreateFrame("Frame", "ODD_AchievementModalFrame", UIParent)
    modalFrame:SetSize(490, 174)
    modalFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
    modalFrame:SetFrameStrata("DIALOG")
    modalFrame:SetClampedToScreen(true)
    modalFrame:SetMovable(true)
    modalFrame:EnableMouse(true)
    modalFrame:RegisterForDrag("LeftButton")
    modalFrame:SetScript("OnDragStart", modalFrame.StartMoving)
    modalFrame:SetScript("OnDragStop", modalFrame.StopMovingOrSizing)

    -- Fondo oscuro obsidiana redondeado (12px) con borde metálico dorado (totalmente opaco)
    ODD.UI.Components:ApplyRoundedSurface(modalFrame, 12, {
        bgColor = { 0.055, 0.052, 0.078, 1.0 },
        borderColor = { 0.86, 0.70, 0.22, 0.90 },
    })
    local modalSolidBg = modalFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
    modalSolidBg:SetPoint("TOPLEFT", modalFrame, "TOPLEFT", 6, -6)
    modalSolidBg:SetPoint("BOTTOMRIGHT", modalFrame, "BOTTOMRIGHT", -6, 6)
    modalSolidBg:SetColorTexture(0.055, 0.052, 0.078, 1.0)

    -- Icono del logro con marco sutil
    local iconBorder = modalFrame:CreateTexture(nil, "BORDER")
    iconBorder:SetSize(54, 54)
    iconBorder:SetPoint("TOPLEFT", modalFrame, "TOPLEFT", 15, -15)
    iconBorder:SetColorTexture(0.95, 0.78, 0.15, 0.45)

    local icon = modalFrame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(52, 52)
    icon:SetPoint("CENTER", iconBorder, "CENTER", 0, 0)
    modalFrame.icon = icon

    -- Cabecera dorada estilo Retail: "LOGRO DE HERMANDAD"
    local headerFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    headerFs:SetPoint("TOPLEFT", icon, "TOPRIGHT", 14, -2)
    headerFs:SetText("|cFFFFD100LOGRO DE HERMANDAD|r")
    modalFrame.headerFs = headerFs

    -- Puntos de logro (esquina superior derecha, estilo escudo retail)
    local pointsFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pointsFs:SetPoint("TOPRIGHT", modalFrame, "TOPRIGHT", -36, -14)
    pointsFs:SetText("|cFF00FFCC+10 pts|r")
    modalFrame.pointsFs = pointsFs

    -- Título del logro (Nombre de la medalla)
    local titleFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightMedium")
    titleFs:SetPoint("TOPLEFT", headerFs, "BOTTOMLEFT", 0, -5)
    titleFs:SetPoint("RIGHT", pointsFs, "LEFT", -10, 0)
    titleFs:SetJustifyH("LEFT")
    titleFs:SetText("Nombre del Logro")
    modalFrame.titleFs = titleFs

    -- Descripción de la hazaña (con suficiente separación y altura)
    local descFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    descFs:SetPoint("TOPLEFT", titleFs, "BOTTOMLEFT", 0, -6)
    descFs:SetWidth(388)
    descFs:SetJustifyH("LEFT")
    descFs:SetWordWrap(true)
    descFs:SetSpacing(3)
    descFs:SetText("Descripción del logro.")
    modalFrame.descFs = descFs

    -- Panel opcional de recompensas (Título y/o Preview de Marco de Dragón)
    local rewardBox = CreateFrame("Frame", "ODD_AchievementRewardBox", modalFrame)
    rewardBox:SetSize(458, 94)
    rewardBox:SetPoint("TOPLEFT", modalFrame, "TOPLEFT", 16, -90)
    ODD.UI.Components:ApplyRoundedSurface(rewardBox, 8, {
        corner = 8,
        bgColor = { 0.085, 0.078, 0.112, 1.0 },
        borderColor = { 0.62, 0.50, 0.20, 0.88 },
    })

    local rewardPreview = CreateFrame("Frame", "ODD_AchievementRewardPreview", rewardBox)
    rewardPreview:SetSize(82, 82)
    rewardPreview:SetPoint("TOPRIGHT", rewardBox, "TOPRIGHT", -12, -6)

    local previewPortrait = rewardPreview:CreateTexture(nil, "ARTWORK")
    previewPortrait:SetSize(36, 36)
    previewPortrait:SetPoint("CENTER", rewardPreview, "CENTER", 0, 0)
    rewardPreview.portrait = previewPortrait

    local previewDragon = rewardPreview:CreateTexture(nil, "OVERLAY")
    previewDragon:SetAllPoints(rewardPreview)
    rewardPreview.dragon = previewDragon
    rewardBox.preview = rewardPreview

    local rewardHeaderFs = rewardBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    rewardHeaderFs:SetPoint("TOPLEFT", rewardBox, "TOPLEFT", 12, -9)
    rewardHeaderFs:SetText("|cFFFFD100RECOMPENSA DESBLOQUEABLE|r")
    rewardBox.headerFs = rewardHeaderFs

    local rewardTitleFs = rewardBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rewardTitleFs:SetPoint("TOPLEFT", rewardBox, "TOPLEFT", 12, -26)
    rewardTitleFs:SetPoint("RIGHT", rewardBox, "RIGHT", -104, 0)
    rewardTitleFs:SetJustifyH("LEFT")
    rewardTitleFs:SetWordWrap(true)
    rewardBox.titleFs = rewardTitleFs

    local rewardFrameFs = rewardBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rewardFrameFs:SetPoint("TOPLEFT", rewardTitleFs, "BOTTOMLEFT", 0, -4)
    rewardFrameFs:SetPoint("RIGHT", rewardBox, "RIGHT", -104, 0)
    rewardFrameFs:SetJustifyH("LEFT")
    rewardFrameFs:SetWordWrap(true)
    rewardBox.frameFs = rewardFrameFs

    local rewardHintFs = rewardBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    rewardHintFs:SetPoint("BOTTOMLEFT", rewardBox, "BOTTOMLEFT", 12, 9)
    rewardHintFs:SetPoint("RIGHT", rewardBox, "RIGHT", -104, 0)
    rewardHintFs:SetJustifyH("LEFT")
    rewardBox.hintFs = rewardHintFs

    rewardBox:Hide()
    modalFrame.rewardBox = rewardBox

    -- Barra de progreso visual dentro de los márgenes de la tarjeta
    local barContainer = CreateFrame("Frame", nil, modalFrame)
    barContainer:SetHeight(18)
    barContainer:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 16, 46)
    barContainer:SetPoint("BOTTOMRIGHT", modalFrame, "BOTTOMRIGHT", -16, 46)
    modalFrame.barContainer = barContainer

    local barBg = barContainer:CreateTexture(nil, "BACKGROUND")
    barBg:SetAllPoints(barContainer)
    barBg:SetColorTexture(0.12, 0.12, 0.14, 0.90)
    modalFrame.barBg = barBg

    local barFill = barContainer:CreateTexture(nil, "ARTWORK")
    barFill:SetPoint("LEFT", barContainer, "LEFT", 0, 0)
    barFill:SetSize(0, 18)
    barFill:SetColorTexture(0.85, 0.45, 0.10, 0.95)
    modalFrame.barFill = barFill

    local barText = barContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    barText:SetPoint("CENTER", barContainer, "CENTER", 0, 0)
    barText:SetText("0 / 10 (0%)")
    modalFrame.barText = barText

    -- Línea divisoria sutil antes del pie
    local divider = modalFrame:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 16, 34)
    divider:SetPoint("BOTTOMRIGHT", modalFrame, "BOTTOMRIGHT", -16, 34)
    divider:SetHeight(1)
    divider:SetColorTexture(1, 0.82, 0, 0.25)

    -- Pie: "Conseguido por [Jugador] el [Fecha / Hora]" o progreso
    local footerFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    footerFs:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 18, 12)
    footerFs:SetPoint("BOTTOMRIGHT", modalFrame, "BOTTOMRIGHT", -18, 12)
    footerFs:SetJustifyH("LEFT")
    footerFs:SetText("Conseguido por...")
    modalFrame.footerFs = footerFs

    -- Botón de cerrar (X) en la esquina superior derecha
    local closeBtn = CreateFrame("Button", nil, modalFrame)
    closeBtn:SetSize(18, 18)
    closeBtn:SetPoint("TOPRIGHT", modalFrame, "TOPRIGHT", -6, -6)
    local closeFs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeFs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeFs:SetText("|cFF888888X|r")
    closeBtn:SetScript("OnEnter", function() closeFs:SetText("|cFFFF2020X|r") end)
    closeBtn:SetScript("OnLeave", function() closeFs:SetText("|cFF888888X|r") end)
    closeBtn:SetScript("OnClick", function()
        modalFrame:Hide()
    end)

    modalFrame:Hide()
    return modalFrame
end

-- Muestra el modal detallado del logro estilo Retail
function Modal:Show(medalId, playerName, timestamp, points, currentProg, maxGoal, options)
    local f = EnsureModalFrame()

    local medalDef = ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals:GetMedalByID(medalId)
    local name = medalDef and medalDef.name or "Hazaña Desokupa"
    local desc = medalDef and medalDef.desc or "Hazaña de exterminio de gnomos en mundo abierto."
    local icon = medalDef and medalDef.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
    local pts = points or (medalDef and medalDef.points) or 10

    f.icon:SetTexture(icon)
    f.titleFs:SetText(string.format("|cFFFFFFFF%s|r", name))
    f.descFs:SetText(desc)
    f.pointsFs:SetText(string.format("|cFF00FFCC+%d pts|r", pts))

    local pName = playerName or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Compañero"
    
    local ts = tonumber(timestamp) or 0
    local prog = tonumber(currentProg)
    local goal = tonumber(maxGoal)

    -- Si no vienen prog o goal válidos por chat (o llegan 0:0), deducir meta desde la medalla
    local defGoal = medalDef and (medalDef.req or medalDef.reqClassCount or medalDef.reqZoneCount or medalDef.reqGray or medalDef.reqEating or medalDef.reqMounted or medalDef.reqGuildGroup or medalDef.reqSessionKills or medalDef.reqBG) or 1
    if not goal or goal <= 0 then
        goal = defGoal
    end
    goal = (goal and goal > 0) and goal or 1

    if ts > 0 or (options and options.completed) then
        prog = goal
    else
        prog = prog or 0
    end
    prog = math.max(0, math.min(prog, goal))

    local isCompleted = (ts > 0 or prog >= goal or (options and options.completed == true))

    -- Recompensas asociadas (Título y/o Marco de retrato)
    local rewards = { titles = {}, frames = {} }
    if ODD.Achievements and ODD.Achievements.Rankings and ODD.Achievements.Rankings.GetRewardsForMedal then
        rewards = ODD.Achievements.Rankings:GetRewardsForMedal(medalId) or rewards
    end

    local descH = (f.descFs.GetStringHeight and f.descFs:GetStringHeight()) or 26
    local topY = math.max(88, 52 + math.ceil(descH) + 12)
    local hasTitles = #rewards.titles > 0
    local hasFrames = #rewards.frames > 0

    if hasTitles or hasFrames then
        local rb = f.rewardBox
        rb:ClearAllPoints()
        rb:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -topY)

        local rightPad = hasFrames and -104 or -12
        rb.titleFs:SetPoint("RIGHT", rb, "RIGHT", rightPad, 0)
        rb.frameFs:SetPoint("RIGHT", rb, "RIGHT", rightPad, 0)
        rb.hintFs:SetPoint("RIGHT", rb, "RIGHT", rightPad, 0)

        if hasTitles then
            local tParts = {}
            for _, tDef in ipairs(rewards.titles) do
                table.insert(tParts, string.format("|c%s<%s>|r", tDef.hex or "FFFFD100", tDef.name))
            end
            rb.titleFs:SetText("|cFFCCCCCCDesbloquea título:|r " .. table.concat(tParts, ", "))
            rb.titleFs:Show()
        else
            rb.titleFs:SetText("")
            rb.titleFs:Hide()
        end

        if hasFrames then
            local fParts = {}
            for _, fDef in ipairs(rewards.frames) do
                table.insert(fParts, string.format("|c%s%s|r", fDef.hex or "FFFFD100", fDef.name))
            end
            rb.frameFs:ClearAllPoints()
            if hasTitles then
                rb.frameFs:SetPoint("TOPLEFT", rb.titleFs, "BOTTOMLEFT", 0, -5)
            else
                rb.frameFs:SetPoint("TOPLEFT", rb, "TOPLEFT", 12, -26)
            end
            rb.frameFs:SetPoint("RIGHT", rb, "RIGHT", rightPad, 0)
            rb.frameFs:SetText("|cFFCCCCCCDesbloquea marco:|r " .. table.concat(fParts, ", "))
            rb.frameFs:Show()

            local previewDef = rewards.frames[1]
            if rb.preview and rb.preview.portrait and rb.preview.dragon then
                if type(SetPortraitTexture) == "function" then
                    pcall(SetPortraitTexture, rb.preview.portrait, "player")
                end
                rb.preview.dragon:SetTexture(previewDef.texture)
                rb.preview:Show()
            end
        else
            rb.frameFs:SetText("")
            rb.frameFs:Hide()
            if rb.preview then
                rb.preview:Hide()
            end
        end

        if isCompleted then
            rb.hintFs:SetText("|cFF00FF66Desbloqueado|r — Equípalo en Cuartel General")
        else
            rb.hintFs:SetText("|cFF9999A6Equípalo en Cuartel General al completar este logro|r")
        end

        local boxH = hasFrames and 94 or ((hasTitles and 62) or 58)
        rb:SetHeight(boxH)
        rb:Show()
        f:SetHeight(topY + boxH + 78)
    else
        f.rewardBox:Hide()
        f:SetHeight(math.max(174, topY + 76))
    end

    local totalWidth = f.barContainer:GetWidth()
    if not totalWidth or totalWidth <= 10 then
        totalWidth = 458
    end
    local pct = math.min(1, math.max(0, prog / goal))
    if pct <= 0 then
        f.barFill:Hide()
    else
        f.barFill:SetWidth(math.max(1, math.floor(totalWidth * pct)))
        f.barFill:Show()
    end

    if isCompleted then
        local dateStr = (ts > 0) and date("%d/%m/%Y a las %H:%M", ts) or "Recientemente"
        f.barFill:SetColorTexture(0.15, 0.65, 0.15, 0.95) -- Verde completado
        f.barText:SetText(string.format("|cFFFFFFFFCompletado (%d / %d)|r", goal, goal))
        if options and options.isLocalCard and ts <= 0 then
            f.footerFs:SetText(string.format("Conseguido por |cFFFFD100%s|r", pName))
        else
            f.footerFs:SetText(string.format("Conseguido por |cFFFFD100%s|r el |cFF888888%s|r", pName, dateStr))
        end
    else
        f.barFill:SetColorTexture(0.85, 0.45, 0.10, 0.95) -- Naranja en curso
        f.barText:SetText(string.format("|cFFFFD100Progreso: %d / %d (%.0f%%)|r", prog, goal, pct * 100))
        if options and options.isLocalCard then
            f.footerFs:SetText(string.format("Progreso de |cFFFFD100%s|r (|cFFFF8000En progreso: %d/%d|r)", pName, prog, goal))
        else
            f.footerFs:SetText(string.format("Compartido por |cFFFFD100%s|r (|cFFFF8000En progreso: %d/%d|r)", pName, prog, goal))
        end
    end

    f:Show()
    f:Raise()
end

function Modal:ShowFromMedal(medalData)
    if not medalData or not medalData.id then return end
    local charDB = ODD.Database and ODD.Database:GetChar()
    local ts = (medalData.completed and charDB and charDB.unlockedMedals and tonumber(charDB.unlockedMedals[medalData.id])) or 0
    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
    self:Show(medalData.id, myName, ts, medalData.points, medalData.progress, medalData.maxReq, {
        isLocalCard = true,
        completed = medalData.completed == true,
    })
end
