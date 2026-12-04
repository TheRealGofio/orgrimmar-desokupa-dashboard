local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Radar = {}
ODD.Gnomes = ODD.Gnomes or {}
ODD.Gnomes.Radar = Radar

local alertButton = nil
local hideTimer = nil
local recentAlerts = {} -- [guid] = timestamp
local ALERT_COOLDOWN = 30 -- Segundos antes de volver a alertar del mismo gnomo

-- Colores de clase estándar de WoW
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

-- Nombres en español de clases estándar
local CLASS_LOCALIZED = {
    ["WARRIOR"]     = "Guerrero",
    ["PALADIN"]     = "Paladín",
    ["HUNTER"]      = "Cazador",
    ["ROGUE"]       = "Pícaro",
    ["PRIEST"]      = "Sacerdote",
    ["DEATHKNIGHT"] = "Caballero de la Muerte",
    ["SHAMAN"]      = "Chamán",
    ["MAGE"]        = "Mago",
    ["WARLOCK"]     = "Brujo",
    ["MONK"]        = "Monje",
    ["DRUID"]       = "Druida",
    ["DEMONHUNTER"] = "Cazador de Demonios",
    ["EVOKER"]      = "Evocador",
}

-- Obtiene el color de dificultad (Gris, Verde, Amarillo, Naranja, Rojo) según el nivel del enemigo
local function GetDifficultyColorHex(enemyLevel)
    local num = tonumber(enemyLevel)
    if not num or num <= 0 then
        -- Calavera / nivel desconocido o boss: Rojo
        return "FFFF2020", 1.0, 0.15, 0.15
    end

    -- 1. Intentar API nativa GetCreatureDifficultyColor o GetQuestDifficultyColor
    local colorTable = nil
    if type(GetCreatureDifficultyColor) == "function" then
        local ok, c = pcall(GetCreatureDifficultyColor, num)
        if ok and type(c) == "table" and c.r then
            colorTable = c
        end
    end
    if not colorTable and type(GetQuestDifficultyColor) == "function" then
        local ok, c = pcall(GetQuestDifficultyColor, num)
        if ok and type(c) == "table" and c.r then
            colorTable = c
        end
    end

    if colorTable then
        local r = math.min(255, math.max(0, math.floor((colorTable.r or 1) * 255 + 0.5)))
        local g = math.min(255, math.max(0, math.floor((colorTable.g or 1) * 255 + 0.5)))
        local b = math.min(255, math.max(0, math.floor((colorTable.b or 1) * 255 + 0.5)))
        local hex = string.format("FF%02X%02X%02X", r, g, b)
        return hex, colorTable.r or 1, colorTable.g or 1, colorTable.b or 1
    end

    -- 2. Fallback según fórmula de dificultad estándar de WoW (diferencia de nivel)
    local playerLevel = UnitLevel("player") or 60
    local diff = num - playerLevel

    if diff >= 5 then
        -- Rojo (Muy difícil / Peligro)
        return "FFFF2020", 1.0, 0.13, 0.13
    elseif diff >= 3 then
        -- Naranja (Difícil)
        return "FFFF7F00", 1.0, 0.50, 0.0
    elseif diff >= -2 then
        -- Amarillo (Nivel parejo)
        return "FFFFFF00", 1.0, 1.0, 0.0
    elseif diff >= -7 then
        -- Verde (Fácil)
        return "FF40C040", 0.25, 0.75, 0.25
    else
        -- Gris (Trivial)
        return "FF808080", 0.5, 0.5, 0.5
    end
end

-- Crea o reutiliza el botón interactivo de alerta estilo RareScanner con modelo 3D
local function GetAlertButton()
    if alertButton then return alertButton end

    -- SecureActionButtonTemplate permite targetear al hacer clic izquierdo sin provocar taint
    alertButton = CreateFrame("Button", "ODD_GnomeRadarAlertButton", UIParent, "SecureActionButtonTemplate, BackdropTemplate")
    alertButton:SetSize(404, 74)
    alertButton:SetPoint("TOP", UIParent, "TOP", 0, -140)
    alertButton:SetFrameStrata("HIGH")
    alertButton:SetClampedToScreen(true)
    alertButton:SetMovable(true)
    alertButton:EnableMouse(true)
    alertButton:RegisterForClicks("AnyUp", "AnyDown")
    alertButton:RegisterForDrag("RightButton")

    -- Restaurar posición guardada si existe en DB
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.settings and globalDB.settings.radarPos then
        local p = globalDB.settings.radarPos
        alertButton:ClearAllPoints()
        alertButton:SetPoint(p.point or "TOP", UIParent, p.relPoint or "TOP", p.x or 0, p.y or -140)
    end

    alertButton:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then
            self:StartMoving()
        end
    end)
    alertButton:SetScript("OnDragStop", function(self)
        if not InCombatLockdown() then
            self:StopMovingOrSizing()
            local point, _, relPoint, x, y = self:GetPoint()
            local gDB = ODD.Database:GetGlobal()
            if gDB then
                gDB.settings = gDB.settings or {}
                gDB.settings.radarPos = { point = point, relPoint = relPoint, x = x, y = y }
                _G["ODDDB"] = gDB
            end
        end
    end)

    -- Diseño limpio obsidiana con borde de 1px y barra lateral de acento
    alertButton:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    alertButton:SetBackdropColor(0.09, 0.05, 0.06, 0.95)
    alertButton:SetBackdropBorderColor(0.88, 0.24, 0.16, 0.95)

    local accentStrip = alertButton:CreateTexture(nil, "ARTWORK")
    accentStrip:SetPoint("TOPLEFT", alertButton, "TOPLEFT", 1, -1)
    accentStrip:SetPoint("BOTTOMLEFT", alertButton, "BOTTOMLEFT", 1, 1)
    accentStrip:SetWidth(3)
    accentStrip:SetColorTexture(0.95, 0.22, 0.15, 1)
    alertButton.accentStrip = accentStrip

    -- Marco modelo 3D del Gnomo / Némesis (PlayerModel)
    local modelView = CreateFrame("PlayerModel", "ODD_RadarPlayerModel", alertButton)
    modelView:SetSize(60, 60)
    modelView:SetPoint("LEFT", alertButton, "LEFT", 10, 0)
    modelView:EnableMouse(false)
    alertButton.ModelView = modelView

    -- Icono fallback cuando un Némesis no-gnomo se prueba sin unitToken activo
    local fallbackIcon = alertButton:CreateTexture(nil, "ARTWORK")
    fallbackIcon:SetSize(48, 48)
    fallbackIcon:SetPoint("CENTER", modelView, "CENTER", 0, 0)
    fallbackIcon:SetTexture("Interface\\Icons\\INV_BannerPVP_01")
    fallbackIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    fallbackIcon:Hide()
    alertButton.FallbackIcon = fallbackIcon

    -- Cabecera
    local title = alertButton:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    title:SetPoint("TOPLEFT", modelView, "TOPRIGHT", 10, -6)
    title:SetPoint("RIGHT", alertButton, "RIGHT", -28, 0)
    title:SetJustifyH("LEFT")
    title:SetText("|cFFFF4444¡ALERTA RADAR: GNOMO DETECTADO!|r")
    alertButton.title = title

    -- Nombre y clase
    local nameFs = alertButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    nameFs:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    nameFs:SetPoint("RIGHT", alertButton, "RIGHT", -96, 0)
    nameFs:SetJustifyH("LEFT")
    nameFs:SetText("Gnomo")
    alertButton.nameFs = nameFs

    -- Subtexto
    local subFs = alertButton:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subFs:SetPoint("TOPLEFT", nameFs, "BOTTOMLEFT", 0, -4)
    subFs:SetPoint("RIGHT", alertButton, "RIGHT", -96, 0)
    subFs:SetJustifyH("LEFT")
    subFs:SetWordWrap(false)
    subFs:SetText("|cFF888888Clic para seleccionar objetivo|r")
    alertButton.subFs = subFs

    -- Pill visual "Seleccionar" (los clics pasan al SecureActionButton padre)
    local selPill = CreateFrame("Frame", nil, alertButton, "BackdropTemplate")
    selPill:SetSize(78, 22)
    selPill:SetPoint("BOTTOMRIGHT", alertButton, "BOTTOMRIGHT", -10, 10)
    selPill:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    selPill:SetBackdropColor(0.36, 0.10, 0.10, 0.95)
    selPill:SetBackdropBorderColor(0.85, 0.35, 0.25, 0.95)
    local selFs = selPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    selFs:SetPoint("CENTER", selPill, "CENTER", 0, 0)
    selFs:SetText("Seleccionar")

    -- Botón de cerrar (X)
    local closeBtn = CreateFrame("Button", nil, alertButton, "BackdropTemplate")
    closeBtn:SetSize(18, 18)
    closeBtn:SetPoint("TOPRIGHT", alertButton, "TOPRIGHT", -6, -6)
    closeBtn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    closeBtn:SetBackdropColor(0.24, 0.08, 0.08, 0.90)
    closeBtn:SetBackdropBorderColor(0.65, 0.22, 0.22, 0.85)
    local closeFs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeFs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeFs:SetText("x")
    closeBtn:SetScript("OnClick", function()
        alertButton:Hide()
    end)

    -- Configuración segura inicial para targetear al hacer clic izquierdo
    alertButton:SetAttribute("type", "macro")
    alertButton:SetAttribute("type1", "macro")

    -- Tooltip al pasar el ratón si es Némesis con motivo o detalles
    alertButton:SetScript("OnEnter", function(self)
        if self.nemInfo then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(self.nemInfo.isGuild and "Némesis de Hermandad" or "Tu Némesis Personal", 1, 0.2, 0.2)
            local gRec = self.nemInfo.guild
            local pRec = self.nemInfo.personal
            if gRec then
                GameTooltip:AddLine(string.format("Reportado por: %s", gRec.reportedBy or "Compañero"), 1, 0.82, 0)
                if gRec.note and gRec.note ~= "" then
                    GameTooltip:AddLine(string.format("Info: %s", gRec.note), 1, 1, 1, true)
                end
            elseif pRec and pRec.note and pRec.note ~= "" then
                GameTooltip:AddLine(string.format("Info: %s", pRec.note), 1, 1, 1, true)
            end
            GameTooltip:Show()
        end
    end)
    alertButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    alertButton:Hide()
    return alertButton
end

-- Dispara la alerta sonora y visual al detectar un gnomo enemigo o un Némesis
function Radar:TriggerAlert(guid, name, classFile, level, unitToken, isGnome, testOptions)
    if not ODD.Database or not ODD.Database:GetSetting("enableGnomeRadar") then
        return
    end
    if isGnome == nil then isGnome = true end

    local bypassCd = (type(testOptions) == "table" and testOptions.bypassCooldown == true)
    local now = time()
    if not bypassCd and guid and recentAlerts[guid] and (now - recentAlerts[guid]) < ALERT_COOLDOWN then
        return
    end

    if not bypassCd and guid then
        recentAlerts[guid] = now
    end

    local cleanName = name or (isGnome and "Gnomo desconocido" or "Enemigo")
    local nemInfo = nil
    if ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.GetRadarNemesisInfo then
        nemInfo = ODD.PvP.Tracker:GetRadarNemesisInfo(guid, cleanName)
    end
    if not nemInfo and type(testOptions) == "table" and testOptions.nemesisOverride then
        nemInfo = testOptions.nemesisOverride
    end

    -- 1. Sonido de radar:
    -- Némesis de hermandad (o némesis no-gnomo) usan sonido genérico; gnomos estándar mantienen voz de gnomo
    if nemInfo and (nemInfo.isGuild or not isGnome) then
        if ODD.Audio and ODD.Audio.PlayNemesisAlertSound then
            ODD.Audio:PlayNemesisAlertSound()
        end
    else
        local unitSex = nil
        if unitToken and UnitExists(unitToken) and type(UnitSex) == "function" then
            local okSex, sVal = pcall(UnitSex, unitToken)
            if okSex then unitSex = sVal end
        end
        if ODD.Audio and ODD.Audio.PlayRadarAlertSound then
            ODD.Audio:PlayRadarAlertSound(unitSex)
        end
    end

    -- 2. Alerta visual interactiva
    local btn = GetAlertButton()
    btn.nemInfo = nemInfo
    local colorHex = CLASS_COLORS[classFile] or "FFFFFFFF"
    local localizedClass = CLASS_LOCALIZED[classFile] or classFile or ""

    -- Cálculo del color de dificultad según el nivel (Gris, Verde, Amarillo, Naranja, Rojo)
    local diffHex, diffR, diffG, diffB = GetDifficultyColorHex(level)

    -- Cabecera, borde y barra lateral según tipo de amenaza
    if nemInfo and nemInfo.isGuild then
        btn.title:SetText("|cFFFF4444¡NÉMESIS DE HERMANDAD CERCA!|r")
        btn:SetBackdropBorderColor(0.95, 0.22, 0.16, 0.98)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(1.0, 0.22, 0.15, 1) end
    elseif nemInfo and nemInfo.isPersonal and not isGnome then
        btn.title:SetText("|cFFFF4444¡TU NÉMESIS CERCA!|r")
        btn:SetBackdropBorderColor(0.95, 0.22, 0.16, 0.98)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(1.0, 0.22, 0.15, 1) end
    else
        btn.title:SetText(string.format("|c%s¡ALERTA RADAR: GNOMO DETECTADO!|r", diffHex))
        btn:SetBackdropBorderColor(diffR, diffG, diffB, 0.95)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(diffR, diffG, diffB, 1) end
    end

    -- Nombre con el color oficial de clase de WoW
    btn.nameFs:SetText(string.format("|c%s%s|r", colorHex, cleanName))

    local lvlStr = (level and tostring(level) ~= "??") and string.format("Nivel %s", tostring(level)) or "Nivel ??"
    local levelColored = string.format("|c%s%s|r", diffHex, lvlStr)

    if nemInfo and nemInfo.isGuild then
        local rep = (nemInfo.guild and nemInfo.guild.reportedBy) or "Hermandad"
        btn.subFs:SetText(string.format("|cFFFF8000[Por: %s]|r %s %s", rep, levelColored, localizedClass))
    elseif nemInfo and nemInfo.isPersonal then
        btn.subFs:SetText(string.format("|cFFFF0000[¡TU NÉMESIS!]|r %s %s", levelColored, localizedClass))
    else
        btn.subFs:SetText(string.format("%s %s", levelColored, localizedClass))
    end

    -- Actualizar macro seguro para targetearlo con clic izquierdo
    if not InCombatLockdown() then
        local firstName = cleanName:match("^(%S+)") or cleanName
        local macroLines = {
            "/cleartarget",
            string.format("/targetexact %s", cleanName),
        }
        if firstName ~= cleanName then
            table.insert(macroLines, string.format("/targetexact %s", firstName))
        end
        table.insert(macroLines, string.format("/target %s", firstName))

        local macroText = table.concat(macroLines, "\n")
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("type1", "macro")
        btn:SetAttribute("macrotext", macroText)
        btn:SetAttribute("macrotext1", macroText)
    end

    -- Actualizar modelo 3D (PlayerModel) o icono fallback para Némesis sin unidad visible
    if btn.ModelView then
        btn.ModelView:ClearModel()
        local modelLoaded = false

        if unitToken and UnitExists(unitToken) and type(btn.ModelView.SetUnit) == "function" then
            local okUnit = pcall(btn.ModelView.SetUnit, btn.ModelView, unitToken)
            if okUnit then
                modelLoaded = true
            end
        end

        if modelLoaded then
            if btn.FallbackIcon then btn.FallbackIcon:Hide() end
            btn.ModelView:Show()
            btn.ModelView:SetPortraitZoom(0.6)
            btn.ModelView:SetRotation(0.2)
        elseif isGnome and type(btn.ModelView.SetCreature) == "function" then
            if btn.FallbackIcon then btn.FallbackIcon:Hide() end
            btn.ModelView:Show()
            pcall(btn.ModelView.SetCreature, btn.ModelView, 6593) -- Gnomo universal
            btn.ModelView:SetPortraitZoom(0.6)
            btn.ModelView:SetRotation(0.2)
        else
            btn.ModelView:Hide()
            if btn.FallbackIcon then
                btn.FallbackIcon:SetTexture("Interface\\Icons\\INV_BannerPVP_01")
                btn.FallbackIcon:Show()
            end
        end
    end

    btn:Show()

    -- Mensaje de log discreto
    if nemInfo and nemInfo.isGuild then
        local rep = (nemInfo.guild and nemInfo.guild.reportedBy) or "Hermandad"
        local gNote = (nemInfo.guild and nemInfo.guild.note) and (" — " .. nemInfo.guild.note) or ""
        ODD:Log("|cFFFF2020[RADAR NÉMESIS HERMANDAD]|r %s (%s %s) reportado por %s%s", cleanName, lvlStr, classFile or "", rep, gNote)
    elseif nemInfo and nemInfo.isPersonal and not isGnome then
        ODD:Log("|cFFFF2020[RADAR NÉMESIS]|r %s (%s %s) detectado cerca.", cleanName, lvlStr, classFile or "")
    else
        ODD:Log("|cFFFF2020[RADAR]|r Gnomo detectado: %s (%s %s)", cleanName, lvlStr, classFile or "")
    end

    -- Auto-ocultar tras 7 segundos si el jugador no interactúa
    if hideTimer then
        hideTimer:Cancel()
    end
    hideTimer = C_Timer.NewTimer(7.0, function()
        if btn and btn:IsShown() and not btn:IsMouseOver() then
            btn:Hide()
        end
    end)
end

function Radar:Reset()
    recentAlerts = {}
end
