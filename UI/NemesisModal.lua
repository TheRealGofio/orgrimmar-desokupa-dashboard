local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local NemesisModal = {}
ODD.UI = ODD.UI or {}
ODD.UI.NemesisModal = NemesisModal

local modalFrame = nil
local currentState = nil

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
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 8,
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    btn:SetBackdropColor(r or 0.35, g or 0.10, b or 0.10, 0.90)
    btn:SetBackdropBorderColor(0.85, 0.65, 0.15, 0.85)

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(btn)
    highlight:SetColorTexture(1.0, 1.0, 1.0, 0.15)
    btn:SetHighlightTexture(highlight)

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetText(text)
    btn.fs = fs
    return btn
end

local function EnsureModalFrame()
    if modalFrame then return modalFrame end

    modalFrame = CreateFrame("Frame", "ODD_NemesisModalFrame", UIParent, "BackdropTemplate")
    modalFrame:SetSize(460, 290)
    modalFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 50)
    modalFrame:SetFrameStrata("DIALOG")
    modalFrame:SetToplevel(true)
    modalFrame:SetClampedToScreen(true)
    modalFrame:SetMovable(true)
    modalFrame:EnableMouse(true)
    modalFrame:RegisterForDrag("LeftButton")
    modalFrame:SetScript("OnDragStart", modalFrame.StartMoving)
    modalFrame:SetScript("OnDragStop", modalFrame.StopMovingOrSizing)
    table.insert(UISpecialFrames, "ODD_NemesisModalFrame")

    local bg = modalFrame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(modalFrame)
    bg:SetColorTexture(0.08, 0.04, 0.04, 0.96)
    modalFrame.bg = bg

    modalFrame:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
    })
    modalFrame:SetBackdropBorderColor(0.90, 0.20, 0.15, 0.95)

    -- Cabecera
    local headerFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    headerFs:SetPoint("TOPLEFT", modalFrame, "TOPLEFT", 18, -16)
    headerFs:SetText("|cFFFF4444REGISTRO DE NÉMESIS|r")
    modalFrame.headerFs = headerFs

    -- Badge de estado
    local statusFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusFs:SetPoint("TOPRIGHT", modalFrame, "TOPRIGHT", -34, -16)
    modalFrame.statusFs = statusFs

    -- Nombre y clase/raza
    local nameFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    nameFs:SetPoint("TOPLEFT", headerFs, "BOTTOMLEFT", 0, -6)
    nameFs:SetPoint("RIGHT", modalFrame, "RIGHT", -18, 0)
    nameFs:SetJustifyH("LEFT")
    modalFrame.nameFs = nameFs

    -- Metadatos (Zona, fecha, marcador / reportado por)
    local metaFs = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    metaFs:SetPoint("TOPLEFT", nameFs, "BOTTOMLEFT", 0, -4)
    metaFs:SetPoint("RIGHT", modalFrame, "RIGHT", -18, 0)
    metaFs:SetJustifyH("LEFT")
    modalFrame.metaFs = metaFs

    -- Etiqueta del cuadro de texto
    local noteLabel = modalFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    noteLabel:SetPoint("TOPLEFT", metaFs, "BOTTOMLEFT", 0, -14)
    noteLabel:SetText("Información / ¿Qué te hizo? (máx. 100 caracteres):")
    modalFrame.noteLabel = noteLabel

    -- Caja oscura con EditBox multilínea
    local inputBox = CreateFrame("Frame", nil, modalFrame, "BackdropTemplate")
    inputBox:SetSize(424, 110)
    inputBox:SetPoint("TOPLEFT", noteLabel, "BOTTOMLEFT", 0, -6)
    inputBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 8,
        edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    inputBox:SetBackdropColor(0.03, 0.03, 0.04, 0.90)
    inputBox:SetBackdropBorderColor(0.45, 0.15, 0.15, 0.80)
    modalFrame.inputBox = inputBox

    local editBox = CreateFrame("EditBox", "ODD_NemesisNoteEditBox", inputBox)
    editBox:SetPoint("TOPLEFT", inputBox, "TOPLEFT", 8, -8)
    editBox:SetPoint("BOTTOMRIGHT", inputBox, "BOTTOMRIGHT", -8, 8)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetMaxLetters(100)
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    inputBox:EnableMouse(true)
    inputBox:SetScript("OnMouseDown", function()
        if currentState and currentState.canEdit then
            editBox:SetFocus()
        end
    end)
    modalFrame.editBox = editBox

    local readOnlyText = inputBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    readOnlyText:SetPoint("TOPLEFT", inputBox, "TOPLEFT", 10, -10)
    readOnlyText:SetPoint("BOTTOMRIGHT", inputBox, "BOTTOMRIGHT", -10, 10)
    readOnlyText:SetJustifyH("LEFT")
    readOnlyText:SetJustifyV("TOP")
    readOnlyText:SetSpacing(3)
    readOnlyText:Hide()
    modalFrame.readOnlyText = readOnlyText

    -- Botón primario (Guardar / Copiar a personales)
    local primaryBtn = CreateModalButton(modalFrame, "Guardar", 118, 0.15, 0.42, 0.15)
    primaryBtn:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 18, 16)
    modalFrame.primaryBtn = primaryBtn

    -- Botón secundario (Guardar y Compartir con Hermandad)
    local shareBtn = CreateModalButton(modalFrame, "Compartir Hermandad", 164, 0.48, 0.14, 0.10)
    shareBtn:SetPoint("LEFT", primaryBtn, "RIGHT", 10, 0)
    modalFrame.shareBtn = shareBtn

    -- Botón Crear Misión (visible al abrir un Némesis de Hermandad)
    local questBtn = CreateModalButton(modalFrame, "Crear Misión", 124, 0.45, 0.28, 0.06)
    questBtn:SetPoint("LEFT", primaryBtn, "RIGHT", 10, 0)
    questBtn:Hide()
    modalFrame.questBtn = questBtn

    -- Botón cerrar
    local cancelBtn = CreateModalButton(modalFrame, "Cerrar", 90, 0.15, 0.15, 0.18)
    cancelBtn:SetPoint("BOTTOMRIGHT", modalFrame, "BOTTOMRIGHT", -18, 16)
    cancelBtn:SetScript("OnClick", function()
        editBox:ClearFocus()
        modalFrame:Hide()
    end)
    modalFrame.cancelBtn = cancelBtn

    -- X arriba a la derecha
    local closeX = CreateFrame("Button", nil, modalFrame)
    closeX:SetSize(18, 18)
    closeX:SetPoint("TOPRIGHT", modalFrame, "TOPRIGHT", -8, -8)
    local closeXFs = closeX:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeXFs:SetPoint("CENTER", closeX, "CENTER", 0, 0)
    closeXFs:SetText("|cFF888888X|r")
    closeX:SetScript("OnEnter", function() closeXFs:SetText("|cFFFF2020X|r") end)
    closeX:SetScript("OnLeave", function() closeXFs:SetText("|cFF888888X|r") end)
    closeX:SetScript("OnClick", function()
        editBox:ClearFocus()
        modalFrame:Hide()
    end)

    primaryBtn:SetScript("OnClick", function()
        if not currentState or not ODD.PvP or not ODD.PvP.Tracker then return end
        local noteText = editBox:GetText()
        editBox:ClearFocus()

        if currentState.mode == "guild" then
            if currentState.canEdit then
                ODD.PvP.Tracker:ShareNemesisToGuild(currentState.guid, noteText, currentState.record)
            else
                ODD.PvP.Tracker:AddOrUpdatePersonalNemesis({
                    guid = currentState.guid,
                    name = currentState.record.name,
                    class = currentState.record.class,
                    race = currentState.record.race,
                    zone = currentState.record.zone,
                    note = currentState.record.note,
                    deathsTo = currentState.record.deathsTo or 1,
                })
            end
        else
            ODD.PvP.Tracker:AddOrUpdatePersonalNemesis({
                guid = currentState.guid,
                name = currentState.record.name,
                class = currentState.record.class,
                race = currentState.record.race,
                zone = currentState.record.zone,
                note = noteText,
                deathsTo = currentState.record.deathsTo,
            })
        end
        modalFrame:Hide()
    end)

    shareBtn:SetScript("OnClick", function()
        if not currentState or not ODD.PvP or not ODD.PvP.Tracker then return end
        local noteText = editBox:GetText()
        editBox:ClearFocus()

        local saved = ODD.PvP.Tracker:AddOrUpdatePersonalNemesis({
            guid = currentState.guid,
            name = currentState.record.name,
            class = currentState.record.class,
            race = currentState.record.race,
            zone = currentState.record.zone,
            note = noteText,
            deathsTo = currentState.record.deathsTo,
        })
        ODD.PvP.Tracker:ShareNemesisToGuild(currentState.guid, noteText, saved or currentState.record)
        modalFrame:Hide()
    end)

    questBtn:SetScript("OnClick", function()
        if not currentState or not currentState.record then return end
        local rec = currentState.record
        editBox:ClearFocus()
        modalFrame:Hide()
        if ODD.UI and ODD.UI.QuestModal and ODD.UI.QuestModal.ShowCreate then
            ODD.UI.QuestModal:ShowCreate(rec)
        end
    end)

    modalFrame:Hide()
    return modalFrame
end

local function PopulateAndShow(mode, record)
    if not record or not record.guid then return end
    local f = EnsureModalFrame()

    local cColor = CLASS_COLORS[record.class] or "FFFF4444"
    local raceStr = (record.race and record.race ~= "UNKNOWN") and record.race or "Alianza"
    local classStr = (record.class and record.class ~= "UNKNOWN") and record.class or ""
    local dateTs = record.lastEncounter or record.updatedAt or record.timestamp or time()
    local dateStr = date("%d/%m/%Y %H:%M", dateTs)
    local zoneStr = record.zone or "Mundo Abierto"

    local isWanted = (record.status ~= "AVENGED")
    f.statusFs:SetText(isWanted and "|cFFFF2020[BUSCADO]|r" or "|cFF00FF00[VENGADO]|r")
    f.nameFs:SetText(string.format("|c%s%s|r |cFFAAAAAA(%s %s)|r", cColor, record.name or "Enemigo", raceStr, classStr))

    local canEdit = true
    if mode == "guild" then
        f.headerFs:SetText("|cFFFF8000NÉMESIS DE HERMANDAD|r")
        local rep = record.reportedBy or "Compañero"
        local avStr = (record.status == "AVENGED" and record.avengedBy) and (" • Vengado por: " .. record.avengedBy) or ""
        f.metaFs:SetText(string.format("Reportado por: |cFFFFD100%s|r%s  •  %s (%s)", rep, avStr, zoneStr, dateStr))

        local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
        local isMine = ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer and ODD.API.Forever:IsSamePlayer(rep, myName)
        canEdit = (isMine == true)
    else
        f.headerFs:SetText("|cFFFF4444NÉMESIS PERSONAL|r")
        local deaths = record.deathsTo or record.deathsCount or 1
        local kills = record.killsOn or 0
        f.metaFs:SetText(string.format("Te mató: |cFFFF2020%d|r  •  Vengado: |cFF00FF00%d|r  •  %s (%s)", deaths, kills, zoneStr, dateStr))
    end

    currentState = {
        mode = mode,
        guid = record.guid,
        record = record,
        canEdit = canEdit,
    }

    if canEdit then
        f.readOnlyText:Hide()
        f.editBox:Show()
        f.editBox:SetText(record.note or "")
        f.noteLabel:SetText("Información / ¿Qué te hizo? (máx. 100 caracteres):")
        if mode == "guild" then
            f.primaryBtn.fs:SetText("Actualizar Guild")
            f.primaryBtn:Show()
            f.shareBtn:Hide()
            f.questBtn:Show()
        else
            f.primaryBtn.fs:SetText("Guardar")
            f.primaryBtn:Show()
            f.shareBtn.fs:SetText("Guardar y Compartir")
            f.shareBtn:Show()
            f.questBtn:Hide()
        end
    else
        f.editBox:Hide()
        f.readOnlyText:Show()
        local displayNote = (record.note and record.note ~= "") and record.note or "|cFF888888Sin información adicional declarada.|r"
        f.readOnlyText:SetText(displayNote)
        f.noteLabel:SetText("Motivo / Información declarada por el compañero:")
        f.primaryBtn.fs:SetText("Añadir a Míos")
        f.primaryBtn:Show()
        f.shareBtn:Hide()
        if mode == "guild" then
            f.questBtn:Show()
        else
            f.questBtn:Hide()
        end
    end

    f:Show()
end

-- Abre el modal para añadir/editar un némesis personal (desde link de chat o lista personal)
function NemesisModal:ShowAdd(guid, fallbackName, fallbackClass, fallbackRace, fallbackZone)
    if not guid or guid == "" then return end
    local tracker = ODD.PvP and ODD.PvP.Tracker
    local existing = tracker and tracker:GetPersonalNemesis(guid)
    local cached = tracker and tracker:GetRecentKiller(guid)

    local rec = existing or cached or {
        guid = guid,
        name = fallbackName or "Enemigo",
        class = fallbackClass or "UNKNOWN",
        race = fallbackRace or "Alianza",
        zone = fallbackZone or GetZoneText() or "Mundo Abierto",
        deathsTo = 1,
        killsOn = 0,
        status = "WANTED",
        lastEncounter = time(),
    }

    PopulateAndShow("personal", rec)
    if modalFrame and modalFrame.editBox and currentState and currentState.canEdit then
        modalFrame.editBox:SetFocus()
    end
end

-- Abre el modal de detalle para un némesis personal existente
function NemesisModal:ShowPersonalView(guid)
    local tracker = ODD.PvP and ODD.PvP.Tracker
    local rec = tracker and tracker:GetPersonalNemesis(guid)
    if rec then
        PopulateAndShow("personal", rec)
    end
end

-- Abre el modal de detalle para un némesis de hermandad
function NemesisModal:ShowGuildView(guid)
    local tracker = ODD.PvP and ODD.PvP.Tracker
    local rec = tracker and tracker:GetGuildNemesis(guid)
    if rec then
        PopulateAndShow("guild", rec)
    end
end
