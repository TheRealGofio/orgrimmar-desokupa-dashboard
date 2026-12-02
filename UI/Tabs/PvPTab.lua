local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local PvPTab = {}
ODD.UI.PvPTab = PvPTab

local statLabels = {}
local bgSummaryLabel = nil
local nemesisScrollChild = nil
local nemesisRows = {}
local currentNemesisMode = "personal" -- "personal" | "guild"
local currentNemesisFilter = "wanted" -- "wanted", "avenged", "all"
local modeButtons = {}
local filterButtons = {}
local countLabel = nil
local colLabels = {}

-- Colores de clase estándar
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

local function TruncatePreview(str, maxBytes)
    if not str or str == "" then return "" end
    if #str <= maxBytes then return str end
    local cut = maxBytes
    while cut > 0 do
        local b = string.byte(str, cut)
        if b < 128 or b >= 192 then
            if b >= 192 then cut = cut - 1 end
            break
        end
        cut = cut - 1
    end
    return str:sub(1, math.max(0, cut)) .. "..."
end

function PvPTab:Refresh()
    if not bgSummaryLabel then return end

    -- 1. Estadísticas oficiales de honor
    local stats = ODD.PvP.Tracker:GetLocalStats()
    if statLabels.today then
        if stats.todayHonor > 0 then
            statLabels.today:SetText(string.format("Hoy: |cFFFFD100%d HK|r (%d Honor)", stats.todayHK, stats.todayHonor))
        else
            statLabels.today:SetText(string.format("Hoy: |cFFFFD100%d HK|r", stats.todayHK))
        end
    end
    if statLabels.yesterday then
        if stats.yesterdayHonor > 0 then
            statLabels.yesterday:SetText(string.format("Ayer: |cFFFFD100%d HK|r (%d Honor)", stats.yesterdayHK, stats.yesterdayHonor))
        else
            statLabels.yesterday:SetText(string.format("Ayer: |cFFFFD100%d HK|r", stats.yesterdayHK))
        end
    end
    if statLabels.lifetime then
        local rankStr = (stats.rank and stats.rank > 0) and string.format("Rango %d (%s)", stats.rank, stats.rankName or "") or (stats.rankName or "Civil")
        statLabels.lifetime:SetText(string.format("Histórico: |cFFFFD100%d HK|r |cFF888888[%s]|r", stats.lifetimeHK, rankStr))
    end

    -- 2. Resumen de Campos de Batalla
    local charDB = ODD.Database:GetChar()
    local matches = (charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.matches) or {}
    local wins, losses = 0, 0
    for _, m in ipairs(matches) do
        if m.victory then wins = wins + 1 else losses = losses + 1 end
    end
    local total = wins + losses
    local winRate = total > 0 and math.floor((wins / total) * 100) or 0
    bgSummaryLabel:SetText(string.format("Campos de Batalla: |cFF00FF00%d Victorias|r - |cFFFF0000%d Derrotas|r (Ratio: %d%%)", wins, losses, winRate))

    -- 3. Contadores y botones de modo/filtro
    local allPersonal = ODD.PvP.Tracker:GetNemesisList("all")
    local allGuild = ODD.PvP.Tracker:GetGuildNemesisList("all")
    local wantedGuild = ODD.PvP.Tracker:GetGuildNemesisList("wanted")

    if countLabel then
        countLabel:SetText(string.format("Míos: |cFFFFD100%d|r  •  Hermandad: |cFF00FFCC%d|r", #allPersonal, #allGuild))
    end

    if modeButtons.personal then
        local active = (currentNemesisMode == "personal")
        modeButtons.personal:SetText(active and "|cFFFFD100[Mis Némesis]|r" or "|cFF888888Mis Némesis|r")
    end
    if modeButtons.guild then
        local active = (currentNemesisMode == "guild")
        local gLabel = string.format("Hermandad (%d)", #wantedGuild)
        modeButtons.guild:SetText(active and string.format("|cFF00FFCC[%s]|r", gLabel) or string.format("|cFF888888%s|r", gLabel))
    end

    if colLabels.score then
        colLabels.score:SetText(currentNemesisMode == "guild" and "Reportado por" or "Marcador Personal")
    end
    if colLabels.loc then
        colLabels.loc:SetText("Info / Encuentro")
    end

    for key, btn in pairs(filterButtons) do
        if key == currentNemesisFilter then
            btn:SetText(string.format("|cFFFFD100[%s]|r", btn.rawText))
        else
            btn:SetText(string.format("|cFF888888%s|r", btn.rawText))
        end
    end

    -- 4. Tabla de Némesis (Personal o Hermandad)
    if nemesisScrollChild then
        for _, r in ipairs(nemesisRows) do r:Hide() end

        local nemList = (currentNemesisMode == "guild")
            and ODD.PvP.Tracker:GetGuildNemesisList(currentNemesisFilter)
            or ODD.PvP.Tracker:GetNemesisList(currentNemesisFilter)

        local rowHeight = 28
        local currentY = 0

        for i, nem in ipairs(nemList) do
            local row = nemesisRows[i]
            if not row then
                row = CreateFrame("Frame", nil, nemesisScrollChild)
                row:SetSize(740, 26)

                local bg = row:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(row)
                row.bg = bg

                local rStatus = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rStatus:SetPoint("LEFT", row, "LEFT", 6, 0)
                row.status = rStatus

                local rName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rName:SetPoint("LEFT", row, "LEFT", 86, 0)
                rName:SetWidth(182)
                rName:SetJustifyH("LEFT")
                rName:SetWordWrap(false)
                row.name = rName

                local rScore = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rScore:SetPoint("LEFT", row, "LEFT", 272, 0)
                rScore:SetWidth(155)
                rScore:SetJustifyH("LEFT")
                rScore:SetWordWrap(false)
                row.score = rScore

                local rZone = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                rZone:SetPoint("LEFT", row, "LEFT", 432, 0)
                rZone:SetPoint("RIGHT", row, "RIGHT", -78, 0)
                rZone:SetJustifyH("LEFT")
                rZone:SetWordWrap(false)
                row.zone = rZone

                -- Botón compartir a hermandad (solo modo personal)
                local shareBtn = CreateFrame("Button", nil, row)
                shareBtn:SetSize(42, 18)
                shareBtn:SetPoint("RIGHT", row, "RIGHT", -32, 0)
                shareBtn:SetNormalFontObject("GameFontHighlightSmall")
                shareBtn:SetText("|cFF00FFCC[Guild]|r")
                shareBtn:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText("Compartir con la Hermandad", 0, 1, 0.8)
                    GameTooltip:AddLine("Envía este Némesis y su nota a la lista compartida de hermandad.", 1, 1, 1, true)
                    GameTooltip:Show()
                end)
                shareBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
                row.shareBtn = shareBtn

                -- Botón descartar / eliminar
                local delBtn = CreateFrame("Button", nil, row)
                delBtn:SetSize(22, 18)
                delBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
                delBtn:SetNormalFontObject("GameFontDisableSmall")
                delBtn:SetText("|cFFFF4444[X]|r")
                delBtn:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText("Eliminar de esta lista")
                    GameTooltip:Show()
                end)
                delBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
                row.delBtn = delBtn

                -- Fila clickable para ver/editar información del némesis
                row:EnableMouse(true)
                row:SetScript("OnEnter", function(self)
                    self.bg:SetColorTexture(0.28, 0.14, 0.14, 0.65)
                    local nd = self.nemData
                    if not nd then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    local cCol = CLASS_COLORS[nd.class] or "FFFFFFFF"
                    GameTooltip:AddLine(string.format("|c%s%s|r (%s)", cCol, nd.name or "Enemigo", nd.race or "Alianza"))
                    if self.nemMode == "guild" then
                        GameTooltip:AddLine(string.format("Reportado por: %s", nd.reportedBy or "Compañero"), 1, 0.82, 0)
                        if nd.avengedBy and nd.status == "AVENGED" then
                            GameTooltip:AddLine(string.format("Vengado por: %s", nd.avengedBy), 0.2, 1, 0.2)
                        end
                    else
                        GameTooltip:AddLine(string.format("Te mató: %d  •  Vengado: %d", nd.deathsTo or 0, nd.killsOn or 0), 1, 0.82, 0)
                    end
                    local dTs = nd.lastEncounter or nd.updatedAt
                    GameTooltip:AddLine(string.format("Zona: %s%s", nd.zone or "Mundo Abierto", dTs and (" (" .. date("%d/%m %H:%M", dTs) .. ")") or ""), 0.7, 0.7, 0.7)
                    if nd.note and nd.note ~= "" then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine("Información / Motivo:", 0, 1, 0.8)
                        GameTooltip:AddLine(nd.note, 1, 1, 1, true)
                    else
                        GameTooltip:AddLine("Sin información escrita.", 0.5, 0.5, 0.5)
                    end
                    GameTooltip:AddLine("Clic: Ver / editar detalles", 0.6, 0.8, 1)
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function(self)
                    if self.defaultBg then
                        self.bg:SetColorTexture(self.defaultBg[1], self.defaultBg[2], self.defaultBg[3], self.defaultBg[4])
                    end
                    GameTooltip:Hide()
                end)
                row:SetScript("OnMouseUp", function(self, button)
                    if button == "LeftButton" and self.nemData and ODD.UI and ODD.UI.NemesisModal then
                        if self.nemMode == "guild" then
                            ODD.UI.NemesisModal:ShowGuildView(self.nemData.guid)
                        else
                            ODD.UI.NemesisModal:ShowPersonalView(self.nemData.guid)
                        end
                    end
                end)

                nemesisRows[i] = row
            end

            row.nemData = nem
            row.nemMode = currentNemesisMode
            row:SetPoint("TOPLEFT", nemesisScrollChild, "TOPLEFT", 0, currentY)
            currentY = currentY - rowHeight

            if i % 2 == 0 then
                row.defaultBg = { 0.12, 0.12, 0.12, 0.4 }
            else
                row.defaultBg = { 0.16, 0.16, 0.16, 0.4 }
            end
            row.bg:SetColorTexture(row.defaultBg[1], row.defaultBg[2], row.defaultBg[3], row.defaultBg[4])

            local isWanted = (nem.status == "WANTED")
            row.status:SetText(isWanted and "|cFFFF0000[BUSCADO]|r" or "|cFF00FF00[VENGADO]|r")

            local cColor = CLASS_COLORS[nem.class] or "FFFFFFFF"
            local raceStr = (nem.race and nem.race ~= "UNKNOWN") and string.format(" (%s)", nem.race) or ""
            row.name:SetText(string.format("|c%s%s|r%s", cColor, nem.name or "Desconocido", raceStr))

            if currentNemesisMode == "guild" then
                local rep = nem.reportedBy or "Compañero"
                row.score:SetText(string.format("|cFFFFD100%s|r", rep))
                row.shareBtn:Hide()
            else
                local deaths = nem.deathsTo or 0
                local kills = nem.killsOn or 0
                row.score:SetText(string.format("Muertes: |cFFFF2020%d|r • Veng.: |cFF00FF00%d|r", deaths, kills))
                row.shareBtn:Show()
            end

            if nem.note and nem.note ~= "" then
                row.zone:SetText(string.format("|cFF00FFCC[Info]|r |cFFDDDDDD%s|r", TruncatePreview(nem.note, 28)))
            else
                local dTs = nem.lastEncounter or nem.updatedAt
                local dateStr = dTs and date("%d/%m", dTs) or ""
                row.zone:SetText(string.format("%s (%s)", nem.zone or "Mundo Abierto", dateStr))
            end

            local targetGuid = nem.guid
            row.shareBtn:SetScript("OnClick", function()
                if targetGuid and ODD.PvP and ODD.PvP.Tracker then
                    ODD.PvP.Tracker:ShareNemesisToGuild(targetGuid)
                end
            end)
            row.delBtn:SetScript("OnClick", function()
                if targetGuid and ODD.PvP and ODD.PvP.Tracker then
                    if currentNemesisMode == "guild" then
                        ODD.PvP.Tracker:RemoveGuildNemesis(targetGuid)
                    else
                        ODD.PvP.Tracker:RemoveNemesis(targetGuid)
                    end
                end
            end)

            row:Show()
        end

        nemesisScrollChild:SetHeight(math.max(1, #nemList * rowHeight))
    end
end

function PvPTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, L["TAB_PVP"] .. " - Honor y Objetivos Prioritarios", -12)

    -- Panel de Estadísticas de Honor con borde de tema y florituras
    local honorBox = ODD.UI.Components:CreateSectionBox(frame, 760, 42, true, 0.45)
    honorBox:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -38)

    statLabels.today = honorBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statLabels.today:SetPoint("LEFT", honorBox, "LEFT", 16, 0)
    statLabels.today:SetText("Hoy: Cargando...")

    statLabels.yesterday = honorBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statLabels.yesterday:SetPoint("LEFT", honorBox, "LEFT", 260, 0)
    statLabels.yesterday:SetText("Ayer: Cargando...")

    statLabels.lifetime = honorBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statLabels.lifetime:SetPoint("LEFT", honorBox, "LEFT", 500, 0)
    statLabels.lifetime:SetText("Histórico: Cargando...")

    -- Resumen de Victorias / Derrotas de Campos de Batalla
    bgSummaryLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    bgSummaryLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -88)
    bgSummaryLabel:SetText("Campos de Batalla: 0 Victorias - 0 Derrotas")

    -- Botón rápido para añadir al enemigo actualmente seleccionado como Némesis
    local addTargetBtn = CreateFrame("Button", nil, frame)
    addTargetBtn:SetSize(128, 18)
    addTargetBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -225, -87)
    addTargetBtn:SetNormalFontObject("GameFontHighlightSmall")
    addTargetBtn:SetText("|cFF00FFCC[+ Añadir Objetivo]|r")
    addTargetBtn:SetScript("OnClick", function()
        if UnitExists("target") and UnitIsPlayer("target") and UnitIsEnemy("player", "target") then
            local guid = ODD.API.Forever:SanitizeGUID(UnitGUID("target"))
            if guid then
                local name = ODD.API.Forever:GetFullName("target") or UnitName("target")
                local _, cls = UnitClass("target")
                local locRace, engRace = UnitRace("target")
                if ODD.UI and ODD.UI.NemesisModal and ODD.UI.NemesisModal.ShowAdd then
                    ODD.UI.NemesisModal:ShowAdd(guid, name, cls, engRace or locRace, GetZoneText())
                end
            end
        else
            ODD:Log("|cFFFF8000[NÉMESIS]|r Selecciona primero a un jugador enemigo (Alianza) como objetivo.")
        end
    end)

    countLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    countLabel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -20, -88)
    countLabel:SetText("")

    -- ========================================================
    -- SELECTOR DE LISTA (MIS NÉMESIS vs HERMANDAD) Y FILTROS
    -- ========================================================
    local modePersonalBtn = CreateFrame("Button", nil, frame)
    modePersonalBtn:SetSize(96, 20)
    modePersonalBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -116)
    modePersonalBtn:SetNormalFontObject("GameFontHighlightSmall")
    modePersonalBtn:SetText("|cFFFFD100[Mis Némesis]|r")
    modePersonalBtn:SetScript("OnClick", function()
        currentNemesisMode = "personal"
        PvPTab:Refresh()
    end)
    modeButtons.personal = modePersonalBtn

    local modeGuildBtn = CreateFrame("Button", nil, frame)
    modeGuildBtn:SetSize(122, 20)
    modeGuildBtn:SetPoint("LEFT", modePersonalBtn, "RIGHT", 6, 0)
    modeGuildBtn:SetNormalFontObject("GameFontHighlightSmall")
    modeGuildBtn:SetText("|cFF888888Hermandad (0)|r")
    modeGuildBtn:SetScript("OnClick", function()
        currentNemesisMode = "guild"
        PvPTab:Refresh()
    end)
    modeButtons.guild = modeGuildBtn

    -- Botones de Filtrado y Limpieza de Némesis
    local filterBox = CreateFrame("Frame", nil, frame)
    filterBox:SetSize(450, 20)
    filterBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -20, -116)

    local fLbl = filterBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fLbl:SetPoint("LEFT", filterBox, "LEFT", 0, 0)
    fLbl:SetText("Ver:")

    local function MakeFilterBtn(key, labelText, xOffset, width)
        local btn = CreateFrame("Button", nil, filterBox)
        btn:SetSize(width, 18)
        btn:SetPoint("LEFT", fLbl, "RIGHT", xOffset, 0)
        btn:SetNormalFontObject("GameFontHighlightSmall")
        btn.rawText = labelText
        btn:SetText(string.format("|cFF888888%s|r", labelText))
        btn:SetScript("OnClick", function()
            currentNemesisFilter = key
            PvPTab:Refresh()
        end)
        filterButtons[key] = btn
        return btn
    end

    MakeFilterBtn("wanted", "Buscados", 6, 66)
    MakeFilterBtn("avenged", "Vengados", 74, 66)
    MakeFilterBtn("all", "Todos", 142, 48)

    local clearAvengedBtn = CreateFrame("Button", nil, filterBox)
    clearAvengedBtn:SetSize(102, 18)
    clearAvengedBtn:SetPoint("LEFT", fLbl, "RIGHT", 194, 0)
    clearAvengedBtn:SetNormalFontObject("GameFontDisableSmall")
    clearAvengedBtn:SetText("|cFF888888[Limpiar Vengados]|r")
    clearAvengedBtn:SetScript("OnClick", function()
        if ODD.PvP and ODD.PvP.Tracker then
            if currentNemesisMode == "guild" then
                ODD.PvP.Tracker:ClearAvengedGuildNemesis()
            else
                ODD.PvP.Tracker:ClearAvengedNemesis()
            end
        end
    end)

    local clearAllBtn = CreateFrame("Button", nil, filterBox)
    clearAllBtn:SetSize(88, 18)
    clearAllBtn:SetPoint("LEFT", clearAvengedBtn, "RIGHT", 4, 0)
    clearAllBtn:SetNormalFontObject("GameFontDisableSmall")
    clearAllBtn:SetText("|cFFFF4444[Limpiar Todo]|r")
    clearAllBtn:SetScript("OnClick", function()
        if ODD.PvP and ODD.PvP.Tracker then
            if currentNemesisMode == "guild" then
                ODD.PvP.Tracker:ClearAllGuildNemesis()
            else
                ODD.PvP.Tracker:ClearAllNemesis()
            end
        end
    end)

    -- Marco contenedor con borde para toda la lista de Némesis
    local nemContainer = ODD.UI.Components:CreateSectionBox(frame, 760, 274, true, 0.40)
    nemContainer:SetPoint("TOPLEFT", modePersonalBtn, "BOTTOMLEFT", 0, -4)

    local headerFrame = CreateFrame("Frame", nil, nemContainer)
    headerFrame:SetSize(740, 18)
    headerFrame:SetPoint("TOPLEFT", nemContainer, "TOPLEFT", 6, -6)

    local colStat = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colStat:SetPoint("LEFT", headerFrame, "LEFT", 6, 0)
    colStat:SetText("Estado")

    local colEnemy = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colEnemy:SetPoint("LEFT", headerFrame, "LEFT", 86, 0)
    colEnemy:SetText("Némesis / Raza")

    local colScore = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colScore:SetPoint("LEFT", headerFrame, "LEFT", 272, 0)
    colScore:SetText("Marcador Personal")
    colLabels.score = colScore

    local colLoc = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colLoc:SetPoint("LEFT", headerFrame, "LEFT", 432, 0)
    colLoc:SetText("Info / Encuentro")
    colLabels.loc = colLoc

    -- Tabla de Némesis con Scroll dentro del contenedor estilizado
    local scrollFrame = CreateFrame("ScrollFrame", "ODD_NemesisScrollFrame", nemContainer, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(746, 242)
    scrollFrame:SetPoint("TOPLEFT", headerFrame, "BOTTOMLEFT", 0, -4)

    nemesisScrollChild = CreateFrame("Frame", nil, scrollFrame)
    nemesisScrollChild:SetSize(740, 1)
    scrollFrame:SetScrollChild(nemesisScrollChild)

    frame:SetScript("OnShow", function()
        PvPTab:Refresh()
    end)

    PvPTab:Refresh()
    return frame
end
