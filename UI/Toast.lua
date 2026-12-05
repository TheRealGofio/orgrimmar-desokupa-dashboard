local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Toast = {}
ODD.UI.Toast = Toast

local toastFrame = nil
local hideTimer = nil

function Toast:Show(title, subtitle, iconTexture, headerText)
    if not toastFrame then
        toastFrame = CreateFrame("Button", "ODD_AchievementToastFrame", UIParent)
        toastFrame:SetSize(348, 68)
        toastFrame:SetPoint("TOP", UIParent, "TOP", 0, -140)
        toastFrame:SetFrameStrata("DIALOG")
        toastFrame:SetMovable(true)
        toastFrame:EnableMouse(true)
        toastFrame:RegisterForDrag("LeftButton")
        toastFrame:SetScript("OnDragStart", toastFrame.StartMoving)
        toastFrame:SetScript("OnDragStop", toastFrame.StopMovingOrSizing)

        -- Marco oscuro obsidiana redondeado (8px) con borde dorado aplicado directamente al frame
        ODD.UI.Components:ApplyRoundedSurface(toastFrame, 8, {
            bgColor = { 0.082, 0.075, 0.098, 0.97 },
            borderColor = { 0.88, 0.72, 0.24, 0.90 },
        })
        toastFrame.bg = toastFrame

        -- Icono del logro en caja redondeada
        local iconBox = CreateFrame("Frame", nil, toastFrame)
        iconBox:SetSize(44, 44)
        iconBox:SetPoint("LEFT", toastFrame, "LEFT", 12, 0)
        ODD.UI.Components:ApplyRoundedSurface(iconBox, 6, {
            corner = 6,
            bgColor = { 0.05, 0.05, 0.07, 1.0 },
            borderColor = { 0.78, 0.62, 0.20, 0.90 },
        })

        local icon = iconBox:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", iconBox, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", iconBox, "BOTTOMRIGHT", -2, 2)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        toastFrame.icon = icon

        -- Cabecera
        local header = toastFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        header:SetPoint("TOPLEFT", iconBox, "TOPRIGHT", 10, 0)
        header:SetPoint("RIGHT", toastFrame, "RIGHT", -28, 0)
        header:SetJustifyH("LEFT")
        header:SetText("|cFFFFD100¡LOGRO DESOKUPADO!|r")
        toastFrame.header = header

        -- Título del logro
        local titleFs = toastFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        titleFs:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
        titleFs:SetPoint("RIGHT", toastFrame, "RIGHT", -16, 0)
        titleFs:SetJustifyH("LEFT")
        titleFs:SetWordWrap(false)
        toastFrame.titleFs = titleFs

        -- Subtítulo / Descripción
        local subFs = toastFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        subFs:SetPoint("TOPLEFT", titleFs, "BOTTOMLEFT", 0, -2)
        subFs:SetPoint("RIGHT", toastFrame, "RIGHT", -12, 0)
        subFs:SetJustifyH("LEFT")
        subFs:SetWordWrap(true)
        toastFrame.subFs = subFs

        -- Botón de cierre minimalista (x)
        local closeBtn = CreateFrame("Button", nil, toastFrame)
        closeBtn:SetSize(18, 18)
        closeBtn:SetPoint("TOPRIGHT", toastFrame, "TOPRIGHT", -6, -6)
        local closeFs = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        closeFs:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
        closeFs:SetText("|cFFA29EACx|r")
        closeBtn:SetScript("OnEnter", function() closeFs:SetText("|cFFFF4D4Dx|r") end)
        closeBtn:SetScript("OnLeave", function() closeFs:SetText("|cFFA29EACx|r") end)
        closeBtn:SetScript("OnClick", function()
            toastFrame:Hide()
        end)

        -- Clic directo en el toast también lo cierra
        toastFrame:SetScript("OnClick", function(self)
            self:Hide()
        end)
    end

    toastFrame.header:SetText(headerText or "|cFFFFD100¡LOGRO DESOKUPADO!|r")
    toastFrame.icon:SetTexture(iconTexture or "Interface\\Icons\\INV_Misc_QuestionMark")
    toastFrame.titleFs:SetText(title or "Logro Obtenido")
    toastFrame.subFs:SetText(subtitle or "")

    -- Sonido personalizado de logro (con fallback a sonido nativo)
    if ODD.Audio and ODD.Audio.PlayAchievementSound then
        ODD.Audio:PlayAchievementSound()
    elseif type(PlaySound) == "function" then
        pcall(PlaySound, SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST or 888)
    end

    toastFrame:Show()

    -- Auto-ocultar tras 7 segundos si el usuario no lo quita antes
    if hideTimer then hideTimer:Cancel() end
    hideTimer = C_Timer.NewTimer(7, function()
        if toastFrame and toastFrame:IsShown() then
            toastFrame:Hide()
        end
    end)
end
