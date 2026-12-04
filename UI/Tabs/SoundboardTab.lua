local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local SoundboardTab = {}
ODD.UI = ODD.UI or {}
ODD.UI.SoundboardTab = SoundboardTab

local frame = nil
local scrollChild = nil
local scrollFrame = nil
local searchBox = nil
local popoutTile = nil
local soundButtons = {}
local filterTab = "ALL" -- "ALL", "FAV", "TRIGGERS"
local currentScope = "GUILD"
local filterAllBtn, filterFavBtn, filterTrigBtn = nil, nil, nil
local scopeBtn = nil
local muteBtn = nil
local countLabel = nil
local triggerContainer = nil
local gridBox = nil

local BADGE_PALETTES = {
    { r = 0.80, g = 0.22, b = 0.18 },
    { r = 0.88, g = 0.56, b = 0.14 },
    { r = 0.18, g = 0.68, b = 0.36 },
    { r = 0.22, g = 0.58, b = 0.88 },
    { r = 0.68, g = 0.34, b = 0.82 },
    { r = 0.82, g = 0.38, b = 0.58 },
    { r = 0.72, g = 0.72, b = 0.22 },
    { r = 0.24, g = 0.78, b = 0.74 },
}

local function GetBadgeColor(soundId)
    local hash = 0
    local str = tostring(soundId or "sound")
    for i = 1, #str do
        hash = (hash * 31 + string.byte(str, i)) % 1000000
    end
    local idx = (hash % #BADGE_PALETTES) + 1
    return BADGE_PALETTES[idx]
end

local function GetSoundInitials(name)
    if not name or name == "" then return "SB" end
    local words = {}
    for w in name:gmatch("%S+") do
        table.insert(words, w)
    end
    if #words >= 2 then
        return (words[1]:sub(1, 1) .. words[2]:sub(1, 1)):upper()
    elseif #words == 1 then
        return words[1]:sub(1, math.min(2, #words[1])):upper()
    end
    return "SB"
end

-- Menú flotante desplegable para seleccionar sonido del trigger
local dropDownMenu = nil
local activeDropKey = nil
local activeDropBtn = nil

local function CreateDropDown()
    if dropDownMenu then return dropDownMenu end

    dropDownMenu = CreateFrame("Frame", "ODD_SBDropDown", UIParent, "BackdropTemplate")
    dropDownMenu:SetSize(200, 220)
    dropDownMenu:SetFrameStrata("TOOLTIP")
    dropDownMenu:SetClampedToScreen(true)
    dropDownMenu:EnableMouse(true)
    dropDownMenu:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    dropDownMenu:SetBackdropColor(0.08, 0.07, 0.10, 0.96)
    dropDownMenu:SetBackdropBorderColor(0.85, 0.65, 0.20, 1.0)

    local dScroll = CreateFrame("ScrollFrame", "ODD_SBDropScroll", dropDownMenu, "UIPanelScrollFrameTemplate")
    dScroll:SetPoint("TOPLEFT", dropDownMenu, "TOPLEFT", 6, -6)
    dScroll:SetPoint("BOTTOMRIGHT", dropDownMenu, "BOTTOMRIGHT", -22, 6)

    local dContent = CreateFrame("Frame", nil, dScroll)
    dContent:SetSize(170, 1)
    dScroll:SetScrollChild(dContent)

    dropDownMenu.content = dContent
    dropDownMenu.buttons = {}
    dropDownMenu:Hide()

    return dropDownMenu
end

local function OpenSoundDropDown(anchorBtn, dbSettingKey, triggerType)
    local menu = CreateDropDown()
    if menu:IsShown() and activeDropKey == dbSettingKey then
        menu:Hide()
        return
    end

    activeDropKey = dbSettingKey
    activeDropBtn = anchorBtn

    menu:ClearAllPoints()
    menu:SetPoint("TOPRIGHT", anchorBtn, "BOTTOMRIGHT", 0, -2)

    local sounds = (ODD.Soundboard and ODD.Soundboard.Sounds) or {}
    local dContent = menu.content

    local options = {}
    local defaultLabel = ODD.Soundboard:GetSoundDisplayName("", triggerType)
    table.insert(options, { id = "", name = defaultLabel })
    for _, s in ipairs(sounds) do
        table.insert(options, { id = s.id, name = s.name })
    end

    local itemHeight = 22
    local yPos = -2

    for i, opt in ipairs(options) do
        local btn = menu.buttons[i]
        if not btn then
            btn = CreateFrame("Button", nil, dContent)
            btn:SetHeight(itemHeight)
            btn:SetNormalFontObject("GameFontHighlightSmall")
            btn:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")

            local txt = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            txt:SetPoint("LEFT", btn, "LEFT", 6, 0)
            txt:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
            txt:SetJustifyH("LEFT")
            btn.label = txt

            menu.buttons[i] = btn
        end

        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", dContent, "TOPLEFT", 2, yPos)
        btn:SetPoint("TOPRIGHT", dContent, "TOPRIGHT", -2, yPos)
        btn.label:SetText(opt.name)

        local currentVal = ODD.Database:GetSetting(activeDropKey) or ""
        if currentVal == opt.id then
            btn.label:SetTextColor(1, 0.85, 0.2)
        else
            btn.label:SetTextColor(0.9, 0.9, 0.9)
        end

        btn:SetScript("OnClick", function()
            ODD.Database:SetSetting(activeDropKey, opt.id)
            if activeDropBtn then
                activeDropBtn:SetText(string.format("%s >", opt.name))
            end
            menu:Hide()
        end)

        btn:Show()
        yPos = yPos - itemHeight
    end

    for j = #options + 1, #menu.buttons do
        menu.buttons[j]:Hide()
    end

    local totalH = math.min(math.abs(yPos) + 8, 220)
    dContent:SetHeight(math.abs(yPos) + 8)
    menu:SetHeight(totalH)
    menu:Show()
end

function SoundboardTab:Create(parent)
    frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Soundboard de Hermandad", 0, 0)

    countLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    countLabel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -2)
    countLabel:SetText("0 clips")

    muteBtn = ODD.UI.Components:CreateNativeButton(frame, "|cFF00FF66Sonido ON|r", 88, 22)
    muteBtn:SetPoint("RIGHT", countLabel, "LEFT", -8, 0)
    muteBtn:SetScript("OnClick", function()
        local isMuted = ODD.Database:GetSetting("muteSoundboard") or false
        ODD.Database:SetSetting("muteSoundboard", not isMuted)
        SoundboardTab:RefreshControls()
    end)

    scopeBtn = ODD.UI.Components:CreateNativeButton(frame, "|cFF00CCFFCanal: Grupo/Raid|r", 122, 22)
    scopeBtn:SetPoint("RIGHT", muteBtn, "LEFT", -6, 0)
    scopeBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Canal de Transmisión", 1, 0.82, 0)
        GameTooltip:AddLine("Los sonidos se transmiten exclusivamente a los miembros de tu grupo o banda.", 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine("Si estás solo, el sonido solo sonará para ti.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    scopeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Barra de búsqueda y pestañas internas
    local sBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    sBox:SetSize(250, 22)
    sBox:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -32)
    sBox:SetAutoFocus(false)
    sBox:SetFontObject("GameFontHighlightSmall")
    searchBox = sBox

    local sPlaceholder = sBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sPlaceholder:SetPoint("LEFT", sBox, "LEFT", 6, 0)
    sPlaceholder:SetText("Buscar sonido...")

    sBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText()
        if txt and txt ~= "" then sPlaceholder:Hide() else sPlaceholder:Show() end
        SoundboardTab:Refresh()
    end)
    sBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)

    filterTrigBtn = ODD.UI.Components:CreateNativeButton(frame, "Eventos", 74, 22)
    filterTrigBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -32)
    filterTrigBtn:SetScript("OnClick", function()
        filterTab = "TRIGGERS"
        SoundboardTab:Refresh()
    end)

    filterFavBtn = ODD.UI.Components:CreateNativeButton(frame, "Favoritos", 78, 22)
    filterFavBtn:SetPoint("RIGHT", filterTrigBtn, "LEFT", -4, 0)
    filterFavBtn:SetScript("OnClick", function()
        filterTab = "FAV"
        SoundboardTab:Refresh()
    end)

    filterAllBtn = ODD.UI.Components:CreateNativeButton(frame, "Todos", 62, 22)
    filterAllBtn:SetPoint("RIGHT", filterFavBtn, "LEFT", -4, 0)
    filterAllBtn:SetScript("OnClick", function()
        filterTab = "ALL"
        SoundboardTab:Refresh()
    end)

    -- Contenedor limpio de cuadrícula (752x336)
    gridBox = ODD.UI.Components:CreateSectionBox(frame, 752, 336, false, 0.90)
    gridBox:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -64)

    scrollFrame = CreateFrame("ScrollFrame", "ODD_SoundboardScrollFrame", gridBox, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(724, 322)
    scrollFrame:SetPoint("TOPLEFT", gridBox, "TOPLEFT", 6, -7)

    scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(716, 1)
    scrollFrame:SetScrollChild(scrollChild)

    -- Pie informativo
    local footerTip = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    footerTip:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    footerTip:SetText("Clic: Reproducir en Grupo/Banda  •  Shift + Clic: Crear macro en barra de acción")

    -- Vista de Eventos / Triggers Automáticos (752x336)
    triggerContainer = ODD.UI.Components:CreateSectionBox(frame, 752, 336, false, 0.90)
    triggerContainer:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -64)
    triggerContainer:Hide()

    local function CreateTriggerCard(parentBox, titleText, iconTex, prevAnchor, checkKey, soundKey, trigType)
        local card = CreateFrame("Frame", nil, parentBox, "BackdropTemplate")
        card:SetHeight(52)
        card:SetPoint("TOPLEFT", prevAnchor, "BOTTOMLEFT", 0, -8)
        card:SetPoint("RIGHT", parentBox, "RIGHT", -14, 0)
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = true,
            tileSize = 8,
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        card:SetBackdropColor(0.11, 0.10, 0.13, 0.92)
        card:SetBackdropBorderColor(0.28, 0.24, 0.28, 0.85)

        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetSize(28, 28)
        icon:SetPoint("LEFT", card, "LEFT", 12, 0)
        icon:SetTexture(iconTex)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        local chk = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
        chk:SetSize(22, 22)
        chk:SetPoint("LEFT", icon, "RIGHT", 8, 0)
        chk:SetChecked(ODD.Database:GetSetting(checkKey) or false)
        chk:SetScript("OnClick", function(self)
            ODD.Database:SetSetting(checkKey, self:GetChecked())
        end)
        card.chk = chk

        local lbl = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        lbl:SetPoint("LEFT", chk, "RIGHT", 6, 0)
        lbl:SetText(titleText)

        local currentSId = ODD.Database:GetSetting(soundKey)
        local btnSound = ODD.UI.Components:CreateNativeButton(card, string.format("%s >", ODD.Soundboard:GetSoundDisplayName(currentSId, trigType)), 188, 24)
        btnSound:SetPoint("RIGHT", card, "RIGHT", -12, 0)
        btnSound:SetScript("OnClick", function(self)
            OpenSoundDropDown(self, soundKey, trigType)
        end)
        card.btnSound = btnSound

        return card
    end

    local trigHeader = triggerContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    trigHeader:SetPoint("TOPLEFT", triggerContainer, "TOPLEFT", 14, -12)
    trigHeader:SetText("Disparadores Automáticos (Sonidos en Eventos del Juego):")

    local cardLevel = CreateTriggerCard(triggerContainer, "Subida de Nivel (Ding!)", "Interface\\Icons\\Spell_Holy_PrayerOfFortitude", trigHeader, "sbTriggerLevelUp", "sbTriggerLevelUpSound", "levelUp")
    local cardBoss  = CreateTriggerCard(triggerContainer, "Victoria en Jefe de Mazmorra / Banda", "Interface\\Icons\\INV_Misc_Head_Dragon_01", cardLevel, "sbTriggerBossKill", "sbTriggerBossKillSound", "bossKill")
    local cardDead  = CreateTriggerCard(triggerContainer, "Muerte del Personaje / Wipe", "Interface\\Icons\\Ability_Creature_Cursed_02", cardBoss, "sbTriggerDeath", "sbTriggerDeathSound", "death")
    local cardLoot  = CreateTriggerCard(triggerContainer, "Botín / Drop de Objeto Raro o Épico", "Interface\\Icons\\INV_Box_01", cardDead, "sbTriggerLoot", "sbTriggerLootSound", "loot")

    cardLoot:SetHeight(64)
    local chkGreens = CreateFrame("CheckButton", nil, cardLoot, "UICheckButtonTemplate")
    chkGreens:SetSize(18, 18)
    chkGreens:SetPoint("TOPLEFT", cardLoot.chk, "BOTTOMLEFT", 0, -2)
    chkGreens:SetChecked(ODD.Database:GetSetting("sbTriggerLootGreens") or false)
    chkGreens:SetScript("OnClick", function(self)
        ODD.Database:SetSetting("sbTriggerLootGreens", self:GetChecked())
    end)
    local lblGreens = cardLoot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblGreens:SetPoint("LEFT", chkGreens, "RIGHT", 4, 0)
    lblGreens:SetText("|cFF1EFF00Incluir poco común (verde)|r")

    local note = triggerContainer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", cardLoot, "BOTTOMLEFT", 4, -12)
    note:SetPoint("RIGHT", triggerContainer, "RIGHT", -14, 0)
    note:SetJustifyH("LEFT")
    note:SetText("Nota: Estos eventos reproducen el sonido elegido y lo transmiten silenciosamente a tu Grupo o Banda.")

    self:RefreshControls()
    self:Refresh()

    return frame
end

function SoundboardTab:RefreshControls()
    if not frame then return end

    if filterAllBtn and filterFavBtn and filterTrigBtn then
        ODD.UI.Components:SetNativeButtonActive(filterAllBtn, filterTab == "ALL", "Todos", "FFFFFFFF")
        ODD.UI.Components:SetNativeButtonActive(filterFavBtn, filterTab == "FAV", "Favoritos", "FFFFFFFF")
        ODD.UI.Components:SetNativeButtonActive(filterTrigBtn, filterTab == "TRIGGERS", "Eventos", "FFFFFFFF")
    end

    if scopeBtn then
        scopeBtn:SetText("|cFF00CCFFCanal: Grupo/Raid|r")
    end

    if muteBtn then
        local isMuted = (ODD.Soundboard and ODD.Soundboard:IsMuted()) or false
        muteBtn:SetText(isMuted and "|cFFFF4444Silenciado|r" or "|cFF00FF66Sonido ON|r")
    end
end

function SoundboardTab:Refresh()
    if not frame then return end
    if dropDownMenu then dropDownMenu:Hide() end

    self:RefreshControls()

    if filterTab == "TRIGGERS" then
        if gridBox then gridBox:Hide() end
        if searchBox then searchBox:Hide() end
        if triggerContainer then triggerContainer:Show() end
        if countLabel then countLabel:SetText("Eventos") end
        return
    else
        if triggerContainer then triggerContainer:Hide() end
        if gridBox then gridBox:Show() end
        if searchBox then searchBox:Show() end
    end

    local sounds = (ODD.Soundboard and ODD.Soundboard.Sounds) or {}
    local searchText = searchBox and searchBox:GetText():lower() or ""

    local filtered = {}
    for _, s in ipairs(sounds) do
        local isFav = ODD.Soundboard:IsFavorite(s.id)
        local matchTab = (filterTab == "ALL") or (filterTab == "FAV" and isFav)
        local matchSearch = true
        if searchText ~= "" then
            local n = s.name:lower()
            local d = (s.desc or ""):lower()
            local id = s.id:lower()
            if not n:find(searchText, 1, true) and not d:find(searchText, 1, true) and not id:find(searchText, 1, true) then
                matchSearch = false
            end
        end
        if matchTab and matchSearch then
            table.insert(filtered, s)
        end
    end

    if countLabel then
        countLabel:SetText(string.format("|cFFFFD100%d|r / %d clips", #filtered, #sounds))
    end

    for _, b in ipairs(soundButtons) do b:Hide() end

    local cols = 4
    local btnWidth = 171
    local btnHeight = 82
    local gapX = 9
    local gapY = 9

    -- Tarjeta Especial #0: Ventana Flotante
    if not popoutTile then
        popoutTile = CreateFrame("Button", "ODD_SBPopoutTile", scrollChild, "BackdropTemplate")
        popoutTile:SetSize(btnWidth, btnHeight)
        popoutTile:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = true,
            tileSize = 8,
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        popoutTile:SetBackdropColor(0.18, 0.13, 0.05, 0.95)
        popoutTile:SetBackdropBorderColor(0.95, 0.76, 0.22, 0.95)

        local pCircle = popoutTile:CreateTexture(nil, "ARTWORK")
        pCircle:SetSize(34, 34)
        pCircle:SetPoint("TOP", popoutTile, "TOP", 0, -10)
        pCircle:SetColorTexture(0.55, 0.38, 0.08, 0.95)
        if ODD.UI.Components.ApplyCircularMask then
            ODD.UI.Components:ApplyCircularMask(popoutTile, pCircle)
        end

        local pBadgeText = popoutTile:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pBadgeText:SetPoint("CENTER", pCircle, "CENTER", 0, 0)
        pBadgeText:SetText("|cFFFFD100[^]|r")

        local pTitle = popoutTile:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pTitle:SetPoint("TOP", pCircle, "BOTTOM", 0, -6)
        pTitle:SetWidth(btnWidth - 14)
        pTitle:SetJustifyH("CENTER")
        pTitle:SetText("|cFFFFD100Ventana Flotante|r")

        local pSub = popoutTile:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        pSub:SetPoint("TOP", pTitle, "BOTTOM", 0, -2)
        pSub:SetText("Abrir mini-panel")

        popoutTile:SetScript("OnClick", function()
            if ODD.UI and ODD.UI.SoundboardModal then
                ODD.UI.SoundboardModal:Toggle()
            end
        end)
        popoutTile:SetScript("OnEnter", function(self)
            self:SetBackdropColor(0.28, 0.20, 0.07, 1.0)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Abrir Soundboard Flotante", 1, 0.85, 0.2)
            GameTooltip:AddLine("Abre el soundboard en una ventana pequeña y redimensionable.", 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        popoutTile:SetScript("OnLeave", function(self)
            self:SetBackdropColor(0.18, 0.13, 0.05, 0.95)
            GameTooltip:Hide()
        end)
    end

    popoutTile:ClearAllPoints()
    popoutTile:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 2, -2)
    popoutTile:Show()

    for i, s in ipairs(filtered) do
        local btn = soundButtons[i]
        if not btn then
            btn = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
            btn:SetSize(btnWidth, btnHeight)
            btn:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                tile = true,
                tileSize = 8,
                edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            btn:SetBackdropColor(0.10, 0.09, 0.12, 0.92)
            btn:SetBackdropBorderColor(0.25, 0.22, 0.28, 0.85)

            local badge = btn:CreateTexture(nil, "ARTWORK")
            badge:SetSize(34, 34)
            badge:SetPoint("TOP", btn, "TOP", 0, -10)
            if ODD.UI.Components.ApplyCircularMask then
                ODD.UI.Components:ApplyCircularMask(btn, badge)
            end
            btn.badge = badge

            local badgeText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            badgeText:SetPoint("CENTER", badge, "CENTER", 0, 0)
            btn.badgeText = badgeText

            local title = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            title:SetPoint("TOP", badge, "BOTTOM", 0, -6)
            title:SetWidth(btnWidth - 14)
            title:SetJustifyH("CENTER")
            title:SetWordWrap(false)
            btn.title = title

            local sub = btn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            sub:SetPoint("TOP", title, "BOTTOM", 0, -2)
            sub:SetWidth(btnWidth - 12)
            sub:SetJustifyH("CENTER")
            sub:SetWordWrap(false)
            sub:SetText("Clic / Shift+Clic macro")

            local fav = CreateFrame("Button", nil, btn)
            fav:SetSize(16, 16)
            fav:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -6, -6)
            local favIcon = fav:CreateTexture(nil, "OVERLAY")
            favIcon:SetAllPoints(true)
            favIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
            fav.icon = favIcon
            btn.fav = fav

            btn:SetScript("OnEnter", function(self)
                self:SetBackdropColor(0.18, 0.15, 0.14, 0.96)
                self:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.95)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(self.soundData.name, 1, 0.82, 0)
                if self.soundData.desc and self.soundData.desc ~= "" then
                    GameTooltip:AddLine(self.soundData.desc, 0.8, 0.8, 0.8, true)
                end
                GameTooltip:AddLine("|cFF00FF00Clic:|r Reproducir en Grupo/Banda", 0.5, 1, 0.5)
                GameTooltip:AddLine("|cFFFFFF00Shift + Clic:|r Crear macro", 1, 0.82, 0)
                GameTooltip:Show()
            end)
            btn:SetScript("OnLeave", function(self)
                self:SetBackdropColor(0.10, 0.09, 0.12, 0.92)
                self:SetBackdropBorderColor(0.25, 0.22, 0.28, 0.85)
                GameTooltip:Hide()
            end)

            soundButtons[i] = btn
        end

        local slotIndex = i
        local col = slotIndex % cols
        local row = math.floor(slotIndex / cols)
        local posX = col * (btnWidth + gapX) + 2
        local posY = -row * (btnHeight + gapY) - 2

        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", posX, posY)
        btn.soundData = s

        local color = GetBadgeColor(s.id)
        btn.badge:SetColorTexture(color.r * 0.65, color.g * 0.65, color.b * 0.65, 0.95)
        btn.badgeText:SetTextColor(1, 1, 1, 1)
        btn.badgeText:SetText(GetSoundInitials(s.name))
        btn.title:SetText(string.format("|cFFFFFFFF%s|r", s.name))

        local isFav = ODD.Soundboard:IsFavorite(s.id)
        if isFav then
            btn.fav.icon:SetVertexColor(1, 0.85, 0.1, 1.0)
        else
            btn.fav.icon:SetVertexColor(0.35, 0.35, 0.35, 0.45)
        end

        btn.fav:SetScript("OnClick", function()
            local nowFav = ODD.Soundboard:ToggleFavorite(s.id)
            btn.fav.icon:SetVertexColor(nowFav and 1 or 0.35, nowFav and 0.85 or 0.35, nowFav and 0.1 or 0.35, nowFav and 1.0 or 0.45)
            if filterTab == "FAV" then
                SoundboardTab:Refresh()
            end
        end)
        btn.fav:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(ODD.Soundboard:IsFavorite(s.id) and "Quitar de Favoritos" or "Añadir a Favoritos", 1, 0.85, 0.2)
            GameTooltip:Show()
        end)
        btn.fav:SetScript("OnLeave", function() GameTooltip:Hide() end)

        btn:SetScript("OnClick", function()
            if IsShiftKeyDown and IsShiftKeyDown() then
                if ODD.Soundboard and ODD.Soundboard.CreateSoundMacro then
                    ODD.Soundboard:CreateSoundMacro(s.id)
                end
            else
                if ODD.Soundboard then
                    ODD.Soundboard:TriggerSound(s.id, currentScope)
                end
            end
        end)

        btn:Show()
    end

    local totalSlots = #filtered + 1
    local totalRows = math.ceil(totalSlots / cols)
    scrollChild:SetHeight(math.max(300, totalRows * (btnHeight + gapY) + 12))
end
