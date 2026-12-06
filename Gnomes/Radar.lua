local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Radar = {}
ODD.Gnomes = ODD.Gnomes or {}
ODD.Gnomes.Radar = Radar

local alertButton = nil
local combatAlertFrame = nil
local hideTimer = nil
local pendingHideAfterCombat = false
local combatRegenRegistered = false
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

local function RestoreSavedPosition(frame)
    local globalDB = ODD.Database and ODD.Database:GetGlobal()
    frame:ClearAllPoints()
    if globalDB and globalDB.settings and globalDB.settings.radarPos then
        local p = globalDB.settings.radarPos
        frame:SetPoint(p.point or "TOP", UIParent, p.relPoint or "TOP", p.x or 0, p.y or -140)
    else
        frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    end
end

local function EnsureCombatLeaveWatcher()
    if combatRegenRegistered or not ODD.Events or not ODD.Events.Register then return end
    combatRegenRegistered = true
    ODD.Events:Register("PLAYER_REGEN_ENABLED", function()
        if pendingHideAfterCombat and alertButton and alertButton:IsShown() and not alertButton:IsMouseOver() then
            pendingHideAfterCombat = false
            alertButton:Hide()
        end
    end)
end

local function ConfigureAlertLayout(frame, isSecure, modelGlobalName)
    frame:SetSize(428, 84)
    RestoreSavedPosition(frame)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("RightButton")

    frame:SetScript("OnDragStart", function(self)
        if not isSecure or not (InCombatLockdown and InCombatLockdown()) then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        if not isSecure or not (InCombatLockdown and InCombatLockdown()) then
            self:StopMovingOrSizing()
            local point, _, relPoint, x, y = self:GetPoint()
            local gDB = ODD.Database and ODD.Database:GetGlobal()
            if gDB then
                gDB.settings = gDB.settings or {}
                gDB.settings.radarPos = { point = point, relPoint = relPoint, x = x, y = y }
                _G["ODDDB"] = gDB
            end
        end
    end)

    -- Superficie visual separada para no contaminar el botón seguro con métodos/texturas no protegidos
    local surfaceFrame = frame
    if isSecure then
        surfaceFrame = CreateFrame("Frame", nil, frame)
        surfaceFrame:SetAllPoints(frame)
        surfaceFrame:SetFrameLevel(math.max(0, frame:GetFrameLevel()))
        surfaceFrame:EnableMouse(false)
    end
    frame.surfaceFrame = surfaceFrame

    -- Diseño limpio obsidiana redondeado (8px) y barra lateral de acento
    ODD.UI.Components:ApplyRoundedSurface(surfaceFrame, 8, {
        withGloss = true,
        glossAlpha = 0.45,
        bgColor = { 0.09, 0.06, 0.08, 0.96 },
        borderColor = { 0.85, 0.28, 0.20, 0.88 },
    })

    local accentStrip = surfaceFrame:CreateTexture(nil, "ARTWORK")
    accentStrip:SetPoint("TOPLEFT", surfaceFrame, "TOPLEFT", 2, -6)
    accentStrip:SetPoint("BOTTOMLEFT", surfaceFrame, "BOTTOMLEFT", 2, 6)
    accentStrip:SetWidth(3)
    accentStrip:SetColorTexture(0.95, 0.26, 0.18, 1)
    frame.accentStrip = accentStrip

    -- Marco modelo 3D del Gnomo / Némesis (PlayerModel)
    local modelView = CreateFrame("PlayerModel", modelGlobalName, surfaceFrame)
    modelView:SetSize(60, 60)
    modelView:SetPoint("LEFT", surfaceFrame, "LEFT", 10, 0)
    modelView:EnableMouse(false)
    frame.ModelView = modelView

    -- Icono fallback cuando un Némesis no-gnomo se prueba sin unitToken activo
    local fallbackIcon = surfaceFrame:CreateTexture(nil, "ARTWORK")
    fallbackIcon:SetSize(48, 48)
    fallbackIcon:SetPoint("CENTER", modelView, "CENTER", 0, 0)
    fallbackIcon:SetTexture("Interface\\Icons\\INV_BannerPVP_01")
    fallbackIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    fallbackIcon:Hide()
    frame.FallbackIcon = fallbackIcon

    -- Cabecera
    local title = surfaceFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    title:SetPoint("TOPLEFT", modelView, "TOPRIGHT", 10, -6)
    title:SetPoint("RIGHT", surfaceFrame, "RIGHT", -28, 0)
    title:SetJustifyH("LEFT")
    title:SetText("|cFFFF4444¡ALERTA RADAR: GNOMO DETECTADO!|r")
    frame.title = title

    -- Nombre y clase
    local nameFs = surfaceFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    nameFs:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    nameFs:SetPoint("RIGHT", surfaceFrame, "RIGHT", -108, 0)
    nameFs:SetJustifyH("LEFT")
    nameFs:SetText("Gnomo")
    frame.nameFs = nameFs

    -- Subtexto
    local subFs = surfaceFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subFs:SetPoint("TOPLEFT", nameFs, "BOTTOMLEFT", 0, -3)
    subFs:SetPoint("RIGHT", surfaceFrame, "RIGHT", -108, 0)
    subFs:SetJustifyH("LEFT")
    subFs:SetWordWrap(false)
    subFs:SetText("|cFF888888Clic para seleccionar objetivo|r")
    frame.subFs = subFs

    -- Nota personalizada añadida por el usuario o compañero (visible directamente en la alerta)
    local noteFs = surfaceFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    noteFs:SetPoint("TOPLEFT", subFs, "BOTTOMLEFT", 0, -4)
    noteFs:SetPoint("BOTTOMRIGHT", surfaceFrame, "BOTTOMRIGHT", -108, 6)
    noteFs:SetJustifyH("LEFT")
    noteFs:SetJustifyV("TOP")
    noteFs:SetWordWrap(true)
    if noteFs.SetMaxLines then
        noteFs:SetMaxLines(2)
    end
    noteFs:Hide()
    frame.noteFs = noteFs

    -- Pill visual inferior derecha
    local selPill = CreateFrame("Frame", nil, surfaceFrame)
    selPill:SetSize(92, 22)
    selPill:SetPoint("BOTTOMRIGHT", surfaceFrame, "BOTTOMRIGHT", -10, 10)
    ODD.UI.Components:ApplyRoundedSurface(selPill, 6, {
        corner = 6,
        withGloss = true,
        glossAlpha = 0.75,
        bgColor = { 0.34, 0.11, 0.11, 0.96 },
        borderColor = { 0.80, 0.36, 0.26, 0.90 },
    })
    local selFs = selPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    selFs:SetPoint("CENTER", selPill, "CENTER", 0, 0)
    selFs:SetShadowOffset(1, -1)
    selFs:SetShadowColor(0, 0, 0, 0.9)
    selFs:SetText(isSecure and "Seleccionar" or "En Combate")
    frame.selFs = selFs
    frame.selPill = selPill

    -- Badge dorado de recompensa si hay una Misión de Caza activa
    local rewardPill = CreateFrame("Frame", nil, surfaceFrame)
    rewardPill:SetSize(92, 18)
    rewardPill:SetPoint("BOTTOM", selPill, "TOP", 0, 4)
    ODD.UI.Components:ApplyRoundedSurface(rewardPill, 5, {
        corner = 5,
        withGloss = true,
        glossAlpha = 0.75,
        bgColor = { 0.36, 0.25, 0.04, 0.96 },
        borderColor = { 1.0, 0.80, 0.16, 0.96 },
    })
    local rewardFs = rewardPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rewardFs:SetPoint("CENTER", rewardPill, "CENTER", 0, 0)
    rewardFs:SetShadowOffset(1, -1)
    rewardFs:SetShadowColor(0, 0, 0, 0.9)
    rewardFs:SetText("")
    rewardPill:Hide()
    frame.rewardPill = rewardPill
    frame.rewardFs = rewardFs

    -- Botón de cerrar minimalista (x)
    -- Para el marco seguro, SecureHandlerClickTemplate va directo sobre UIParent anclado al marco limpio (sin taint)
    local closeTemplate = isSecure and "SecureHandlerClickTemplate" or nil
    local closeParent = frame
    local closeBtn = CreateFrame("Button", nil, closeParent, closeTemplate)
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)
    closeBtn:SetFrameLevel(frame:GetFrameLevel() + 10)
    closeBtn:SetHitRectInsets(-4, -4, -4, -4)
    closeBtn:RegisterForClicks("AnyUp")
    local closeFs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeFs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeFs:SetText("|cFFA29EACx|r")
    closeBtn:SetScript("OnEnter", function() closeFs:SetText("|cFFFF4D4Dx|r") end)
    closeBtn:SetScript("OnLeave", function() closeFs:SetText("|cFFA29EACx|r") end)

    if isSecure then
        if type(closeBtn.SetFrameRef) == "function" then
            closeBtn:SetFrameRef("radarFrame", frame)
        elseif type(SecureHandlerSetFrameRef) == "function" then
            SecureHandlerSetFrameRef(closeBtn, "radarFrame", frame)
        end
        closeBtn:SetAttribute("_onclick", [[
            local rf = self:GetFrameRef("radarFrame")
            if rf then
                rf:Hide()
            end
        ]])
        closeBtn:HookScript("OnClick", function()
            pendingHideAfterCombat = false
        end)
    else
        closeBtn:SetScript("OnClick", function()
            frame:Hide()
        end)
        frame:SetScript("OnClick", function(self, button)
            if button == "LeftButton" then
                self:Hide()
            end
        end)
    end

    frame:SetScript("OnEnter", function(self)
        if self.nemInfo then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(self.nemInfo.isGuild and "Némesis de Hermandad" or "Tu Némesis Personal", 1, 0.2, 0.2)
            local th = self.nemInfo.threat
            if th and th.level and th.level >= 2 then
                GameTooltip:AddLine(string.format("Nivel de amenaza: [%s]", th.label or "PELIGRO"), 1, 0.55, 0.15)
            end
            local aq = self.nemInfo.activeQuest
            if aq then
                GameTooltip:AddLine(string.format("Misión de Caza: %s (%d/%d)", tostring(aq.reward or "Premio"), aq.currentKills or 0, aq.targetKills or 1), 1, 0.85, 0.15, true)
                if aq.issuer and aq.issuer ~= "" then
                    GameTooltip:AddLine(string.format("Ofrecida por: %s", aq.issuer), 0.78, 0.78, 0.85)
                end
            end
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
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    frame:Hide()
end

-- Crea o reutiliza el botón interactivo seguro de alerta estilo RareScanner con modelo 3D (fuera de combate)
local function GetAlertButton()
    if alertButton then return alertButton end
    if InCombatLockdown and InCombatLockdown() then return nil end

    EnsureCombatLeaveWatcher()
    alertButton = CreateFrame("Button", "ODD_GnomeRadarAlertButton", UIParent, "SecureActionButtonTemplate")
    alertButton:RegisterForClicks("AnyUp", "AnyDown")
    ConfigureAlertLayout(alertButton, true, "ODD_RadarPlayerModel")

    -- Configuración segura inicial para targetear al hacer clic izquierdo
    alertButton:SetAttribute("type", "macro")
    alertButton:SetAttribute("type1", "macro")

    return alertButton
end

-- Tarjeta visual no protegida para cuando el radar salta ya estando en combate
local function GetCombatAlertFrame()
    if combatAlertFrame then return combatAlertFrame end
    combatAlertFrame = CreateFrame("Button", "ODD_GnomeRadarCombatAlertFrame", UIParent, "BackdropTemplate")
    combatAlertFrame:RegisterForClicks("LeftButtonUp")
    ConfigureAlertLayout(combatAlertFrame, false, nil)
    return combatAlertFrame
end

local function ApplyVisualAlertContent(btn, cleanName, classFile, level, unitToken, isGnome, nemInfo)
    btn.nemInfo = nemInfo
    local colorHex = CLASS_COLORS[classFile] or "FFFFFFFF"
    local localizedClass = CLASS_LOCALIZED[classFile] or classFile or ""
    local diffHex, diffR, diffG, diffB = GetDifficultyColorHex(level)

    local surface = btn.surfaceFrame or btn
    local aq = nemInfo and nemInfo.activeQuest
    local th = nemInfo and nemInfo.threat

    if aq then
        btn.title:SetText("|cFFFFD100¡NÉMESIS CON RECOMPENSA!|r")
        surface:SetBackdropBorderColor(1.0, 0.78, 0.14, 0.98)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(1.0, 0.80, 0.16, 1) end
    elseif th and th.level and th.level >= 2 then
        local prefix = (nemInfo and nemInfo.isGuild) and "¡NÉMESIS DE HERMANDAD!" or "¡TU NÉMESIS CERCA!"
        btn.title:SetText(string.format("|c%s[%s] %s|r", th.hex or "FFFF7A18", th.label or "PELIGRO", prefix))
        local br = th.border or { 0.95, 0.42, 0.10, 0.98 }
        local st = th.strip or { 1.0, 0.48, 0.12, 1 }
        surface:SetBackdropBorderColor(br[1], br[2], br[3], br[4] or 0.98)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(st[1], st[2], st[3], st[4] or 1) end
    elseif nemInfo and nemInfo.isGuild then
        btn.title:SetText("|cFFFF4444¡NÉMESIS DE HERMANDAD CERCA!|r")
        surface:SetBackdropBorderColor(0.95, 0.22, 0.16, 0.98)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(1.0, 0.22, 0.15, 1) end
    elseif nemInfo and nemInfo.isPersonal and not isGnome then
        btn.title:SetText("|cFFFF4444¡TU NÉMESIS CERCA!|r")
        surface:SetBackdropBorderColor(0.95, 0.22, 0.16, 0.98)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(1.0, 0.22, 0.15, 1) end
    else
        btn.title:SetText(string.format("|c%s¡ALERTA RADAR: GNOMO DETECTADO!|r", diffHex))
        surface:SetBackdropBorderColor(diffR, diffG, diffB, 0.95)
        if btn.accentStrip then btn.accentStrip:SetColorTexture(diffR, diffG, diffB, 1) end
    end

    if btn.rewardPill and btn.rewardFs then
        if aq then
            local prog = string.format("(%d/%d)", aq.currentKills or 0, aq.targetKills or 1)
            local maxRew = math.max(4, 14 - #prog)
            local rew = tostring(aq.reward or "Premio"):gsub("[%c|\r\n]", " "):match("^%s*(.-)%s*$") or "Premio"
            if #rew > maxRew then
                rew = rew:sub(1, math.max(1, maxRew - 2)) .. ".."
            end
            btn.rewardFs:SetText(string.format("|cFFFFD100%s %s|r", rew, prog))
            btn.rewardPill:Show()
        else
            btn.rewardPill:Hide()
        end
    end

    btn.nameFs:SetText(string.format("|c%s%s|r", colorHex, cleanName))

    local lvlStr = (level and tostring(level) ~= "??") and string.format("Nivel %s", tostring(level)) or "Nivel ??"
    local levelColored = string.format("|c%s%s|r", diffHex, lvlStr)

    if nemInfo and nemInfo.isGuild then
        local rep = (nemInfo.guild and nemInfo.guild.reportedBy) or "Hermandad"
        btn.subFs:SetText(string.format("|cFFFF8000[Por: %s]|r %s %s", rep, levelColored, localizedClass))
    elseif nemInfo and nemInfo.isPersonal then
        local badge = (th and th.level and th.level >= 2) and string.format("|c%s[%s]|r ", th.hex or "FFFF7A18", th.label or "PELIGRO") or "|cFFFF0000[¡TU NÉMESIS!]|r "
        btn.subFs:SetText(string.format("%s%s %s", badge, levelColored, localizedClass))
    else
        btn.subFs:SetText(string.format("%s %s", levelColored, localizedClass))
    end

    if btn.noteFs then
        local pNote = nemInfo and nemInfo.personal and nemInfo.personal.note
        local gNote = nemInfo and nemInfo.guild and nemInfo.guild.note
        local rawNote = (type(pNote) == "string" and pNote ~= "") and pNote
            or ((type(gNote) == "string" and gNote ~= "") and gNote or nil)
        if rawNote then
            local cleanNote = rawNote:gsub("[%c|\r\n]", " "):gsub("%s+", " "):match("^%s*(.-)%s*$") or ""
            if #cleanNote > 68 then
                local cut = 68
                while cut > 0 do
                    local b = string.byte(cleanNote, cut)
                    if b < 128 or b >= 192 then
                        if b >= 192 then cut = cut - 1 end
                        break
                    end
                    cut = cut - 1
                end
                cleanNote = cleanNote:sub(1, math.max(0, cut)) .. "..."
            end
            if cleanNote ~= "" then
                btn.noteFs:SetText(string.format("|cFF00FFCCInfo:|r |cFFFFFFFF%s|r", cleanNote))
                btn.noteFs:Show()
            else
                btn.noteFs:SetText("")
                btn.noteFs:Hide()
            end
        else
            btn.noteFs:SetText("")
            btn.noteFs:Hide()
        end
    end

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

    return lvlStr
end

function Radar:Warmup()
    if not (InCombatLockdown and InCombatLockdown()) then
        GetAlertButton()
    end
end

function Radar:GetRecentAlertTime(guid)
    return guid and recentAlerts[guid] or nil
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
    -- Recompensa activa > cualquier Némesis (personal o de hermandad) > gnomos estándar por sexo (ragebait)
    if nemInfo and nemInfo.activeQuest and ODD.Audio and ODD.Audio.PlayRewardNemesisAlertSound then
        ODD.Audio:PlayRewardNemesisAlertSound()
    elseif nemInfo and ODD.Audio and ODD.Audio.PlayNemesisAlertSound then
        ODD.Audio:PlayNemesisAlertSound()
    else
        local unitSex = nil
        if unitToken and UnitExists(unitToken) and type(UnitSex) == "function" then
            local okSex, sVal = pcall(UnitSex, unitToken)
            if okSex then
                unitSex = (ODD.API and ODD.API.Forever and ODD.API.Forever.SanitizeNumber)
                    and ODD.API.Forever:SanitizeNumber(sVal) or tonumber(sVal)
            end
        end
        if (unitSex ~= 2 and unitSex ~= 3) and guid and type(GetPlayerInfoByGUID) == "function" then
            local safeG = (ODD.API and ODD.API.Forever and ODD.API.Forever.SanitizeGUID)
                and ODD.API.Forever:SanitizeGUID(guid) or guid
            if safeG then
                local okInfo, _, _, _, _, gSex = pcall(GetPlayerInfoByGUID, safeG)
                if okInfo then
                    local numSex = (ODD.API and ODD.API.Forever and ODD.API.Forever.SanitizeNumber)
                        and ODD.API.Forever:SanitizeNumber(gSex) or tonumber(gSex)
                    if numSex == 2 or numSex == 3 then
                        unitSex = numSex
                    end
                end
            end
        end
        if ODD.Audio and ODD.Audio.PlayRadarAlertSound then
            ODD.Audio:PlayRadarAlertSound(unitSex)
        end
    end

    -- 2. Alerta visual interactiva (segura fuera de combate; fallback visual no protegido si ya estás en combate)
    local inCombat = (InCombatLockdown and InCombatLockdown()) == true
    local lvlStr = (level and tostring(level) ~= "??") and string.format("Nivel %s", tostring(level)) or "Nivel ??"

    if inCombat then
        if alertButton and alertButton:IsShown() then
            pendingHideAfterCombat = false
            lvlStr = ApplyVisualAlertContent(alertButton, cleanName, classFile, level, unitToken, isGnome, nemInfo)
        else
            local cBtn = GetCombatAlertFrame()
            lvlStr = ApplyVisualAlertContent(cBtn, cleanName, classFile, level, unitToken, isGnome, nemInfo)
            RestoreSavedPosition(cBtn)
            cBtn:Show()
        end
    else
        if combatAlertFrame and combatAlertFrame:IsShown() then
            combatAlertFrame:Hide()
        end
        local btn = GetAlertButton()
        if btn then
            pendingHideAfterCombat = false
            lvlStr = ApplyVisualAlertContent(btn, cleanName, classFile, level, unitToken, isGnome, nemInfo)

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
            btn:Show()
        end
    end

    -- Mensaje de log discreto
    local rewardTag = (nemInfo and nemInfo.activeQuest)
        and string.format(" |cFFFFD100[RECOMPENSA: %s]|r", tostring(nemInfo.activeQuest.reward or "Premio"))
        or ""
    if nemInfo and nemInfo.isGuild then
        local rep = (nemInfo.guild and nemInfo.guild.reportedBy) or "Hermandad"
        local gNote = (nemInfo.guild and nemInfo.guild.note) and (" — " .. nemInfo.guild.note) or ""
        ODD:Log("|cFFFF2020[RADAR NÉMESIS HERMANDAD]|r %s (%s %s) reportado por %s%s%s", cleanName, lvlStr, classFile or "", rep, gNote, rewardTag)
    elseif nemInfo and nemInfo.isPersonal and not isGnome then
        ODD:Log("|cFFFF2020[RADAR NÉMESIS]|r %s (%s %s) detectado cerca.%s", cleanName, lvlStr, classFile or "", rewardTag)
    else
        ODD:Log("|cFFFF2020[RADAR]|r Gnomo detectado: %s (%s %s)%s", cleanName, lvlStr, classFile or "", rewardTag)
    end

    -- Auto-ocultar tras 7 segundos si el jugador no interactúa
    if hideTimer then
        hideTimer:Cancel()
    end
    hideTimer = C_Timer.NewTimer(7.0, function()
        if combatAlertFrame and combatAlertFrame:IsShown() and not combatAlertFrame:IsMouseOver() then
            combatAlertFrame:Hide()
        end
        if alertButton and alertButton:IsShown() and not alertButton:IsMouseOver() then
            if InCombatLockdown and InCombatLockdown() then
                pendingHideAfterCombat = true
            else
                pendingHideAfterCombat = false
                alertButton:Hide()
            end
        end
    end)
end

function Radar:Reset()
    recentAlerts = {}
end
