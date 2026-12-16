local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local GnomometerTab = {}
ODD.UI.GnomometerTab = GnomometerTab

local scrollChild = nil
local rowFrames = {}
local currentSort = "kills"
local btnSortKills = nil
local btnSortPoints = nil

local zoneBars = {}
local evictScrollChild = nil
local evictRows = {}
local evictFilterBtns = {}
local currentEvictFilter = "all"
local includeNonGnomes = false
local nonGnomeBtn = nil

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

local function FormatRelTime(ts)
    if not ts or ts <= 0 then return "--" end
    local diff = math.max(0, time() - ts)
    if diff < 60 then
        return "Ahora"
    elseif diff < 3600 then
        return string.format("Hace %dm", math.floor(diff / 60))
    elseif diff < 86400 then
        return string.format("Hace %dh", math.floor(diff / 3600))
    end
    return date("%d/%m", ts)
end

function GnomometerTab:Refresh()
    if not scrollChild then return end

    -- 1. Clasificación de Hermandad
    if btnSortKills and btnSortPoints then
        ODD.UI.Components:SetNativeButtonActive(btnSortKills, currentSort == "kills", "Más Bajas", "FFFFFFFF")
        ODD.UI.Components:SetNativeButtonActive(btnSortPoints, currentSort == "points", "Más Puntos", "FFFFFFFF")
    end

    if ODD.Achievements and ODD.Achievements.Rankings then
        local board = ODD.Achievements.Rankings:GetGnomeLeaderboard(currentSort)
        local rowHeight = 28

        for _, r in ipairs(rowFrames) do r:Hide() end

        local currentY = 0
        for i, entry in ipairs(board) do
            local row = rowFrames[i]
            if not row then
                row = CreateFrame("Frame", nil, scrollChild)
                row:SetSize(718, 26)
                ODD.UI.Components:ApplyRoundedSurface(row, 6, {
                    corner = 6,
                    bgColor = { 0.115, 0.108, 0.138, 0.94 },
                    borderColor = { 0.30, 0.28, 0.36, 0.50 },
                })

                local rRank = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rRank:SetPoint("LEFT", row, "LEFT", 10, 0)
                rRank:SetWidth(32)
                rRank:SetJustifyH("LEFT")
                row.rank = rRank

                local rName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rName:SetPoint("LEFT", row, "LEFT", 44, 0)
                rName:SetWidth(380)
                rName:SetJustifyH("LEFT")
                rName:SetWordWrap(false)
                row.name = rName

                local rKills = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rKills:SetPoint("RIGHT", row, "RIGHT", -115, 0)
                rKills:SetWidth(100)
                rKills:SetJustifyH("RIGHT")
                row.kills = rKills

                local rPoints = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rPoints:SetPoint("RIGHT", row, "RIGHT", -14, 0)
                rPoints:SetWidth(86)
                rPoints:SetJustifyH("RIGHT")
                row.points = rPoints

                rowFrames[i] = row
            end

            row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, currentY)
            currentY = currentY - rowHeight

            if i == 1 then
                row:SetBackdropColor(0.24, 0.18, 0.06, 0.85)
                row:SetBackdropBorderColor(0.76, 0.58, 0.20, 0.90)
                row.rank:SetText("|cFFFFD700#1|r")
            else
                local shade = (i % 2 == 0) and 0.11 or 0.14
                row:SetBackdropColor(shade, shade - 0.01, shade + 0.01, 0.65)
                row:SetBackdropBorderColor(0.20, 0.18, 0.22, 0.45)
                row.rank:SetText(string.format("|cFF999999#%d|r", i))
            end

            local color = CLASS_COLORS[entry.className] or "FFFFFFFF"
            local tag = entry.isSelf and "  |cFF00FF66(Tú)|r" or ""
            row.name:SetText(string.format("|c%s%s|r%s", color, entry.name or "?", tag))
            row.kills:SetText(string.format("|cFFFFD100%d Bajas|r", entry.kills or 0))
            row.points:SetText(string.format("|cFF00FFCC%d pts|r", entry.points or 0))
            row:Show()
        end

        scrollChild:SetHeight(math.max(1, #board * rowHeight))
    end

    -- 2. Zonas Calientes (Heatmap)
    if ODD.UI.HistoryTab and ODD.UI.HistoryTab.CalculateTopZones then
        local topZones, totalTracked = ODD.UI.HistoryTab:CalculateTopZones()
        local barColors = {
            { 0.88, 0.22, 0.14 },
            { 0.94, 0.46, 0.12 },
            { 0.92, 0.72, 0.14 },
            { 0.78, 0.52, 0.18 },
        }

        for idx = 1, 4 do
            local zItem = zoneBars[idx]
            if zItem then
                local entry = topZones[idx]
                if entry and totalTracked > 0 then
                    local pct = math.floor((entry.count / totalTracked) * 100 + 0.5)
                    local col = barColors[idx] or barColors[4]
                    zItem.label:SetText(string.format("|cFFFFD100%d.|r |cFFFFFFFF%s|r — |cFF00FFCC%d%%|r", idx, entry.name, pct))
                    zItem.bar:SetProgress(pct, 100, "", col[1], col[2], col[3])
                    zItem:Show()
                else
                    zItem:Hide()
                end
            end
        end
    end

    -- 3. Últimos Desahucios
    for key, btn in pairs(evictFilterBtns) do
        ODD.UI.Components:SetNativeButtonActive(btn, key == currentEvictFilter, btn.rawText, "FFFFFFFF")
    end

    if evictScrollChild and ODD.UI.HistoryTab and ODD.UI.HistoryTab.GetEvictionsList then
        local allEvictions = ODD.UI.HistoryTab:GetEvictionsList()
        local filtered = {}
        if nonGnomeBtn then
            ODD.UI.Components:SetNativeButtonActive(nonGnomeBtn, includeNonGnomes, "Incluir resto de razas", "FFFFFFFF")
        end

        for _, ev in ipairs(allEvictions) do
            if #filtered >= 50 then break end
            local matchOwner = currentEvictFilter == "all"
                or (currentEvictFilter == "self" and ev.isSelf)
                or (currentEvictFilter == "guild" and not ev.isSelf)
            local matchRace = includeNonGnomes or (ev.isGnome ~= false)
            if matchOwner and matchRace then
                table.insert(filtered, ev)
            end
        end

        for _, r in ipairs(evictRows) do r:Hide() end

        local rowH = 34
        local yOff = 0
        for i, ev in ipairs(filtered) do
            local row = evictRows[i]
            if not row then
                row = CreateFrame("Frame", nil, evictScrollChild)
                row:SetSize(332, 30)

                local bg = row:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(row)
                row.bg = bg

                local line1 = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                line1:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -2)
                line1:SetPoint("RIGHT", row, "RIGHT", -6, 0)
                line1:SetJustifyH("LEFT")
                line1:SetWordWrap(false)
                row.line1 = line1

                local line2 = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                line2:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 2)
                line2:SetPoint("RIGHT", row, "RIGHT", -6, 0)
                line2:SetJustifyH("LEFT")
                line2:SetWordWrap(false)
                row.line2 = line2

                row:EnableMouse(true)
                row:SetScript("OnEnter", function(self)
                    self.bg:SetColorTexture(0.24, 0.14, 0.14, 0.55)
                    local d = self.evData
                    if not d then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(string.format("%s abatió a %s (%s)", d.killerName or "?", d.victimName or "Gnomo", d.victimRace or "Gnome"), 1, 0.82, 0)
                    GameTooltip:AddLine(string.format("Zona: %s", d.zone or "Mundo Abierto"), 0.85, 0.85, 0.85)
                    GameTooltip:AddLine(date("%d/%m/%Y %H:%M", d.timestamp or 0), 0.6, 0.6, 0.6)
                    if d.wasEating then GameTooltip:AddLine("• Comiendo (Indefenso)", 1, 0.5, 0) end
                    if d.wasMounted then GameTooltip:AddLine("• En montura", 1, 0.82, 0) end
                    if d.inGuildGroup then GameTooltip:AddLine("• Patrulla de hermandad", 0, 1, 0.8) end
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function(self)
                    self.bg:SetColorTexture(0.12, 0.11, 0.14, (self.rowIdx % 2 == 0) and 0.35 or 0.18)
                    GameTooltip:Hide()
                end)

                evictRows[i] = row
            end

            row.rowIdx = i
            row.evData = ev
            row:SetPoint("TOPLEFT", evictScrollChild, "TOPLEFT", 0, yOff)
            yOff = yOff - rowH
            row.bg:SetColorTexture(0.12, 0.11, 0.14, (i % 2 == 0) and 0.35 or 0.18)

            local kCol = CLASS_COLORS[ev.killerClass] or "FFFFD100"
            local vCol = CLASS_COLORS[ev.victimClass] or "FFFFFFFF"
            local rel = FormatRelTime(ev.timestamp)
            local raceLabel = ev.victimRace or ((ev.isGnome == false) and "Alianza" or "Gnome")
            row.line1:SetText(string.format("|cFF888888%s|r • |c%s%s|r abatió a |c%s%s|r |cFFAAAAAA(%s)|r",
                rel, kCol, Ambiguate(ev.killerName or "?", "none"), vCol, ev.victimName or "Gnomo", raceLabel))
            row.line2:SetText(string.format("Nv. %s  •  |cFF00FFCC%s|r", tostring(ev.victimLevel or "??"), ev.zone or "Desconocida"))
            row:Show()
        end

        evictScrollChild:SetHeight(math.max(1, #filtered * rowH))
    end
end

function GnomometerTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Gnomómetro y Desahucios", 0, 0)

    -- ========================================================
    -- SECCIÓN SUPERIOR: CLASIFICACIÓN DE HERMANDAD
    -- ========================================================
    local lbSub = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbSub:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -26)
    lbSub:SetText("|cFFCCCCCCClasificación de Hermandad|r")

    btnSortPoints = ODD.UI.Components:CreateNativeButton(frame, "Más Puntos", 94, 22)
    btnSortPoints:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -22)
    btnSortPoints:SetScript("OnClick", function()
        currentSort = "points"
        GnomometerTab:Refresh()
    end)

    btnSortKills = ODD.UI.Components:CreateNativeButton(frame, "Más Bajas", 90, 22)
    btnSortKills:SetPoint("RIGHT", btnSortPoints, "LEFT", -6, 0)
    btnSortKills:SetScript("OnClick", function()
        currentSort = "kills"
        GnomometerTab:Refresh()
    end)

    local lbContainer = ODD.UI.Components:CreateSectionBox(frame, 752, 160, false, 0.92)
    lbContainer:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -48)

    local scrollFrame = CreateFrame("ScrollFrame", "ODD_LeaderboardScrollFrame", lbContainer, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(724, 146)
    scrollFrame:SetPoint("TOPLEFT", lbContainer, "TOPLEFT", 6, -7)

    scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(718, 1)
    scrollFrame:SetScrollChild(scrollChild)

    -- ========================================================
    -- SECCIÓN INFERIOR IZQUIERDA: ZONAS CALIENTES (HEATMAP)
    -- ========================================================
    local zonesBox = ODD.UI.Components:CreateSectionBox(frame, 368, 198, false, 0.92)
    zonesBox:SetPoint("TOPLEFT", lbContainer, "BOTTOMLEFT", 0, -10)

    local zTitle = zonesBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    zTitle:SetPoint("TOPLEFT", zonesBox, "TOPLEFT", 12, -10)
    zTitle:SetText("Zonas Calientes |cFF888888(Mapa de Calor)|r")

    for i = 1, 4 do
        local row = CreateFrame("Frame", nil, zonesBox)
        row:SetSize(344, 34)
        row:SetPoint("TOPLEFT", zonesBox, "TOPLEFT", 12, -36 - (i - 1) * 38)

        local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
        lbl:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        lbl:SetJustifyH("LEFT")
        lbl:SetWordWrap(false)
        lbl:SetText(string.format("%d. --", i))
        row.label = lbl

        local bar = ODD.UI.Components:CreateProgressBar(row, 344, 12)
        bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
        row.bar = bar

        row:Hide()
        zoneBars[i] = row
    end

    -- ========================================================
    -- SECCIÓN INFERIOR DERECHA: ÚLTIMOS DESAHUCIOS
    -- ========================================================
    local evictBox = ODD.UI.Components:CreateSectionBox(frame, 368, 198, false, 0.92)
    evictBox:SetPoint("TOPLEFT", zonesBox, "TOPRIGHT", 16, 0)

    local eTitle = evictBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    eTitle:SetPoint("TOPLEFT", evictBox, "TOPLEFT", 12, -10)
    eTitle:SetText("Últimos Desahucios")

    nonGnomeBtn = ODD.UI.Components:CreateNativeButton(evictBox, "Incluir resto de razas", 126, 19)
    nonGnomeBtn:SetPoint("TOPRIGHT", evictBox, "TOPRIGHT", -10, -8)
    nonGnomeBtn:SetScript("OnClick", function()
        includeNonGnomes = not includeNonGnomes
        GnomometerTab:Refresh()
    end)

    local function MakeEvFilter(key, label, anchorTo, xOff)
        local btn = ODD.UI.Components:CreateNativeButton(evictBox, label, 46, 19)
        btn:SetPoint("TOPRIGHT", anchorTo, "TOPRIGHT", xOff, -8)
        btn.rawText = label
        btn:SetScript("OnClick", function()
            currentEvictFilter = key
            GnomometerTab:Refresh()
        end)
        evictFilterBtns[key] = btn
    end

    -- Filtros de Últimos Desahucios: solo toggle Incluir resto de razas

    local evScroll = CreateFrame("ScrollFrame", "ODD_EvictionsScrollFrame", evictBox, "UIPanelScrollFrameTemplate")
    evScroll:SetSize(336, 152)
    evScroll:SetPoint("TOPLEFT", evictBox, "TOPLEFT", 8, -36)

    evictScrollChild = CreateFrame("Frame", nil, evScroll)
    evictScrollChild:SetSize(332, 1)
    evScroll:SetScrollChild(evictScrollChild)

    frame:SetScript("OnShow", function()
        GnomometerTab:Refresh()
    end)

    GnomometerTab:Refresh()
    return frame
end
