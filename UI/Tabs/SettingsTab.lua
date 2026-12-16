local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]
local L = addonTable.L

local SettingsTab = {}
ODD.UI.SettingsTab = SettingsTab

local checkboxes = {}

function SettingsTab:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)

    ODD.UI.Components:CreateSectionHeader(frame, "Ajustes y Configuración", 0, 0)

    -- ========================================================
    -- BLOQUE 1: ESCALA DE INTERFAZ Y TEMÁTICA (752x62)
    -- ========================================================
    local card1 = ODD.UI.Components:CreateSectionBox(frame, 752, 62, false, 0.92)
    card1:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -24)

    local c1Title = card1:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c1Title:SetPoint("TOPLEFT", card1, "TOPLEFT", 14, -8)
    c1Title:SetText("Escala de Interfaz")

    local scaleLabel = card1:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleLabel:SetPoint("TOPLEFT", card1, "TOPLEFT", 14, -32)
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
        local newScale = math.min(2.00, curScale + 0.05)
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
            ODD.UI.Dashboard:ApplyScale(0)
            UpdateScaleDisplay()
        end
    end)

    -- ========================================================
    -- BLOQUE 2: PRIVACIDAD, RED P2P Y ALERTAS EN 2 COLUMNAS (752x136)
    -- ========================================================
    local card2 = ODD.UI.Components:CreateSectionBox(frame, 752, 112, false, 0.92)
    card2:SetPoint("TOPLEFT", card1, "BOTTOMLEFT", 0, -8)

    local c2Title = card2:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c2Title:SetPoint("TOPLEFT", card2, "TOPLEFT", 14, -8)
    c2Title:SetText("Alertas y Opciones Visuales")

    checkboxes = {}
    local function CreateCheckOn(targetCard, label, settingKey, xOff, yOff, textWidth, onToggle)
        local btn = CreateFrame("CheckButton", "ODD_SettingChk_" .. settingKey, targetCard)
        btn:SetSize(20, 20)
        btn:SetPoint("TOPLEFT", targetCard, "TOPLEFT", xOff, yOff)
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
        text:SetWidth(textWidth or 318)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(label)

        btn.settingKey = settingKey
        btn:SetScript("OnClick", function(self)
            local checked = (self:GetChecked() == true)
            ODD.Database:SetSetting(settingKey, checked)
            if onToggle then
                onToggle(checked)
            end
        end)

        table.insert(checkboxes, btn)
        return btn
    end

    local function CreateCheck(label, settingKey, xOff, yOff)
        return CreateCheckOn(card2, label, settingKey, xOff, yOff, 318)
    end

    -- Columna Izquierda
    CreateCheck("Radar de Proximidad (gnomos y némesis)",           "enableGnomeRadar",       16,  -32)
    CreateCheck("Silenciar anuncios de hermandad en chat",          "muteGuildAnnouncements", 16,  -56)
    CreateCheck("Silenciar efectos de sonido (bajas y logros)",     "muteSounds",             16,  -80)

    -- Columna Derecha
    CreateCheck("Silenciar avisos técnicos de error en chat",       "muteErrors",             386, -32)
    CreateCheck("Silenciar avisos en chat del Soundboard",          "muteSoundboardChat",     386, -56)
    CreateCheck("Silenciar alertas SOS de hermandad",               "muteSOSAlerts",          386, -80)

    -- ========================================================
    -- BLOQUE 3: HUD FLOTANTE E INSIGNIAS EN PANTALLA (752x62)
    -- ========================================================
    local card3 = ODD.UI.Components:CreateSectionBox(frame, 752, 62, false, 0.92)
    card3:SetPoint("TOPLEFT", card2, "BOTTOMLEFT", 0, -8)

    local c3Title = card3:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c3Title:SetPoint("TOPLEFT", card3, "TOPLEFT", 14, -8)
    c3Title:SetText("HUD Flotante y Títulos Visibles")

    local hudToggleBtn = ODD.UI.Components:CreateNativeButton(card3, "HUD: DESACTIVADO", 164, 24, "ODD_HUDToggleSettingsBtn", { skipThemeTint = true })
    hudToggleBtn:SetPoint("TOPLEFT", card3, "TOPLEFT", 14, -30)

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

    CreateCheckOn(card3, "Título ODD en Tooltip (ratón)", "showTooltipTitle", 198, -32, 224)
    CreateCheckOn(card3, "Título ODD en Objetivo (TargetFrame)", "showTargetTitle", 456, -32, 266, function()
        if ODD.UI and ODD.UI.UnitBadge and ODD.UI.UnitBadge.RefreshTargetBadge then
            ODD.UI.UnitBadge:RefreshTargetBadge()
        end
    end)

    -- ========================================================
    -- BLOQUE 4: PRUEBA DE SONIDOS DE RADAR Y BAJAS (752x86)
    -- ========================================================
    local card4 = ODD.UI.Components:CreateSectionBox(frame, 752, 110, false, 0.92)
    card4:SetPoint("TOPLEFT", card3, "BOTTOMLEFT", 0, -8)

    local c4Title = card4:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c4Title:SetPoint("TOPLEFT", card4, "TOPLEFT", 14, -8)
    c4Title:SetText("Prueba de Alertas y Sonidos")

    local function CreateTestSoundButton(globalName, label, width, xOff, onClick)
        local btn = ODD.UI.Components:CreateNativeButton(card4, label, width, 22, globalName)
        btn:SetPoint("TOPLEFT", card4, "TOPLEFT", xOff, -48)
        btn:SetScript("OnClick", onClick)
        return btn
    end

    local lblGnomeRadar = card4:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblGnomeRadar:SetPoint("TOPLEFT", card4, "TOPLEFT", 14, -30)
    lblGnomeRadar:SetText("Radar Gnomo (Ragebait):")
    CreateTestSoundButton("ODD_SoundTest_radarGnomeMale",   "Chico", 82, 14, function()
        if ODD.Audio and ODD.Audio.PlayRadarAlertSound then ODD.Audio:PlayRadarAlertSound(2, true) end
    end)
    CreateTestSoundButton("ODD_SoundTest_radarGnomeFemale", "Chica", 82, 102, function()
        if ODD.Audio and ODD.Audio.PlayRadarAlertSound then ODD.Audio:PlayRadarAlertSound(3, true) end
    end)

    local lblNemRadar = card4:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblNemRadar:SetPoint("TOPLEFT", card4, "TOPLEFT", 204, -30)
    lblNemRadar:SetText("Alerta Némesis:")
    CreateTestSoundButton("ODD_SoundTest_radarNemesis", "Probar Alarma", 148, 204, function()
        if ODD.Audio and ODD.Audio.PlayNemesisAlertSound then ODD.Audio:PlayNemesisAlertSound(true) end
    end)

    local lblQuestRadar = card4:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblQuestRadar:SetPoint("TOPLEFT", card4, "TOPLEFT", 378, -30)
    lblQuestRadar:SetText("Némesis con Misión:")
    CreateTestSoundButton("ODD_SoundTest_radarReward", "Probar Misión", 154, 378, function()
        if ODD.Audio and ODD.Audio.PlayRewardNemesisAlertSound then ODD.Audio:PlayRewardNemesisAlertSound(true) end
    end)

    local lblGnomeDeath = card4:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblGnomeDeath:SetPoint("TOPLEFT", card4, "TOPLEFT", 558, -30)
    lblGnomeDeath:SetText("Muerte de Gnomo:")
    CreateTestSoundButton("ODD_SoundTest_deathGnomeMale",   "Chico", 82, 558, function()
        if ODD.Audio and ODD.Audio.PlayGnomeDeathSound then ODD.Audio:PlayGnomeDeathSound(2, true) end
    end)
    CreateTestSoundButton("ODD_SoundTest_deathGnomeFemale", "Chica", 82, 646, function()
        if ODD.Audio and ODD.Audio.PlayGnomeDeathSound then ODD.Audio:PlayGnomeDeathSound(3, true) end
    end)

    local lblGnomeKilledYou = card4:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblGnomeKilledYou:SetPoint("TOPLEFT", card4, "TOPLEFT", 16, -78)
    lblGnomeKilledYou:SetText("Te mata un Gnomo:")
    local btnKYMale = ODD.UI.Components:CreateNativeButton(card4, "Chico", 70, 20, "ODD_SoundTest_killedYouMale")
    btnKYMale:SetPoint("LEFT", lblGnomeKilledYou, "RIGHT", 10, 0)
    btnKYMale:SetScript("OnClick", function()
        if ODD.Audio and ODD.Audio.PlayGnomeKilledYouSound then ODD.Audio:PlayGnomeKilledYouSound(2, true) end
    end)
    local btnKYFemale = ODD.UI.Components:CreateNativeButton(card4, "Chica", 70, 20, "ODD_SoundTest_killedYouFemale")
    btnKYFemale:SetPoint("LEFT", btnKYMale, "RIGHT", 6, 0)
    btnKYFemale:SetScript("OnClick", function()
        if ODD.Audio and ODD.Audio.PlayGnomeKilledYouSound then ODD.Audio:PlayGnomeKilledYouSound(3, true) end
    end)

    local function RefreshSettings()
        UpdateScaleDisplay()
        for _, btn in ipairs(checkboxes) do
            btn:SetChecked(ODD.Database:GetSetting(btn.settingKey) == true)
        end
        UpdateHUDButtonDisplay()
    end

    SettingsTab.Refresh = RefreshSettings
    frame.Refresh = RefreshSettings
    frame:SetScript("OnShow", RefreshSettings)
    RefreshSettings()

    return frame
end
