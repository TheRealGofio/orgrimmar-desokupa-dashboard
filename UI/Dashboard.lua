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

local MEDIA_ROUND8_FILL = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\UI_Round8_Fill.tga"

local THEME_PALETTES = {
    classic = {
        name = "Orco Clásico",
        tabActive = { 0.34, 0.13, 0.11, 0.96 },
        btnNormal = { 0.28, 0.11, 0.10, 0.96 },
        btnInactive = { 0.145, 0.138, 0.172, 0.96 },
        btnBorder = { 0.72, 0.56, 0.26, 0.90 },
        cardBorder = { 0.48, 0.38, 0.24, 0.52 },
        tabBorder = { 0.74, 0.50, 0.22, 0.85 },
        accentHex = "FFF0CE82",
        highlight = { 0.94, 0.81, 0.51 },
    },
    molten = {
        name = "Hierro y Magma",
        tabActive = { 0.42, 0.16, 0.06, 0.96 },
        btnNormal = { 0.34, 0.13, 0.06, 0.96 },
        btnInactive = { 0.145, 0.135, 0.160, 0.96 },
        btnBorder = { 0.88, 0.46, 0.18, 0.90 },
        cardBorder = { 0.55, 0.28, 0.14, 0.52 },
        tabBorder = { 0.84, 0.42, 0.16, 0.85 },
        accentHex = "FFFF8A47",
        highlight = { 1.0, 0.56, 0.24 },
    },
    fel = {
        name = "Añublo Vil",
        tabActive = { 0.10, 0.32, 0.13, 0.96 },
        btnNormal = { 0.09, 0.26, 0.11, 0.96 },
        btnInactive = { 0.135, 0.148, 0.142, 0.96 },
        btnBorder = { 0.26, 0.76, 0.34, 0.90 },
        cardBorder = { 0.20, 0.46, 0.24, 0.52 },
        tabBorder = { 0.24, 0.70, 0.30, 0.85 },
        accentHex = "FF54F07C",
        highlight = { 0.34, 0.94, 0.48 },
    },
    frost = {
        name = "Hielo Rasganorte",
        tabActive = { 0.10, 0.25, 0.44, 0.96 },
        btnNormal = { 0.09, 0.21, 0.38, 0.96 },
        btnInactive = { 0.135, 0.142, 0.176, 0.96 },
        btnBorder = { 0.32, 0.68, 0.92, 0.90 },
        cardBorder = { 0.22, 0.40, 0.56, 0.52 },
        tabBorder = { 0.28, 0.62, 0.88, 0.85 },
        accentHex = "FF62D2FF",
        highlight = { 0.42, 0.84, 1.0 },
    },
    troll = {
        name = "Vudú Trol",
        tabActive = { 0.30, 0.11, 0.40, 0.96 },
        btnNormal = { 0.25, 0.09, 0.34, 0.96 },
        btnInactive = { 0.145, 0.135, 0.175, 0.96 },
        btnBorder = { 0.72, 0.38, 0.88, 0.90 },
        cardBorder = { 0.44, 0.24, 0.52, 0.52 },
        tabBorder = { 0.66, 0.32, 0.82, 0.85 },
        accentHex = "FFD88AFF",
        highlight = { 0.86, 0.54, 1.0 },
    },
    druid = {
        name = "Espíritu Druida",
        tabActive = { 0.36, 0.20, 0.07, 0.96 },
        btnNormal = { 0.30, 0.17, 0.06, 0.96 },
        btnInactive = { 0.150, 0.140, 0.155, 0.96 },
        btnBorder = { 0.84, 0.52, 0.18, 0.90 },
        cardBorder = { 0.50, 0.32, 0.16, 0.52 },
        tabBorder = { 0.78, 0.46, 0.16, 0.85 },
        accentHex = "FFFFA84A",
        highlight = { 0.98, 0.66, 0.28 },
    },
    paladin = {
        name = "Luz Sagrada (Paladín)",
        tabActive = { 0.36, 0.28, 0.09, 0.96 },
        btnNormal = { 0.30, 0.23, 0.08, 0.96 },
        btnInactive = { 0.152, 0.144, 0.162, 0.96 },
        btnBorder = { 0.86, 0.72, 0.28, 0.90 },
        cardBorder = { 0.52, 0.44, 0.20, 0.52 },
        tabBorder = { 0.82, 0.68, 0.24, 0.85 },
        accentHex = "FFFFE478",
        highlight = { 0.98, 0.88, 0.44 },
    },
}

function Dashboard:GetActivePalette()
    local curKey = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
    return THEME_PALETTES[curKey] or THEME_PALETTES.classic
end

local function RefreshShellTheme(palette)
    if not mainFrame then return end
    palette = palette or Dashboard:GetActivePalette()
    local b = palette.btnBorder or { 0.72, 0.56, 0.26, 0.90 }
    local hl = palette.highlight or { 0.94, 0.81, 0.51 }

    -- Borde exterior metálico suave (refinado, no chillón)
    if mainFrame.SetRoundedBorderColor then
        mainFrame:SetRoundedBorderColor(b[1] * 0.88, b[2] * 0.88, b[3] * 0.88, 0.65)
    elseif mainFrame.SetBackdropBorderColor then
        mainFrame:SetBackdropBorderColor(b[1] * 0.88, b[2] * 0.88, b[3] * 0.88, 0.65)
    end
    if mainFrame.crestRing then
        mainFrame.crestRing:SetVertexColor(b[1], b[2], b[3], 0.85)
    end
    if headerTitleFs then
        headerTitleFs:SetTextColor(hl[1], hl[2], hl[3], 1)
    end
    if headerDivider then
        headerDivider:SetColorTexture(0.32, 0.30, 0.38, 0.42)
    end
    if sidebarDivider then
        sidebarDivider:SetColorTexture(0.32, 0.30, 0.38, 0.36)
    end
    if hudQuickBtn and ODD.UI.Components and ODD.UI.Components.TintNativeButton then
        local showHUD = ODD.Database and ODD.Database:GetSetting("showHUD") == true
        if showHUD then
            ODD.UI.Components:TintNativeButton(hudQuickBtn, { 0.10, 0.36, 0.14, 0.96 }, { 0.24, 0.82, 0.32, 0.92 }, { 0.22, 1.0, 0.34 })
            hudQuickBtn:SetText("|cFFFFFFFFHUD|r")
        else
            ODD.UI.Components:TintNativeButton(hudQuickBtn, { 0.16, 0.15, 0.19, 0.96 }, { 0.38, 0.36, 0.44, 0.72 }, hl)
            hudQuickBtn:SetText("|cFFE2DEE8HUD|r")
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
            btn:SetRoundedColor(activeFill[1], activeFill[2], activeFill[3], 0.78)
            btn:SetRoundedBorderColor(border[1], border[2], border[3], 0.82)
            if btn._oddGlossTex then btn._oddGlossTex:Show() end
            btn.accentBar:SetColorTexture(hl[1], hl[2], hl[3], 1.0)
            btn.accentBar:Show()
            btn.labelFs:SetTextColor(1, 0.96, 0.86, 1)
            btn.iconTex:SetDesaturated(false)
            btn.iconTex:SetAlpha(1.0)
        else
            btn:SetRoundedColor(0.08, 0.07, 0.09, 0.0)
            btn:SetRoundedBorderColor(0.20, 0.18, 0.22, 0.0)
            if btn._oddGlossTex then btn._oddGlossTex:Hide() end
            btn.accentBar:Hide()
            btn.labelFs:SetTextColor(0.76, 0.74, 0.80, 1)
            btn.iconTex:SetDesaturated(true)
            btn.iconTex:SetAlpha(0.76)
        end
        if btn.hlTex then
            btn.hlTex:SetVertexColor(hl[1], hl[2], hl[3], 0.12)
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

    -- Ventana principal obsidiana suavemente redondeada (980x508)
    mainFrame = CreateFrame("Frame", "ODD_MainDashboardFrame", UIParent)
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
    ODD.UI.Components:ApplyRoundedSurface(mainFrame, 12, {
        bgColor = { 0.082, 0.075, 0.098, 0.97 },
        borderColor = { 0.65, 0.50, 0.24, 0.65 },
    })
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
    headerBar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 4, -2)
    headerBar:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -4, -2)
    headerBar:SetHeight(52)
    Dashboard:EnableFrameDrag(headerBar)

    headerDivider = mainFrame:CreateTexture(nil, "BORDER")
    headerDivider:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", 6, 0)
    headerDivider:SetPoint("TOPRIGHT", headerBar, "BOTTOMRIGHT", -6, 0)
    headerDivider:SetHeight(1)
    headerDivider:SetColorTexture(0.32, 0.30, 0.38, 0.42)

    -- Emblema circular Horda en la cabecera (sin caja cuadrada)
    local crestFrame = CreateFrame("Frame", nil, headerBar)
    crestFrame:SetSize(38, 38)
    crestFrame:SetPoint("LEFT", headerBar, "LEFT", 14, 0)

    local crestRing = crestFrame:CreateTexture(nil, "BORDER")
    crestRing:SetAllPoints(crestFrame)
    crestRing:SetColorTexture(0.72, 0.56, 0.26, 0.85)
    ODD.UI.Components:ApplyCircularMask(crestFrame, crestRing)
    mainFrame.crestRing = crestRing

    local crestBg = crestFrame:CreateTexture(nil, "ARTWORK", nil, 0)
    crestBg:SetSize(34, 34)
    crestBg:SetPoint("CENTER", crestFrame, "CENTER", 0, 0)
    crestBg:SetColorTexture(0.18, 0.05, 0.06, 0.98)
    ODD.UI.Components:ApplyCircularMask(crestFrame, crestBg)

    local crestTex = crestFrame:CreateTexture(nil, "ARTWORK", nil, 1)
    crestTex:SetSize(32, 32)
    crestTex:SetPoint("CENTER", crestFrame, "CENTER", 0, -1)
    crestTex:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
    crestTex:SetTexCoord(0.06, 0.62, 0.04, 0.60)
    ODD.UI.Components:ApplyCircularMask(crestFrame, crestTex)

    headerTitleFs = headerBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    headerTitleFs:SetPoint("TOPLEFT", crestFrame, "TOPRIGHT", 12, -2)
    headerTitleFs:SetShadowOffset(1, -1)
    headerTitleFs:SetShadowColor(0, 0, 0, 0.90)
    headerTitleFs:SetText("ORGRIMMAR DESOKUPA")

    local subFs = headerBar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subFs:SetPoint("TOPLEFT", headerTitleFs, "BOTTOMLEFT", 0, -2)
    subFs:SetText("Cuartel General de Hermandad")

    -- Botón cerrar minimalista sin caja (×) igual que en el mockup
    local closeBtn = CreateFrame("Button", "ODD_MainCloseBtn", headerBar)
    closeBtn:SetSize(24, 24)
    closeBtn:SetPoint("RIGHT", headerBar, "RIGHT", -12, 0)
    local closeFs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    closeFs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeFs:SetText("|cFFA29EACx|r")
    closeBtn:SetScript("OnEnter", function() closeFs:SetText("|cFFFF4D4Dx|r") end)
    closeBtn:SetScript("OnLeave", function() closeFs:SetText("|cFFA29EACx|r") end)
    closeBtn:SetScript("OnClick", function()
        mainFrame:Hide()
    end)
    mainFrame.CloseButton = closeBtn

    -- Botón rápido HUD en cabecera (píldora 3D redondeada)
    hudQuickBtn = ODD.UI.Components:CreateNativeButton(headerBar, "HUD", 58, 24, "ODD_HeaderQuickHUDBtn", { skipThemeTint = true })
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

    -- Pill redondeada de miembros en línea
    local onlinePill = CreateFrame("Frame", nil, headerBar)
    onlinePill:SetSize(112, 24)
    onlinePill:SetPoint("RIGHT", hudQuickBtn, "LEFT", -8, 0)
    ODD.UI.Components:ApplyRoundedSurface(onlinePill, 6, {
        corner = 6,
        withGloss = true,
        glossAlpha = 0.45,
        bgColor = { 0.08, 0.14, 0.11, 0.92 },
        borderColor = { 0.22, 0.56, 0.34, 0.62 },
    })

    local dot = onlinePill:CreateTexture(nil, "ARTWORK")
    dot:SetSize(8, 8)
    dot:SetPoint("LEFT", onlinePill, "LEFT", 10, 0)
    dot:SetColorTexture(0.18, 0.92, 0.42, 1)
    if ODD.UI.Components.ApplyCircularMask then
        ODD.UI.Components:ApplyCircularMask(onlinePill, dot)
    end

    onlineTextFs = onlinePill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    onlineTextFs:SetPoint("LEFT", dot, "RIGHT", 6, 0)
    onlineTextFs:SetShadowOffset(1, -1)
    onlineTextFs:SetShadowColor(0, 0, 0, 0.9)
    onlineTextFs:SetText("|cFF44FF88En línea|r")

    -- ========================================================
    -- BARRA LATERAL IZQUIERDA (194px) + CONTENEDOR DE CONTENIDO
    -- ========================================================
    local sidebarFrame = CreateFrame("Frame", "ODD_DashboardSidebar", mainFrame)
    sidebarFrame:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", 0, -1)
    sidebarFrame:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 4, 8)
    sidebarFrame:SetWidth(190)
    Dashboard:EnableFrameDrag(sidebarFrame)

    sidebarDivider = mainFrame:CreateTexture(nil, "BORDER")
    sidebarDivider:SetPoint("TOPLEFT", sidebarFrame, "TOPRIGHT", 0, 0)
    sidebarDivider:SetPoint("BOTTOMLEFT", sidebarFrame, "BOTTOMRIGHT", 0, 2)
    sidebarDivider:SetWidth(1)
    sidebarDivider:SetColorTexture(0.32, 0.30, 0.38, 0.36)

    local contentFrame = CreateFrame("Frame", "ODD_DashboardContentFrame", mainFrame)
    contentFrame:SetPoint("TOPLEFT", sidebarFrame, "TOPRIGHT", 16, -12)
    contentFrame:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -16, 14)
    contentFrame:SetFrameLevel(mainFrame:GetFrameLevel() + 2)
    Dashboard:EnableFrameDrag(contentFrame)

    -- Generar botones verticales redondeados en la barra lateral
    local prevBtn = nil
    for i, def in ipairs(TAB_DEFS) do
        local btn = CreateFrame("Button", "ODD_TabBtn_" .. i, sidebarFrame)
        btn:SetID(i)
        btn:SetSize(174, 38)
        btn:SetFrameLevel(sidebarFrame:GetFrameLevel() + 5)
        ODD.UI.Components:ApplyRoundedSurface(btn, 8, {
            corner = 8,
            withGloss = true,
            glossAlpha = 0.55,
            bgColor = { 0.08, 0.07, 0.09, 0.0 },
            borderColor = { 0.20, 0.18, 0.22, 0.0 },
        })

        local accentBar = btn:CreateTexture(nil, "OVERLAY")
        accentBar:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -5)
        accentBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 5)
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
        labelFs:SetShadowOffset(1, -1)
        labelFs:SetShadowColor(0, 0, 0, 0.85)
        labelFs:SetText(def.label)
        btn.labelFs = labelFs

        local hlTex = btn:CreateTexture(nil, "HIGHLIGHT")
        hlTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        hlTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        hlTex:SetTexture(MEDIA_ROUND8_FILL)
        hlTex:SetVertexColor(1, 0.88, 0.50, 0.12)
        if hlTex.SetBlendMode then hlTex:SetBlendMode("ADD") end
        btn:SetHighlightTexture(hlTex)
        btn.hlTex = hlTex

        if i == 1 then
            btn:SetPoint("TOPLEFT", sidebarFrame, "TOPLEFT", 8, -12)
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
