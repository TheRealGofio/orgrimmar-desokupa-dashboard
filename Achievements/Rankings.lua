local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Rankings = {}
ODD.Achievements = ODD.Achievements or {}
ODD.Achievements.Rankings = Rankings

-- Calcula el título honorífico interno de hermandad según méritos
function Rankings:GetHonoraryTitle(kills, points, isRank1Kills, isRank1Points)
    kills = kills or 0
    points = points or 0

    if isRank1Kills and kills >= 5 then
        return "El Fumigador Jefe", "FFFFD100"
    elseif isRank1Points and points >= 20 then
        return "Inspector de Desokupaciones", "FF00FFCC"
    elseif kills >= 50 then
        return "Azote de Manitas", "FFFF2020"
    elseif kills >= 25 then
        return "Desalojador Élite", "FFFF8000"
    elseif kills >= 10 then
        return "Cazarratas", "FF00FF00"
    elseif kills >= 1 then
        return "Desokupador Novato", "FF69CCF0"
    elseif points >= 15 then
        return "Coleccionista de Medallas", "FFA330C9"
    else
        return "Aspirante", "FF888888"
    end
end
-- sortBy: "kills" (por bajas) o "points" (por puntos de logro)
function Rankings:GetGnomeLeaderboard(sortBy)
    sortBy = sortBy or "kills"
    local list = {}

    -- 1. Incluir el registro verificado propio (Local Observed)
    local charDB = ODD.Database:GetChar()
    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
    local myFullName, myRealm = UnitFullName("player")
    local myCombinedName = (myFullName and myRealm and myRealm ~= "") and (myFullName .. "-" .. myRealm) or (myFullName or myName)
    local myClass = select(2, UnitClass("player")) or "WARRIOR"
    local myKills = (charDB and charDB.observations and charDB.observations.gnomes and charDB.observations.gnomes.kills) or 0
    local myPoints = 0
    if ODD.Achievements and ODD.Achievements.Medals then
        myPoints = ODD.Achievements.Medals:GetPlayerAchievementPoints()
    end

    local function IsMe(name)
        if not name then return false end
        if ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer then
            if ODD.API.Forever:IsSamePlayer(name, myName) or ODD.API.Forever:IsSamePlayer(name, myCombinedName) then
                return true
            end
        end
        local cName = Ambiguate(name, "none"):lower()
        local cMyName = Ambiguate(myName, "none"):lower()
        local cComb = myCombinedName:lower()
        return (cName == cMyName) or (name:lower() == cComb) or (name:lower():find("^" .. cMyName)) or (cMyName:find("^" .. cName))
    end

    table.insert(list, {
        name = myName,
        className = myClass,
        kills = myKills,
        points = myPoints,
        isSelf = true,
        origin = "local_observed",
    })

    -- 2. Incluir registros declarados por otros miembros recibidos por la red P2P
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.profiles then
        for name, profile in pairs(globalDB.profiles) do
            if not IsMe(name) and ((profile.gnomeKills and profile.gnomeKills > 0) or (profile.achievementPoints and profile.achievementPoints > 0)) then
                table.insert(list, {
                    name = name,
                    className = profile.className or "UNKNOWN",
                    kills = profile.gnomeKills or 0,
                    points = profile.achievementPoints or 0,
                    isSelf = false,
                    origin = string.format("Declarado por %s (no verificado)", name),
                })
            end
        end
    end

    -- 3. Ordenar descendentemente según el criterio seleccionado
    table.sort(list, function(a, b)
        if sortBy == "points" then
            if a.points == b.points then
                if a.kills == b.kills then
                    return a.name < b.name
                end
                return a.kills > b.kills
            end
            return a.points > b.points
        else
            if a.kills == b.kills then
                if a.points == b.points then
                    return a.name < b.name
                end
                return a.points > b.points
            end
            return a.kills > b.kills
        end
    end)

    return list
end

local cachedTopAt = 0
local cachedR1Kills = nil
local cachedR1Points = nil

function Rankings:InvalidateTopCache()
    cachedTopAt = 0
end

-- Resuelve el título honorífico y métricas públicas de un jugador (propio o perfil P2P sincronizado)
function Rankings:GetPlayerHonoraryInfo(playerName)
    if not playerName or playerName == "" or not ODD.Database then return nil end

    local charDB = ODD.Database:GetChar()
    local globalDB = ODD.Database:GetGlobal()
    local profiles = (globalDB and globalDB.profiles) or {}

    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or ""
    local myShort = UnitName("player") or myName
    local isSameFn = ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer
    local cleanInput = Ambiguate(playerName, "none")
    local lowerInput = cleanInput:lower()

    local isSelf = false
    if isSameFn and (isSameFn(ODD.API.Forever, playerName, myName) or isSameFn(ODD.API.Forever, playerName, myShort)) then
        isSelf = true
    elseif lowerInput ~= "" and (lowerInput == Ambiguate(myName, "none"):lower() or lowerInput == myShort:lower()) then
        isSelf = true
    end

    local kills, points, nemAvenged, nemQuests = 0, 0, 0, 0
    if isSelf then
        if charDB and charDB.observations and charDB.observations.gnomes then
            kills = charDB.observations.gnomes.kills or 0
        end
        if charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesisStats then
            local nst = charDB.observations.pvp.nemesisStats
            nemAvenged = (nst.personalAvenged or 0) + (nst.guildAvenged or 0)
            nemQuests = nst.questsCompleted or 0
        end
        if ODD.Achievements and ODD.Achievements.Medals then
            points = ODD.Achievements.Medals:GetPlayerAchievementPoints()
        end
    else
        local prof = profiles[playerName] or profiles[cleanInput]
        if not prof then
            for pName, pData in pairs(profiles) do
                if isSameFn and isSameFn(ODD.API.Forever, pName, playerName) then
                    prof = pData
                    break
                end
                local pClean = Ambiguate(pName, "none"):lower()
                if pClean == lowerInput then
                    prof = pData
                    break
                end
            end
        end
        if not prof then
            return nil
        end
        kills = prof.gnomeKills or 0
        points = prof.achievementPoints or 0
        nemAvenged = prof.nemesisAvenged or 0
        nemQuests = prof.nemesisQuests or 0
    end

    local now = time()
    if (now - cachedTopAt) >= 2 then
        cachedR1Kills = nil
        cachedR1Points = nil
        local kBoard = self:GetGnomeLeaderboard("kills")
        if kBoard and kBoard[1] and (kBoard[1].kills or 0) > 0 then
            cachedR1Kills = Ambiguate(kBoard[1].name or "", "none"):lower()
        end
        local pBoard = self:GetGnomeLeaderboard("points")
        if pBoard and pBoard[1] and (pBoard[1].points or 0) > 0 then
            cachedR1Points = Ambiguate(pBoard[1].name or "", "none"):lower()
        end
        cachedTopAt = now
    end

    local isR1K = (cachedR1Kills ~= nil and lowerInput == cachedR1Kills)
    local isR1P = (cachedR1Points ~= nil and lowerInput == cachedR1Points)
    local title, colorHex = self:GetHonoraryTitle(kills, points, isR1K, isR1P)

    return {
        title = title,
        colorHex = colorHex,
        kills = kills,
        points = points,
        nemAvenged = nemAvenged,
        nemQuests = nemQuests,
        isSelf = isSelf,
    }
end
