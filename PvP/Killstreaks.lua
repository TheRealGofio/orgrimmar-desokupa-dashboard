local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Killstreaks = {}
ODD.PvP = ODD.PvP or {}
ODD.PvP.Killstreaks = Killstreaks

local recentKillGuids = {} -- [guid] = timestamp (dedupe 5s)

local MILESTONES = {
    [3]  = { title = "¡En Racha!",             hex = "FFFF8000" },
    [5]  = { title = "¡Imparable!",            hex = "FFFF4444" },
    [8]  = { title = "¡Dominando!",            hex = "FFFF44FF" },
    [10] = { title = "¡Leyenda de la Horda!",  hex = "FFFFD100" },
}

local function GetMilestone(streak)
    if not streak or streak < 3 then return nil end
    if MILESTONES[streak] then
        return MILESTONES[streak]
    end
    if streak > 10 and (streak % 5 == 0) then
        return { title = "¡Leyenda de la Horda!", hex = "FFFFD100" }
    end
    return nil
end

local function IsInBattleground()
    if type(IsInInstance) == "function" then
        local ok, inInst, instType = pcall(IsInInstance)
        if ok and inInst and instType == "pvp" then
            return true
        end
    end
    return false
end

local function EnsurePvPStorage()
    local charDB = ODD.Database and ODD.Database:GetChar()
    if not charDB then return nil, nil end
    charDB.observations = charDB.observations or {}
    charDB.observations.pvp = charDB.observations.pvp or {}
    return charDB, charDB.observations.pvp
end

local function RefreshHUD()
    if ODD.UI and ODD.UI.HUD and ODD.UI.HUD.Refresh then
        ODD.UI.HUD:Refresh()
    end
end

function Killstreaks:GetCurrentStreak()
    local _, pvp = EnsurePvPStorage()
    return (pvp and tonumber(pvp.currentStreak)) or 0
end

function Killstreaks:GetBestStreak()
    local _, pvp = EnsurePvPStorage()
    return (pvp and tonumber(pvp.bestStreak)) or 0
end

function Killstreaks:DisplayInChat(playerName, classFile, mode, streak, killerName, isSelf)
    if not isSelf and ODD.Database and ODD.Database:GetSetting("muteGuildAnnouncements") then
        return
    end
    local cleanName = (playerName and playerName ~= "") and playerName or "Héroe"
    streak = tonumber(streak) or 0
    if streak < 3 then return end

    if mode == "DOWN" then
        local killerStr = (killerName and killerName ~= "") and killerName or "la Alianza"
        ODD:Log("|cFFFF4444[RACHA CORTADA]|r |cFFFFD100%s|r perdió su racha de |cFFFF8000%d|r bajas a manos de |cFFCCCCCC%s|r.",
            cleanName, streak, killerStr)
        if isSelf and ODD.UI and ODD.UI.Toast and ODD.UI.Toast.Show then
            ODD.UI.Toast:Show(
                string.format("Racha cortada (%d)", streak),
                string.format("Te abatió %s.", killerStr),
                "Interface\\Icons\\Ability_Warrior_Rampage"
            )
        end
    else
        local ms = GetMilestone(streak) or { title = "¡En Racha!", hex = "FFFF8000" }
        ODD:Log("|c%s[RACHA x%d]|r |cFFFFD100%s|r — %s (%d bajas PvP seguidas sin morir)",
            ms.hex, streak, cleanName, ms.title, streak)
        if isSelf and ODD.UI and ODD.UI.Toast and ODD.UI.Toast.Show then
            ODD.UI.Toast:Show(
                string.format("%s (x%d)", ms.title, streak),
                string.format("%d bajas PvP seguidas sin caer.", streak),
                "Interface\\Icons\\Spell_Fire_FlameBlades"
            )
        end
    end
end

function Killstreaks:OnPlayerKill(victimGUID, victimName)
    if IsInBattleground() then return end
    local charDB, pvp = EnsurePvPStorage()
    if not charDB or not pvp then return end

    local now = time()
    -- Limpiar caché de dedupe
    for g, t in pairs(recentKillGuids) do
        if (now - t) > 10 then recentKillGuids[g] = nil end
    end
    if victimGUID and victimGUID ~= "" then
        if recentKillGuids[victimGUID] and (now - recentKillGuids[victimGUID]) <= 5 then
            return
        end
        recentKillGuids[victimGUID] = now
    end

    local newStreak = (tonumber(pvp.currentStreak) or 0) + 1
    pvp.currentStreak = newStreak
    if newStreak > (tonumber(pvp.bestStreak) or 0) then
        pvp.bestStreak = newStreak
    end
    _G["ODDCharacterDB"] = charDB
    RefreshHUD()

    local ms = GetMilestone(newStreak)
    if ms then
        local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
        local _, myClass = UnitClass("player")
        self:DisplayInChat(myName, myClass or "WARRIOR", "UP", newStreak, nil, true)
        if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastKillstreak then
            ODD.Network.Sync:BroadcastKillstreak("UP", newStreak, nil)
        end
    end
end

function Killstreaks:OnPlayerDeath(killerName)
    if IsInBattleground() then return end
    local charDB, pvp = EnsurePvPStorage()
    if not charDB or not pvp then return end

    local prevStreak = tonumber(pvp.currentStreak) or 0
    if prevStreak <= 0 then return end

    pvp.currentStreak = 0
    _G["ODDCharacterDB"] = charDB
    RefreshHUD()

    if prevStreak >= 3 then
        local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
        local _, myClass = UnitClass("player")
        self:DisplayInChat(myName, myClass or "WARRIOR", "DOWN", prevStreak, killerName, true)
        if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastKillstreak then
            ODD.Network.Sync:BroadcastKillstreak("DOWN", prevStreak, killerName)
        end
    end
end
