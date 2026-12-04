local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local SettingsTab = {}
ODD.UI.SettingsTab = SettingsTab

local checkboxes = {}
local themeButtons = {}

function SettingsTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Ajustes y Configuración", 0, 0)

    -- ========================================================
    -- BLOQUE 1: PERSONALIZACIÓN VISUAL Y ESCALA (752x98)
    -- ========================================================
    local card1 = ODD.UI.Components:CreateSectionBox(frame, 752, 98, false, 0.92)
    card1:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -26)

    local c1Title = card1:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c1Title:SetPoint("TOPLEFT", card1, "TOPLEFT", 14, -10)
    c1Title:SetText("Personalización Visual y Escala")

    local themeLabel = card1:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    themeLabel:SetPoint("TOPLEFT", card1, "TOPLEFT", 14, -38)
    themeLabel:SetText("Tema del Marco:")

    local themeOptions = {
        { key = "classic", name = "Orco Clásico", fill = { 0.25, 0.11, 0.10, 0.96 }, border = { 0.62, 0.48, 0.24, 0.90 }, hl = { 0.90, 0.78, 0.48, 0.10 }, w = 88 },
        { key = "molten",  name = "Magma",        fill = { 0.32, 0.14, 0.07, 0.96 }, border = { 0.74, 0.40, 0.18, 0.90 }, hl = { 0.94, 0.55, 0.28, 0.10 }, w = 58 },
        { key = "fel",     name = "Vil",          fill = { 0.09, 0.24, 0.11, 0.96 }, border = { 0.24, 0.62, 0.30, 0.90 }, hl = { 0.38, 0.86, 0.48, 0.10 }, w = 44 },
        { key = "frost",   name = "Rasganorte",   fill = { 0.09, 0.20, 0.34, 0.96 }, border = { 0.28, 0.56, 0.78, 0.90 }, hl = { 0.46, 0.78, 0.94, 0.10 }, w = 84 },
        { key = "troll",   name = "Vudú",         fill = { 0.22, 0.10, 0.30, 0.96 }, border = { 0.58, 0.34, 0.72, 0.90 }, hl = { 0.80, 0.54, 0.92, 0.10 }, w = 52 },
        { key = "druid",   name = "Druida",       fill = { 0.27, 0.16, 0.07, 0.96 }, border = { 0.68, 0.44, 0.18, 0.90 }, hl = { 0.92, 0.64, 0.30, 0.10 }, w = 62 },
        { key = "paladin", name = "Paladín",      fill = { 0.26, 0.21, 0.08, 0.96 }, border = { 0.70, 0.58, 0.26, 0.90 }, hl = { 0.92, 0.82, 0.44, 0.10 }, w = 64 },
    }

    local function UpdateThemeDisplay()
        local curKey = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
        for _, opt in ipairs(themeOptions) do
            local b = themeButtons[opt.key]
            if b then
                local isSel = (opt.key == curKey)
                if isSel then
                    ODD.UI.Components:TintNativeButton(b, opt.fill, { opt.border[1] * 1.15, opt.border[2] * 1.15, opt.border[3] * 1.15, 0.98 }, opt.hl)
                    b:SetText("|cFFFFFFFF" .. opt.name .. "|r")
                else
                    ODD.UI.Components:TintNativeButton(b, { opt.fill[1] * 0.52, opt.fill[2] * 0.52, opt.fill[3] * 0.52, 0.92 }, { opt.border[1] * 0.55, opt.border[2] * 0.55, opt.border[3] * 0.55, 0.62 }, opt.hl)
                    b:SetText("|cFFD0CCD8" .. opt.name .. "|r")
                end
            end
        end
    end

    local prevThemeBtn = themeLabel
    for idx, opt in ipairs(themeOptions) do
        local tb = ODD.UI.Components:CreateNativeButton(card1, opt.name, opt.w, 22, nil, { skipThemeTint = true })
        tb:SetPoint("LEFT", prevThemeBtn, "RIGHT", (idx == 1) and 12 or 5, 0)
        tb:SetScript("OnClick", function()
            if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.SetTheme then
                ODD.UI.Dashboard:SetTheme(opt.key)
            elseif ODD.Database then
                ODD.Database:SetSetting("theme", opt.key)
            end
            UpdateThemeDisplay()
        end)
        themeButtons[opt.key] = tb
        prevThemeBtn = tb
    end

    -- Fila 2: Tamaño / Zoom
    local scaleLabel = card1:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleLabel:SetPoint("TOPLEFT", card1, "TOPLEFT", 14, -68)
    scaleLabel:SetText("Tamaño / Zoom:")

    local minusBtn = ODD.UI.Components:CreateNativeButton(card1, "-", 28, 22, "ODD_ScaleMinusBtn")
    minusBtn:SetPoint("LEFT", scaleLabel, "RIGHT", 14, 0)

    local scaleValBox = ODD.UI.Components:CreateSectionBox(card1, 64, 22, false, 0.90)
    scaleValBox:SetPoint("LEFT", minusBtn, "RIGHT", 6, 0)
    local scaleValFs = scaleValBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleValFs:SetPoint("CENTER", scaleValBox, "CENTER", 0, 0)
    scaleValFs:SetText("100%")

    local plusBtn = ODD.UI.Components:CreateNativeButton(card1, "+", 28, 22, "ODD_ScalePlusBtn")
    plusBtn:SetPoint("LEFT", scaleValBox, "RIGHT", 6, 0)

    local resetScaleBtn = ODD.UI.Components:CreateNativeButton(card1, "100%", 64, 22, "ODD_ScaleResetBtn")
    resetScaleBtn:SetPoint("LEFT", plusBtn, "RIGHT", 18, 0)

    local autoScaleBtn = ODD.UI.Components:CreateNativeButton(card1, "Auto-Ajustar", 104, 22, "ODD_AutoScaleBtn")
    autoScaleBtn:SetPoint("LEFT", resetScaleBtn, "RIGHT", 8, 0)

    local function UpdateScaleDisplay()
        local curScale = (ODD.Database and ODD.Database:GetSetting("uiScale")) or 1.0
        local pct = math.floor(curScale * 100 + 0.5)
        scaleValFs:SetText(string.format("|cFF00FFCC%d%%|r", pct))
    end

    minusBtn:SetScript("OnClick", function()
        local curScale = (ODD.Database and ODD.Database:GetSetting("uiScale")) or 1.0
        local newScale = math.max(0.65, curScale - 0.05)
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.ApplyScale then
            ODD.UI.Dashboard:ApplyScale(newScale)
        elseif ODD.Database then
            ODD.Database:SetSetting("uiScale", newScale)
        end
        UpdateScaleDisplay()
    end)

    plusBtn:SetScript("OnClick", function()
        local curScale = (ODD.Database and ODD.Database:GetSetting("uiScale")) or 1.0
        local newScale = math.min(1.25, curScale + 0.05)
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.ApplyScale then
            ODD.UI.Dashboard:ApplyScale(newScale)
        elseif ODD.Database then
            ODD.Database:SetSetting("uiScale", newScale)
        end
        UpdateScaleDisplay()
    end)

    resetScaleBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.ApplyScale then
            ODD.UI.Dashboard:ApplyScale(1.0)
        elseif ODD.Database then
            ODD.Database:SetSetting("uiScale", 1.0)
        end
        UpdateScaleDisplay()
    end)

    autoScaleBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.ApplyScale then
            local applied = ODD.UI.Dashboard:ApplyScale(0)
            UpdateScaleDisplay()
            ODD:Log("Escala auto-ajustada según pantalla: %d%%", math.floor(applied * 100))
        end
    end)

    -- ========================================================
    -- BLOQUE 2: PRIVACIDAD, RED P2P Y ALERTAS EN 2 COLUMNAS (752x168)
    -- ========================================================
    local card2 = ODD.UI.Components:CreateSectionBox(frame, 752, 168, false, 0.92)
    card2:SetPoint("TOPLEFT", card1, "BOTTOMLEFT", 0, -10)

    local c2Title = card2:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c2Title:SetPoint("TOPLEFT", card2, "TOPLEFT", 14, -10)
    c2Title:SetText("Privacidad, Red P2P y Alertas")

    checkboxes = {}
    local function CreateCheck(label, settingKey, xOff, yOff)
        local btn = CreateFrame("CheckButton", nil, card2)
        btn:SetSize(20, 20)
        btn:SetPoint("TOPLEFT", card2, "TOPLEFT", xOff, yOff)
        ODD.UI.Components:ApplyRoundedSurface(btn, 6, {
            corner = 5,
            bgColor = { 0.065, 0.060, 0.080, 0.96 },
            borderColor = { 0.36, 0.34, 0.44, 0.72 },
        })
        btn:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
        local chkTex = btn:GetCheckedTexture()
        if chkTex then
            chkTex:ClearAllPoints()
            chkTex:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 2)
            chkTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
        end

        local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", btn, "RIGHT", 8, 0)
        text:SetWidth(318)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(label)

        btn.settingKey = settingKey
        btn:SetScript("OnClick", function(self)
            ODD.Database:SetSetting(settingKey, self:GetChecked() == true)
        end)

        table.insert(checkboxes, btn)
        return btn
    end

    -- Columna Izquierda
    CreateCheck("Compartir presencia y versión de ODD",             "sharePresence",          16,  -38)
    CreateCheck("Compartir perfil de hermandad (nivel y título)",   "shareProfile",           16,  -68)
    CreateCheck("Compartir estadísticas de combate declaradas",     "shareStats",             16,  -98)
    CreateCheck("Silenciar anuncios de hermandad (no enviar /g)",   "muteGuildAnnouncements", 16,  -128)

    -- Columna Derecha
    CreateCheck("Silenciar efectos de sonido (bajas y logros)",     "muteSounds",             386, -38)
    CreateCheck("Radar de Proximidad (gnomos y némesis)",           "enableGnomeRadar",       386, -68)
    CreateCheck("Silenciar avisos técnicos de error en chat",       "muteErrors",             386, -98)
    CreateCheck("Silenciar avisos en chat del Soundboard",          "muteSoundboardChat",     386, -128)

    -- ========================================================
    -- BLOQUE 3: HUD FLOTANTE EN PANTALLA (752x76)
    -- ========================================================
    local card3 = ODD.UI.Components:CreateSectionBox(frame, 752, 76, false, 0.92)
    card3:SetPoint("TOPLEFT", card2, "BOTTOMLEFT", 0, -10)

    local c3Title = card3:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c3Title:SetPoint("TOPLEFT", card3, "TOPLEFT", 14, -10)
    c3Title:SetText("HUD Flotante en Pantalla")

    local hudToggleBtn = ODD.UI.Components:CreateNativeButton(card3, "HUD: DESACTIVADO", 172, 26, "ODD_HUDToggleSettingsBtn", { skipThemeTint = true })
    hudToggleBtn:SetPoint("TOPLEFT", card3, "TOPLEFT", 14, -38)

    local function UpdateHUDButtonDisplay()
        local isEnabled = ODD.Database:GetSetting("showHUD") == true
        if isEnabled then
            ODD.UI.Components:TintNativeButton(hudToggleBtn, { 0.10, 0.42, 0.14, 0.96 }, { 0.24, 0.84, 0.30, 0.95 }, { 0.20, 1.0, 0.30 })
            hudToggleBtn:SetText("|cFFFFFFFFHUD: ACTIVADO|r")
        else
            ODD.UI.Components:TintNativeButton(hudToggleBtn, { 0.44, 0.11, 0.11, 0.96 }, { 0.82, 0.26, 0.24, 0.92 }, { 1.0, 0.35, 0.28 })
            hudToggleBtn:SetText("|cFFFFFFFFHUD: DESACTIVADO|r")
        end
    end

    hudToggleBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.HUD then
            ODD.UI.HUD:Toggle()
            UpdateHUDButtonDisplay()
        end
    end)

    local hudDesc = card3:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hudDesc:SetPoint("LEFT", hudToggleBtn, "RIGHT", 16, 0)
    hudDesc:SetText("Tarjeta compacta arrastrable con las bajas de hoy, semana, tuyas y hermandad.")

    local function RefreshSettings()
        UpdateThemeDisplay()
        UpdateScaleDisplay()
        for _, btn in ipairs(checkboxes) do
            btn:SetChecked(ODD.Database:GetSetting(btn.settingKey) == true)
        end
        UpdateHUDButtonDisplay()
    end

    frame.Refresh = RefreshSettings
    frame:SetScript("OnShow", RefreshSettings)
    RefreshSettings()

    return frame
end
