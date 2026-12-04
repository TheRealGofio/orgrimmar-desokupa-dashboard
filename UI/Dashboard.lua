local addonName, addonTable = ...
local ODD = addonTable.ODD
local L = addonTable.L

local Dashboard = {}
ODD.UI.Dashboard = Dashboard

local mainFrame = nil
local activeTab = 1
local tabFrames = {}
local tabButtons = {}
local onlineTextFs = nil
local headerTitleFs = nil
local headerDivider = nil
local sidebarDivider = nil
local hudQuickBtn = nil

local TAB_DEFS = {
    { name = "HQ",         label = "Cuartel General", icon = "Interface\\Icons\\INV_BannerPVP_01",            creator = function(p) return ODD.UI.HQTab:Create(p) end },
    { name = "Gnomometer", label = "Gnomómetro",      icon = "Interface\\Icons\\INV_Potion_51",               creator = function(p) return ODD.UI.GnomometerTab:Create(p) end },
    { name = "PvP",        label = "Frente PvP",      icon = "Interface\\Icons\\Ability_Warrior_SavageBlow",  creator = function(p) return ODD.UI.PvPTab:Create(p) end },
    { name = "Medals",     label = "Logros",          icon = "Interface\\Icons\\INV_Crown_01",                creator = function(p) return ODD.UI.MedalsTab:Create(p) end },
    { name = "Roster",     label = "Miembros",        icon = "Interface\\Icons\\INV_Misc_GroupLooking",       creator = function(p) return ODD.UI.RosterTab:Create(p) end },
    { name = "Soundboard", label = "Soundboard",      icon = "Interface\\Icons\\INV_Misc_Horn_02",            creator = function(p) return ODD.UI.SoundboardTab:Create(p) end },
    { name = "Settings",   label = "Ajustes",         icon = "Interface\\Icons\\INV_Misc_Gear_01",            creator = function(p) return ODD.UI.SettingsTab:Create(p) end },
}

local THEME_PALETTES = {
    classic = {
        name = "Orco Clásico",
        tabActive = { 0.42, 0.12, 0.12, 0.94 },
        btnNormal = { 0.34, 0.10, 0.10, 0.92 },
        btnInactive = { 0.12, 0.10, 0.12, 0.90 },
        btnBorder = { 0.80, 0.60, 0.22, 0.95 },
        cardBorder = { 0.28, 0.21, 0.16, 0.90 },
        tabBorder = { 0.68, 0.24, 0.16, 0.85 },
        accentHex = "FFFFD100",
        highlight = { 0.95, 0.78, 0.22 },
    },
    molten = {
        name = "Hierro y Magma",
        tabActive = { 0.54, 0.18, 0.05, 0.94 },
        btnNormal = { 0.44, 0.15, 0.05, 0.92 },
        btnInactive = { 0.14, 0.10, 0.09, 0.90 },
        btnBorder = { 0.96, 0.48, 0.14, 0.95 },
        cardBorder = { 0.36, 0.18, 0.10, 0.90 },
        tabBorder = { 0.86, 0.36, 0.08, 0.85 },
        accentHex = "FFFF6B2B",
        highlight = { 1.0, 0.45, 0.10 },
    },
    fel = {
        name = "Añublo Vil",
        tabActive = { 0.11, 0.38, 0.13, 0.94 },
        btnNormal = { 0.09, 0.30, 0.11, 0.92 },
        btnInactive = { 0.09, 0.12, 0.10, 0.90 },
        btnBorder = { 0.24, 0.82, 0.32, 0.95 },
        cardBorder = { 0.14, 0.32, 0.16, 0.90 },
        tabBorder = { 0.22, 0.72, 0.24, 0.85 },
        accentHex = "FF2BFF6E",
        highlight = { 0.18, 0.96, 0.36 },
    },
    frost = {
        name = "Hielo Rasganorte",
        tabActive = { 0.10, 0.30, 0.54, 0.94 },
        btnNormal = { 0.08, 0.24, 0.44, 0.92 },
        btnInactive = { 0.09, 0.11, 0.16, 0.90 },
        btnBorder = { 0.28, 0.74, 0.98, 0.95 },
        cardBorder = { 0.14, 0.28, 0.42, 0.90 },
        tabBorder = { 0.20, 0.58, 0.86, 0.85 },
        accentHex = "FF38D0FF",
        highlight = { 0.25, 0.82, 1.0 },
    },
    troll = {
        name = "Vudú Trol",
        tabActive = { 0.38, 0.11, 0.48, 0.94 },
        btnNormal = { 0.30, 0.09, 0.38, 0.92 },
        btnInactive = { 0.12, 0.09, 0.15, 0.90 },
        btnBorder = { 0.76, 0.34, 0.94, 0.95 },
        cardBorder = { 0.28, 0.15, 0.34, 0.90 },
        tabBorder = { 0.64, 0.22, 0.80, 0.85 },
        accentHex = "FFD06BFF",
        highlight = { 0.84, 0.36, 1.0 },
    },
    druid = {
        name = "Espíritu Druida",
        tabActive = { 0.44, 0.24, 0.06, 0.94 },
        btnNormal = { 0.35, 0.19, 0.05, 0.92 },
        btnInactive = { 0.13, 0.11, 0.08, 0.90 },
        btnBorder = { 0.92, 0.54, 0.14, 0.95 },
        cardBorder = { 0.34, 0.22, 0.10, 0.90 },
        tabBorder = { 0.78, 0.44, 0.12, 0.85 },
        accentHex = "FFFF9429",
        highlight = { 1.0, 0.55, 0.12 },
    },
    paladin = {
        name = "Luz Sagrada (Paladín)",
        tabActive = { 0.44, 0.33, 0.08, 0.94 },
        btnNormal = { 0.35, 0.26, 0.06, 0.92 },
        btnInactive = { 0.14, 0.12, 0.08, 0.90 },
        btnBorder = { 0.98, 0.84, 0.26, 0.95 },
        cardBorder = { 0.36, 0.30, 0.12, 0.90 },
        tabBorder = { 0.86, 0.72, 0.20, 0.85 },
        accentHex = "FFFFE252",
        highlight = { 1.0, 0.88, 0.30 },
    },
}

function Dashboard:GetActivePalette()
    local curKey = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
    return THEME_PALETTES[curKey] or THEME_PALETTES.classic
end

local function RefreshShellTheme(palette)
    if not mainFrame then return end
    palette = palette or Dashboard:GetActivePalette()
    local b = palette.btnBorder or { 0.80, 0.60, 0.22, 0.95 }
    local hl = palette.highlight or { 0.95, 0.78, 0.22 }

    if mainFrame.SetBackdropBorderColor then
        mainFrame:SetBackdropBorderColor(b[1], b[2], b[3], b[4] or 0.95)
    end
    if headerTitleFs then
        headerTitleFs:SetTextColor(hl[1], hl[2], hl[3], 1)
    end
    if headerDivider then
        headerDivider:SetColorTexture(b[1], b[2], b[3], 0.35)
    end
    if sidebarDivider then
        sidebarDivider:SetColorTexture(b[1], b[2], b[3], 0.25)
    end
    if hudQuickBtn and ODD.UI.Components and ODD.UI.Components.ApplyThemeToNativeButton then
        local showHUD = ODD.Database and ODD.Database:GetSetting("showHUD") == true
        if showHUD then
            ODD.UI.Components:TintNativeButton(hudQuickBtn, { 0.10, 0.40, 0.14, 0.94 }, { 0.24, 0.84, 0.30, 0.95 }, { 0.20, 1.0, 0.30 })
            hudQuickBtn:SetText("|cFFFFFFFFHUD|r")
        else
            ODD.UI.Components:ApplyThemeToNativeButton(hudQuickBtn, palette)
            hudQuickBtn:SetText("HUD")
        end
    end
end

function Dashboard:UpdateHeaderOnline()
    if not onlineTextFs then return end
    local onlineCount = 0
    if ODD.Guild and ODD.Guild.Roster and ODD.Guild.Roster.GetCachedMembers then
        local members = ODD.Guild.Roster:GetCachedMembers() or {}
        for _, m in ipairs(members) do
            if m.online then onlineCount = onlineCount + 1 end
        end
    end
    if onlineCount == 0 and ODD.Network and ODD.Network.Sync and ODD.Network.Sync.GetOnlinePeers then
        local peers = ODD.Network.Sync:GetOnlinePeers() or {}
        for _ in pairs(peers) do
            onlineCount = onlineCount + 1
        end
    end
    if onlineCount > 0 then
        onlineTextFs:SetText(string.format("|cFF00FF66%d En línea|r", onlineCount))
    else
        onlineTextFs:SetText("|cFF99AA99En línea|r")
    end
end

local function SwitchTab(tabIndex)
    activeTab = tabIndex
    local palette = Dashboard:GetActivePalette()
    local activeFill = palette.tabActive or { 0.42, 0.12, 0.12, 0.94 }
    local border = palette.btnBorder or { 0.80, 0.60, 0.22, 0.95 }
    local hl = palette.highlight or { 0.95, 0.78, 0.22 }

    for i, f in ipairs(tabFrames) do
        if i == tabIndex then
            f:Show()
        else
            f:Hide()
        end
    end
    for i, btn in ipairs(tabButtons) do
        local isAct = (i == tabIndex)
        if isAct then
            btn:SetBackdropColor(activeFill[1], activeFill[2], activeFill[3], 0.78)
            btn:SetBackdropBorderColor(border[1], border[2], border[3], 0.95)
            btn.accentBar:SetColorTexture(hl[1], hl[2], hl[3], 1.0)
            btn.accentBar:Show()
            btn.labelFs:SetTextColor(1, 0.95, 0.82, 1)
            btn.iconTex:SetDesaturated(false)
            btn.iconTex:SetAlpha(1.0)
        else
            btn:SetBackdropColor(0.08, 0.07, 0.09, 0.0)
            btn:SetBackdropBorderColor(0.20, 0.18, 0.22, 0.0)
            btn.accentBar:Hide()
            btn.labelFs:SetTextColor(0.75, 0.73, 0.78, 1)
            btn.iconTex:SetDesaturated(true)
            btn.iconTex:SetAlpha(0.78)
        end
        if btn.hlTex then
            btn.hlTex:SetColorTexture(hl[1], hl[2], hl[3], 0.14)
        end
    end
    Dashboard:UpdateHeaderOnline()
end

local function ResolveTabName(tabName)
    if not tabName then return nil end
    local lower = tabName:lower()
    if lower == "history" or lower == "evictions" or lower == "desahucios" then
        return "gnomometer"
    end
    return lower
end

function Dashboard:SwitchTabByName(tabName)
    local resolved = ResolveTabName(tabName)
    if not resolved then return end
    for i, def in ipairs(TAB_DEFS) do
        if def.name:lower() == resolved then
            SwitchTab(i)
            break
        end
    end
end

-- Helper global para habilitar arrastre suave desde cualquier frame o pestaña hija
function Dashboard:EnableFrameDrag(f)
    if not f or f == mainFrame then return end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:HookScript("OnDragStart", function()
        if mainFrame and mainFrame:IsShown() then
            mainFrame:StartMoving()
        end
    end)
    f:HookScript("OnDragStop", function()
        if mainFrame then
            mainFrame:StopMovingOrSizing()
        end
    end)
end

function Dashboard:Create()
    if mainFrame then return mainFrame end

    -- Ventana principal obsidiana limpia (980x508) con marco de 1px adaptado al tema
    mainFrame = CreateFrame("Frame", "ODD_MainDashboardFrame", UIParent, "BackdropTemplate")
    mainFrame:SetSize(980, 508)
    mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    mainFrame:SetFrameStrata("HIGH")
    mainFrame:SetToplevel(true)
    mainFrame:SetMovable(true)
    mainFrame:SetClampedToScreen(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 2,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    mainFrame:SetBackdropColor(0.07, 0.06, 0.08, 0.96)
    mainFrame:SetBackdropBorderColor(0.80, 0.60, 0.22, 0.95)
    mainFrame:Hide()

    function Dashboard:ApplyScale(customScale)
        if not mainFrame then return end
        local scale = customScale or (ODD.Database and ODD.Database:GetSetting("uiScale"))

        if not scale or scale == 0 then
            local screenH = UIParent and UIParent:GetHeight() or 768
            if screenH < 800 then
                scale = 0.75
            elseif screenH < 960 then
                scale = 0.85
            else
                scale = 1.0
            end
        end

        scale = math.max(0.65, math.min(1.25, scale))
        mainFrame:SetScale(scale)
        if customScale and ODD.Database then
            ODD.Database:SetSetting("uiScale", scale)
        end
        return scale
    end

    _G["ODD_MainDashboardFrame"] = mainFrame
    table.insert(UISpecialFrames, "ODD_MainDashboardFrame")

    -- ========================================================
    -- CABECERA SUPERIOR UNIFICADA (54px)
    -- ========================================================
    local headerBar = CreateFrame("Frame", nil, mainFrame)
    headerBar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 2, -2)
    headerBar:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -2, -2)
    headerBar:SetHeight(52)
    Dashboard:EnableFrameDrag(headerBar)

    local headerBg = headerBar:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints(headerBar)
    headerBg:SetColorTexture(0.09, 0.07, 0.10, 0.95)

    headerDivider = mainFrame:CreateTexture(nil, "BORDER")
    headerDivider:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", 0, 0)
    headerDivider:SetPoint("TOPRIGHT", headerBar, "BOTTOMRIGHT", 0, 0)
    headerDivider:SetHeight(1)
    headerDivider:SetColorTexture(0.80, 0.60, 0.22, 0.35)

    -- Emblema Horda en la cabecera
    local crestFrame = CreateFrame("Frame", nil, headerBar, "BackdropTemplate")
    crestFrame:SetSize(36, 36)
    crestFrame:SetPoint("LEFT", headerBar, "LEFT", 14, 0)
    crestFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    crestFrame:SetBackdropColor(0.24, 0.06, 0.06, 0.95)
    crestFrame:SetBackdropBorderColor(0.80, 0.60, 0.22, 0.90)

    local crestTex = crestFrame:CreateTexture(nil, "ARTWORK")
    crestTex:SetSize(30, 30)
    crestTex:SetPoint("CENTER", crestFrame, "CENTER", 0, -1)
    crestTex:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
    crestTex:SetTexCoord(0.06, 0.62, 0.04, 0.60)

    headerTitleFs = headerBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    headerTitleFs:SetPoint("TOPLEFT", crestFrame, "TOPRIGHT", 12, -2)
    headerTitleFs:SetText("ORGRIMMAR DESOKUPA")

    local subFs = headerBar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subFs:SetPoint("TOPLEFT", headerTitleFs, "BOTTOMLEFT", 0, -2)
    subFs:SetText("Cuartel General de Hermandad")

    -- Botón cerrar limpio a la derecha
    local closeBtn = ODD.UI.Components:CreateNativeButton(headerBar, "X", 26, 24, "ODD_MainCloseBtn")
    closeBtn:SetPoint("RIGHT", headerBar, "RIGHT", -12, 0)
    closeBtn:SetScript("OnClick", function()
        mainFrame:Hide()
    end)
    mainFrame.CloseButton = closeBtn

    -- Botón rápido HUD en cabecera
    hudQuickBtn = ODD.UI.Components:CreateNativeButton(headerBar, "HUD", 56, 24, "ODD_HeaderQuickHUDBtn", { skipThemeTint = true })
    hudQuickBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    hudQuickBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.HUD then
            ODD.UI.HUD:Toggle()
            RefreshShellTheme()
            if tabFrames[activeTab] and tabFrames[activeTab].Refresh then
                tabFrames[activeTab]:Refresh()
            end
        end
    end)

    -- Pill de miembros en línea
    local onlinePill = CreateFrame("Frame", nil, headerBar, "BackdropTemplate")
    onlinePill:SetSize(112, 24)
    onlinePill:SetPoint("RIGHT", hudQuickBtn, "LEFT", -8, 0)
    onlinePill:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    onlinePill:SetBackdropColor(0.06, 0.12, 0.08, 0.90)
    onlinePill:SetBackdropBorderColor(0.18, 0.48, 0.24, 0.85)

    local dot = onlinePill:CreateTexture(nil, "ARTWORK")
    dot:SetSize(8, 8)
    dot:SetPoint("LEFT", onlinePill, "LEFT", 10, 0)
    dot:SetColorTexture(0.15, 0.95, 0.35, 1)
    if ODD.UI.Components.ApplyCircularMask then
        ODD.UI.Components:ApplyCircularMask(onlinePill, dot)
    end

    onlineTextFs = onlinePill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    onlineTextFs:SetPoint("LEFT", dot, "RIGHT", 6, 0)
    onlineTextFs:SetText("|cFF00FF66En línea|r")

    -- ========================================================
    -- BARRA LATERAL IZQUIERDA (196px) + CONTENEDOR DE CONTENIDO (752x480)
    -- ========================================================
    local sidebarFrame = CreateFrame("Frame", "ODD_DashboardSidebar", mainFrame)
    sidebarFrame:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", 0, -1)
    sidebarFrame:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 2, 2)
    sidebarFrame:SetWidth(194)
    Dashboard:EnableFrameDrag(sidebarFrame)

    local sidebarBg = sidebarFrame:CreateTexture(nil, "BACKGROUND")
    sidebarBg:SetAllPoints(sidebarFrame)
    sidebarBg:SetColorTexture(0.05, 0.04, 0.06, 0.92)

    sidebarDivider = mainFrame:CreateTexture(nil, "BORDER")
    sidebarDivider:SetPoint("TOPLEFT", sidebarFrame, "TOPRIGHT", 0, 0)
    sidebarDivider:SetPoint("BOTTOMLEFT", sidebarFrame, "BOTTOMRIGHT", 0, 0)
    sidebarDivider:SetWidth(1)
    sidebarDivider:SetColorTexture(0.80, 0.60, 0.22, 0.25)

    local contentFrame = CreateFrame("Frame", "ODD_DashboardContentFrame", mainFrame)
    contentFrame:SetPoint("TOPLEFT", sidebarFrame, "TOPRIGHT", 16, -12)
    contentFrame:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -16, 14)
    contentFrame:SetFrameLevel(mainFrame:GetFrameLevel() + 2)
    Dashboard:EnableFrameDrag(contentFrame)

    -- Generar botones verticales en la barra lateral
    local prevBtn = nil
    for i, def in ipairs(TAB_DEFS) do
        local btn = CreateFrame("Button", "ODD_TabBtn_" .. i, sidebarFrame, "BackdropTemplate")
        btn:SetID(i)
        btn:SetSize(176, 38)
        btn:SetFrameLevel(sidebarFrame:GetFrameLevel() + 5)
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = true,
            tileSize = 8,
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })

        local accentBar = btn:CreateTexture(nil, "OVERLAY")
        accentBar:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -3)
        accentBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 3)
        accentBar:SetWidth(3)
        accentBar:Hide()
        btn.accentBar = accentBar

        local iconTex = btn:CreateTexture(nil, "ARTWORK")
        iconTex:SetSize(22, 22)
        iconTex:SetPoint("LEFT", btn, "LEFT", 12, 0)
        iconTex:SetTexture(def.icon)
        iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        btn.iconTex = iconTex

        local labelFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        labelFs:SetPoint("LEFT", iconTex, "RIGHT", 10, 0)
        labelFs:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
        labelFs:SetJustifyH("LEFT")
        labelFs:SetText(def.label)
        btn.labelFs = labelFs

        local hlTex = btn:CreateTexture(nil, "HIGHLIGHT")
        hlTex:SetAllPoints(btn)
        hlTex:SetColorTexture(1, 0.82, 0, 0.14)
        btn:SetHighlightTexture(hlTex)
        btn.hlTex = hlTex

        if i == 1 then
            btn:SetPoint("TOPLEFT", sidebarFrame, "TOPLEFT", 9, -12)
        else
            btn:SetPoint("TOPLEFT", prevBtn, "BOTTOMLEFT", 0, -5)
        end

        btn:SetScript("OnClick", function(self)
            SwitchTab(self:GetID())
        end)

        local tabContent = def.creator(contentFrame)
        tabContent:SetFrameLevel(contentFrame:GetFrameLevel() + 2)
        tabContent:Hide()
        Dashboard:EnableFrameDrag(tabContent)

        table.insert(tabFrames, tabContent)
        table.insert(tabButtons, btn)
        prevBtn = btn
    end

    -- Función pública para cambiar el tema o refrescar el botón HUD de cabecera en tiempo real
    function Dashboard:RefreshShellHUDButton()
        RefreshShellTheme()
    end

    function Dashboard:SetTheme(themeKey)
        if ODD.Database then
            ODD.Database:SetSetting("theme", themeKey)
        end
        local palette = Dashboard:GetActivePalette()
        RefreshShellTheme(palette)

        if ODD.UI and ODD.UI.Components and ODD.UI.Components.UpdateHeadersTheme then
            ODD.UI.Components:UpdateHeadersTheme(palette)
        end
        SwitchTab(activeTab)
        if tabFrames[activeTab] and tabFrames[activeTab].Refresh then
            tabFrames[activeTab]:Refresh()
        end
        if ODD.UI and ODD.UI.HQTab and ODD.UI.HQTab.UpdateCardColors then
            ODD.UI.HQTab:UpdateCardColors()
        end
        if ODD.UI and ODD.UI.HUD and ODD.UI.HUD.UpdateTheme then
            ODD.UI.HUD:UpdateTheme()
        end
    end

    RefreshShellTheme(Dashboard:GetActivePalette())
    SwitchTab(1)
    return mainFrame
end

function Dashboard:SwitchToTab(tabName)
    local resolved = ResolveTabName(tabName)
    if not resolved then return false end
    for i, def in ipairs(TAB_DEFS) do
        if def.name:lower() == resolved then
            SwitchTab(i)
            return true
        end
    end
    return false
end

function ODD.UI:Initialize()
    Dashboard:Create()
    if ODD.UI.MinimapBtn and ODD.UI.MinimapBtn.Initialize then
        ODD.UI.MinimapBtn:Initialize()
    end
    if ODD.UI.HUD and ODD.Database:GetSetting("showHUD") then
        ODD.UI.HUD:SetShown(true)
    end

    -- Hook nativo a SetItemRef para enlaces interactivos en el chat
    if not ODD.UI.ItemRefHooked and type(hooksecurefunc) == "function" then
        ODD.UI.ItemRefHooked = true
        hooksecurefunc("SetItemRef", function(link, text, button)
            if not link then return end
            local linkType, id, a1, a2, a3, a4, a5, a6 = strsplit(":", link)
            if linkType ~= "item" then return end

            if id == "ODDACH" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                if ODD.UI and ODD.UI.AchievementModal and ODD.UI.AchievementModal.Show then
                    ODD.UI.AchievementModal:Show(a1, a3, tonumber(a4), tonumber(a2), tonumber(a5), tonumber(a6))
                end
            elseif id == "ODDNEMADD" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                if ODD.UI and ODD.UI.NemesisModal and ODD.UI.NemesisModal.ShowAdd then
                    ODD.UI.NemesisModal:ShowAdd(a1, a2, a3, a4, a5)
                end
            elseif id == "ODDNEMVIEW" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                if ODD.UI and ODD.UI.NemesisModal and ODD.UI.NemesisModal.ShowGuildView then
                    ODD.UI.NemesisModal:ShowGuildView(a1)
                end
            elseif id == "ODDQSTVIEW" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                if ODD.UI and ODD.UI.QuestModal and ODD.UI.QuestModal.ShowView then
                    ODD.UI.QuestModal:ShowView(a1)
                end
            end
        end)
    end

    -- Filtro de chat nativo: intercepta {ODD:achId:pts:time:prog:maxReq} [Nombre]
    if not ODD.UI.ChatFilterRegistered and type(ChatFrame_AddMessageEventFilter) == "function" then
        ODD.UI.ChatFilterRegistered = true
        local function ODD_ChatLinkFilter(self, event, msg, sender, ...)
            if msg and msg:find("{ODD:") then
                local cleanSender = sender and Ambiguate(sender, "none") or "Compañero"
                local newMsg = msg:gsub("{ODD:([%w_]+):(%d+):(%d+):(%d+):(%d+)}%s*%[([^%]]+)%]", function(achId, pts, t, prog, goal, achName)
                    return string.format("|cFF00FFCC|Hitem:ODDACH:%s:%s:%s:%s:%s:%s|h[%s]|h|r", achId, pts, cleanSender, t, prog, goal, achName)
                end)
                newMsg = newMsg:gsub("{ODD:([%w_]+):(%d+):(%d+)}%s*%[([^%]]+)%]", function(achId, pts, t, achName)
                    return string.format("|cFF00FFCC|Hitem:ODDACH:%s:%s:%s:%s:0:0|h[%s]|h|r", achId, pts, cleanSender, t, achName)
                end)
                return false, newMsg, sender, ...
            end
            return false
        end

        local chatEvents = {
            "CHAT_MSG_GUILD",
            "CHAT_MSG_OFFICER",
            "CHAT_MSG_PARTY",
            "CHAT_MSG_PARTY_LEADER",
            "CHAT_MSG_RAID",
            "CHAT_MSG_RAID_LEADER",
            "CHAT_MSG_SAY",
            "CHAT_MSG_YELL",
            "CHAT_MSG_WHISPER",
            "CHAT_MSG_WHISPER_INFORM",
            "CHAT_MSG_CHANNEL",
        }
        for _, ev in ipairs(chatEvents) do
            ChatFrame_AddMessageEventFilter(ev, ODD_ChatLinkFilter)
        end
    end
end

function ODD.UI:Toggle()
    local f = Dashboard:Create()
    if f:IsShown() then
        f:Hide()
    else
        Dashboard:ApplyScale()
        Dashboard:UpdateHeaderOnline()
        f:Show()
        if tabFrames[activeTab] and tabFrames[activeTab].Refresh then
            tabFrames[activeTab]:Refresh()
        end
        if ODD.Network and ODD.Network.Sync then
            ODD.Network.Sync:RequestGuildSync()
        end
    end
end
