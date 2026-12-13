local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local DuelsTab = {}
ODD.UI = ODD.UI or {}
ODD.UI.DuelsTab = DuelsTab

local frame = nil
local kpiRecord, kpiStreak, kpiChamp = nil, nil, nil
local rankRows = {}
local histRows = {}

function DuelsTab:Refresh()
    if not frame or not ODD.PvP or not ODD.PvP.Duels then return end

    local board = ODD.PvP.Duels:GetLeaderboard()
    local recent = ODD.PvP.Duels:GetRecentDuels()

    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or ""
    local myW, myL, myStreak = 0, 0, 0
    for _, row in ipairs(board) do
        if row.name:lower() == myName:lower() then
            myW = row.wins
            myL = row.losses
            myStreak = row.streak
            break
        end
    end

    if kpiRecord then kpiRecord:SetText(string.format("|cFF00FF66%d|r / |cFFFF4444%d|r", myW, myL)) end
    if kpiStreak then kpiStreak:SetText(tostring(myStreak)) end
    if kpiChamp then
        local champ = board[1]
        kpiChamp:SetText(champ and string.format("|cFFFFD100%s|r (%dV)", champ.name, champ.wins) or "Sin datos")
    end

    for _, r in ipairs(rankRows) do r:Hide() end
    for i = 1, math.min(10, #board) do
        local item = board[i]
        local row = rankRows[i]
        if row then
            row.left:SetText(string.format("|cFFFFD100#%d|r %s", i, item.name))
            row.right:SetText(string.format("|cFF00FF66%dV|r - |cFFFF4444%dD|r (%d%%)", item.wins, item.losses, item.winRate))
            row:Show()
        end
    end

    for _, r in ipairs(histRows) do r:Hide() end
    for i = 1, math.min(10, #recent) do
        local item = recent[i]
        local row = histRows[i]
        if row then
            row.left:SetText(string.format("|cFF00FF66%s|r > |cFFFF6666%s|r", item.winner or "?", item.loser or "?"))
            row.right:SetText(item.ts and date("%d/%m %H:%M", item.ts) or "")
            row:Show()
        end
    end
end

function DuelsTab:Create(parent)
    frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Duelos de Hermandad", 0, 0)

    local function MakeKPI(title, xOff, w, bgTex)
        local card = ODD.UI.Components:CreateSectionBox(frame, w, 58, false, 0.90)
        card:SetPoint("TOPLEFT", frame, "TOPLEFT", xOff, -28)
        if bgTex then
            local bg = card:CreateTexture(nil, "BORDER", nil, -1)
            bg:SetPoint("TOPLEFT", card, "TOPLEFT", 2, -2)
            bg:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -2, 2)
            bg:SetTexture(bgTex)
            bg:SetTexCoord(0, 1, 0.35, 1)
            bg:SetAlpha(0.85)
        end
        local t = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        t:SetPoint("TOP", card, "TOP", 0, -8)
        t:SetText(title)
        local v = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        v:SetPoint("CENTER", card, "CENTER", 0, -8)
        v:SetText("0")
        return v
    end

    kpiRecord = MakeKPI("Tus Victorias / Derrotas", 0, 240, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Duels\\duel_kpi_record.tga")
    kpiStreak = MakeKPI("Tu Racha Actual", 252, 200, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Duels\\duel_kpi_streak.tga")
    kpiChamp  = MakeKPI("Campeón de Hermandad", 464, 288, "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Duels\\duel_kpi_champ.tga")

    local leftBox = ODD.UI.Components:CreateSectionBox(frame, 370, 304, false, 0.92)
    leftBox:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -96)
    local lBg = leftBox:CreateTexture(nil, "BORDER", nil, -1)
    lBg:SetPoint("TOPLEFT", leftBox, "TOPLEFT", 2, -2)
    lBg:SetPoint("BOTTOMRIGHT", leftBox, "BOTTOMRIGHT", -2, 2)
    lBg:SetTexture("Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Duels\\duels_ranking_bg.tga")
    lBg:SetAlpha(0.75)
    local lTitle = leftBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lTitle:SetPoint("TOPLEFT", leftBox, "TOPLEFT", 12, -10)
    lTitle:SetText("Ranking de Duelistas")

    local rightBox = ODD.UI.Components:CreateSectionBox(frame, 370, 304, false, 0.92)
    rightBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -96)
    local rBg = rightBox:CreateTexture(nil, "BORDER", nil, -1)
    rBg:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 2, -2)
    rBg:SetPoint("BOTTOMRIGHT", rightBox, "BOTTOMRIGHT", -2, 2)
    rBg:SetTexture("Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Duels\\duels_history_bg.tga")
    rBg:SetAlpha(0.75)
    local rTitle = rightBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rTitle:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 12, -10)
    rTitle:SetText("Últimos Duelos")

    local function CreateListRows(box, store)
        for i = 1, 10 do
            local row = CreateFrame("Frame", nil, box)
            row:SetSize(344, 24)
            row:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -34 - (i - 1) * 26)
            local left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            left:SetPoint("LEFT", row, "LEFT", 0, 0)
            left:SetWidth(210)
            left:SetJustifyH("LEFT")
            left:SetWordWrap(false)
            local right = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            right:SetPoint("RIGHT", row, "RIGHT", 0, 0)
            right:SetJustifyH("RIGHT")
            row.left = left
            row.right = right
            row:Hide()
            store[i] = row
        end
    end

    CreateListRows(leftBox, rankRows)
    CreateListRows(rightBox, histRows)

    frame:SetScript("OnShow", function() DuelsTab:Refresh() end)
    DuelsTab:Refresh()
    return frame
end
