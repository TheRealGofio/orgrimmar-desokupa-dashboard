local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local UnitBadge = {}
ODD.UI.UnitBadge = UnitBadge

local targetBadgeFrame = nil
local initialized = false

local function IsSecret(val)
    return type(issecretvalue) == "function" and issecretvalue(val)
end

local function HexToRGB(hex)
    if type(hex) ~= "string" or #hex < 6 then
        return 0.90, 0.74, 0.30
    end
    local raw = (#hex == 8) and hex:sub(3, 8) or hex:sub(1, 6)
    local r = tonumber(raw:sub(1, 2), 16) or 230
    local g = tonumber(raw:sub(3, 4), 16) or 190
    local b = tonumber(raw:sub(5, 6), 16) or 75
    return r / 255, g / 255, b / 255
end

-- Resuelve el perfil/título ODD para una unidad aliada (sin tocar valores secretos)
function UnitBadge:GetUnitHonoraryInfo(unit)
    if not unit or IsSecret(unit) then return nil end
    if not ODD.Achievements or not ODD.Achievements.Rankings or not ODD.Achievements.Rankings.GetPlayerHonoraryInfo then
        return nil
    end

    local okEx, exists = pcall(UnitExists, unit)
    if not okEx or IsSecret(exists) or not exists then return nil end

    local okPl, isPlayer = pcall(UnitIsPlayer, unit)
    if not okPl or IsSecret(isPlayer) or not isPlayer then return nil end

    local okFr, isFriend = pcall(UnitIsFriend, "player", unit)
    if not okFr or IsSecret(isFriend) or not isFriend then return nil end

    local okNm, uName, uRealm = pcall(UnitFullName, unit)
    if not okNm or IsSecret(uName) or not uName or uName == "" then
        return nil
    end
    if IsSecret(uRealm) then uRealm = nil end

    local rankings = ODD.Achievements.Rankings
    local fullName = (uRealm and uRealm ~= "") and (uName .. "-" .. uRealm) or uName
    local info = rankings:GetPlayerHonoraryInfo(fullName)
    if info then
        return info
    end

    if uRealm and uRealm ~= "" then
        local okSrv, sameSrv = pcall(UnitIsSameServer, unit)
        if okSrv and not IsSecret(sameSrv) and sameSrv == false then
            return nil
        end
    end

    return rankings:GetPlayerHonoraryInfo(uName)
end

local function AnnotateUnitTooltip(tooltip)
    if not tooltip or tooltip ~= GameTooltip then return end
    if tooltip._oddTitleApplied then return end
    if ODD.Database and ODD.Database:GetSetting("showTooltipTitle") == false then
        return
    end

    local okUnit, _, unit = pcall(tooltip.GetUnit, tooltip)
    if not okUnit or not unit or IsSecret(unit) then return end

    local info = UnitBadge:GetUnitHonoraryInfo(unit)
    if not info or not info.title then return end

    tooltip._oddTitleApplied = true
    tooltip:AddLine(string.format("|cFFFF8000ODD:|r |c%s<%s>|r", info.colorHex or "FFFFFFFF", info.title))
    if (info.kills or 0) > 0 or (info.points or 0) > 0 or (info.nemAvenged or 0) > 0 then
        tooltip:AddLine(
            string.format(
                "Gnomos: |cFFFFD100%d|r  •  Logros: |cFF00FFCC%d|r  •  Némesis: |cFFFF6666%d|r",
                info.kills or 0,
                info.points or 0,
                info.nemAvenged or 0
            ),
            0.78, 0.78, 0.84
        )
    end
    if tooltip.Show then
        pcall(tooltip.Show, tooltip)
    end
end

local function EnsureTargetBadgeFrame()
    if targetBadgeFrame then return targetBadgeFrame end
    if not TargetFrame then return nil end

    local badge = CreateFrame("Frame", "ODD_TargetTitleBadge", TargetFrame)
    badge:SetSize(130, 20)
    badge:SetPoint("BOTTOMLEFT", TargetFrame, "TOPLEFT", 18, -5)
    badge:SetFrameStrata("MEDIUM")
    badge:SetFrameLevel(math.max(1, (TargetFrame:GetFrameLevel() or 1) + 4))
    badge:EnableMouse(false)

    ODD.UI.Components:ApplyRoundedSurface(badge, 6, {
        corner = 6,
        withGloss = true,
        glossAlpha = 0.55,
        bgColor = { 0.08, 0.07, 0.11, 0.94 },
        borderColor = { 0.78, 0.62, 0.24, 0.88 },
    })

    local fs = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", badge, "CENTER", 0, 0)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    badge.fs = fs

    badge:Hide()
    targetBadgeFrame = badge
    return badge
end

function UnitBadge:RefreshTargetBadge()
    local badge = EnsureTargetBadgeFrame()
    if not badge then return end

    if ODD.Database and ODD.Database:GetSetting("showTargetTitle") == false then
        badge:Hide()
        return
    end
    if not TargetFrame or not TargetFrame:IsShown() then
        badge:Hide()
        return
    end

    local targetUnit = TargetFrame.unit or "target"
    local info = self:GetUnitHonoraryInfo(targetUnit)
    if not info or not info.title then
        badge:Hide()
        return
    end

    local hex = info.colorHex or "FFFFD100"
    badge.fs:SetText(string.format("|cFFFF8000ODD|r |cFF6E6B7A•|r |c%s<%s>|r", hex, info.title))
    local textW = badge.fs:GetStringWidth() or 90
    badge:SetWidth(math.max(96, math.min(208, math.ceil(textW + 20))))

    local r, g, b = HexToRGB(hex)
    if badge.SetBackdropBorderColor then
        badge:SetBackdropBorderColor(r, g, b, 0.88)
    end
    badge:Show()
end

function UnitBadge:Initialize()
    if initialized then return end
    initialized = true

    -- 1. Tooltip al pasar el ratón (Forever usa TooltipDataProcessor; fallback a OnTooltipSetUnit)
    if GameTooltip then
        GameTooltip:HookScript("OnTooltipCleared", function(tip)
            tip._oddTitleApplied = false
        end)

        if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
                AnnotateUnitTooltip(tooltip)
            end)
        elseif GameTooltip:HasScript("OnTooltipSetUnit") then
            GameTooltip:HookScript("OnTooltipSetUnit", function(tooltip)
                AnnotateUnitTooltip(tooltip)
            end)
        end
    end

    -- 2. Insignia en el Marco de Objetivo (TargetFrame)
    EnsureTargetBadgeFrame()
    if TargetFrame then
        TargetFrame:HookScript("OnShow", function()
            UnitBadge:RefreshTargetBadge()
        end)
        TargetFrame:HookScript("OnHide", function()
            if targetBadgeFrame then
                targetBadgeFrame:Hide()
            end
        end)
    end

    if ODD.Events and ODD.Events.Register then
        ODD.Events:Register("PLAYER_TARGET_CHANGED", function()
            UnitBadge:RefreshTargetBadge()
        end)
    end

    self:RefreshTargetBadge()
end
