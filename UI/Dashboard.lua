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

local ICON_MEDIA = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\"

local TAB_DEFS = {
    { name = "HQ",         label = "Cuartel General", icon = ICON_MEDIA .. "UI_Icon_HQ.tga",         creator = function(p) return ODD.UI.HQTab:Create(p) end },
    { name = "Gnomometer", label = "Gnomómetro",      icon = ICON_MEDIA .. "UI_Icon_Gnomes.tga",     creator = function(p) return ODD.UI.GnomometerTab:Create(p) end },
    { name = "PvP",        label = "Némesis",         icon = ICON_MEDIA .. "UI_Icon_PvP.tga",        creator = function(p) return ODD.UI.PvPTab:Create(p) end },
    { name = "Medals",     label = "Logros",          icon = ICON_MEDIA .. "UI_Icon_Medals.tga",     creator = function(p) return ODD.UI.MedalsTab:Create(p) end },
    { name = "Roster",     label = "Miembros",        icon = ICON_MEDIA .. "UI_Icon_Roster.tga",     creator = function(p) return ODD.UI.RosterTab:Create(p) end },
    { name = "Soundboard", label = "Soundboard",      icon = ICON_MEDIA .. "UI_Icon_Soundboard.tga", creator = function(p) return ODD.UI.SoundboardTab:Create(p) end },
    { name = "Duels",      label = "Duelos",          icon = ICON_MEDIA .. "UI_Icon_PvP.tga",        creator = function(p) return ODD.UI.DuelsTab:Create(p) end },
    { name = "Settings",   label = "Ajustes",         icon = ICON_MEDIA .. "UI_Icon_Settings.tga",   creator = function(p) return ODD.UI.SettingsTab:Create(p) end },
}

local THEME_ORDER = {
    "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid"
}

local LEGACY_THEME_MAP = {
    molten = "druid",
    fel = "hunter",
    frost = "mage",
    troll = "warlock",
}

local THEME_PALETTES = {
    warrior = {
        key = "warrior",
        name = "Guerrero",
        btnWidth = 66,
        tabActive = { 0.25, 0.18, 0.12, 0.96 },
        btnNormal = { 0.21, 0.15, 0.10, 0.96 },
        btnInactive = { 0.140, 0.134, 0.155, 0.96 },
        btnBorder = { 0.78, 0.61, 0.43, 0.88 },
        cardBorder = { 0.48, 0.37, 0.26, 0.50 },
        tabBorder = { 0.78, 0.61, 0.43, 0.82 },
        accentHex = "FFC79C6E",
        highlight = { 0.78, 0.61, 0.43 },
    },
    paladin = {
        key = "paladin",
        name = "Paladín",
        btnWidth = 60,
        tabActive = { 0.28, 0.12, 0.19, 0.96 },
        btnNormal = { 0.23, 0.10, 0.16, 0.96 },
        btnInactive = { 0.145, 0.130, 0.152, 0.96 },
        btnBorder = { 0.96, 0.55, 0.73, 0.88 },
        cardBorder = { 0.56, 0.31, 0.43, 0.50 },
        tabBorder = { 0.96, 0.55, 0.73, 0.82 },
        accentHex = "FFF58CBA",
        highlight = { 0.96, 0.55, 0.73 },
    },
    hunter = {
        key = "hunter",
        name = "Cazador",
        btnWidth = 62,
        tabActive = { 0.15, 0.23, 0.10, 0.96 },
        btnNormal = { 0.12, 0.19, 0.08, 0.96 },
        btnInactive = { 0.132, 0.142, 0.134, 0.96 },
        btnBorder = { 0.67, 0.83, 0.45, 0.88 },
        cardBorder = { 0.38, 0.49, 0.25, 0.50 },
        tabBorder = { 0.67, 0.83, 0.45, 0.82 },
        accentHex = "FFABD473",
        highlight = { 0.67, 0.83, 0.45 },
    },
    rogue = {
        key = "rogue",
        name = "Pícaro",
        btnWidth = 54,
        tabActive = { 0.26, 0.23, 0.08, 0.96 },
        btnNormal = { 0.22, 0.19, 0.07, 0.96 },
        btnInactive = { 0.146, 0.142, 0.138, 0.96 },
        btnBorder = { 0.96, 0.88, 0.36, 0.88 },
        cardBorder = { 0.54, 0.49, 0.20, 0.50 },
        tabBorder = { 0.96, 0.88, 0.36, 0.82 },
        accentHex = "FFFFF569",
        highlight = { 1.00, 0.96, 0.41 },
    },
    priest = {
        key = "priest",
        name = "Sacerdote",
        btnWidth = 74,
        tabActive = { 0.22, 0.22, 0.26, 0.96 },
        btnNormal = { 0.18, 0.18, 0.22, 0.96 },
        btnInactive = { 0.135, 0.136, 0.150, 0.96 },
        btnBorder = { 0.88, 0.89, 0.94, 0.88 },
        cardBorder = { 0.52, 0.53, 0.58, 0.50 },
        tabBorder = { 0.88, 0.89, 0.94, 0.82 },
        accentHex = "FFFFFFFF",
        highlight = { 0.96, 0.96, 1.00 },
    },
    shaman = {
        key = "shaman",
        name = "Chamán",
        btnWidth = 60,
        tabActive = { 0.07, 0.16, 0.32, 0.96 },
        btnNormal = { 0.06, 0.14, 0.27, 0.96 },
        btnInactive = { 0.128, 0.136, 0.166, 0.96 },
        btnBorder = { 0.10, 0.52, 0.94, 0.90 },
        cardBorder = { 0.08, 0.32, 0.58, 0.55 },
        tabBorder = { 0.10, 0.52, 0.94, 0.84 },
        accentHex = "FF248EFF",
        highlight = { 0.18, 0.58, 1.00 },
    },
    mage = {
        key = "mage",
        name = "Mago",
        btnWidth = 50,
        tabActive = { 0.08, 0.22, 0.29, 0.96 },
        btnNormal = { 0.07, 0.19, 0.25, 0.96 },
        btnInactive = { 0.128, 0.142, 0.162, 0.96 },
        btnBorder = { 0.41, 0.80, 0.94, 0.88 },
        cardBorder = { 0.22, 0.48, 0.58, 0.50 },
        tabBorder = { 0.41, 0.80, 0.94, 0.82 },
        accentHex = "FF69CCF0",
        highlight = { 0.41, 0.80, 0.94 },
    },
    warlock = {
        key = "warlock",
        name = "Brujo",
        btnWidth = 50,
        tabActive = { 0.19, 0.13, 0.30, 0.96 },
        btnNormal = { 0.16, 0.11, 0.26, 0.96 },
        btnInactive = { 0.138, 0.132, 0.164, 0.96 },
        btnBorder = { 0.58, 0.51, 0.85, 0.88 },
        cardBorder = { 0.36, 0.30, 0.52, 0.50 },
        tabBorder = { 0.58, 0.51, 0.85, 0.82 },
        accentHex = "FF9482C9",
        highlight = { 0.62, 0.55, 0.94 },
    },
    druid = {
        key = "druid",
        name = "Druida",
        btnWidth = 58,
        tabActive = { 0.29, 0.14, 0.05, 0.96 },
        btnNormal = { 0.24, 0.12, 0.04, 0.96 },
        btnInactive = { 0.146, 0.134, 0.144, 0.96 },
        btnBorder = { 1.00, 0.49, 0.04, 0.88 },
        cardBorder = { 0.58, 0.29, 0.06, 0.50 },
        tabBorder = { 1.00, 0.49, 0.04, 0.82 },
        accentHex = "FFFF7D0A",
        highlight = { 1.00, 0.52, 0.10 },
    },
}

local function ResolveThemeKey(rawKey)
    local key = type(rawKey) == "string" and rawKey:lower() or "auto"
    if THEME_PALETTES[key] then
        return key
    end
    if LEGACY_THEME_MAP[key] then
        return LEGACY_THEME_MAP[key]
    end
    local _, pClass = UnitClass("player")
    local classKey = type(pClass) == "string" and pClass:lower() or nil
    if classKey and THEME_PALETTES[classKey] then
        return classKey
    end
    return "warrior"
end

function Dashboard:GetActiveThemeKey()
    local rankings = ODD.Achievements and ODD.Achievements.Rankings
    local selId = rankings and rankings.GetSelectedModelBgId and rankings:GetSelectedModelBgId()
    if selId and selId ~= "auto" and selId ~= "none" then
        local lower = type(selId) == "string" and selId:lower() or nil
        if lower and THEME_PALETTES[lower] then
            return lower
        end
    end

    local _, pClass = UnitClass("player")
    local classKey = type(pClass) == "string" and pClass:lower() or nil
    if classKey and THEME_PALETTES[classKey] then
        return classKey
    end

    local curKey = ODD.Database and ODD.Database:GetSetting("theme")
    return ResolveThemeKey(curKey)
end

function Dashboard:GetThemeOptions()
    local list = {}
    for _, key in ipairs(THEME_ORDER) do
        local pal = THEME_PALETTES[key]
        if pal then
            table.insert(list, {
                key = key,
                name = pal.name,
                w = pal.btnWidth or 60,
                fill = pal.tabActive,
                border = pal.btnBorder,
                hl = pal.highlight,
            })
        end
    end
    return list
end

function Dashboard:GetActivePalette()
    return THEME_PALETTES[self:GetActiveThemeKey()] or THEME_PALETTES.warrior
end

local WINDOW_BG_MEDIA = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\WindowBGs\\"
local WINDOW_BG_ALPHA = 0.42

function Dashboard:ResolveActiveWindowBg()
    local rankings = ODD.Achievements and ODD.Achievements.Rankings
    local selId = (rankings and rankings.GetSelectedModelBgId and rankings:GetSelectedModelBgId()) or "auto"
    if selId == "none" then
        return nil, "none", false
    end

    local isAuto = (selId == "auto")
    local resolvedKey = nil
    if isAuto then
        local _, pClass = UnitClass("player")
        local classKey = type(pClass) == "string" and pClass:lower() or "warrior"
        resolvedKey = THEME_PALETTES[classKey] and classKey or "warrior"
    else
        local lower = type(selId) == "string" and selId:lower() or "warrior"
        resolvedKey = THEME_PALETTES[lower] and lower or "warrior"
    end

    local pal = THEME_PALETTES[resolvedKey]
    if not pal then
        return nil, selId, isAuto
    end
    return {
        key = resolvedKey,
        name = pal.name,
        hex = pal.accentHex or "FFFFD100",
        border = pal.btnBorder,
        texture = WINDOW_BG_MEDIA .. "wbg_" .. resolvedKey .. ".tga",
    }, selId, isAuto
end

function Dashboard:RefreshWindowBackdrop()
    if not mainFrame or not mainFrame._windowBgTex then return end
    local bgInfo = self:ResolveActiveWindowBg()
    if bgInfo and bgInfo.texture then
        mainFrame._windowBgTex:SetTexture(bgInfo.texture)
        mainFrame._windowBgTex:SetAlpha(WINDOW_BG_ALPHA)
        mainFrame._windowBgTex:Show()
    else
        mainFrame._windowBgTex:Hide()
    end
end

local function RefreshShellTheme(palette)
    if not mainFrame then return end
    palette = palette or Dashboard:GetActivePalette()
    local b = palette.btnBorder or { 0.72, 0.56, 0.26, 0.90 }
    local hl = palette.highlight or { 0.94, 0.81, 0.51 }

    -- Borde exterior metálico grueso y refinado (~3px)
    if mainFrame.SetRoundedBorderColor then
        mainFrame:SetRoundedBorderColor(b[1] * 0.88, b[2] * 0.88, b[3] * 0.88, 0.78)
    elseif mainFrame.SetBackdropBorderColor then
        mainFrame:SetBackdropBorderColor(b[1] * 0.88, b[2] * 0.88, b[3] * 0.88, 0.78)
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
            local fill = palette.tabActive or { 0.14, 0.24, 0.38, 0.96 }
            ODD.UI.Components:TintNativeButton(hudQuickBtn, { fill[1], fill[2], fill[3], 0.96 }, { b[1], b[2], b[3], 0.95 }, hl)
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
            btn.iconTex:SetVertexColor(hl[1], hl[2], hl[3], 1.0)
        else
            btn:SetRoundedColor(0.08, 0.07, 0.09, 0.0)
            btn:SetRoundedBorderColor(0.20, 0.18, 0.22, 0.0)
            if btn._oddGlossTex then btn._oddGlossTex:Hide() end
            btn.accentBar:Hide()
            btn.labelFs:SetTextColor(0.76, 0.74, 0.80, 1)
            btn.iconTex:SetVertexColor(0.76, 0.74, 0.80, 0.86)
        end
        if btn.SetRoundedHoverColor then
            btn:SetRoundedHoverColor(hl[1], hl[2], hl[3], 0.09)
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
    ODD.UI.Components:ApplyRoundedSurface(mainFrame, "12thick", {
        bgColor = { 0.055, 0.050, 0.070, 1.0 },
        borderColor = { 0.62, 0.48, 0.24, 0.78 },
    })

    -- Base totalmente opaca interior para evitar que el mundo 3D o barras de acción se transparenten
    local solidBase = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -6)
    solidBase:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 6, -6)
    solidBase:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -6, 6)
    solidBase:SetColorTexture(0.055, 0.050, 0.070, 1.0)

    local windowBgTex = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
    windowBgTex:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 3, -3)
    windowBgTex:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -3, 3)
    windowBgTex:SetAlpha(WINDOW_BG_ALPHA)
    mainFrame._windowBgTex = windowBgTex
    Dashboard:RefreshWindowBackdrop()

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

        scale = math.max(0.65, math.min(2.00, scale))
        mainFrame:SetScale(scale)
        if customScale and ODD.Database then
            ODD.Database:SetSetting("uiScale", scale)
        end
        return scale
    end

    -- Tirador en la esquina inferior derecha para escalar arrastrando (65% - 200%)
    local resizeGrip = CreateFrame("Button", "ODD_MainResizeGrip", mainFrame)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -4, 4)
    resizeGrip:SetFrameLevel(mainFrame:GetFrameLevel() + 10)
    resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

    local baseW = mainFrame:GetWidth() or 940
    local isResizing = false
    local startX, startScale = 0, 1.0

    resizeGrip:SetScript("OnMouseDown", function(_, btn)
        if btn ~= "LeftButton" then return end
        isResizing = true
        local cx = GetCursorPosition()
        startX = cx / (UIParent and UIParent:GetEffectiveScale() or 1)
        startScale = mainFrame:GetScale() or 1.0
    end)

    local function FinishResize()
        if not isResizing then return end
        isResizing = false
        if ODD.UI and ODD.UI.HQTab and ODD.UI.HQTab.Refresh then
            ODD.UI.HQTab:Refresh()
        end
    end

    resizeGrip:SetScript("OnUpdate", function()
        if not isResizing then return end
        if not IsMouseButtonDown("LeftButton") then
            FinishResize()
            return
        end
        local cx = GetCursorPosition()
        local curX = cx / (UIParent and UIParent:GetEffectiveScale() or 1)
        local deltaX = curX - startX
        local newScale = startScale + (deltaX / baseW)
        Dashboard:ApplyScale(newScale)
    end)

    resizeGrip:SetScript("OnMouseUp", FinishResize)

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
    crestBg:SetColorTexture(0.08, 0.07, 0.10, 0.98)
    ODD.UI.Components:ApplyCircularMask(crestFrame, crestBg)

    local _, playerClass = UnitClass("player")
    local classCoords = playerClass and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[playerClass]
    local crestTex = crestFrame:CreateTexture(nil, "ARTWORK", nil, 1)
    crestTex:SetSize(32, 32)
    crestTex:SetPoint("CENTER", crestFrame, "CENTER", 0, 0)
    if classCoords then
        local pad = 0.015
        crestTex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
        crestTex:SetTexCoord(classCoords[1] + pad, classCoords[2] - pad, classCoords[3] + pad, classCoords[4] - pad)
    else
        crestTex:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
        crestTex:SetTexCoord(0.06, 0.62, 0.04, 0.60)
    end
    ODD.UI.Components:ApplyCircularMask(crestFrame, crestTex)
    mainFrame.crestTex = crestTex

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

    local SOS_MESSAGES = {
        "¡Me están campeando! ¡Venid a desokupar esto!",
        "¡Alerta de plaga Alianza! Necesito refuerzos urgentes.",
        "¡Emboscada! ¡Traed hachas y tótems!",
        "¡Me tienen rodeado! ¡Por la Horda, venid ya!",
        "¡Hay trabajo de desahucio! ¡Se necesita apoyo!",
    }
    local lastSosSentAt = 0

    local sosQuickBtn = ODD.UI.Components:CreateNativeButton(headerBar, "SOS", 48, 24, "ODD_HeaderSOSBtn", {
        skipThemeTint = true,
    })
    if sosQuickBtn.SetRoundedColor then
        sosQuickBtn:SetRoundedColor(0.55, 0.24, 0.04, 0.96)
    end
    if sosQuickBtn.SetRoundedBorderColor then
        sosQuickBtn:SetRoundedBorderColor(1.0, 0.55, 0.10, 0.95)
    end
    if sosQuickBtn.label then
        sosQuickBtn.label:SetTextColor(1.0, 0.90, 0.70)
    end
    sosQuickBtn:SetPoint("RIGHT", hudQuickBtn, "LEFT", -6, 0)
    sosQuickBtn:SetScript("OnClick", function()
        local now = time()
        if (now - lastSosSentAt) < 60 then
            local rem = 60 - (now - lastSosSentAt)
            ODD:Log("|cFFFF8822[SOS]|r Cooldown activo: espera %ds antes de enviar otro aviso.", rem)
            return
        end
        lastSosSentAt = now

        local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "Desconocida"
        local cx, cy = 0, 0
        if type(C_Map) == "table" and type(C_Map.GetBestMapForUnit) == "function" and type(C_Map.GetPlayerMapPosition) == "function" then
            local okM, mID = pcall(C_Map.GetBestMapForUnit, "player")
            if okM and mID then
                local okP, pos = pcall(C_Map.GetPlayerMapPosition, mID, "player")
                if okP and pos and pos.GetXY then
                    local px, py = pos:GetXY()
                    if px and py then
                        cx = math.floor(px * 1000 + 0.5) / 10
                        cy = math.floor(py * 1000 + 0.5) / 10
                    end
                end
            end
        end

        local note = SOS_MESSAGES[math.random(1, #SOS_MESSAGES)]
        if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastSOS then
            ODD.Network.Sync:BroadcastSOS(zone, cx, cy, note)
        end
    end)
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
    onlinePill:SetPoint("RIGHT", sosQuickBtn, "LEFT", -8, 0)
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
            glossAlpha = 0.40,
            bgColor = { 0.08, 0.07, 0.09, 0.0 },
            borderColor = { 0.20, 0.18, 0.22, 0.0 },
        })
        ODD.UI.Components:AttachRoundedHover(btn, 8, 8, { 1, 0.88, 0.50, 0.09 })

        local accentBar = btn:CreateTexture(nil, "OVERLAY")
        accentBar:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -5)
        accentBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 5)
        accentBar:SetWidth(3)
        accentBar:Hide()
        btn.accentBar = accentBar

        local iconTex = btn:CreateTexture(nil, "ARTWORK")
        iconTex:SetSize(20, 20)
        iconTex:SetPoint("LEFT", btn, "LEFT", 13, 0)
        iconTex:SetTexture(def.icon)
        iconTex:SetTexCoord(0, 1, 0, 1)
        btn.iconTex = iconTex

        local labelFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        labelFs:SetPoint("LEFT", iconTex, "RIGHT", 10, 0)
        labelFs:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
        labelFs:SetJustifyH("LEFT")
        labelFs:SetShadowOffset(1, -1)
        labelFs:SetShadowColor(0, 0, 0, 0.85)
        labelFs:SetText(def.label)
        btn.labelFs = labelFs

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

    function Dashboard:ApplyVisualTheme()
        self:RefreshWindowBackdrop()
        local palette = self:GetActivePalette()
        RefreshShellTheme(palette)

        if ODD.UI and ODD.UI.Components and ODD.UI.Components.UpdateHeadersTheme then
            ODD.UI.Components:UpdateHeadersTheme(palette)
        end
        SwitchTab(activeTab)
        if ODD.UI and ODD.UI.HQTab then
            if ODD.UI.HQTab.UpdateCardColors then
                ODD.UI.HQTab:UpdateCardColors()
            end
            if ODD.UI.HQTab.RefreshContracts then
                ODD.UI.HQTab:RefreshContracts()
            end
        end
        if ODD.UI and ODD.UI.HUD and ODD.UI.HUD.UpdateTheme then
            ODD.UI.HUD:UpdateTheme()
        end
    end

    function Dashboard:SetTheme(themeKey)
        local rankings = ODD.Achievements and ODD.Achievements.Rankings
        if rankings and rankings.SetSelectedModelBgId then
            local target = (type(themeKey) == "string") and themeKey:upper() or "auto"
            if target == "AUTO" or target == "NONE" then
                target = target:lower()
            end
            rankings:SetSelectedModelBgId(target)
            if ODD.UI and ODD.UI.HQTab and ODD.UI.HQTab.Refresh then
                ODD.UI.HQTab:Refresh()
            end
            return
        end
        if ODD.Database then
            ODD.Database:SetSetting("theme", themeKey)
        end
        self:ApplyVisualTheme()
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
    if ODD.UI.UnitBadge and ODD.UI.UnitBadge.Initialize then
        ODD.UI.UnitBadge:Initialize()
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
