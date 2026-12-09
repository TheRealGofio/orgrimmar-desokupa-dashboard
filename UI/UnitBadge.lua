local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local UnitBadge = {}
ODD.UI.UnitBadge = UnitBadge

local targetBadgeFrame = nil
local targetDragonFrame = nil
local playerDragonFrame = nil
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

    local sameGuild = false
    if type(GetGuildInfo) == "function" then
        local okMyG, myGuild = pcall(GetGuildInfo, "player")
        local okUnG, unitGuild = pcall(GetGuildInfo, unit)
        if okMyG and okUnG and not IsSecret(myGuild) and not IsSecret(unitGuild) and myGuild and myGuild ~= "" and myGuild == unitGuild then
            sameGuild = true
        end
    end

    local rankings = ODD.Achievements.Rankings
    local forever = ODD.API and ODD.API.Forever
    local candidates = {}

    local fullForeverName = (forever and forever.GetFullName) and forever:GetFullName(unit) or nil
    if fullForeverName and not IsSecret(fullForeverName) and fullForeverName ~= "" and fullForeverName ~= "Desconocido" then
        table.insert(candidates, fullForeverName)
    end

    local okNm, uName, uRealm = pcall(UnitFullName, unit)
    if okNm and not IsSecret(uName) and uName and uName ~= "" then
        if IsSecret(uRealm) then uRealm = nil end
        if uRealm and uRealm ~= "" then
            table.insert(candidates, uName .. "-" .. uRealm)
        end
        table.insert(candidates, uName)
    end

    local okN2, rawN2 = pcall(UnitName, unit)
    if okN2 and not IsSecret(rawN2) and rawN2 and rawN2 ~= "" then
        table.insert(candidates, rawN2)
    end

    -- 1. Priorizar coincidencia con perfil ODD sincronizado (o jugador propio)
    for _, cand in ipairs(candidates) do
        local info = rankings:GetPlayerHonoraryInfo(cand, false)
        if info then
            return info
        end
    end

    -- 2. Si pertenece a nuestra hermandad (aunque aún no haya enviado HELLO), mostrar su rango de hermandad / Aspirante
    if sameGuild and candidates[1] then
        return rankings:GetPlayerHonoraryInfo(candidates[1], true)
    end
    for _, cand in ipairs(candidates) do
        local info = rankings:GetPlayerHonoraryInfo(cand, sameGuild)
        if info then
            return info
        end
    end

    return nil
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

local function EnsurePortraitDragonOverlay(parentFrame, containerFrame, portraitTex, globalName, isMirrored, sizePx)
    if not parentFrame then return nil end

    local overlay = CreateFrame("Frame", globalName, containerFrame or parentFrame)
    overlay:SetSize(sizePx, sizePx)
    if portraitTex then
        overlay:SetPoint("CENTER", portraitTex, "CENTER", 0, 0)
    elseif isMirrored then
        overlay:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", -16, 17)
    else
        overlay:SetPoint("TOPRIGHT", parentFrame, "TOPRIGHT", 13, 19)
    end
    overlay:SetFrameStrata(parentFrame:GetFrameStrata() or "LOW")
    local baseLevel = (containerFrame and containerFrame.GetFrameLevel and containerFrame:GetFrameLevel())
        or (parentFrame.GetFrameLevel and parentFrame:GetFrameLevel()) or 1
    overlay:SetFrameLevel(math.max(1, baseLevel))
    overlay:EnableMouse(false)

    local tex = overlay:CreateTexture(nil, "OVERLAY", nil, 2)
    tex:SetAllPoints(overlay)
    if isMirrored then
        tex:SetTexCoord(1, 0, 0, 1)
    else
        tex:SetTexCoord(0, 1, 0, 1)
    end
    overlay.tex = tex
    overlay:Hide()
    return overlay
end

local function EnsureTargetDragonOverlay()
    if targetDragonFrame then return targetDragonFrame end
    if not TargetFrame then return nil end
    local container = TargetFrame.TargetFrameContainer
    local portrait = container and container.Portrait
    targetDragonFrame = EnsurePortraitDragonOverlay(TargetFrame, container, portrait, "ODD_TargetPortraitDragon", false, 136)
    return targetDragonFrame
end

local function EnsurePlayerDragonOverlay()
    if playerDragonFrame then return playerDragonFrame end
    if not PlayerFrame then return nil end
    local container = PlayerFrame.PlayerFrameContainer
    local portrait = container and container.PlayerPortrait
    playerDragonFrame = EnsurePortraitDragonOverlay(PlayerFrame, container, portrait, "ODD_PlayerPortraitDragon", true, 140)
    return playerDragonFrame
end

local function ApplyDragonOverlay(overlay, parentFrame, info)
    if not overlay then return end
    if not parentFrame or not parentFrame:IsShown() or not info or not info.framePath then
        overlay:Hide()
        return
    end
    overlay.tex:SetTexture(info.framePath)
    overlay:Show()
end

function UnitBadge:RefreshPlayerBadge()
    local overlay = EnsurePlayerDragonOverlay()
    if not overlay then return end

    local info = self:GetUnitHonoraryInfo("player")
    ApplyDragonOverlay(overlay, PlayerFrame, info)
end

function UnitBadge:PreviewFrame(frameId)
    local overlay = EnsurePlayerDragonOverlay()
    if not overlay then return end
    local rankings = ODD.Achievements and ODD.Achievements.Rankings
    local def = rankings and rankings.GetFrameById and rankings:GetFrameById(frameId)
    if def and def.texture then
        ApplyDragonOverlay(overlay, PlayerFrame, { framePath = def.texture })
    end
end

function UnitBadge:RefreshTargetBadge()
    local badge = EnsureTargetBadgeFrame()
    local dragon = EnsureTargetDragonOverlay()

    if not TargetFrame or not TargetFrame:IsShown() then
        if badge then badge:Hide() end
        if dragon then dragon:Hide() end
        return
    end

    local targetUnit = TargetFrame.unit or "target"
    local info = self:GetUnitHonoraryInfo(targetUnit)

    ApplyDragonOverlay(dragon, TargetFrame, info)

    if not badge then return end
    if ODD.Database and ODD.Database:GetSetting("showTargetTitle") == false then
        badge:Hide()
        return
    end
    if not info or not info.title then
        badge:Hide()
        return
    end

    local hex = info.colorHex or "FFFFD100"
    badge.fs:SetText(string.format("|c%s<%s>|r", hex, info.title))
    local textW = badge.fs:GetStringWidth() or 80
    badge:SetWidth(math.max(82, math.min(208, math.ceil(textW + 18))))

    local r, g, b = HexToRGB(hex)
    if badge.SetBackdropBorderColor then
        badge:SetBackdropBorderColor(r, g, b, 0.88)
    end
    badge:Show()
end

function UnitBadge:RefreshAllBadges()
    self:RefreshPlayerBadge()
    self:RefreshTargetBadge()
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

    -- 2. Insignia y Marco de Dragón en TargetFrame y PlayerFrame
    EnsureTargetBadgeFrame()
    EnsureTargetDragonOverlay()
    EnsurePlayerDragonOverlay()

    if PlayerFrame then
        PlayerFrame:HookScript("OnShow", function()
            UnitBadge:RefreshPlayerBadge()
        end)
        if type(hooksecurefunc) == "function" then
            if type(PlayerFrame.Update) == "function" then
                hooksecurefunc(PlayerFrame, "Update", function()
                    UnitBadge:RefreshPlayerBadge()
                end)
            elseif type(_G.PlayerFrame_Update) == "function" then
                hooksecurefunc("PlayerFrame_Update", function()
                    UnitBadge:RefreshPlayerBadge()
                end)
            end
        end
    end

    if TargetFrame then
        TargetFrame:HookScript("OnShow", function()
            UnitBadge:RefreshTargetBadge()
        end)
        TargetFrame:HookScript("OnHide", function()
            if targetBadgeFrame then
                targetBadgeFrame:Hide()
            end
            if targetDragonFrame then
                targetDragonFrame:Hide()
            end
        end)
        if type(hooksecurefunc) == "function" and type(TargetFrame.Update) == "function" then
            hooksecurefunc(TargetFrame, "Update", function()
                UnitBadge:RefreshTargetBadge()
            end)
        end
    end

    if ODD.Events and ODD.Events.Register then
        ODD.Events:Register("PLAYER_TARGET_CHANGED", function()
            UnitBadge:RefreshTargetBadge()
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    UnitBadge:RefreshTargetBadge()
                end)
            end
        end)
        ODD.Events:Register("PLAYER_ENTERING_WORLD", function()
            UnitBadge:RefreshAllBadges()
        end)
        ODD.Events:Register("UNIT_PORTRAIT_UPDATE", function(_, unit)
            if unit == "player" then
                UnitBadge:RefreshPlayerBadge()
            elseif unit == "target" then
                UnitBadge:RefreshTargetBadge()
            end
        end)
    end

    self:RefreshAllBadges()
end
