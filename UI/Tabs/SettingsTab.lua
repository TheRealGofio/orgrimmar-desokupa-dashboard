local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local SettingsTab = {}
ODD.UI.SettingsTab = SettingsTab

local checkboxes = {}

function SettingsTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, L["TAB_SETTINGS"] .. " - Configuracion y Perfil", -12)

    -- ========================================================
    -- BLOQUE 1: TEMA VISUAL Y ESCALA DEL DASHBOARD
    -- ========================================================
    local profileHeader = ODD.UI.Components:CreateSectionHeader(frame, "Personalización y Aspecto:", -38)

    -- Selector de Tema Visual del Marco (Menú desplegable / Dropdown)
    local themeLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    themeLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -66)
    themeLabel:SetText("Tema del Marco:")

    local themeOptions = {
        { key = "classic", name = "Orco Clásico",   color = "FFFFD100" },
        { key = "molten",  name = "Hierro y Magma",  color = "FFFF4000" },
        { key = "fel",     name = "Añublo Vil",      color = "FF00FF00" },
        { key = "frost",   name = "Hielo Rasganorte",color = "FF00CCFF" },
        { key = "troll",   name = "Vudú Trol",       color = "FFAA44FF" },
        { key = "druid",   name = "Espíritu Druida", color = "FFFF7D0A" },
        { key = "paladin", name = "Luz Sagrada",     color = "FFFFE040" },
    }

    local themeDropdown = CreateFrame("Frame", "ODD_ThemeDropdownMenu", frame, "UIDropDownMenuTemplate")
    themeDropdown:SetPoint("LEFT", themeLabel, "RIGHT", -6, -2)

    local function OnThemeSelected(self, arg1)
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.SetTheme then
            ODD.UI.Dashboard:SetTheme(arg1)
        else
            ODD.Database:SetSetting("theme", arg1)
        end
        UIDropDownMenu_SetSelectedValue(themeDropdown, arg1)
        for _, opt in ipairs(themeOptions) do
            if opt.key == arg1 then
                UIDropDownMenu_SetText(themeDropdown, string.format("|c%s%s|r", opt.color, opt.name))
                break
            end
        end
    end

    local function InitializeThemeDropdown(self, level)
        local curKey = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
        for _, opt in ipairs(themeOptions) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = string.format("|c%s%s|r", opt.color, opt.name)
            info.value = opt.key
            info.arg1 = opt.key
            info.func = OnThemeSelected
            info.checked = (opt.key == curKey)
            UIDropDownMenu_AddButton(info, level)
        end
    end

    UIDropDownMenu_Initialize(themeDropdown, InitializeThemeDropdown)
    UIDropDownMenu_SetWidth(themeDropdown, 160)

    local function UpdateThemeDisplay()
        local curKey = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
        UIDropDownMenu_SetSelectedValue(themeDropdown, curKey)
        local found = themeOptions[1]
        for _, opt in ipairs(themeOptions) do
            if opt.key == curKey then
                found = opt
                break
            end
        end
        UIDropDownMenu_SetText(themeDropdown, string.format("|c%s%s|r", found.color, found.name))
    end

    -- Selector de Zoom / Escala con Botones nativos [-] [+]
    local scaleLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -96)
    scaleLabel:SetText("Tamaño / Zoom:")

    -- Botón nativo de reducir [-]
    local minusBtn = ODD.UI.Components:CreateNativeButton(frame, "-", 28, 22, "ODD_ScaleMinusBtn")
    minusBtn:SetPoint("LEFT", scaleLabel, "RIGHT", 14, 0)
    minusBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

    -- Indicador numérico central
    local scaleValFs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    scaleValFs:SetPoint("LEFT", minusBtn, "RIGHT", 10, 0)
    scaleValFs:SetText("100%")

    -- Botón nativo de aumentar [+]
    local plusBtn = ODD.UI.Components:CreateNativeButton(frame, "+", 28, 22, "ODD_ScalePlusBtn")
    plusBtn:SetPoint("LEFT", scaleValFs, "RIGHT", 10, 0)
    plusBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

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

    -- Botón nativo de Reset 100%
    local resetScaleBtn = ODD.UI.Components:CreateNativeButton(frame, "100%", 68, 22, "ODD_ScaleResetBtn")
    resetScaleBtn:SetPoint("LEFT", plusBtn, "RIGHT", 12, 0)
    resetScaleBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

    resetScaleBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.ApplyScale then
            ODD.UI.Dashboard:ApplyScale(1.0)
        elseif ODD.Database then
            ODD.Database:SetSetting("uiScale", 1.0)
        end
        UpdateScaleDisplay()
    end)

    -- Botón nativo de auto-ajuste según resolución
    local autoScaleBtn = ODD.UI.Components:CreateNativeButton(frame, "Auto-Ajustar", 116, 22, "ODD_AutoScaleBtn")
    autoScaleBtn:SetPoint("LEFT", resetScaleBtn, "RIGHT", 8, 0)
    autoScaleBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

    autoScaleBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.ApplyScale then
            local applied = ODD.UI.Dashboard:ApplyScale(0) -- 0 fuerza el cálculo automático inteligente
            UpdateScaleDisplay()
            ODD:Log("Escala auto-ajustada según pantalla: %d%%", math.floor(applied * 100))
        end
    end)

    -- ========================================================
    -- BLOQUE 2: PRIVACIDAD Y SINCRONIZACION
    -- ========================================================
    local privHeader = ODD.UI.Components:CreateSectionHeader(frame, "Privacidad y Red P2P:", -126)

    checkboxes = {}
    local function CreateCheck(label, settingKey, yOffset)
        local btn = CreateFrame("CheckButton", nil, frame)
        btn:SetSize(22, 22)
        btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, yOffset)

        btn:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
        btn:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
        btn:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
        btn:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
        
        local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("LEFT", btn, "RIGHT", 6, 1)
        text:SetText(label)

        btn.settingKey = settingKey

        btn:SetScript("OnClick", function(self)
            ODD.Database:SetSetting(settingKey, self:GetChecked() == true)
            -- Si se modifica la visibilidad de testing tools, refrescar pestañas
            if settingKey == "showTestingTools" then
                if ODD.UI.GnomometerTab and ODD.UI.GnomometerTab.Refresh then ODD.UI.GnomometerTab:Refresh() end
                if ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then ODD.UI.PvPTab:Refresh() end
                if ODD.UI.HistoryTab and ODD.UI.HistoryTab.Refresh then ODD.UI.HistoryTab:Refresh() end
                if ODD.UI.HQTab and ODD.UI.HQTab.RefreshMedals then ODD.UI.HQTab:RefreshMedals() end
            end
        end)

        table.insert(checkboxes, btn)
        return btn
    end

    CreateCheck("Compartir presencia y versión de ODD", "sharePresence", -150)
    CreateCheck("Compartir perfil de hermandad (nivel, clase y título)", "shareProfile", -174)
    CreateCheck("Compartir estadísticas de combate declaradas", "shareStats", -198)
    CreateCheck("Silenciar anuncios de hermandad (NO enviar bajas por /g)", "muteGuildAnnouncements", -222)
    CreateCheck("Silenciar efectos de sonido (kill de gnomo y logros)", "muteSounds", -246)
    CreateCheck("Silenciar avisos de error técnicos en el chat", "muteErrors", -270)
    CreateCheck("Silenciar avisos en el chat al reproducir sonidos del Soundboard", "muteSoundboardChat", -294)
    CreateCheck("Activar Radar de Proximidad (alerta sonora al avistar gnomos y némesis)", "enableGnomeRadar", -318)

    -- ========================================================
    -- BLOQUE 3: HUD FLOTANTE EN PANTALLA (ESTILO GRS)
    -- ========================================================
    local hudHeader = ODD.UI.Components:CreateSectionHeader(frame, "HUD Flotante (Rastreador en Pantalla):", -346)

    local hudToggleBtn = ODD.UI.Components:CreateNativeButton(frame, "HUD: DESACTIVADO", 172, 24, "ODD_HUDToggleSettingsBtn", { skipThemeTint = true })
    hudToggleBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -370)
    hudToggleBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

    local function UpdateHUDButtonDisplay()
        local isEnabled = ODD.Database:GetSetting("showHUD") == true
        if isEnabled then
            ODD.UI.Components:TintNativeButton(hudToggleBtn, { 0.10, 0.42, 0.12, 0.95 }, { 0.22, 0.88, 0.28, 0.95 }, { 0.20, 1.0, 0.30 })
            hudToggleBtn:SetText("HUD: |cFF00FF00ACTIVADO|r")
        else
            ODD.UI.Components:TintNativeButton(hudToggleBtn, { 0.46, 0.10, 0.10, 0.95 }, { 0.88, 0.24, 0.24, 0.95 }, { 1.0, 0.35, 0.28 })
            hudToggleBtn:SetText("HUD: |cFFFF4444DESACTIVADO|r")
        end
    end

    hudToggleBtn:SetScript("OnClick", function()
        if ODD.UI and ODD.UI.HUD then
            ODD.UI.HUD:Toggle()
            UpdateHUDButtonDisplay()
        end
    end)

    local hudDesc = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hudDesc:SetPoint("LEFT", hudToggleBtn, "RIGHT", 14, 0)
    hudDesc:SetText("Muestra una tarjeta compacta y arrastrable con las bajas de hoy, semana y hermandad.")

    local function RefreshSettings()
        UpdateThemeDisplay()
        UpdateScaleDisplay()

        for _, btn in ipairs(checkboxes) do
            local currentVal = ODD.Database:GetSetting(btn.settingKey)
            btn:SetChecked(currentVal == true)
        end
        UpdateHUDButtonDisplay()
    end

    frame:SetScript("OnShow", RefreshSettings)
    RefreshSettings()

    return frame
end
