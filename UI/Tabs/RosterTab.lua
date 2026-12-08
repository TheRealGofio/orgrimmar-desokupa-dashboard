local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local RosterTab = {}
ODD.UI.RosterTab = RosterTab

local summaryLabel = nil
local rosterScrollChild = nil
local memberRows = {}
local searchBox = nil
local onlyOnlineCheck = nil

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

function RosterTab:Refresh()
    if not summaryLabel or not rosterScrollChild then return end

    local members = ODD.Guild.Roster:GetCachedMembers()
    if #members == 0 and ODD.API.Forever:IsInGuild() then
        members = ODD.Guild.Roster:Refresh()
    end

    local globalDB = ODD.Database:GetGlobal()
    local profiles = (globalDB and globalDB.profiles) or {}
    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
    local myShortName = UnitName("player") or myName
    local isSameFn = ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer
    local peers = ODD.Network and ODD.Network.Peers

    local function HasAddon(memberName)
        if not memberName or memberName == "" then return false end
        if isSameFn and (isSameFn(ODD.API.Forever, memberName, myName) or isSameFn(ODD.API.Forever, memberName, myShortName)) then return true end
        local mLower = memberName:lower()
        if mLower == (myName or ""):lower() or mLower == (myShortName or ""):lower() then return true end
        if profiles[memberName] then return true end
        for pName, _ in pairs(profiles) do
            if isSameFn and isSameFn(ODD.API.Forever, pName, memberName) then return true end
            if pName:lower() == mLower then return true end
        end
        if peers and peers[memberName] then return true end
        return false
    end

    local addonMembers = {}
    local onlineCount = 0
    for _, m in ipairs(members) do
        if HasAddon(m.name) then
            table.insert(addonMembers, m)
            if m.online then onlineCount = onlineCount + 1 end
        end
    end

    summaryLabel:SetText(string.format("Con addon: |cFFFFFFFF%d|r  •  En línea: |cFF00FF66%d|r", #addonMembers, onlineCount))

    if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.UpdateHeaderOnline then
        ODD.UI.Dashboard:UpdateHeaderOnline()
    end

    for _, r in ipairs(memberRows) do r:Hide() end

    local query = searchBox and searchBox:GetText():lower() or ""
    local onlyOnline = onlyOnlineCheck and (onlyOnlineCheck:GetChecked() == true) or false

    local filtered = {}
    for _, m in ipairs(addonMembers) do
        local matchesQuery = (query == "") or (m.name and m.name:lower():find(query, 1, true)) or (m.rankName and m.rankName:lower():find(query, 1, true))
        local matchesOnline = (not onlyOnline) or (m.online == true)
        if matchesQuery and matchesOnline then
            table.insert(filtered, m)
        end
    end

    table.sort(filtered, function(a, b)
        if a.online ~= b.online then return a.online == true end
        if a.rankIndex ~= b.rankIndex then return (a.rankIndex or 99) < (b.rankIndex or 99) end
        return (a.name or "") < (b.name or "")
    end)

    local rank1KillsName, rank1PointsName = nil, nil
    if ODD.Achievements and ODD.Achievements.Rankings then
        local killBoard = ODD.Achievements.Rankings:GetGnomeLeaderboard("kills")
        if killBoard and killBoard[1] and killBoard[1].kills and killBoard[1].kills > 0 then
            rank1KillsName = killBoard[1].name:lower()
        end
        local ptBoard = ODD.Achievements.Rankings:GetGnomeLeaderboard("points")
        if ptBoard and ptBoard[1] and ptBoard[1].points and ptBoard[1].points > 0 then
            rank1PointsName = ptBoard[1].name:lower()
        end
    end

    local globalDB = ODD.Database:GetGlobal()
    local profiles = (globalDB and globalDB.profiles) or {}

    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
    local myShortName = UnitName("player") or myName
    local myKills, myPoints, myNemAvenged, myNemQuests = 0, 0, 0, 0
    local charDB = ODD.Database:GetChar()
    if charDB and charDB.observations and charDB.observations.gnomes then
        myKills = charDB.observations.gnomes.kills or 0
    end
    if charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesisStats then
        local nst = charDB.observations.pvp.nemesisStats
        myNemAvenged = (nst.personalAvenged or 0) + (nst.guildAvenged or 0)
        myNemQuests = nst.questsCompleted or 0
    end
    if ODD.Achievements and ODD.Achievements.Medals then
        myPoints = ODD.Achievements.Medals:GetPlayerAchievementPoints()
    end

    local function GetMemberStats(cleanName)
        if not cleanName or cleanName == "" then return 0, 0, 0, 0 end
        local isSame = ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer
        if isSame and (isSame(ODD.API.Forever, cleanName, myName) or isSame(ODD.API.Forever, cleanName, myShortName)) then
            return myKills, myPoints, myNemAvenged, myNemQuests
        end
        local cLower = cleanName:lower()
        if cLower == myName:lower() or cLower == myShortName:lower() then
            return myKills, myPoints, myNemAvenged, myNemQuests
        end
        local prof = profiles[cleanName]
        if prof then
            return prof.gnomeKills or 0, prof.achievementPoints or 0, prof.nemesisAvenged or 0, prof.nemesisQuests or 0
        end
        for pName, pData in pairs(profiles) do
            if isSame and isSame(ODD.API.Forever, pName, cleanName) then
                return pData.gnomeKills or 0, pData.achievementPoints or 0, pData.nemesisAvenged or 0, pData.nemesisQuests or 0
            end
            local pLower = pName:lower()
            if pLower == cLower or pLower:find("^" .. cLower) or cLower:find("^" .. pLower) then
                return pData.gnomeKills or 0, pData.achievementPoints or 0, pData.nemesisAvenged or 0, pData.nemesisQuests or 0
            end
        end
        return 0, 0, 0, 0
    end

    local rowHeight = 25
    local currentY = 0

    for i, m in ipairs(filtered) do
        local row = memberRows[i]
        if not row then
            row = CreateFrame("Frame", nil, rosterScrollChild)
            row:SetSize(716, 23)

            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(row)
            row.bg = bg

            local rStatus = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rStatus:SetPoint("LEFT", row, "LEFT", 8, 0)
            row.status = rStatus

            local rName = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rName:SetPoint("LEFT", row, "LEFT", 50, 0)
            rName:SetWidth(140)
            rName:SetJustifyH("LEFT")
            rName:SetWordWrap(false)
            row.name = rName

            local rLvl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rLvl:SetPoint("LEFT", row, "LEFT", 194, 0)
            row.lvl = rLvl

            local rRank = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rRank:SetPoint("LEFT", row, "LEFT", 228, 0)
            rRank:SetWidth(104)
            rRank:SetJustifyH("LEFT")
            rRank:SetWordWrap(false)
            row.rank = rRank

            local rTitle = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rTitle:SetPoint("LEFT", row, "LEFT", 338, 0)
            rTitle:SetWidth(150)
            rTitle:SetJustifyH("LEFT")
            rTitle:SetWordWrap(false)
            row.title = rTitle

            local rNemesis = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rNemesis:SetPoint("LEFT", row, "LEFT", 496, 0)
            rNemesis:SetWidth(74)
            rNemesis:SetJustifyH("CENTER")
            rNemesis:SetWordWrap(false)
            row.nemesis = rNemesis

            local rZone = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            rZone:SetPoint("RIGHT", row, "RIGHT", -10, 0)
            rZone:SetWidth(130)
            rZone:SetJustifyH("RIGHT")
            rZone:SetWordWrap(false)
            row.zone = rZone

            row:EnableMouse(true)
            row:SetScript("OnEnter", function(self)
                self.bg:SetColorTexture(0.24, 0.16, 0.12, 0.65)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if self.memberData then
                    local md = self.memberData
                    local cName = Ambiguate(md.name or "Desconocido", "none")
                    local cColor = CLASS_COLORS[md.className] or "FFFFFFFF"
                    GameTooltip:AddLine(string.format("|c%s%s|r (Nivel %s %s)", cColor, cName, tostring(md.level or "?"), md.className or ""), 1, 1, 1)
                    GameTooltip:AddLine(string.format("Rango de Hermandad: |cFFFFD100%s|r", md.rankName or "-"), 0.9, 0.9, 0.9)
                    if self.honoraryTitle then
                        GameTooltip:AddLine(string.format("Título ODD: |c%s%s|r", self.honoraryTitleColor or "FFFFFFFF", self.honoraryTitle), 1, 0.82, 0)
                    end
                    GameTooltip:AddLine(string.format("Bajas de gnomos: |cFFFFD100%d|r", self.kills or 0), 1, 1, 1)
                    GameTooltip:AddLine(string.format("Puntos de Logro: |cFF00FFCC%d pts|r", self.points or 0), 1, 1, 1)
                    GameTooltip:AddLine(string.format("Némesis abatidos: |cFFFF5555%d|r", self.nemesisAvenged or 0), 1, 1, 1)
                    GameTooltip:AddLine(string.format("Contratos completados: |cFFFFD100%d|r", self.nemesisQuests or 0), 1, 1, 1)
                    if md.online then
                        GameTooltip:AddLine(string.format("Ubicación: |cFF00FF00%s|r", md.zone or "Mundo Abierto"), 0.8, 1, 0.8)
                    else
                        GameTooltip:AddLine("Estado: |cFF888888Desconectado|r", 0.6, 0.6, 0.6)
                    end
                end
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave", function(self)
                local alpha = (self.rowIndex and self.rowIndex % 2 == 0) and 0.35 or 0.18
                self.bg:SetColorTexture(0.12, 0.11, 0.14, alpha)
                GameTooltip:Hide()
            end)

            memberRows[i] = row
        end

        row.rowIndex = i
        row.memberData = m
        row:SetPoint("TOPLEFT", rosterScrollChild, "TOPLEFT", 0, currentY)
        currentY = currentY - rowHeight
        row.bg:SetColorTexture(0.12, 0.11, 0.14, (i % 2 == 0) and 0.35 or 0.18)

        local classCol = CLASS_COLORS[m.className] or "FFFFFFFF"
        local cleanName = Ambiguate(m.name or "Desconocido", "none")
        local kCount, pCount, nemCount, questCount = GetMemberStats(cleanName)
        row.kills = kCount
        row.points = pCount
        row.nemesisAvenged = nemCount or 0
        row.nemesisQuests = questCount or 0

        local isSame = ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer
        local isR1Kills = (rank1KillsName ~= nil) and (
            cleanName:lower() == Ambiguate(rank1KillsName, "none"):lower()
            or (isSame and isSame(ODD.API.Forever, cleanName, rank1KillsName))
        )
        local isR1Points = (rank1PointsName ~= nil) and (
            cleanName:lower() == Ambiguate(rank1PointsName, "none"):lower()
            or (isSame and isSame(ODD.API.Forever, cleanName, rank1PointsName))
        )
        local hTitle, hColor = "Aspirante", "FF888888"
        local rankings = ODD.Achievements and ODD.Achievements.Rankings
        if rankings and rankings.GetPlayerHonoraryInfo then
            local pInfo = rankings:GetPlayerHonoraryInfo(cleanName)
            if pInfo and pInfo.title then
                hTitle = pInfo.title
                hColor = pInfo.colorHex or hColor
            elseif rankings.GetHonoraryTitle then
                hTitle, hColor = rankings:GetHonoraryTitle(kCount, pCount, isR1Kills, isR1Points, {
                    nemAvenged = row.nemesisAvenged,
                    questsCompleted = row.nemesisQuests,
                })
            end
        elseif rankings and rankings.GetHonoraryTitle then
            hTitle, hColor = rankings:GetHonoraryTitle(kCount, pCount, isR1Kills, isR1Points)
        end
        row.honoraryTitle = hTitle
        row.honoraryTitleColor = hColor

        if m.online then
            row.status:SetText("|cFF00FF66[ON]|r")
            row.name:SetText(string.format("|c%s%s|r", classCol, cleanName))
            row.lvl:SetText(string.format("|cFFFFD100%s|r", tostring(m.level or "?")))
            row.zone:SetText(m.zone or "Desconocida")
        else
            row.status:SetText("|cFF777777[OFF]|r")
            row.name:SetText(string.format("|cFF888888%s|r", cleanName))
            row.lvl:SetText(string.format("|cFF888888%s|r", tostring(m.level or "?")))
            row.zone:SetText("|cFF666666Desconectado|r")
        end

        row.rank:SetText(string.format("|cFFCCCCCC%s|r", m.rankName or "-"))
        row.title:SetText(string.format("|c%s%s|r", hColor, hTitle))
        if (nemCount or 0) > 0 or (questCount or 0) > 0 then
            row.nemesis:SetText(string.format("|cFFFF7A7A%d|r / |cFFFFD100%d|r", nemCount or 0, questCount or 0))
        else
            row.nemesis:SetText("|cFF6666660 / 0|r")
        end
        row:Show()
    end

    rosterScrollChild:SetHeight(math.max(1, #filtered * rowHeight))
end

function RosterTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Miembros de Hermandad", 0, 0)

    local summaryPill = ODD.UI.Components:CreateSectionBox(frame, 230, 24, false, 0.90)
    summaryPill:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 2)

    summaryLabel = summaryPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summaryLabel:SetPoint("CENTER", summaryPill, "CENTER", 0, 0)
    summaryLabel:SetText("Miembros: 0")

    -- Barra de búsqueda y filtro
    local searchLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    searchLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -34)
    searchLabel:SetText("Buscar:")

    searchBox = CreateFrame("EditBox", "ODD_RosterSearchBox", frame, "InputBoxTemplate")
    searchBox:SetSize(180, 22)
    searchBox:SetPoint("LEFT", searchLabel, "RIGHT", 8, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetScript("OnTextChanged", function()
        RosterTab:Refresh()
    end)

    onlyOnlineCheck = CreateFrame("CheckButton", nil, frame)
    onlyOnlineCheck:SetSize(20, 20)
    onlyOnlineCheck:SetPoint("LEFT", searchBox, "RIGHT", 16, 0)
    onlyOnlineCheck:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    onlyOnlineCheck:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    onlyOnlineCheck:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
    onlyOnlineCheck:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    onlyOnlineCheck:SetChecked(false)

    local checkLabel = onlyOnlineCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    checkLabel:SetPoint("LEFT", onlyOnlineCheck, "RIGHT", 6, 0)
    checkLabel:SetText("Solo en línea")

    onlyOnlineCheck:SetScript("OnClick", function()
        RosterTab:Refresh()
    end)

    local listContainer = ODD.UI.Components:CreateSectionBox(frame, 752, 356, false, 0.92)
    listContainer:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -62)

    local headerFrame = CreateFrame("Frame", nil, listContainer)
    headerFrame:SetSize(724, 20)
    headerFrame:SetPoint("TOPLEFT", listContainer, "TOPLEFT", 6, -6)

    local colState = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colState:SetPoint("LEFT", headerFrame, "LEFT", 8, 0)
    colState:SetText("Est")

    local colName = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colName:SetPoint("LEFT", headerFrame, "LEFT", 50, 0)
    colName:SetText("Nombre")

    local colLvl = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colLvl:SetPoint("LEFT", headerFrame, "LEFT", 194, 0)
    colLvl:SetText("Nv.")

    local colRank = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colRank:SetPoint("LEFT", headerFrame, "LEFT", 228, 0)
    colRank:SetText("Rango")

    local colTitle = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colTitle:SetPoint("LEFT", headerFrame, "LEFT", 338, 0)
    colTitle:SetText("Título Honorífico ODD")

    local colNemesis = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colNemesis:SetPoint("LEFT", headerFrame, "LEFT", 496, 0)
    colNemesis:SetWidth(74)
    colNemesis:SetJustifyH("CENTER")
    colNemesis:SetText("Ném / Mis")

    local colZone = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    colZone:SetPoint("RIGHT", headerFrame, "RIGHT", -10, 0)
    colZone:SetText("Zona / Estado")

    local scrollFrame = CreateFrame("ScrollFrame", "ODD_RosterScrollFrame", listContainer, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(724, 320)
    scrollFrame:SetPoint("TOPLEFT", headerFrame, "BOTTOMLEFT", 0, -4)

    rosterScrollChild = CreateFrame("Frame", nil, scrollFrame)
    rosterScrollChild:SetSize(716, 1)
    scrollFrame:SetScrollChild(rosterScrollChild)

    frame:SetScript("OnShow", function()
        if ODD.API.Guild and ODD.API.Guild.RequestRoster then
            ODD.API.Guild:RequestRoster()
        end
        if ODD.Guild and ODD.Guild.Roster then
            ODD.Guild.Roster:Refresh()
        end
        RosterTab:Refresh()
    end)

    RosterTab:Refresh()
    return frame
end
