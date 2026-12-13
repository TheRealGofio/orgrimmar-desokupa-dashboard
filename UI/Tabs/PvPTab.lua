local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local PvPTab = {}
ODD.UI.PvPTab = PvPTab

local summaryLabel = nil
local nemesisScrollChild = nil
local nemesisRows = {}
local nemContainer = nil
local enemyGuildsContainer = nil
local RefreshEnemyGuildsView = nil
local currentNemesisMode = "personal" -- "personal" | "guild" | "quests"
local currentNemesisFilter = "wanted" -- "wanted", "avenged", "all"
local modeButtons = {}
local filterButtons = {}
local clearDoneBtn = nil

function PvPTab:SetMode(mode)
    if mode == "personal" or mode == "guild" or mode == "quests" then
        currentNemesisMode = mode
        self:Refresh()
    end
end

function PvPTab:SetFilter(filter)
    if filter == "wanted" or filter == "avenged" or filter == "all" then
        currentNemesisFilter = filter
        self:Refresh()
    end
end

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
    if not summaryLabel then return end

    local stats = ODD.PvP.Tracker:GetLocalStats()
    local charDB = ODD.Database:GetChar()
    local matches = (charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.matches) or {}
    local wins, losses = 0, 0
    for _, m in ipairs(matches) do
        if m.victory then wins = wins + 1 else losses = losses + 1 end
    end
    local total = wins + losses
    local winRate = total > 0 and math.floor((wins / total) * 100) or 0

    local honorPart = stats.todayHonor > 0 and string.format("%d HK (%d Honor)", stats.todayHK, stats.todayHonor) or string.format("%d HK", stats.todayHK)
    summaryLabel:SetText(string.format("Hoy: |cFFFFD100%s|r  |  Ayer: |cFFFFD100%d HK|r  |  BGs: |cFF00FF66%dV|r - |cFFFF4444%dD|r (%d%%)",
        honorPart, stats.yesterdayHK or 0, wins, losses, winRate))

    local allPersonal = ODD.PvP.Tracker:GetNemesisList("all")
    local wantedGuild = ODD.PvP.Tracker:GetGuildNemesisList("wanted")
    local activeQuests = (ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests:GetQuestsList("active")) or {}

    local btnHelper = ODD.UI.Components
    if modeButtons.personal then
        btnHelper:SetNativeButtonActive(modeButtons.personal, currentNemesisMode == "personal", string.format("Mis Némesis (%d)", #allPersonal), "FFFFFFFF")
    end
    if modeButtons.guild then
        btnHelper:SetNativeButtonActive(modeButtons.guild, currentNemesisMode == "guild", string.format("Hermandad (%d)", #wantedGuild), "FFFFFFFF")
    end
    if modeButtons.quests then
        btnHelper:SetNativeButtonActive(modeButtons.quests, currentNemesisMode == "quests", string.format("Misiones (%d)", #activeQuests), "FFFFFFFF")
        if modeButtons.enemyGuilds then
            btnHelper:SetNativeButtonActive(modeButtons.enemyGuilds, currentNemesisMode == "enemyGuilds", "Rivales", "FFFFFFFF")
        end
    end

    for key, btn in pairs(filterButtons) do
        local label = btn.rawText
        if currentNemesisMode == "quests" then
            if key == "wanted" then label = "Activas"
            elseif key == "avenged" then label = "Hechas"
            end
        end
        btnHelper:SetNativeButtonActive(btn, key == currentNemesisFilter, label, "FFFFFFFF")
    end

    if clearDoneBtn then
        clearDoneBtn:SetText(currentNemesisMode == "quests" and "Limpiar Hechas" or "Limpiar Veng.")
    end

    if nemContainer and enemyGuildsContainer then
        if currentNemesisMode == "enemyGuilds" then
            nemContainer:Hide()
            enemyGuildsContainer:Show()
            if RefreshEnemyGuildsView then RefreshEnemyGuildsView() end
        else
            enemyGuildsContainer:Hide()
            nemContainer:Show()
        end
    end

    if nemesisScrollChild and currentNemesisMode ~= "enemyGuilds" then
        for _, r in ipairs(nemesisRows) do r:Hide() end

        local nemList
        if currentNemesisMode == "quests" then
            nemList = (ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests:GetQuestsList(currentNemesisFilter)) or {}
        elseif currentNemesisMode == "guild" then
            nemList = ODD.PvP.Tracker:GetGuildNemesisList(currentNemesisFilter)
        else
            nemList = ODD.PvP.Tracker:GetNemesisList(currentNemesisFilter)
        end

        local rowHeight = 56
        local currentY = 0
        local maxShown = 50

        for i, item in ipairs(nemList) do
            if i > maxShown then break end
            local row = nemesisRows[i]
            if not row then
                row = CreateFrame("Frame", nil, nemesisScrollChild)
                row:SetSize(716, 50)
                ODD.UI.Components:ApplyRoundedSurface(row, 8, {
                    bgColor = { 0.112, 0.105, 0.132, 0.95 },
                    borderColor = { 0.30, 0.28, 0.36, 0.55 },
                })

                local rStatus = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rStatus:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -8)
                row.status = rStatus

                local rName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                rName:SetPoint("LEFT", rStatus, "RIGHT", 8, 0)
                rName:SetWidth(290)
                rName:SetJustifyH("LEFT")
                rName:SetWordWrap(false)
                row.name = rName

                local progBar = ODD.UI.Components:CreateProgressBar(row, 340, 14)
                progBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 8)
                row.progBar = progBar

                local rNote = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                rNote:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 8)
                rNote:SetWidth(380)
                rNote:SetJustifyH("LEFT")
                rNote:SetWordWrap(false)
                row.note = rNote

                -- Columna central-derecha: Recompensa / Marcador + Creador
                local rewardPill = CreateFrame("Frame", nil, row)
                rewardPill:SetSize(156, 20)
                rewardPill:SetPoint("TOPLEFT", row, "TOPLEFT", 408, -6)
                ODD.UI.Components:ApplyRoundedSurface(rewardPill, 6, {
                    corner = 6,
                    withGloss = true,
                    glossAlpha = 0.45,
                    bgColor = { 0.16, 0.13, 0.07, 0.94 },
                    borderColor = { 0.55, 0.44, 0.20, 0.72 },
                })
                row.rewardPill = rewardPill

                local rRewardFs = rewardPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rRewardFs:SetPoint("CENTER", rewardPill, "CENTER", 0, 0)
                rRewardFs:SetWidth(146)
                rRewardFs:SetWordWrap(false)
                row.rewardFs = rRewardFs

                local rMeta = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                rMeta:SetPoint("TOP", rewardPill, "BOTTOM", 0, -4)
                rMeta:SetWidth(156)
                rMeta:SetJustifyH("CENTER")
                rMeta:SetWordWrap(false)
                row.meta = rMeta

                local rScore = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rScore:SetPoint("LEFT", row, "LEFT", 408, 0)
                rScore:SetWidth(156)
                rScore:SetJustifyH("CENTER")
                row.score = rScore

                -- Botones de acción a la derecha
                local shareBtn = ODD.UI.Components:CreateNativeButton(row, "Guild", 64, 24)
                shareBtn:SetPoint("RIGHT", row, "RIGHT", -38, 0)
                shareBtn:SetScript("OnEnter", function(self)
                    local p = self:GetParent()
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    if p and p.nemMode == "quests" then
                        GameTooltip:SetText("Ver detalles de la misión", 1, 0.82, 0)
                    elseif p and p.nemMode == "guild" then
                        GameTooltip:SetText("Crear Misión de Caza", 1, 0.82, 0)
                        GameTooltip:AddLine("Define cuántas veces matar a este némesis y la recompensa.", 1, 1, 1, true)
                    else
                        GameTooltip:SetText("Compartir con la Hermandad", 0, 1, 0.8)
                        GameTooltip:AddLine("Envía este Némesis y su nota a la lista compartida.", 1, 1, 1, true)
                    end
                    GameTooltip:Show()
                end)
                shareBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
                row.shareBtn = shareBtn

                local delBtn = ODD.UI.Components:CreateNativeButton(row, "|cFFFF6666X|r", 24, 24)
                delBtn:SetPoint("RIGHT", row, "RIGHT", -8, 0)
                delBtn:SetScript("OnEnter", function(self)
                    local p = self:GetParent()
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    if p and p.nemMode == "quests" and p.nemData and ODD.Guild and ODD.Guild.NemesisQuests then
                        if ODD.Guild.NemesisQuests:CanLocalPlayerClosePaid(p.nemData) then
                            GameTooltip:SetText("Confirmar Pago y Cerrar (Toda la Guild)", 0.2, 1, 0.2)
                            GameTooltip:AddLine("Has completado esta misión: al recibir el pago se cerrará para toda la hermandad.", 1, 1, 1, true)
                        elseif ODD.Guild.NemesisQuests:CanLocalPlayerCancelGlobally(p.nemData) then
                            GameTooltip:SetText("Cancelar Misión (Toda la Guild)", 1, 0.25, 0.25)
                            GameTooltip:AddLine("Eres el creador: al eliminarla se cancelará para toda la hermandad.", 1, 1, 1, true)
                        else
                            GameTooltip:SetText("Ocultar de tu lista local", 0.9, 0.9, 0.9)
                            GameTooltip:AddLine("Solo oculta esta misión en tu cliente.", 0.7, 0.7, 0.7, true)
                        end
                    else
                        GameTooltip:SetText("Eliminar de esta lista")
                    end
                    GameTooltip:Show()
                end)
                delBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
                row.delBtn = delBtn

                local confirmPayBtn = ODD.UI.Components:CreateNativeButton(row, "|cFF00FF66Confirmar Pago|r", 112, 24, nil, { skipThemeTint = true })
                confirmPayBtn:SetPoint("RIGHT", row, "RIGHT", -8, 0)
                ODD.UI.Components:TintNativeButton(confirmPayBtn, { 0.10, 0.36, 0.12, 0.96 }, { 0.22, 0.85, 0.30, 0.95 }, { 0.20, 1.0, 0.35 })
                confirmPayBtn:Hide()
                row.confirmPayBtn = confirmPayBtn

                row:EnableMouse(true)
                row:SetScript("OnEnter", function(self)
                    self:SetBackdropColor(0.18, 0.12, 0.14, 0.96)
                    local nd = self.nemData
                    if not nd then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    if self.nemMode == "quests" then
                        local cCol = CLASS_COLORS[nd.enemyClass] or "FFFFFFFF"
                        GameTooltip:AddLine(string.format("Objetivo: |c%s%s|r (%s)", cCol, nd.enemyName or "Enemigo", nd.enemyRace or "Alianza"))
                        GameTooltip:AddLine(string.format("Progreso: %d / %d bajas", nd.currentKills or 0, nd.targetKills or 1), 1, 0.82, 0)
                        GameTooltip:AddLine(string.format("Recompensa: %s", nd.reward or "Gloria de la Horda"), 0, 1, 0.8)
                        GameTooltip:AddLine(string.format("Creada por: %s", nd.createdBy or "Compañero"), 0.8, 0.8, 0.8)
                        if nd.status == "COMPLETED" then
                            GameTooltip:AddLine(string.format("Completada por: %s", nd.completedBy or "La Horda"), 0.2, 1, 0.2)
                        end
                        GameTooltip:AddLine("Clic: Ver detalles de la misión", 0.6, 0.8, 1)
                    else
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
                    end
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function(self)
                    if self.defaultBg then
                        self:SetBackdropColor(self.defaultBg[1], self.defaultBg[2], self.defaultBg[3], self.defaultBg[4])
                    end
                    GameTooltip:Hide()
                end)
                row:SetScript("OnMouseUp", function(self, button)
                    if button ~= "LeftButton" or not self.nemData then return end
                    if self.nemMode == "quests" then
                        if ODD.UI and ODD.UI.QuestModal and ODD.UI.QuestModal.ShowView then
                            ODD.UI.QuestModal:ShowView(self.nemData.id)
                        end
                    elseif ODD.UI and ODD.UI.NemesisModal then
                        if self.nemMode == "guild" then
                            ODD.UI.NemesisModal:ShowGuildView(self.nemData.guid)
                        else
                            ODD.UI.NemesisModal:ShowPersonalView(self.nemData.guid)
                        end
                    end
                end)

                nemesisRows[i] = row
            end

            row.nemData = item
            row.nemMode = currentNemesisMode
            row:SetPoint("TOPLEFT", nemesisScrollChild, "TOPLEFT", 0, currentY)
            currentY = currentY - rowHeight

            row.defaultBg = { 0.10, 0.09, 0.12, 0.90 }
            row:SetBackdropColor(row.defaultBg[1], row.defaultBg[2], row.defaultBg[3], row.defaultBg[4])

            if currentNemesisMode == "quests" then
                local isDone = (item.status == "COMPLETED")
                if isDone then
                    row:SetBackdropBorderColor(0.20, 0.68, 0.25, 0.90)
                    row.status:SetText("|cFF00FF66[COMPLETADA]|r")
                else
                    row:SetBackdropBorderColor(0.65, 0.44, 0.16, 0.85)
                    row.status:SetText("|cFFFF9933[ACTIVA]|r")
                end

                local cColor = CLASS_COLORS[item.enemyClass] or "FFFFFFFF"
                local raceStr = (item.enemyRace and item.enemyRace ~= "UNKNOWN") and string.format(" (%s)", item.enemyRace) or ""
                row.name:SetText(string.format("|c%s%s|r|cFFAAAAAA%s|r", cColor, item.enemyName or "Enemigo", raceStr))

                local curK = item.currentKills or 0
                local goalK = item.targetKills or 1
                row.note:Hide()
                row.progBar:Show()
                if isDone then
                    row.progBar:SetProgress(goalK, goalK, string.format("|cFFFFFFFF%d / %d|r", curK, goalK), 0.14, 0.65, 0.22)
                else
                    row.progBar:SetProgress(curK, goalK, string.format("|cFFFFFFFF%d / %d|r", curK, goalK), 0.78, 0.56, 0.20)
                end

                row.score:Hide()
                row.rewardPill:Show()
                row.rewardFs:SetText(string.format("|cFFFFD100%s|r", TruncatePreview(item.reward or "Gloria Horda", 24)))
                row.meta:Show()
                if isDone then
                    row.meta:SetText(string.format("Por: |cFF00FF66%s|r", Ambiguate(item.completedBy or "Horda", "none")))
                else
                    row.meta:SetText(string.format("Por: |cFFCCCCCC%s|r", Ambiguate(item.createdBy or "Compañero", "none")))
                end

                local qId = item.id
                local canClosePaid = ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests:CanLocalPlayerClosePaid(item)
                if canClosePaid then
                    row.shareBtn:Hide()
                    row.delBtn:Hide()
                    row.confirmPayBtn:Show()
                    row.confirmPayBtn:SetScript("OnClick", function()
                        if qId and ODD.Guild and ODD.Guild.NemesisQuests then
                            ODD.Guild.NemesisQuests:RemoveQuest(qId)
                        end
                    end)
                else
                    row.confirmPayBtn:Hide()
                    row.shareBtn:SetWidth(44)
                    row.shareBtn:SetText("Ver")
                    row.shareBtn:Show()
                    row.shareBtn:SetScript("OnClick", function()
                        if qId and ODD.UI and ODD.UI.QuestModal and ODD.UI.QuestModal.ShowView then
                            ODD.UI.QuestModal:ShowView(qId)
                        end
                    end)
                    row.delBtn:Show()
                    row.delBtn:SetScript("OnClick", function()
                        if qId and ODD.Guild and ODD.Guild.NemesisQuests then
                            ODD.Guild.NemesisQuests:RemoveQuest(qId)
                        end
                    end)
                end
            else
                local isWanted = (item.status == "WANTED")
                local tier = (ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.GetThreatTier)
                    and ODD.PvP.Tracker:GetThreatTier(item.deathsTo, item.killsOn) or nil

                if isWanted then
                    if tier and tier.level == 3 then
                        row:SetBackdropBorderColor(1.0, 0.14, 0.14, 0.98)
                        row.status:SetText("|cFFFF2020[PRIORIDAD HORDA]|r")
                    elseif tier and tier.level == 2 then
                        row:SetBackdropBorderColor(0.96, 0.48, 0.12, 0.95)
                        row.status:SetText("|cFFFF7F00[PELIGRO]|r")
                    else
                        row:SetBackdropBorderColor(0.65, 0.22, 0.18, 0.85)
                        row.status:SetText("|cFFFF4444[BUSCADO]|r")
                    end
                else
                    row:SetBackdropBorderColor(0.20, 0.58, 0.25, 0.80)
                    row.status:SetText("|cFF00FF66[VENGADO]|r")
                end

                local cColor = CLASS_COLORS[item.class] or "FFFFFFFF"
                local raceStr = (item.race and item.race ~= "UNKNOWN") and string.format(" (%s)", item.race) or ""
                row.name:SetText(string.format("|c%s%s|r|cFFAAAAAA%s|r", cColor, item.name or "Desconocido", raceStr))

                row.progBar:Hide()
                row.rewardPill:Hide()
                row.meta:Hide()
                row.confirmPayBtn:Hide()
                row.score:Show()

                if item.note and item.note ~= "" then
                    row.note:SetText(string.format("|cFF00FFCC[Info]|r %s", TruncatePreview(item.note, 48)))
                else
                    local dTs = item.lastEncounter or item.updatedAt
                    local dateStr = dTs and date("%d/%m %H:%M", dTs) or ""
                    row.note:SetText(string.format("%s  •  %s", item.zone or "Mundo Abierto", dateStr))
                end
                row.note:Show()

                if currentNemesisMode == "guild" then
                    row.score:SetText(string.format("Rep.: |cFFFFD100%s|r", Ambiguate(item.reportedBy or "Compañero", "none")))
                    row.shareBtn:SetWidth(66)
                    row.shareBtn:SetText("+Misión")
                else
                    row.score:SetText(string.format("Muertes: |cFFFF4444%d|r  •  Veng.: |cFF00FF66%d|r", item.deathsTo or 0, item.killsOn or 0))
                    row.shareBtn:SetWidth(66)
                    row.shareBtn:SetText("Guild")
                end
                row.shareBtn:Show()
                row.delBtn:Show()

                local targetGuid = item.guid
                local rowItem = item
                row.shareBtn:SetScript("OnClick", function()
                    if currentNemesisMode == "guild" then
                        if ODD.UI and ODD.UI.QuestModal and ODD.UI.QuestModal.ShowCreate then
                            ODD.UI.QuestModal:ShowCreate(rowItem)
                        end
                    elseif targetGuid and ODD.PvP and ODD.PvP.Tracker then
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
            end

            row:Show()
        end

        nemesisScrollChild:SetHeight(math.max(1, #nemList * rowHeight))
    end
end

function PvPTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    local header = ODD.UI.Components:CreateSectionHeader(frame, "Némesis —", 0, 0)

    summaryLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summaryLabel:SetPoint("LEFT", header, "RIGHT", 8, 0)
    summaryLabel:SetText("Cargando honor...")

    local addTargetBtn = ODD.UI.Components:CreateNativeButton(frame, "+ Añadir Objetivo", 126, 22)
    addTargetBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 2)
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

    -- ========================================================
    -- SUB-PESTAÑAS Y FILTROS
    -- ========================================================
    local modePersonalBtn = ODD.UI.Components:CreateNativeButton(frame, "Mis Némesis (0)", 96, 22)
    modePersonalBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -32)
    modePersonalBtn:SetScript("OnClick", function()
        currentNemesisMode = "personal"
        PvPTab:Refresh()
    end)
    modeButtons.personal = modePersonalBtn

    local modeGuildBtn = ODD.UI.Components:CreateNativeButton(frame, "Hermandad (0)", 92, 22)
    modeGuildBtn:SetPoint("LEFT", modePersonalBtn, "RIGHT", 3, 0)
    modeGuildBtn:SetScript("OnClick", function()
        currentNemesisMode = "guild"
        PvPTab:Refresh()
    end)
    modeButtons.guild = modeGuildBtn

    local modeQuestsBtn = ODD.UI.Components:CreateNativeButton(frame, "Misiones (0)", 84, 22)
    modeQuestsBtn:SetPoint("LEFT", modeGuildBtn, "RIGHT", 3, 0)
    modeQuestsBtn:SetScript("OnClick", function()
        currentNemesisMode = "quests"
        PvPTab:Refresh()
    end)
    modeButtons.quests = modeQuestsBtn

    local modeEnemyGuildsBtn = ODD.UI.Components:CreateNativeButton(frame, "Rivales", 62, 22)
    modeEnemyGuildsBtn:SetPoint("LEFT", modeQuestsBtn, "RIGHT", 3, 0)
    modeEnemyGuildsBtn:SetScript("OnClick", function()
        currentNemesisMode = "enemyGuilds"
        PvPTab:Refresh()
    end)
    modeButtons.enemyGuilds = modeEnemyGuildsBtn

    local filterBox = CreateFrame("Frame", nil, frame)
    filterBox:SetSize(374, 22)
    filterBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -32)

    local prevCtrl = nil
    local function MakeFilterBtn(key, labelText, width)
        local btn = ODD.UI.Components:CreateNativeButton(filterBox, labelText, width, 20)
        if not prevCtrl then
            btn:SetPoint("LEFT", filterBox, "LEFT", 0, 0)
        else
            btn:SetPoint("LEFT", prevCtrl, "RIGHT", 3, 0)
        end
        btn.rawText = labelText
        btn:SetScript("OnClick", function()
            currentNemesisFilter = key
            PvPTab:Refresh()
        end)
        filterButtons[key] = btn
        prevCtrl = btn
    end

    MakeFilterBtn("wanted", "Buscados", 66)
    MakeFilterBtn("avenged", "Vengados", 66)
    MakeFilterBtn("all", "Todos", 48)

    clearDoneBtn = ODD.UI.Components:CreateNativeButton(filterBox, "Limpiar Veng.", 96, 20)
    clearDoneBtn:SetPoint("LEFT", prevCtrl, "RIGHT", 6, 0)
    clearDoneBtn:SetScript("OnClick", function()
        if currentNemesisMode == "quests" then
            if ODD.Guild and ODD.Guild.NemesisQuests then
                ODD.Guild.NemesisQuests:ClearCompletedQuests()
            end
        elseif ODD.PvP and ODD.PvP.Tracker then
            if currentNemesisMode == "guild" then
                ODD.PvP.Tracker:ClearAvengedGuildNemesis()
            else
                ODD.PvP.Tracker:ClearAvengedNemesis()
            end
        end
    end)

    local clearAllBtn = ODD.UI.Components:CreateNativeButton(filterBox, "|cFFFF6666Limpiar Todo|r", 86, 20)
    clearAllBtn:SetPoint("LEFT", clearDoneBtn, "RIGHT", 3, 0)
    clearAllBtn:SetScript("OnClick", function()
        if currentNemesisMode == "quests" then
            if ODD.Guild and ODD.Guild.NemesisQuests then
                ODD.Guild.NemesisQuests:ClearAllQuests()
            end
        elseif ODD.PvP and ODD.PvP.Tracker then
            if currentNemesisMode == "guild" then
                ODD.PvP.Tracker:ClearAllGuildNemesis()
            else
                ODD.PvP.Tracker:ClearAllNemesis()
            end
        end
    end)

    -- ========================================================
    -- LISTA DE TARJETAS CON SCROLL (752x354)
    -- ========================================================
    nemContainer = ODD.UI.Components:CreateSectionBox(frame, 752, 338, false, 0.92)
    nemContainer:SetPoint("TOPLEFT", modePersonalBtn, "BOTTOMLEFT", 0, -8)

    local scrollFrame = CreateFrame("ScrollFrame", "ODD_NemesisScrollFrame", nemContainer, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(724, 324)
    scrollFrame:SetPoint("TOPLEFT", nemContainer, "TOPLEFT", 6, -7)

    nemesisScrollChild = CreateFrame("Frame", nil, scrollFrame)
    nemesisScrollChild:SetSize(716, 1)
    scrollFrame:SetScrollChild(nemesisScrollChild)

    local hintFs = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hintFs:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    hintFs:SetText("Mostrando los últimos 50 registros (del más reciente al más antiguo).")

    -- Contenedor para Rivales Guild (Hermandades más cazadas y que más nos matan)
    enemyGuildsContainer = CreateFrame("Frame", nil, frame)
    enemyGuildsContainer:SetSize(752, 338)
    enemyGuildsContainer:SetPoint("TOPLEFT", modePersonalBtn, "BOTTOMLEFT", 0, -8)
    enemyGuildsContainer:Hide()

    local leftBox = ODD.UI.Components:CreateSectionBox(enemyGuildsContainer, 370, 338, false, 0.92)
    leftBox:SetPoint("TOPLEFT", enemyGuildsContainer, "TOPLEFT", 0, 0)
    local leftTitle = leftBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    leftTitle:SetPoint("TOPLEFT", leftBox, "TOPLEFT", 12, -10)
    leftTitle:SetText("|cFF00FF66Hermandades Más Cazadas|r")

    local rightBox = ODD.UI.Components:CreateSectionBox(enemyGuildsContainer, 370, 338, false, 0.92)
    rightBox:SetPoint("TOPRIGHT", enemyGuildsContainer, "TOPRIGHT", 0, 0)
    local rightTitle = rightBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rightTitle:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 12, -10)
    rightTitle:SetText("|cFFFF4444Hermandades que Más Nos Matan|r")

    local leftBars, rightBars = {}, {}
    local function RenderGuildColumn(box, bars, dataTable, r, g, b)
        local list = {}
        for gName, cnt in pairs(dataTable or {}) do
            table.insert(list, { name = gName, count = tonumber(cnt) or 0 })
        end
        table.sort(list, function(a, b) return a.count > b.count end)
        for _, bar in ipairs(bars) do bar:Hide() end
        local maxVal = (#list > 0 and math.max(1, list[1].count)) or 1
        for idx = 1, math.min(10, #list) do
            local item = list[idx]
            local row = bars[idx]
            if not row then
                row = ODD.UI.Components:CreateProgressBar(box, 344, 22)
                row:SetPoint("TOPLEFT", box, "TOPLEFT", 13, -34 - (idx - 1) * 28)
                bars[idx] = row
            end
            row:SetProgress(item.count, maxVal, string.format("|cFFFFFFFF%s|r  (%d)", item.name, item.count), r, g, b)
            row:Show()
        end
    end

    RefreshEnemyGuildsView = function()
        local gDB = ODD.Database and ODD.Database:GetGlobal()
        RenderGuildColumn(leftBox, leftBars, gDB and gDB.enemyGuildKills, 0.16, 0.65, 0.25)
        RenderGuildColumn(rightBox, rightBars, gDB and gDB.enemyGuildDeaths, 0.78, 0.20, 0.20)
    end

    frame:SetScript("OnShow", function()
        PvPTab:Refresh()
    end)

    PvPTab:Refresh()
    return frame
end
