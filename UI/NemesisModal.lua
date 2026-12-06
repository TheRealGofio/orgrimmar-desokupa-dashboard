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
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, 24)
    ODD.UI.Components:ApplyRoundedSurface(btn, 6, {
        corner = 6,
        withGloss = true,
        glossAlpha = 0.50,
        bgColor = { r or 0.18, g or 0.10, b or 0.10, 0.96 },
        borderColor = { 0.58, 0.46, 0.24, 0.75 },
    })
    ODD.UI.Components:AttachRoundedHover(btn, 6, 6, { 1.0, 0.90, 0.65, 0.10 })

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetText(text)
    btn.fs = fs
    return btn
end

local function EnsureModalFrame()
    if modalFrame then return modalFrame end

    modalFrame = CreateFrame("Frame", "ODD_NemesisModalFrame", UIParent)
    modalFrame:SetSize(510, 290)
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

    ODD.UI.Components:ApplyRoundedSurface(modalFrame, 12, {
        bgColor = { 0.082, 0.075, 0.098, 0.97 },
        borderColor = { 0.82, 0.26, 0.20, 0.80 },
    })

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

    -- Caja oscura redondeada con EditBox multilínea
    local inputBox = CreateFrame("Frame", nil, modalFrame)
    inputBox:SetSize(474, 110)
    inputBox:SetPoint("TOPLEFT", noteLabel, "BOTTOMLEFT", 0, -6)
    ODD.UI.Components:ApplyRoundedSurface(inputBox, 8, {
        bgColor = { 0.05, 0.05, 0.07, 0.96 },
        borderColor = { 0.34, 0.28, 0.34, 0.72 },
    })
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

    -- Botón primario (Guardar / Actualizar Guild / Añadir a Míos)
    local primaryBtn = CreateModalButton(modalFrame, "Guardar", 118, 0.15, 0.42, 0.15)
    primaryBtn:SetPoint("BOTTOMLEFT", modalFrame, "BOTTOMLEFT", 18, 16)
    modalFrame.primaryBtn = primaryBtn

    -- Botón secundario (Guardar y Compartir con Hermandad)
    local shareBtn = CreateModalButton(modalFrame, "Guardar y Compartir", 148, 0.48, 0.14, 0.10)
    shareBtn:SetPoint("LEFT", primaryBtn, "RIGHT", 8, 0)
    modalFrame.shareBtn = shareBtn

    -- Botón Crear Misión (disponible tanto en Némesis de Hermandad como Personales)
    local questBtn = CreateModalButton(modalFrame, "Crear Misión", 116, 0.45, 0.28, 0.06)
    questBtn:SetPoint("LEFT", primaryBtn, "RIGHT", 10, 0)
    questBtn:Hide()
    modalFrame.questBtn = questBtn

    -- Botón cerrar
    local cancelBtn = CreateModalButton(modalFrame, "Cerrar", 78, 0.15, 0.15, 0.18)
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
        local noteText = editBox:GetText()
        editBox:ClearFocus()

        if currentState.mode == "personal" and currentState.canEdit and ODD.PvP and ODD.PvP.Tracker then
            local saved = ODD.PvP.Tracker:AddOrUpdatePersonalNemesis({
                guid = currentState.guid,
                name = rec.name,
                class = rec.class,
                race = rec.race,
                zone = rec.zone,
                note = noteText,
                deathsTo = rec.deathsTo,
            })
            if saved then
                rec = saved
            end
        end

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
            f.primaryBtn:SetWidth(130)
            f.primaryBtn.fs:SetText("Actualizar Guild")
            f.primaryBtn:Show()
            f.shareBtn:Hide()
            f.questBtn:ClearAllPoints()
            f.questBtn:SetPoint("LEFT", f.primaryBtn, "RIGHT", 10, 0)
            f.questBtn:Show()
        else
            f.primaryBtn:SetWidth(82)
            f.primaryBtn.fs:SetText("Guardar")
            f.primaryBtn:Show()
            f.shareBtn:SetWidth(148)
            f.shareBtn.fs:SetText("Guardar y Compartir")
            f.shareBtn:Show()
            f.questBtn:ClearAllPoints()
            f.questBtn:SetPoint("LEFT", f.shareBtn, "RIGHT", 8, 0)
            f.questBtn:Show()
        end
    else
        f.editBox:Hide()
        f.readOnlyText:Show()
        local displayNote = (record.note and record.note ~= "") and record.note or "|cFF888888Sin información adicional declarada.|r"
        f.readOnlyText:SetText(displayNote)
        f.noteLabel:SetText("Motivo / Información declarada por el compañero:")
        f.primaryBtn:SetWidth(118)
        f.primaryBtn.fs:SetText("Añadir a Míos")
        f.primaryBtn:Show()
        f.shareBtn:Hide()
        f.questBtn:ClearAllPoints()
        f.questBtn:SetPoint("LEFT", f.primaryBtn, "RIGHT", 10, 0)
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
