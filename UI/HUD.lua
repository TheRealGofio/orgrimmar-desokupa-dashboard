local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local HUD = {}
ODD.UI = ODD.UI or {}
ODD.UI.HUD = HUD

local hudFrame = nil

function HUD:UpdateTheme()
    if not hudFrame or not hudFrame.SetBackdropBorderColor then return end
    local palette = ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local border = (palette and palette.btnBorder) or { 0.80, 0.60, 0.22, 0.95 }
    hudFrame:SetBackdropBorderColor(border[1], border[2], border[3], 0.92)
end

function HUD:Create()
    if hudFrame then return hudFrame end

    -- Tarjeta flotante compacta redondeada a juego con el rediseño obsidiana
    hudFrame = CreateFrame("Frame", "ODD_HUDFrame", UIParent)
    hudFrame:SetSize(454, 34)
    hudFrame:SetFrameStrata("MEDIUM")
    hudFrame:SetClampedToScreen(true)
    hudFrame:SetMovable(true)
    hudFrame:EnableMouse(true)
    hudFrame:RegisterForDrag("LeftButton")
    hudFrame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 64)

    ODD.UI.Components:ApplyRoundedSurface(hudFrame, 8, {
        withGloss = true,
        glossAlpha = 0.45,
        bgColor = { 0.082, 0.075, 0.098, 0.95 },
        borderColor = { 0.65, 0.50, 0.24, 0.70 },
    })

    hudFrame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    hudFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        local globalDB = ODD.Database:GetGlobal()
        if globalDB then
            globalDB.settings = globalDB.settings or {}
            globalDB.settings.hudPos = { point = point, relPoint = relPoint, x = x, y = y }
            _G["ODDDB"] = globalDB
        end
    end)

    local closeBtn = CreateFrame("Button", nil, hudFrame)
    closeBtn:SetSize(16, 16)
    closeBtn:SetPoint("RIGHT", hudFrame, "RIGHT", -6, 0)
    local closeFs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    closeFs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeFs:SetText("x")
    closeBtn:SetScript("OnEnter", function() closeFs:SetText("|cFFFF4444x|r") end)
    closeBtn:SetScript("OnLeave", function() closeFs:SetText("x") end)
    closeBtn:SetScript("OnClick", function()
        HUD:SetShown(false)
    end)

    local summaryFs = hudFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summaryFs:SetPoint("LEFT", hudFrame, "LEFT", 12, 0)
    summaryFs:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
    summaryFs:SetJustifyH("CENTER")
    summaryFs:SetText("Hoy: |cFF00FF660|r  |  Semana: |cFFFF80000|r  |  Tuyos: |cFFFFD1000|r  |  Guild: |cFF00FFCC0|r  |  Racha: |cFFFF44440|r")
    hudFrame.summaryFs = summaryFs

    hudFrame:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" then
            if ODD.UI and ODD.UI.Toggle then
                ODD.UI:Toggle()
            end
        end
    end)

    hudFrame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("ODD - HUD Rápido", 1, 0.82, 0)
        GameTooltip:AddLine("Arrastra con Clic Izquierdo para mover.", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Clic Derecho para abrir/cerrar el Dashboard.", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    hudFrame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.settings and globalDB.settings.hudPos then
        local p = globalDB.settings.hudPos
        hudFrame:ClearAllPoints()
        hudFrame:SetPoint(p.point or "BOTTOMRIGHT", UIParent, p.relPoint or "BOTTOMRIGHT", p.x or -24, p.y or 24)
    end

    HUD:UpdateTheme()
    hudFrame:Hide()
    return hudFrame
end

function HUD:Refresh()
    if not hudFrame or not hudFrame:IsShown() then return end

    local stats = (ODD.UI and ODD.UI.HQTab and ODD.UI.HQTab.CalculateStats and ODD.UI.HQTab:CalculateStats()) or {
        todayCount = 0,
        weekCount = 0,
        personalTotal = 0,
        guildTotal = 0,
    }

    if hudFrame.summaryFs then
        local curStreak = (ODD.PvP and ODD.PvP.Killstreaks and ODD.PvP.Killstreaks.GetCurrentStreak and ODD.PvP.Killstreaks:GetCurrentStreak()) or 0
        hudFrame.summaryFs:SetText(string.format(
            "Hoy: |cFF00FF66%d|r  |  Semana: |cFFFF8000%d|r  |  Tuyos: |cFFFFD100%d|r  |  Guild: |cFF00FFCC%d|r  |  Racha: |cFFFF4444%d|r",
            stats.todayCount or 0, stats.weekCount or 0, stats.personalTotal or 0, stats.guildTotal or 0, curStreak
        ))
    end
end

function HUD:SetShown(show)
    local f = self:Create()
    if show then
        f:Show()
        self:UpdateTheme()
        self:Refresh()
        ODD.Database:SetSetting("showHUD", true)
    else
        f:Hide()
        ODD.Database:SetSetting("showHUD", false)
    end
    if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.RefreshShellHUDButton then
        ODD.UI.Dashboard:RefreshShellHUDButton()
    end
end

function HUD:Toggle()
    local f = self:Create()
    self:SetShown(not f:IsShown())
end
