local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local QuestModal = {}
ODD.UI = ODD.UI or {}
ODD.UI.QuestModal = QuestModal

local modalFrame = nil
local noticeFrame = nil
local currentState = nil
local noticeQuest = nil

local CLASS_COLORS = {
    ["WARRIOR"]     = "FFC79C6E",
    ["PALADIN"]     = "FFF58CBA",
    ["HUNTER"]      = "FFABD473",
    ["ROGUE"]       = "FFFFF569",
    ["PRIEST"]      = "FFFFFFFF",
    ["DEATHKNIGHT"] = "FFC41F3B",
    ["SHAMAN"]      = "FF0070DE",
    ["MAGE"]        = "FF69CCF0",
    ["WARLOCK"]     = "FF9482C9",
    ["MONK"]        = "FF00FF96",
    ["DRUID"]       = "FFFF7D0A",
    ["DEMONHUNTER"] = "FFA330C9",
    ["EVOKER"]      = "FF33937F",
}

local function CreateModalButton(parent, text, width, r, g, b)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, 24)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    btn:SetBackdropColor(r or 0.18, g or 0.08, b or 0.08, 0.95)
    btn:SetBackdropBorderColor(0.75, 0.58, 0.18, 0.78)

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(btn)
    highlight:SetColorTexture(1.0, 1.0, 1.0, 0.12)
    highlight:SetBlendMode("ADD")
    btn:SetHighlightTexture(highlight)

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetText(text)
    btn.fs = fs
    return btn
end

local function CreateInputBox(parent, width, height, isNumeric, maxLetters)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(width, height)
    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    box:SetBackdropColor(0.03, 0.03, 0.04, 0.95)
    box:SetBackdropBorderColor(0.35, 0.25, 0.15, 0.80)

    local edit = CreateFrame("EditBox", nil, box)
    edit:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -4)
    edit:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -8, 4)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(maxLetters or 60)
    if isNumeric then
        edit:SetNumeric(true)
        edit:SetJustifyH("CENTER")
    end
    edit:SetFontObject("GameFontHighlightSmall")
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function()
        edit:SetFocus()
    end)

    box.edit = edit
    return box
end

local function EnsureModalFrame()
    if modalFrame then return modalFrame end

    modalFrame = CreateFrame("Frame", "ODD_GuildQuestModalFrame", UIParent, "BackdropTemplate")
    modalFrame:SetSize(440, 276)
    modalFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    modalFrame:SetFrameStrata("DIALOG")
    modalFrame:SetToplevel(true)
    modalFrame:SetClampedToScreen(true)
    modalFrame:SetMovable(true)
    modalFrame:EnableMouse(true)
    modalFrame:RegisterForDrag("LeftButton")
    modalFrame:SetScript("OnDragStart", modalFrame.StartMoving)
    modalFrame:SetScript("OnDragStop", modalFrame.StopMovingOrSizing)
    table.insert(UISpecialFrames, "ODD_GuildQuestModalFrame")

    modalFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    modalFrame:SetBackdropColor(0.06, 0.05, 0.07, 0.97)
    modalFrame:SetBackdropBorderColor(0.95, 0.72, 0.15, 0.92)

    local headerFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    headerFs:SetPoint("TOPLEFT", modalFrame, "TOPLEFT", 18, -16)
    headerFs:SetText("|cFFFFD100MISIÓN DE CAZA DE HERMANDAD|r")
    modalFrame.headerFs = headerFs

    local statusFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusFs:SetPoint("TOPRIGHT", modalFrame, "TOPRIGHT", -34, -16)
    modalFrame.statusFs = statusFs

    local enemyFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    enemyFs:SetPoint("TOPLEFT", headerFs, "BOTTOMLEFT", 0, -6)
    enemyFs:SetPoint("RIGHT", modalFrame, "RIGHT", -18, 0)
    enemyFs:SetJustifyH("LEFT")
    modalFrame.enemyFs = enemyFs

    local metaFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    metaFs:SetPoint("TOPLEFT", enemyFs, "BOTTOMLEFT", 0, -4)
    metaFs:SetPoint("RIGHT", modalFrame, "RIGHT", -18, 0)
    metaFs:SetJustifyH("LEFT")
    modalFrame.metaFs = metaFs

    -- Contenedor para modo CREAR
    local createContainer = CreateFrame("Frame", nil, modalFrame)
    createContainer:SetPoint("TOPLEFT", metaFs, "BOTTOMLEFT", 0, -14)
    createContainer:SetSize(404, 130)
    modalFrame.createContainer = createContainer

    local killsLbl = createContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    killsLbl:SetPoint("TOPLEFT", createContainer, "TOPLEFT", 0, -4)
    killsLbl:SetText("Veces que hay que matar a este némesis (1 - 99):")

    local minusBtn = CreateModalButton(createContainer, "-", 26, 0.25, 0.10, 0.10)
    minusBtn:SetPoint("TOPLEFT", killsLbl, "BOTTOMLEFT", 0, -6)

    local killsBox = CreateInputBox(createContainer, 54, 24, true, 2)
    killsBox:SetPoint("LEFT", minusBtn, "RIGHT", 6, 0)
    killsBox.edit:SetText("3")
    modalFrame.killsEdit = killsBox.edit

    local plusBtn = CreateModalButton(createContainer, "+", 26, 0.15, 0.30, 0.15)
    plusBtn:SetPoint("LEFT", killsBox, "RIGHT", 6, 0)

    local function AdjustKills(delta)
        local cur = tonumber(killsBox.edit:GetText()) or 3
        cur = math.max(1, math.min(99, cur + delta))
        killsBox.edit:SetText(tostring(cur))
    end
    minusBtn:SetScript("OnClick", function() AdjustKills(-1) end)
    plusBtn:SetScript("OnClick", function() AdjustKills(1) end)

    local rewardLbl = createContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rewardLbl:SetPoint("TOPLEFT", minusBtn, "BOTTOMLEFT", 0, -14)
    rewardLbl:SetText("Recompensa definida (ej: 50 Oros, Enchants, Gloria):")

    local rewardBox = CreateInputBox(createContainer, 404, 28, false, 60)
    rewardBox:SetPoint("TOPLEFT", rewardLbl, "BOTTOMLEFT", 0, -6)
    modalFrame.rewardEdit = rewardBox.edit

    -- Contenedor para modo VER
    local viewContainer = CreateFrame("Frame", nil, modalFrame)
    viewContainer:SetPoint("TOPLEFT", metaFs, "BOTTOMLEFT", 0, -14)
    viewContainer:SetSize(404, 130)
    modalFrame.viewContainer = viewContainer

    local objFs = viewContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    objFs:SetPoint("TOPLEFT", viewContainer, "TOPLEFT", 0, -2)
    objFs:SetText("Objetivo: Abatir X veces")
    modalFrame.objFs = objFs

    local barContainer = CreateFrame("Frame", nil, viewContainer)
    barContainer:SetSize(404, 20)
    barContainer:SetPoint("TOPLEFT", objFs, "BOTTOMLEFT", 0, -8)

    local barBg = barContainer:CreateTexture(nil, "BACKGROUND")
    barBg:SetAllPoints(barContainer)
    barBg:SetColorTexture(0.12, 0.12, 0.14, 0.90)

    local barFill = barContainer:CreateTexture(nil, "ARTWORK")
    barFill:SetPoint("LEFT", barContainer, "LEFT", 0, 0)
    barFill:SetSize(0, 20)
    modalFrame.barFill = barFill

    local barText = barContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    barText:SetPoint("CENTER", barContainer, "CENTER", 0, 0)
    modalFrame.barText = barText

    local rewardViewFs = viewContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    rewardViewFs:SetPoint("TOPLEFT", barContainer, "BOTTOMLEFT", 0, -14)
    rewardViewFs:SetPoint("RIGHT", viewContainer, "RIGHT", 0, 0)
    rewardViewFs:SetJustifyH("LEFT")
    modalFrame.rewardViewFs = rewardViewFs

    local completedViewFs = viewContainer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    completedViewFs:SetPoint("TOPLEFT", rewardViewFs, "BOTTOMLEFT", 0, -8)
    completedViewFs:SetPoint("RIGHT", viewContainer, "RIGHT", 0, 0)
    completedViewFs:SetJustifyH("LEFT")
    modalFrame.completedViewFs = completedViewFs

    -- Botones inferiores
    local publishBtn = CreateModalButton(modalFrame, "Publicar Misión", 148, 0.15, 0.42, 0.15)
    publishBtn:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 18, 16)
    modalFrame.publishBtn = publishBtn

    local cancelQuestBtn = CreateModalButton(modalFrame, "Cancelar para Guild", 156, 0.50, 0.10, 0.10)
    cancelQuestBtn:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 18, 16)
    cancelQuestBtn:Hide()
    modalFrame.cancelQuestBtn = cancelQuestBtn

    cancelQuestBtn:SetScript("OnClick", function()
        if currentState and currentState.quest and ODD.Guild and ODD.Guild.NemesisQuests then
            ODD.Guild.NemesisQuests:RemoveQuest(currentState.quest.id)
        end
        modalFrame:Hide()
    end)

    local paidCloseBtn = CreateModalButton(modalFrame, "Pago Recibido / Cerrar", 180, 0.12, 0.45, 0.14)
    paidCloseBtn:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 18, 16)
    paidCloseBtn:Hide()
    modalFrame.paidCloseBtn = paidCloseBtn

    paidCloseBtn:SetScript("OnClick", function()
        if currentState and currentState.quest and ODD.Guild and ODD.Guild.NemesisQuests then
            ODD.Guild.NemesisQuests:ClosePaidQuest(currentState.quest.id)
        end
        modalFrame:Hide()
    end)

    local closeBtn = CreateModalButton(modalFrame, "Cerrar", 96, 0.15, 0.15, 0.18)
    closeBtn:SetPoint("BOTTOMRIGHT", modalFrame, "BOTTOMRIGHT", -18, 16)
    closeBtn:SetScript("OnClick", function()
        killsBox.edit:ClearFocus()
        rewardBox.edit:ClearFocus()
        modalFrame:Hide()
    end)

    local closeX = CreateFrame("Button", nil, modalFrame)
    closeX:SetSize(18, 18)
    closeX:SetPoint("TOPRIGHT", modalFrame, "TOPRIGHT", -8, -8)
    local closeXFs = closeX:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeXFs:SetPoint("CENTER", closeX, "CENTER", 0, 0)
    closeXFs:SetText("|cFF888888X|r")
    closeX:SetScript("OnEnter", function() closeXFs:SetText("|cFFFF2020X|r") end)
    closeX:SetScript("OnLeave", function() closeXFs:SetText("|cFF888888X|r") end)
    closeX:SetScript("OnClick", function()
        killsBox.edit:ClearFocus()
        rewardBox.edit:ClearFocus()
        modalFrame:Hide()
    end)

    publishBtn:SetScript("OnClick", function()
        if not currentState or not currentState.nemesis then return end
        local killsGoal = tonumber(killsBox.edit:GetText()) or 3
        local rewardText = rewardBox.edit:GetText()
        killsBox.edit:ClearFocus()
        rewardBox.edit:ClearFocus()

        if ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests.CreateQuest then
            ODD.Guild.NemesisQuests:CreateQuest(currentState.nemesis, killsGoal, rewardText)
        end
        modalFrame:Hide()
    end)

    modalFrame:Hide()
    return modalFrame
end

function QuestModal:ShowCreate(nemesisRecord)
    if not nemesisRecord or not nemesisRecord.guid then return end
    local f = EnsureModalFrame()

    local cColor = CLASS_COLORS[nemesisRecord.class] or "FFFF4444"
    local raceStr = (nemesisRecord.race and nemesisRecord.race ~= "UNKNOWN") and nemesisRecord.race or "Alianza"
    local classStr = (nemesisRecord.class and nemesisRecord.class ~= "UNKNOWN") and nemesisRecord.class or ""

    f.headerFs:SetText("|cFFFFD100CREAR MISIÓN SOBRE NÉMESIS DE HERMANDAD|r")
    f.statusFs:SetText("|cFF00FFCC[NUEVA]|r")
    f.enemyFs:SetText(string.format("|c%s%s|r |cFFAAAAAA(%s %s)|r", cColor, nemesisRecord.name or "Enemigo", raceStr, classStr))
    f.metaFs:SetText(string.format("Objetivo de hermandad reportado por: |cFFFFD100%s|r", nemesisRecord.reportedBy or "Hermandad"))

    f.viewContainer:Hide()
    f.createContainer:Show()
    f.killsEdit:SetText("3")
    f.rewardEdit:SetText("50 Oros")
    f.publishBtn:Show()
    f.cancelQuestBtn:Hide()
    f.paidCloseBtn:Hide()

    currentState = {
        mode = "create",
        nemesis = nemesisRecord,
    }

    f:Show()
    f.rewardEdit:SetFocus()
end

function QuestModal:ShowView(questIdOrRecord)
    local q = questIdOrRecord
    if type(questIdOrRecord) == "string" and ODD.Guild and ODD.Guild.NemesisQuests then
        q = ODD.Guild.NemesisQuests:GetQuestByID(questIdOrRecord)
    end
    if not q then return end

    local f = EnsureModalFrame()
    local cColor = CLASS_COLORS[q.enemyClass] or "FFFF4444"
    local raceStr = (q.enemyRace and q.enemyRace ~= "UNKNOWN") and q.enemyRace or "Alianza"
    local classStr = (q.enemyClass and q.enemyClass ~= "UNKNOWN") and q.enemyClass or ""
    local isDone = (q.status == "COMPLETED")

    f.headerFs:SetText("|cFFFFD100MISIÓN DE CAZA DE HERMANDAD|r")
    f.statusFs:SetText(isDone and "|cFF00FF00[COMPLETADA]|r" or "|cFFFF8000[ACTIVA]|r")
    f.enemyFs:SetText(string.format("|c%s%s|r |cFFAAAAAA(%s %s)|r", cColor, q.enemyName or "Enemigo", raceStr, classStr))
    local createdDate = q.createdAt and date("%d/%m %H:%M", q.createdAt) or ""
    f.metaFs:SetText(string.format("Publicada por: |cFFFFD100%s|r (%s)", q.createdBy or "Compañero", createdDate))

    f.createContainer:Hide()
    f.viewContainer:Show()
    f.publishBtn:Hide()
    f.cancelQuestBtn:Hide()
    f.paidCloseBtn:Hide()
    if ODD.Guild and ODD.Guild.NemesisQuests then
        if ODD.Guild.NemesisQuests:CanLocalPlayerClosePaid(q) then
            f.paidCloseBtn:Show()
        elseif ODD.Guild.NemesisQuests:CanLocalPlayerCancelGlobally(q) then
            f.cancelQuestBtn:Show()
        end
    end

    local goal = q.targetKills or 1
    local cur = math.min(goal, q.currentKills or 0)
    local pct = math.min(1, math.max(0, cur / goal))
    f.objFs:SetText(string.format("Objetivo: Abatir a |c%s%s|r (%d veces)", cColor, q.enemyName or "Némesis", goal))
    f.barFill:SetWidth(math.floor(404 * pct))
    if isDone then
        f.barFill:SetColorTexture(0.15, 0.65, 0.15, 0.95)
        f.barText:SetText(string.format("|cFFFFFFFFCompletada (%d / %d)|r", cur, goal))
    else
        f.barFill:SetColorTexture(0.85, 0.35, 0.10, 0.95)
        f.barText:SetText(string.format("|cFFFFD100Progreso: %d / %d (%.0f%%)|r", cur, goal, pct * 100))
    end

    f.rewardViewFs:SetText(string.format("Recompensa: |cFF00FFCC%s|r", q.reward or "Gloria de la Horda"))
    if isDone then
        local cDate = q.completedAt and date("%d/%m/%Y a las %H:%M", q.completedAt) or ""
        f.completedViewFs:SetText(string.format("|cFF00FF00Completada por %s|r (%s)", q.completedBy or "La Horda", cDate))
    else
        f.completedViewFs:SetText("|cFF888888Mata a este némesis en mundo abierto para sumar progreso.|r")
    end

    currentState = {
        mode = "view",
        quest = q,
    }
    f:Show()
end

-- Modal emergente dedicado para notificar la finalización de misión y el pago de recompensa
local function EnsureCompletionNoticeFrame()
    if noticeFrame then return noticeFrame end

    noticeFrame = CreateFrame("Frame", "ODD_QuestCompleteNoticeFrame", UIParent, "BackdropTemplate")
    noticeFrame:SetSize(450, 215)
    noticeFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 110)
    noticeFrame:SetFrameStrata("DIALOG")
    noticeFrame:SetToplevel(true)
    noticeFrame:SetClampedToScreen(true)
    noticeFrame:SetMovable(true)
    noticeFrame:EnableMouse(true)
    noticeFrame:RegisterForDrag("LeftButton")
    noticeFrame:SetScript("OnDragStart", noticeFrame.StartMoving)
    noticeFrame:SetScript("OnDragStop", noticeFrame.StopMovingOrSizing)
    table.insert(UISpecialFrames, "ODD_QuestCompleteNoticeFrame")

    noticeFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    noticeFrame:SetBackdropColor(0.06, 0.05, 0.07, 0.97)
    noticeFrame:SetBackdropBorderColor(0.95, 0.78, 0.15, 0.95)

    local icon = noticeFrame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(38, 38)
    icon:SetPoint("TOPLEFT", noticeFrame, "TOPLEFT", 18, -16)
    icon:SetTexture("Interface\\Icons\\INV_BannerPVP_01")
    noticeFrame.icon = icon

    local titleFs = noticeFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    titleFs:SetPoint("LEFT", icon, "RIGHT", 12, 0)
    titleFs:SetPoint("RIGHT", noticeFrame, "RIGHT", -32, 0)
    titleFs:SetJustifyH("LEFT")
    noticeFrame.titleFs = titleFs

    local bodyFs = noticeFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bodyFs:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -14)
    bodyFs:SetPoint("RIGHT", noticeFrame, "RIGHT", -18, 0)
    bodyFs:SetJustifyH("LEFT")
    bodyFs:SetSpacing(3)
    noticeFrame.bodyFs = bodyFs

    local rewardBox = CreateFrame("Frame", nil, noticeFrame, "BackdropTemplate")
    rewardBox:SetSize(414, 46)
    rewardBox:SetPoint("TOPLEFT", bodyFs, "BOTTOMLEFT", 0, -10)
    rewardBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    rewardBox:SetBackdropColor(0.03, 0.06, 0.04, 0.94)
    rewardBox:SetBackdropBorderColor(0.75, 0.60, 0.15, 0.75)

    local rewardFs = rewardBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rewardFs:SetPoint("TOPLEFT", rewardBox, "TOPLEFT", 10, -8)
    rewardFs:SetPoint("RIGHT", rewardBox, "RIGHT", -10, 0)
    rewardFs:SetJustifyH("LEFT")
    noticeFrame.rewardFs = rewardFs

    local payerFs = rewardBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    payerFs:SetPoint("TOPLEFT", rewardFs, "BOTTOMLEFT", 0, -4)
    payerFs:SetPoint("RIGHT", rewardBox, "RIGHT", -10, 0)
    payerFs:SetJustifyH("LEFT")
    noticeFrame.payerFs = payerFs

    local hintFs = noticeFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hintFs:SetPoint("TOPLEFT", rewardBox, "BOTTOMLEFT", 0, -10)
    hintFs:SetPoint("RIGHT", noticeFrame, "RIGHT", -18, 0)
    hintFs:SetJustifyH("LEFT")
    noticeFrame.hintFs = hintFs

    local confirmPaidBtn = CreateModalButton(noticeFrame, "Pago Recibido / Cerrar", 184, 0.12, 0.45, 0.14)
    confirmPaidBtn:SetPoint("BOTTOMLEFT", noticeFrame, "BOTTOMLEFT", 18, 14)
    noticeFrame.confirmPaidBtn = confirmPaidBtn

    local laterBtn = CreateModalButton(noticeFrame, "Dejar Pendiente", 124, 0.18, 0.18, 0.22)
    laterBtn:SetPoint("BOTTOMRIGHT", noticeFrame, "BOTTOMRIGHT", -18, 14)
    noticeFrame.laterBtn = laterBtn

    confirmPaidBtn:SetScript("OnClick", function()
        if noticeQuest and ODD.Guild and ODD.Guild.NemesisQuests then
            ODD.Guild.NemesisQuests:ClosePaidQuest(noticeQuest.id)
        end
        noticeFrame:Hide()
    end)

    laterBtn:SetScript("OnClick", function()
        noticeFrame:Hide()
    end)

    local closeX = CreateFrame("Button", nil, noticeFrame)
    closeX:SetSize(18, 18)
    closeX:SetPoint("TOPRIGHT", noticeFrame, "TOPRIGHT", -8, -8)
    local closeXFs = closeX:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeXFs:SetPoint("CENTER", closeX, "CENTER", 0, 0)
    closeXFs:SetText("|cFF888888X|r")
    closeX:SetScript("OnEnter", function() closeXFs:SetText("|cFFFF2020X|r") end)
    closeX:SetScript("OnLeave", function() closeXFs:SetText("|cFF888888X|r") end)
    closeX:SetScript("OnClick", function()
        noticeFrame:Hide()
    end)

    noticeFrame:Hide()
    return noticeFrame
end

-- Muestra el aviso al completador (para reclamar pago y cerrar) o al creador conectado (para que pague)
function QuestModal:ShowCompletionNotice(quest, role)
    if not quest then return end
    local f = EnsureCompletionNoticeFrame()
    noticeQuest = quest

    local cColor = CLASS_COLORS[quest.enemyClass] or "FFFF4444"
    local enemyColored = string.format("|c%s%s|r", cColor, quest.enemyName or "Némesis")
    local killsGoal = quest.targetKills or 1
    local rewardStr = quest.reward or "Gloria de la Horda"
    local creator = quest.createdBy or "Creador"
    local completer = quest.completedBy or "Compañero"

    if role == "creator" then
        f:SetBackdropBorderColor(1.0, 0.72, 0.15, 0.98)
        f.titleFs:SetText("|cFFFFD100¡TU MISIÓN HA SIDO COMPLETADA!|r")
        f.bodyFs:SetText(string.format("|cFFFFD100%s|r ha completado tu misión: Matar %d veces a %s (%d/%d).",
            completer, killsGoal, enemyColored, killsGoal, killsGoal))
        f.rewardFs:SetText(string.format("Recompensa prometida: |cFF00FFCC%s|r", rewardStr))
        f.payerFs:SetText(string.format("Debes pagarle a: |cFFFFD100%s|r", completer))
        f.hintFs:SetText(string.format("Cuando le entregues el pago, %s podrá cerrar la misión para toda la guild.", completer))
        f.confirmPaidBtn:Hide()
        f.laterBtn.fs:SetText("Entendido")
    else
        f:SetBackdropBorderColor(0.20, 0.90, 0.25, 0.98)
        f.titleFs:SetText("|cFF00FF00¡HAS COMPLETADO LA MISIÓN!|r")
        f.bodyFs:SetText(string.format("Has completado la misión: Matar %d veces a %s (%d/%d).",
            killsGoal, enemyColored, killsGoal, killsGoal))
        f.rewardFs:SetText(string.format("Recompensa obtenida: |cFF00FFCC%s|r", rewardStr))
        f.payerFs:SetText(string.format("Te la va a pagar: |cFFFFD100%s|r", creator))
        f.hintFs:SetText("Cuando recibas el pago, pulsa el botón para cerrarla y eliminarla para todos.")
        f.confirmPaidBtn:Show()
        f.laterBtn.fs:SetText("Dejar Pendiente")
    end

    f:Show()
end
