local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local MedalsTab = {}
ODD.UI.MedalsTab = MedalsTab

local medalsScrollChild = nil
local medalCards = {}
local statsSummaryLabel = nil
local globalProgBar = nil
local filterButtons = {}
local currentFilter = "all" -- "all" | "done" | "pending" | "rewards"
local searchQuery = ""

local function FormatRewardSummary(rewards)
    if not rewards then return nil end
    local parts = {}
    for _, tDef in ipairs(rewards.titles or {}) do
        table.insert(parts, string.format("|c%s<%s>|r", tDef.hex or "FFFFD100", tDef.name))
    end
    for _, fDef in ipairs(rewards.frames or {}) do
        table.insert(parts, string.format("|c%s%s|r", fDef.hex or "FFFFD100", fDef.name))
    end
    if #parts == 0 then return nil end
    return "|cFF00FFCCPremio:|r " .. table.concat(parts, " • ")
end

function MedalsTab:Refresh()
    if not medalsScrollChild or not ODD.Achievements or not ODD.Achievements.Medals then return end

    for key, btn in pairs(filterButtons) do
        ODD.UI.Components:SetNativeButtonActive(btn, key == currentFilter, btn.rawText, "FFFFFFFF")
    end

    local rankings = ODD.Achievements and ODD.Achievements.Rankings
    local allMedals = ODD.Achievements.Medals:GetPlayerMedals()
    local completedCount = 0
    local earnedPoints = 0
    local totalPoints = 0
    local filtered = {}

    for _, m in ipairs(allMedals) do
        local pts = m.points or 10
        totalPoints = totalPoints + pts
        if m.completed then
            completedCount = completedCount + 1
            earnedPoints = earnedPoints + pts
        end
        local rewards = (rankings and rankings.GetRewardsForMedal) and rankings:GetRewardsForMedal(m.id) or { titles = {}, frames = {} }
        m.rewards = rewards
        local hasRewards = (#rewards.titles > 0 or #rewards.frames > 0)

        local matchesFilter = (currentFilter == "all")
            or (currentFilter == "done" and m.completed)
            or (currentFilter == "pending" and not m.completed)
            or (currentFilter == "rewards" and hasRewards)

        local matchesSearch = true
        if searchQuery ~= "" then
            local q = string.lower(searchQuery)
            local n = string.lower(m.name or "")
            local d = string.lower(m.desc or "")
            matchesSearch = (string.find(n, q, 1, true) ~= nil) or (string.find(d, q, 1, true) ~= nil)
        end

        if matchesFilter and matchesSearch then
            table.insert(filtered, m)
        end
    end

    if statsSummaryLabel then
        statsSummaryLabel:SetText(string.format("Puntos de Logro: |cFFFFD100%d / %d pts|r  •  |cFF00FF66%d / %d|r Medallas Completadas",
            earnedPoints, totalPoints, completedCount, #allMedals))
    end
    if globalProgBar then
        globalProgBar:SetProgress(earnedPoints, math.max(1, totalPoints), "", 0.85, 0.65, 0.16)
    end

    for _, c in ipairs(medalCards) do c:Hide() end

    local cardW = 352
    local cardH = 82
    local gapX = 12
    local gapY = 8

    for i, m in ipairs(filtered) do
        local card = medalCards[i]
        if not card then
            card = CreateFrame("Frame", nil, medalsScrollChild)
            card:SetSize(cardW, cardH)
            ODD.UI.Components:ApplyRoundedSurface(card, 8, {
                bgColor = { 0.112, 0.105, 0.132, 0.95 },
                borderColor = { 0.30, 0.28, 0.36, 0.52 },
            })

            local iconBox = CreateFrame("Frame", nil, card)
            iconBox:SetSize(46, 46)
            iconBox:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -10)
            ODD.UI.Components:ApplyRoundedSurface(iconBox, 6, {
                corner = 6,
                bgColor = { 0.05, 0.05, 0.07, 1.0 },
                borderColor = { 0.48, 0.40, 0.24, 0.72 },
            })
            card.iconBox = iconBox

            local icon = iconBox:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", iconBox, "TOPLEFT", 2, -2)
            icon:SetPoint("BOTTOMRIGHT", iconBox, "BOTTOMRIGHT", -2, 2)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            card.icon = icon

            local ptsFs = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            ptsFs:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -9)
            card.ptsFs = ptsFs

            local title = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            title:SetPoint("TOPLEFT", iconBox, "TOPRIGHT", 10, 1)
            title:SetPoint("RIGHT", ptsFs, "LEFT", -6, 0)
            title:SetJustifyH("LEFT")
            title:SetWordWrap(false)
            card.title = title

            local desc = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
            desc:SetPoint("RIGHT", card, "RIGHT", -10, 0)
            desc:SetJustifyH("LEFT")
            desc:SetWordWrap(false)
            card.desc = desc

            local rewardFs = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rewardFs:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -2)
            rewardFs:SetPoint("RIGHT", card, "RIGHT", -10, 0)
            rewardFs:SetJustifyH("LEFT")
            rewardFs:SetWordWrap(false)
            card.rewardFs = rewardFs

            local progBar = ODD.UI.Components:CreateProgressBar(card, 276, 15)
            progBar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 66, 8)
            progBar:SetPoint("RIGHT", card, "RIGHT", -10, 0)
            card.progBar = progBar

            card:EnableMouse(true)
            card:SetScript("OnEnter", function(self)
                self:SetBackdropColor(0.18, 0.14, 0.10, 0.95)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if self.medalData then
                    local md = self.medalData
                    GameTooltip:AddLine(md.name, 1, 0.82, 0)
                    GameTooltip:AddLine(md.desc, 1, 1, 1, true)
                    GameTooltip:AddLine(string.format("Puntos de Logro: %d pts", md.points or 10), 0, 1, 0.8)
                    if md.rewards then
                        for _, tDef in ipairs(md.rewards.titles or {}) do
                            GameTooltip:AddLine(string.format("Título: |c%s<%s>|r", tDef.hex or "FFFFD100", tDef.name), 1, 1, 1)
                        end
                        for _, fDef in ipairs(md.rewards.frames or {}) do
                            GameTooltip:AddLine(string.format("Marco: |c%s%s|r", fDef.hex or "FFFFD100", fDef.name), 1, 1, 1)
                        end
                    end
                    if md.completed then
                        GameTooltip:AddLine("|cFF00FF00Logro Completado|r")
                    else
                        GameTooltip:AddLine(string.format("|cFFFF8000En progreso: %d / %d (%.0f%%)|r", md.progress, md.maxReq, (md.maxReq > 0 and (md.progress / md.maxReq * 100) or 0)))
                    end
                    GameTooltip:AddLine("Clic: Ver detalles y preview  •  Shift + Clic: Compartir", 0.65, 0.65, 0.72)
                end
                GameTooltip:Show()
            end)
            card:SetScript("OnLeave", function(self)
                if self.defaultBg and self.defaultBorder then
                    self:SetBackdropColor(self.defaultBg[1], self.defaultBg[2], self.defaultBg[3], self.defaultBg[4])
                    self:SetBackdropBorderColor(self.defaultBorder[1], self.defaultBorder[2], self.defaultBorder[3], self.defaultBorder[4])
                end
                GameTooltip:Hide()
            end)
            card:SetScript("OnMouseUp", function(self, button)
                if button and button ~= "LeftButton" then return end
                if not self.medalData then return end
                local md = self.medalData

                if IsShiftKeyDown() then
                    local myPoints = tonumber(md.points) or 10
                    local achId = tostring(md.id or md.key or "ACH")
                    local curProg = tonumber(md.progress) or 0
                    local maxGoal = tonumber(md.maxReq) or 1

                    local t = 0
                    if md.completed then
                        local charDB = ODD.Database and ODD.Database:GetChar()
                        local unlockedTime = charDB and charDB.unlockedMedals and charDB.unlockedMedals[md.id]
                        t = tonumber(unlockedTime) or time()
                    end

                    local shareText = string.format("{ODD:%s:%d:%d:%d:%d} [%s]", achId, myPoints, t, curProg, maxGoal, md.name or "Logro")

                    local inGuild = IsInGuild and IsInGuild()
                    local editBox = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()

                    if editBox then
                        ChatEdit_ActivateChat(editBox)
                        if inGuild then
                            editBox:SetAttribute("chatType", "GUILD")
                            editBox.chatType = "GUILD"
                            if ChatEdit_UpdateHeader then
                                ChatEdit_UpdateHeader(editBox)
                            end
                        end
                        editBox:Insert(shareText)
                    elseif type(ChatFrame_OpenChat) == "function" then
                        if inGuild then
                            ChatFrame_OpenChat("/g " .. shareText)
                        else
                            ChatFrame_OpenChat(shareText)
                        end
                    end
                elseif ODD.UI and ODD.UI.AchievementModal and ODD.UI.AchievementModal.ShowFromMedal then
                    ODD.UI.AchievementModal:ShowFromMedal(md)
                end
            end)

            medalCards[i] = card
        end

        local col = (i - 1) % 2
        local rowIdx = math.floor((i - 1) / 2)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", medalsScrollChild, "TOPLEFT", col * (cardW + gapX), -rowIdx * (cardH + gapY))
        card.medalData = m

        card.icon:SetTexture(m.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        card.desc:SetText(m.desc or "")
        card.ptsFs:SetText(string.format("|cFFFFD100+%d pts|r", m.points or 10))

        local rewardLine = FormatRewardSummary(m.rewards)
        if rewardLine then
            card.rewardFs:SetText(rewardLine)
            card.rewardFs:Show()
            card.desc:SetWordWrap(false)
        else
            card.rewardFs:SetText("")
            card.rewardFs:Hide()
            card.desc:SetWordWrap(true)
        end

        local goal = (m.maxReq and m.maxReq > 0) and m.maxReq or 1
        local cur = m.progress or 0
        local pct = math.min(100, math.floor((cur / goal) * 100))

        if m.completed then
            card.defaultBg = { 0.09, 0.13, 0.10, 0.94 }
            card.defaultBorder = { 0.72, 0.58, 0.18, 0.95 }
            card.iconBox:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.95)
            card.icon:SetDesaturated(false)
            card.title:SetText(string.format("|cFFFFFFFF%s|r", m.name))
            card.progBar:SetProgress(goal, goal, string.format("|cFFFFFFFFCompletado (%d/%d)|r", goal, goal), 0.16, 0.65, 0.22)
        else
            card.defaultBg = { 0.09, 0.08, 0.10, 0.92 }
            card.defaultBorder = { 0.24, 0.22, 0.26, 0.85 }
            card.iconBox:SetBackdropBorderColor(0.30, 0.28, 0.32, 0.85)
            card.icon:SetDesaturated(true)
            card.title:SetText(string.format("|cFFCCCCCC%s|r", m.name))
            card.progBar:SetProgress(cur, goal, string.format("|cFFFFD100%d / %d (%d%%)|r", cur, goal, pct), 0.78, 0.50, 0.14)
        end

        card:SetBackdropColor(card.defaultBg[1], card.defaultBg[2], card.defaultBg[3], card.defaultBg[4])
        card:SetBackdropBorderColor(card.defaultBorder[1], card.defaultBorder[2], card.defaultBorder[3], card.defaultBorder[4])
        card:Show()
    end

    local totalRows = math.ceil(#filtered / 2)
    medalsScrollChild:SetHeight(math.max(1, totalRows * (cardH + gapY)))
end

function MedalsTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Logros de Hermandad", 0, 0)

    local function MakeFilter(key, label, width, anchorTo, xOff)
        local btn = ODD.UI.Components:CreateNativeButton(frame, label, width, 21)
        btn:SetPoint("TOPRIGHT", anchorTo, "TOPRIGHT", xOff, 2)
        btn.rawText = label
        btn:SetScript("OnClick", function()
            currentFilter = key
            MedalsTab:Refresh()
        end)
        filterButtons[key] = btn
    end

    MakeFilter("pending", "En Curso",       76, frame, 0)
    MakeFilter("done",    "Completados",    92, frame, -80)
    MakeFilter("all",     "Todos",          58, frame, -176)
    MakeFilter("rewards", "Con Recompensa", 112, frame, -238)
    MedalsTab._filterButtons = filterButtons
    MedalsTab._medalCards = medalCards

    statsSummaryLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statsSummaryLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -28)
    statsSummaryLabel:SetText("Cargando logros...")

    local searchBox = CreateFrame("EditBox", "ODD_MedalsSearchBox", frame)
    searchBox:SetSize(200, 20)
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -24)
    searchBox:SetAutoFocus(false)
    searchBox:SetFontObject("GameFontHighlightSmall")
    searchBox:SetTextInsets(8, 20, 0, 0)
    ODD.UI.Components:ApplyRoundedSurface(searchBox, 5, {
        bgColor = { 0.06, 0.06, 0.08, 0.92 },
        borderColor = { 0.32, 0.30, 0.38, 0.70 },
    })

    local searchPh = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    searchPh:SetPoint("LEFT", searchBox, "LEFT", 8, 0)
    searchPh:SetText("Buscar logro...")

    local clearBtn = CreateFrame("Button", nil, searchBox)
    clearBtn:SetSize(16, 16)
    clearBtn:SetPoint("RIGHT", searchBox, "RIGHT", -3, 0)
    local clearFs = clearBtn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    clearFs:SetPoint("CENTER", 0, 0)
    clearFs:SetText("x")
    clearBtn:Hide()

    clearBtn:SetScript("OnClick", function()
        searchBox:SetText("")
        searchBox:ClearFocus()
    end)

    searchBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        searchQuery = txt:match("^%s*(.-)%s*$") or ""
        if txt == "" then
            searchPh:Show()
            clearBtn:Hide()
        else
            searchPh:Hide()
            clearBtn:Show()
        end
        MedalsTab:Refresh()
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    searchBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)

    globalProgBar = ODD.UI.Components:CreateProgressBar(frame, 752, 11)
    globalProgBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -46)

    local box = ODD.UI.Components:CreateSectionBox(frame, 752, 336, false, 0.90)
    box:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -64)

    local scrollFrame = CreateFrame("ScrollFrame", "ODD_MedalsTabScrollFrame", box, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(724, 322)
    scrollFrame:SetPoint("TOPLEFT", box, "TOPLEFT", 6, -7)

    medalsScrollChild = CreateFrame("Frame", nil, scrollFrame)
    medalsScrollChild:SetSize(716, 1)
    scrollFrame:SetScrollChild(medalsScrollChild)

    local hintFs = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hintFs:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    hintFs:SetText("Clic en cualquier logro para ver detalles y recompensas  •  Shift + Clic para compartir en hermandad.")

    frame:SetScript("OnShow", function()
        MedalsTab:Refresh()
    end)
    MedalsTab:Refresh()

    return frame
end
