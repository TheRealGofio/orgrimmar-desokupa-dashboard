local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Tracker = {}
ODD.Gnomes = ODD.Gnomes or {}
ODD.Gnomes.Tracker = Tracker

-- Constantes de verificación
local GNOME_RACE_ID = 7 -- RaceID estándar de Gnomo en World of Warcraft
local KILL_COOLDOWN_WINDOW = 15 -- Deduplicación en 15s (idéntico a GRS)
local GNOME_MEMORY_TTL = 30 * 60 -- Recordar identidad de gnomos durante 30 minutos

-- Historial reciente para deduplicación: [targetGUID] = timestamp
local recentKills = {}

-- Caché en vivo y observada de gnomos: [guid] = { name, classFile, level, timestamp }
local targetGnomeCache = {}
local otherRaceCache = {}
local liveSeenGnomes = {} -- [guid] = "gnome" | "other" para verificación instantánea

-- Alias de mascotas del jugador para atribuir kills de mascotas (cazador, brujo, etc.)
local petAliases = {}
local petEngagedTargets = {}    -- [guid] = timestamp cuando la pet tuvo como objetivo a esta unidad
local playerEngagedTargets = {} -- [guid] = timestamp cuando el jugador tuvo como objetivo hostil a esta unidad
local otherKillerCooldown = {}  -- [guid] = timestamp cuando PARTY_KILL confirmó otro atacante distinto

-- Caché de combate a corto plazo para capturar estados previos (comiendo / montura)
local combatAuraCache = {}

local function SafeBool(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, res = pcall(fn, ...)
    if ok and res ~= nil and not ODD.API.Forever:IsSecret(res) then
        return res == true
    end
    return false
end

local function FindUnitTokenByGUID(safeG)
    if not safeG then return nil end
    local fixed = { "target", "pettarget", "focus", "mouseover" }
    for _, tok in ipairs(fixed) do
        if UnitExists(tok) and ODD.API.Forever:SanitizeGUID(UnitGUID(tok)) == safeG then
            return tok
        end
    end
    for i = 1, 40 do
        local np = "nameplate" .. i
        if UnitExists(np) and ODD.API.Forever:SanitizeGUID(UnitGUID(np)) == safeG then
            return np
        end
    end
    return nil
end

-- Contador de bajas en la sesión actual
Tracker.sessionKills = 0

-- Comprueba si el jugador está en mundo abierto (excluye BGs, Arenas, Mazmorras y Bandas)
function Tracker:IsWorldPvP()
    local inInstance = false
    if type(IsInInstance) == "function" then
        local ok, inst = pcall(IsInInstance)
        if ok and inst == true then
            return false
        end
    end

    if C_PvP and type(C_PvP.IsActiveBattlefield) == "function" then
        local okPvp, active = pcall(C_PvP.IsActiveBattlefield)
        if okPvp and active == true then
            return false
        end
    end

    return true
end

-- Helper seguro para clasificar si es gnomo u otra raza
local function ClassifyRace(raceTokenOrFile, localizedRaceName)
    local rTok = ODD.API.Forever:SanitizeText(raceTokenOrFile)
    local rNam = ODD.API.Forever:SanitizeText(localizedRaceName)

    if (rTok and rTok:lower():find("gnom")) or (rNam and rNam:lower():find("gnom")) then
        return "gnome"
    end
    if rTok or rNam then
        return "other"
    end
    return nil
end

-- Helper seguro para extraer el nivel o identificar nivel calavera (??)
local function ExtractUnitLevel(token)
    if not token or not UnitExists(token) then return "??" end
    local okLvl, rawLevel = pcall(UnitLevel, token)
    if okLvl and not ODD.API.Forever:IsSecret(rawLevel) then
        local numLvl = tonumber(rawLevel)
        if numLvl then
            if numLvl <= 0 or numLvl == -1 then
                return "??"
            else
                return numLvl
            end
        end
    end
    if type(UnitClassification) == "function" then
        local okClas, classif = pcall(UnitClassification, token)
        if okClas and classif and (classif == "worldboss" or classif:find("boss")) then
            return "??"
        end
    end
    return "??"
end

local function NormalizeSex(val)
    local n = ODD.API.Forever:SanitizeNumber(val)
    if n == 2 or n == 3 then
        return n
    end
    return nil
end

local function ExtractUnitSex(token)
    if not token or not UnitExists(token) or type(UnitSex) ~= "function" then
        return nil
    end
    local ok, rawSex = pcall(UnitSex, token)
    if ok then
        return NormalizeSex(rawSex)
    end
    return nil
end

local function StoreGnomeCache(guid, name, classFile, level, sex)
    if not guid then return end
    local prev = targetGnomeCache[guid]
    targetGnomeCache[guid] = {
        name = name or (prev and prev.name) or "Gnomo desconocido",
        classFile = classFile or (prev and prev.classFile),
        level = level or (prev and prev.level),
        sex = NormalizeSex(sex) or (prev and prev.sex),
        timestamp = time(),
    }
    liveSeenGnomes[guid] = "gnome"
end

-- Actualiza la caché de mascota activa del jugador y sus invocaciones/guardianes visibles
local function UpdatePetIdentity()
    if UnitExists("pet") then
        local pGUID = ODD.API.Forever:SanitizeGUID(UnitGUID("pet"))
        if pGUID then
            petAliases[pGUID] = true
        end
    end
    if type(UnitIsOwnerOrControllerOfUnit) == "function" then
        for i = 1, 40 do
            local np = "nameplate" .. i
            if UnitExists(np) and SafeBool(UnitIsOwnerOrControllerOfUnit, "player", np) then
                local g = ODD.API.Forever:SanitizeGUID(UnitGUID(np))
                if g then petAliases[g] = true end
            end
        end
    end
end

-- Escanea el objetivo actual para detectar estados de interés antes de que sufra daño
function Tracker:CheckTargetAuras()
    if not UnitExists("target") then return end
    local guid = ODD.API.Forever:SanitizeGUID(UnitGUID("target"))
    if not guid then return end

    local isGnome = false
    local okRace, localizedRace, raceFile, raceId = pcall(UnitRace, "target")
    if okRace then
        local numId = ODD.API.Forever:SanitizeNumber(raceId)
        if numId == GNOME_RACE_ID or ClassifyRace(raceFile, localizedRace) == "gnome" or ClassifyRace(localizedRace, raceFile) == "gnome" then
            isGnome = true
        end
    end
    if not isGnome and (liveSeenGnomes[guid] == "gnome" or (targetGnomeCache[guid] and (time() - (targetGnomeCache[guid].timestamp or 0)) < GNOME_MEMORY_TTL)) then
        isGnome = true
    end
    if not isGnome then return end

    -- Guardar en caché de gnomos para cuando muera
    local fullName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("target"))
    if not fullName then
        if type(GetUnitName) == "function" then
            local okGN, gn = pcall(GetUnitName, "target", true)
            if okGN and gn and gn ~= "" then
                fullName = ODD.API.Forever:SanitizeText(gn)
            end
        end
        if not fullName then
            local okName, rawName = pcall(UnitName, "target")
            fullName = ODD.API.Forever:SanitizeText(rawName)
        end
    end
    local name = fullName
    local okClass, _, rawClass = pcall(UnitClass, "target")
    local classFile = ODD.API.Forever:SanitizeText(rawClass)
    local level = ExtractUnitLevel("target")
    local sex = ExtractUnitSex("target")

    StoreGnomeCache(guid, name, classFile, level, sex)

    local wasEating = false
    local wasMounted = false

    -- Inspeccionar auras de forma segura y protegida contra taint
    pcall(function()
        if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
            for i = 1, 40 do
                local aura = C_UnitAuras.GetAuraDataByIndex("target", i, "HELPFUL")
                if not aura then break end
                local aName = ODD.API.Forever:SanitizeText(aura.name)
                if aName then
                    local lowerName = aName:lower()
                    if lowerName:find("beber") or lowerName:find("drink") 
                       or lowerName:find("comer") or lowerName:find("food") 
                       or lowerName:find("restauraci") or lowerName:find("refreshment") then
                        wasEating = true
                    end
                    if lowerName:find("mecazancudo") or lowerName:find("mechanostrider") 
                       or lowerName:find("zancudo") or lowerName:find("strider") then
                        wasMounted = true
                    end
                end
            end
        elseif _G["UnitAura"] and type(_G["UnitAura"]) == "function" then
            for i = 1, 40 do
                local aName = _G["UnitAura"]("target", i, "HELPFUL")
                if not aName then break end
                aName = ODD.API.Forever:SanitizeText(aName)
                if aName then
                    local lowerName = aName:lower()
                    if lowerName:find("beber") or lowerName:find("drink") 
                       or lowerName:find("comer") or lowerName:find("food") 
                       or lowerName:find("restauraci") or lowerName:find("refreshment") then
                        wasEating = true
                    end
                    if lowerName:find("mecazancudo") or lowerName:find("mechanostrider") 
                       or lowerName:find("zancudo") or lowerName:find("strider") then
                        wasMounted = true
                    end
                end
            end
        end
    end)

    if wasEating or wasMounted then
        combatAuraCache[guid] = {
            wasEating = wasEating or (combatAuraCache[guid] and combatAuraCache[guid].wasEating),
            wasMounted = wasMounted or (combatAuraCache[guid] and combatAuraCache[guid].wasMounted),
            timestamp = time()
        }
    end
end

-- Intenta verificar si un GUID o token corresponde a un gnomo y extrae metadata
function Tracker:GetTargetInfo(unitToken, unitGUID)
    local token = unitToken
    local safeG = ODD.API.Forever:SanitizeGUID(unitGUID)
    if not token and safeG then
        token = FindUnitTokenByGUID(safeG)
    end

    -- 1. Intento por token activo ("target", "mouseover", "focus", "pettarget")
    if token and UnitExists(token) then
        local isGnome = false
        local okRace, localizedRace, raceFile, raceId = pcall(UnitRace, token)
        if okRace then
            local numId = ODD.API.Forever:SanitizeNumber(raceId)
            if numId == GNOME_RACE_ID 
               or ClassifyRace(raceFile, localizedRace) == "gnome" 
               or ClassifyRace(localizedRace, raceFile) == "gnome" then
                isGnome = true
            end
        end
        local name = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName(token))
        if not name then
            local okName, rawName = pcall(UnitName, token)
            name = ODD.API.Forever:SanitizeText(rawName)
        end
        local okClass, _, rawClass = pcall(UnitClass, token)
        local classFile = ODD.API.Forever:SanitizeText(rawClass)
        local level = ExtractUnitLevel(token)
        local sex = ExtractUnitSex(token)

        if isGnome then
            if safeG then
                StoreGnomeCache(safeG, name, classFile, level, sex)
            end
            return true, "Gnome", name, classFile, level, sex or (safeG and targetGnomeCache[safeG] and targetGnomeCache[safeG].sex)
        end
    end

    -- 2. Intento por caché previa observada en directo (con TTL de 30 minutos)
    if safeG then
        local liveKind = liveSeenGnomes[safeG]
        if liveKind == "gnome" then
            local cached = targetGnomeCache[safeG]
            return true, "Gnome", cached and cached.name, cached and cached.classFile, cached and cached.level, cached and cached.sex
        elseif liveKind == "other" then
            return false, "OtherRace", nil, nil, nil, nil
        end

        local cached = targetGnomeCache[safeG]
        if cached and (time() - (cached.timestamp or 0)) < GNOME_MEMORY_TTL then
            return true, "Gnome", cached.name, cached.classFile, cached.level, cached.sex
        end

        local other = otherRaceCache[safeG]
        if other and (time() - (other.timestamp or 0)) < GNOME_MEMORY_TTL then
            return false, "OtherRace", nil, nil, nil, nil
        end
    end

    -- 3. Intento por GetPlayerInfoByGUID (API nativa de Blizzard)
    -- En WoW Camelot/Retail: GetPlayerInfoByGUID(guid) retorna:
    -- (localizedClass, englishClass, localizedRace, englishRace, sex, name, realm)
    -- En clientes legacy: (localizedClass, classFilename, localizedRace, englishRace, sex, name, realm)
    if safeG and type(GetPlayerInfoByGUID) == "function" then
        local ok, arg1, arg2, arg3, arg4, arg5, arg6, arg7 = pcall(GetPlayerInfoByGUID, safeG)
        if ok and arg1 then
            -- arg1 = localizedClass, arg2 = englishClass/classFilename
            -- arg3 = localizedRace, arg4 = englishRace
            -- arg5 = sex, arg6 = name, arg7 = realm
            local locRace = ODD.API.Forever:SanitizeText(arg3)
            local engRace = ODD.API.Forever:SanitizeText(arg4)
            local pName = ODD.API.Forever:SanitizeText(arg6)
            local cFile = ODD.API.Forever:SanitizeText(arg2)
            local sexVal = NormalizeSex(arg5)

            local kind = ClassifyRace(engRace, locRace)
            if kind == "gnome" then
                StoreGnomeCache(safeG, pName, cFile, nil, sexVal)
                return true, "Gnome", pName, cFile, nil, targetGnomeCache[safeG] and targetGnomeCache[safeG].sex
            elseif kind == "other" then
                otherRaceCache[safeG] = { timestamp = time() }
                liveSeenGnomes[safeG] = "other"
                return false, "OtherRace", nil, nil, nil, nil
            end

            -- Si no encajó en arg3/arg4, probar offset alternativo donde localizedRace es arg4
            local altKind = ClassifyRace(arg4, arg3)
            if altKind == "gnome" then
                StoreGnomeCache(safeG, pName, cFile, nil, sexVal)
                return true, "Gnome", pName, cFile, nil, targetGnomeCache[safeG] and targetGnomeCache[safeG].sex
            end
        end
    end

    return false, "UNVERIFIED", nil, nil, nil, nil
end

-- Comprueba si el atacante es el jugador local o una mascota/tótem/guardián propio
function Tracker:IsPlayerOrPet(attackerGUID)
    local playerGUID = ODD.API.Forever:SanitizeGUID(UnitGUID("player"))
    local safeAttacker = ODD.API.Forever:SanitizeGUID(attackerGUID)
    if not playerGUID then return false end

    -- Coincidencia directa con el GUID del jugador
    if safeAttacker and safeAttacker == playerGUID then
        return true
    end

    -- Comprobación por mascota activa o historial de mascotas/guardianes
    local petGUID = UnitExists("pet") and ODD.API.Forever:SanitizeGUID(UnitGUID("pet")) or nil
    if petGUID then
        petAliases[petGUID] = true
    end

    if safeAttacker and (safeAttacker == petGUID or petAliases[safeAttacker]) then
        return true
    end

    -- Comprobación por token nativo (UnitTokenFromGUID admite incluso GUIDs restringidos si resuelve token propio)
    if type(UnitTokenFromGUID) == "function" and attackerGUID then
        local ok, token = pcall(UnitTokenFromGUID, attackerGUID)
        if ok and token then
            token = ODD.API.Forever:SanitizeText(token)
            if token then
                if token == "player" or token == "pet"
                   or SafeBool(UnitIsUnit, token, "player")
                   or SafeBool(UnitIsUnit, token, "pet")
                   or SafeBool(UnitIsOwnerOrControllerOfUnit, "player", token) then
                    if token ~= "player" and not SafeBool(UnitIsUnit, token, "player") and safeAttacker then
                        petAliases[safeAttacker] = true
                    end
                    return true
                end
            end
        end
    end

    -- Escaneo auxiliar en placas y mascotas de grupo si UnitTokenFromGUID no resolvió
    if safeAttacker then
        local unitMatch = FindUnitTokenByGUID(safeAttacker)
        if unitMatch and (SafeBool(UnitIsUnit, unitMatch, "pet") or SafeBool(UnitIsOwnerOrControllerOfUnit, "player", unitMatch)) then
            petAliases[safeAttacker] = true
            return true
        end
        for i = 1, 4 do
            local pp = "partypet" .. i
            if UnitExists(pp) and ODD.API.Forever:SanitizeGUID(UnitGUID(pp)) == safeAttacker then
                if SafeBool(UnitIsUnit, pp, "pet") or SafeBool(UnitIsOwnerOrControllerOfUnit, "player", pp) then
                    petAliases[safeAttacker] = true
                    return true
                end
            end
        end
    end

    return false
end

-- Procesa un killing blow con verificación estricta de autoría y raza
function Tracker:OnKillEvent(attackerGUID, targetGUID, isDirectKill, preferredToken)
    local playerGUID = ODD.API.Forever:SanitizeGUID(UnitGUID("player"))
    local safeVictim = ODD.API.Forever:SanitizeGUID(targetGUID)
    local safeAttacker = ODD.API.Forever:SanitizeGUID(attackerGUID)

    if not safeVictim then return end
    if safeVictim:find("^Pet%-") or safeVictim:find("^Creature%-") then return end
    if preferredToken and UnitExists(preferredToken) and type(UnitIsPlayer) == "function" and not SafeBool(UnitIsPlayer, preferredToken) then
        return
    end

    local now = time()

    -- Si un evento directo previo confirmó otro asesino distinto, no atribuir por UNIT_HEALTH
    if isDirectKill and otherKillerCooldown[safeVictim] and (now - otherKillerCooldown[safeVictim]) < 5 then
        return
    end

    -- 1. Regla de Autoría (Golpe de gracia estricto + soporte completo de mascota/guardián):
    local isAuthorized = false
    local inGroup = IsInGroup and IsInGroup()

    if attackerGUID then
        isAuthorized = self:IsPlayerOrPet(attackerGUID)
    end

    -- Si PARTY_KILL entregó un GUID legible que NO es nuestro ni de nuestra mascota, marcarlo como otro asesino
    if not isDirectKill and safeAttacker and not isAuthorized then
        otherKillerCooldown[safeVictim] = now
        return
    end

    if inGroup then
        -- En grupo / raid: Si attackerGUID coincide con el jugador o su mascota, está autorizado.
        -- Si attackerGUID vino secreto (nil) pero la baja viene de tracking directo o estaba activamente atacado por nuestra pet/target,
        -- permitimos la autoría para evitar pérdida de bajas por secretos del cliente o mascotas.
        if not isAuthorized then
            local petRecentlyEngaged = petEngagedTargets[safeVictim] and (now - petEngagedTargets[safeVictim]) <= 15
            local targetMatches = (ODD.API.Forever:SanitizeGUID(UnitGUID("target")) == safeVictim)
                or (ODD.API.Forever:SanitizeGUID(UnitGUID("pettarget")) == safeVictim)
            if isDirectKill and (safeAttacker == playerGUID or petRecentlyEngaged or targetMatches) then
                isAuthorized = true
            elseif not isDirectKill and not safeAttacker and (petRecentlyEngaged or targetMatches) then
                isAuthorized = true
            else
                return
            end
        end
    else
        -- En solitario (sin grupo):
        -- PARTY_KILL solo dispara para el jugador/su mascota; y si es UNIT_HEALTH, exige que player o pet lo estuviera enfrentando.
        if not isAuthorized then
            if not isDirectKill then
                isAuthorized = true
            else
                local targetCurr = ODD.API.Forever:SanitizeGUID(UnitGUID("target"))
                local petTargetCurr = ODD.API.Forever:SanitizeGUID(UnitGUID("pettarget"))
                local petRecentlyEngaged = petEngagedTargets[safeVictim] and (now - petEngagedTargets[safeVictim]) <= 20
                local playerRecentlyEngaged = playerEngagedTargets[safeVictim] and (now - playerEngagedTargets[safeVictim]) <= 12
                if targetCurr == safeVictim or petTargetCurr == safeVictim or petRecentlyEngaged or playerRecentlyEngaged then
                    isAuthorized = true
                else
                    return
                end
            end
        end
    end

    if not isAuthorized then
        return
    end

    -- 2. Regla: Exclusión de BGs e instancias (solo Mundo Abierto)
    if not self:IsWorldPvP() then
        return
    end

    -- 3. Regla: Deduplicación por cooldown de víctima
    if recentKills[safeVictim] and (now - recentKills[safeVictim]) < KILL_COOLDOWN_WINDOW then
        return
    end

    -- 4. Regla: Verificación de raza (Gnomo) y lectura de metadata
    local isGnome, raceInfo, victimName, victimClass, victimLevel, victimSex = self:GetTargetInfo(preferredToken, safeVictim)
    if not isGnome then
        return
    end

    -- Registrar cooldown para evitar dobles conteos inmediatos
    recentKills[safeVictim] = now

    -- Recuperar estado previo de la víctima desde el caché de combate
    local auraData = combatAuraCache[safeVictim]
    local wasEating = false
    local wasMounted = false
    if auraData and (now - auraData.timestamp) < 45 then
        wasEating = auraData.wasEating == true
        wasMounted = auraData.wasMounted == true
    end

    self:RecordVerifiedKill(safeVictim, victimName, victimClass, victimLevel, wasEating, wasMounted, victimSex)
end

-- Persiste la baja en la base de datos del personaje
function Tracker:RecordVerifiedKill(targetGUID, victimName, victimClass, victimLevel, wasEating, wasMounted, victimSex)
    local charDB = ODD.Database:GetChar()
    if not charDB then return end

    local gnomes = charDB.observations.gnomes
    gnomes.kills = (gnomes.kills or 0) + 1
    self.sessionKills = (self.sessionKills or 0) + 1

    -- Comprobar si estás en grupo con otro compañero de hermandad
    local inGuildGroup = false
    if IsInGroup() then
        local numGroup = GetNumGroupMembers()
        local guildMembers = ODD.Guild and ODD.Guild.Roster and ODD.Guild.Roster:GetCachedMembers()
        local guildMap = {}
        if guildMembers then
            for _, gm in ipairs(guildMembers) do
                local cName = Ambiguate(gm.name or "", "none"):lower()
                guildMap[cName] = true
            end
        end

        local unitPrefix = IsInRaid() and "raid" or "party"
        for i = 1, numGroup do
            local uToken = unitPrefix .. i
            if UnitExists(uToken) and not UnitIsUnit(uToken, "player") then
                local uName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName(uToken)) or UnitName(uToken)
                if uName then
                    local cleanUName = Ambiguate(uName, "none"):lower()
                    if guildMap[cleanUName] or guildMap[cleanUName:match("^([%S]+)")] then
                        inGuildGroup = true
                        break
                    end
                end
            end
        end
    end

    local killRecord = {
        killId = string.format("K%d-%s", time(), tostring(targetGUID):sub(-6)),
        targetGUID = targetGUID,
        victimName = victimName,
        victimClass = victimClass,
        victimLevel = victimLevel,
        wasEating = wasEating,
        wasMounted = wasMounted,
        inGuildGroup = inGuildGroup,
        timestamp = time(),
        zone = GetZoneText() or "Desconocida",
        origin = "local_observed",
    }

    table.insert(gnomes.records, killRecord)

    -- Actualizar acumuladores persistentes de por vida (stats) para que ningún logro se pierda por límite de registros
    gnomes.stats = gnomes.stats or {}
    gnomes.stats.zones = gnomes.stats.zones or {}
    local function GetSafePlayerCoords()
        if type(C_Map) == "table" and type(C_Map.GetBestMapForUnit) == "function" and type(C_Map.GetPlayerMapPosition) == "function" then
            local okMap, mapID = pcall(C_Map.GetBestMapForUnit, "player")
            if okMap and mapID then
                local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
                if okPos and pos and pos.GetXY then
                    local x, y = pos:GetXY()
                    if x and y and (x > 0 or y > 0) then
                        return mapID, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
                    end
                end
            end
        end
        return nil, nil, nil
    end

    local cMapID, cX, cY = GetSafePlayerCoords()
    if cMapID and cX and cY then
        killRecord.mapID = cMapID
        killRecord.x = cX
        killRecord.y = cY
    end

    local zName = killRecord.zone or "Desconocida"
    gnomes.stats.zones[zName] = (gnomes.stats.zones[zName] or 0) + 1

    if victimClass then
        gnomes.stats.classes = gnomes.stats.classes or {}
        local cUpper = victimClass:upper()
        gnomes.stats.classes[cUpper] = (gnomes.stats.classes[cUpper] or 0) + 1
    end

    if wasEating then
        gnomes.stats.eating = (gnomes.stats.eating or 0) + 1
    end
    if wasMounted then
        gnomes.stats.mounted = (gnomes.stats.mounted or 0) + 1
    end
    if inGuildGroup then
        gnomes.stats.guildGroup = (gnomes.stats.guildGroup or 0) + 1
    end
    local vLvlNum = tonumber(victimLevel)
    if victimLevel == "??" or (vLvlNum and (vLvlNum <= 0 or vLvlNum >= 60)) then
        gnomes.stats.skullOr60 = (gnomes.stats.skullOr60 or 0) + 1
    end

    -- Mantener un máximo de 50 registros detallados en SavedVariables (los contadores totales kills nunca bajan)
    local MAX_DETAILED_RECORDS = 50
    if #gnomes.records > MAX_DETAILED_RECORDS then
        table.remove(gnomes.records, 1) -- Eliminar el más antiguo
    end

    -- Guardado persistente
    _G["ODDCharacterDB"] = charDB

    -- Guardar también en el historial global compartido de hermandad (para que perdure entre sesiones)
    local globalDB = ODD.Database:GetGlobal()
    if globalDB then
        globalDB.guildHistory = globalDB.guildHistory or {}
        local pName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
        local _, pClass = UnitClass("player")
        table.insert(globalDB.guildHistory, 1, {
            killerName = pName,
            killerClass = pClass or "WARRIOR",
            victimName = killRecord.victimName,
            victimClass = killRecord.victimClass,
            victimLevel = killRecord.victimLevel,
            zone = killRecord.zone,
            wasEating = killRecord.wasEating,
            wasMounted = killRecord.wasMounted,
            inGuildGroup = killRecord.inGuildGroup,
            timestamp = killRecord.timestamp,
            isSelf = true,
        })
        while #globalDB.guildHistory > 50 do
            table.remove(globalDB.guildHistory)
        end
        _G["ODDDB"] = globalDB
    end

    -- Guardar de inmediato en el perfil global de la cuenta para sincronizar alters
    if ODD.Guild and ODD.Guild.Profiles and ODD.Guild.Profiles.SaveToGlobalProfiles then
        pcall(function() ODD.Guild.Profiles:SaveToGlobalProfiles() end)
    end

    -- Notificar y procesar Contratos Semanales de Hermandad
    if ODD.Guild and ODD.Guild.Contracts and ODD.Guild.Contracts.OnLocalKill then
        ODD.Guild.Contracts:OnLocalKill({
            guid = targetGUID,
            name = victimName,
            classFile = victimClass,
            zone = killRecord.zone,
            timestamp = killRecord.timestamp,
        })
    end

    local infoStr = ""
    if victimName then
        infoStr = string.format(" [%s - %s Nivel %s]", victimName, victimClass or "?", tostring(victimLevel or "?"))
    end
    ODD:Log("|cFFFFD100¡Gnomo Desokupado!|r Total bajas verificadas: %d%s (Zona: %s)", gnomes.kills, infoStr, killRecord.zone)

    -- Anuncio público por el chat de hermandad (/g)
    self:AnnounceToGuild(killRecord, gnomes.kills)

    -- Reproducir sonido aleatorio de muerte de gnomo según su sexo
    if ODD.Audio and ODD.Audio.PlayKillSound then
        ODD.Audio:PlayKillSound(victimSex)
    end

    -- Comprobar y notificar logros nuevos (Toast en pantalla + sonido)
    if ODD.Achievements and ODD.Achievements.Medals then
        ODD.Achievements.Medals:CheckNewAchievements()
    end

    -- Refrescar la pestaña del Gnomómetro si está abierta
    if ODD.UI.GnomometerTab and ODD.UI.GnomometerTab.Refresh then
        ODD.UI.GnomometerTab:Refresh()
    end

    -- Refrescar la pestaña de Historial de Desahucios si está abierta
    if ODD.UI.HistoryTab and ODD.UI.HistoryTab.Refresh then
        ODD.UI.HistoryTab:Refresh()
    end

    -- Refrescar HUD flotante compacto en pantalla si está activo
    if ODD.UI.HUD and ODD.UI.HUD.Refresh then
        ODD.UI.HUD:Refresh()
    end
end

-- Lista de frases ingeniosas y temáticas de Orgrimmar Desokupa para anunciar bajas
local KILL_ANNOUNCEMENT_TEMPLATES = {
    "¡Orden de desahucio ejecutada sobre %s en %s! Uno menos que molesta. (Total: %d)",
    "¡Desalojo completado sin fianza para %s en %s! El local queda precintado. (Total: %d)",
    "Acabo de enviar a %s al cementerio desde %s. Que no vuelva a okupar suelo de la Horda. (Total: %d)",
    "¡Fumigación exitosa en %s! El gnomo %s ha sido neutralizado. (Total: %d)",
    "Pisotón contundente a %s en %s. Debería haber mirado por dónde pisaba. (Total: %d)",
    "¡Cláusula de rescisión aplicada a %s en %s! Bajas totales acumuladas: %d.",
    "¿Quién dejó a este gnomo suelto? %s ha sido desalojado en %s. (Cuenta personal: %d)",
    "Propiedad recuperada en %s tras mandar al hoyo a %s. ¡Por la Horda! (Total: %d)",
    "Desalojo exprés en %s: %s ha aprendido por las malas a respetar los alquileres. (Total: %d)",
    "¡Otro gnomo que muerde el polvo! %s despachado en %s sin derecho a recurso. (Total: %d)",
}

-- Envía el anuncio de exterminio a la hermandad mediante mensaje de Addon P2P silencioso
function Tracker:AnnounceToGuild(killRecord, totalKills)
    if not ODD.API.Forever:IsInGuild() then return end

    -- Comprobar si los anuncios a la guild están silenciados en Ajustes
    if ODD.Database:GetSetting("muteGuildAnnouncements") then return end

    if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastKill then
        ODD.Network.Sync:BroadcastKill(killRecord, totalKills)
    end
end

-- Escanea cualquier unidad visible o de placa para recordar gnomos y némesis en el entorno
function Tracker:InspectUnit(token)
    if not token or type(token) ~= "string" or not UnitExists(token) or not UnitIsPlayer(token) then return end
    local guid = ODD.API.Forever:SanitizeGUID(UnitGUID(token))
    if not guid then return end

    local isGnome = false
    local isOther = false
    local okRace, localizedRace, raceFile, raceId = pcall(UnitRace, token)
    if okRace then
        local numId = ODD.API.Forever:SanitizeNumber(raceId)
        if numId == GNOME_RACE_ID 
           or ClassifyRace(raceFile, localizedRace) == "gnome" 
           or ClassifyRace(localizedRace, raceFile) == "gnome" then
            isGnome = true
        else
            isOther = true
        end
    end

    if isOther then
        otherRaceCache[guid] = { timestamp = time() }
        liveSeenGnomes[guid] = "other"
    end

    local isEnemy = SafeBool(UnitIsEnemy, "player", token)
    local isDead = SafeBool(UnitIsDead, token) or SafeBool(UnitIsDeadOrGhost, token)

    if isEnemy and not isDead then
        local now = time()
        if token == "pettarget" or SafeBool(UnitIsUnit, token, "pettarget") then
            petEngagedTargets[guid] = now
        end
        if (token == "target" or SafeBool(UnitIsUnit, token, "target")) and (SafeBool(UnitAffectingCombat, "player") or SafeBool(UnitAffectingCombat, token)) then
            playerEngagedTargets[guid] = now
        end
    end

    -- En WoW Forever, los personajes pueden tener nombre y apellido.
    local fullName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName(token))
    if not fullName then
        if type(GetUnitName) == "function" then
            local okGN, gn = pcall(GetUnitName, token, true)
            if okGN and gn and gn ~= "" then
                fullName = ODD.API.Forever:SanitizeText(gn)
            end
        end
        if not fullName then
            local okName, rawName = pcall(UnitName, token)
            fullName = ODD.API.Forever:SanitizeText(rawName)
        end
    end
    local name = fullName
    local okClass, _, rawClass = pcall(UnitClass, token)
    local classFile = ODD.API.Forever:SanitizeText(rawClass)
    local level = ExtractUnitLevel(token)
    local sex = ExtractUnitSex(token)

    if isEnemy and ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.ObserveEnemyPlayer then
        local raceClean = ODD.API.Forever:SanitizeText(raceFile) or ODD.API.Forever:SanitizeText(localizedRace)
        ODD.PvP.Tracker:ObserveEnemyPlayer(guid, name, classFile, raceClean, GetZoneText())
    end

    if isGnome then
        StoreGnomeCache(guid, name, classFile, level, sex)
    end

    -- Comprobar si es un Némesis activo (personal o de hermandad)
    local nemInfo = nil
    if ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.GetRadarNemesisInfo then
        nemInfo = ODD.PvP.Tracker:GetRadarNemesisInfo(guid, name)
    end

    if not isGnome and not nemInfo then
        return
    end

    -- Disparar Radar de Proximidad si es un gnomo o némesis enemigo vivo en mundo abierto
    if isEnemy and not isDead and self:IsWorldPvP() then
        if ODD.Gnomes and ODD.Gnomes.Radar and ODD.Gnomes.Radar.TriggerAlert then
            ODD.Gnomes.Radar:TriggerAlert(guid, name, classFile, level, token, isGnome)
        end
    end
end

-- Escaneo de objetivos visibles activos (incluye targettarget y placas para no perder némesis ni gnomos cercanos)
function Tracker:ScanVisible()
    UpdatePetIdentity()
    Tracker:InspectUnit("target")
    Tracker:InspectUnit("targettarget")
    Tracker:InspectUnit("mouseover")
    Tracker:InspectUnit("focus")
    Tracker:InspectUnit("pettarget")
    for i = 1, 40 do
        Tracker:InspectUnit("nameplate" .. i)
    end
end

-- Inicializa la escucha de eventos de combate
function Tracker:Initialize()
    UpdatePetIdentity()

    -- Escuchar eventos de ciclo de vida del entorno
    ODD.Events:Register("PLAYER_ENTERING_WORLD", function()
        if ODD.Gnomes and ODD.Gnomes.Radar and ODD.Gnomes.Radar.Warmup then
            ODD.Gnomes.Radar:Warmup()
        end
        Tracker:ScanVisible()
    end)
    ODD.Events:Register("PLAYER_TARGET_CHANGED", function()
        Tracker:ScanVisible()
        Tracker:CheckTargetAuras()
    end)
    ODD.Events:Register("PLAYER_FOCUS_CHANGED", function()
        Tracker:ScanVisible()
    end)
    ODD.Events:Register("UPDATE_MOUSEOVER_UNIT", function()
        Tracker:InspectUnit("mouseover")
    end)
    ODD.Events:Register("NAME_PLATE_UNIT_ADDED", function(event, unitToken)
        Tracker:InspectUnit(unitToken)
    end)
    ODD.Events:Register("UNIT_AURA", function(event, unitTarget)
        if unitTarget == "target" then
            Tracker:CheckTargetAuras()
        end
    end)
    ODD.Events:Register("UNIT_PET", function(event, unit)
        if unit == "player" then
            UpdatePetIdentity()
            if C_Timer and C_Timer.After then
                C_Timer.After(0.25, UpdatePetIdentity)
            end
        end
    end)
    ODD.Events:Register("PLAYER_REGEN_DISABLED", function()
        UpdatePetIdentity()
        Tracker:ScanVisible()
    end)
    ODD.Events:Register("UNIT_TARGET", function(event, unit)
        if unit == "player" or unit == "pet" or unit == "target" then
            Tracker:ScanVisible()
        end
    end)

    -- En WoW Camelot/Forever, PARTY_KILL entrega (event, attackerGUID, targetGUID)
    ODD.Events:Register("PARTY_KILL", function(event, attackerGUID, targetGUID)
        Tracker:ScanVisible()
        local safeT = ODD.API.Forever:SanitizeGUID(targetGUID)
        if not safeT then
            local tG = ODD.API.Forever:SanitizeGUID(UnitGUID("target"))
            local ptG = ODD.API.Forever:SanitizeGUID(UnitGUID("pettarget"))
            if ptG and SafeBool(UnitIsEnemy, "player", "pettarget") and (SafeBool(UnitIsDead, "pettarget") or SafeBool(UnitIsDeadOrGhost, "pettarget")) then
                safeT = ptG
            elseif tG and SafeBool(UnitIsEnemy, "player", "target") and (SafeBool(UnitIsDead, "target") or SafeBool(UnitIsDeadOrGhost, "target")) then
                safeT = tG
            else
                safeT = tG or ptG
            end
        end
        Tracker:OnKillEvent(attackerGUID, safeT, false, safeT and FindUnitTokenByGUID(safeT) or nil)
    end)

    -- Observador en tiempo real por salud de objetivo (cubre bajas en solitario, mascotas, placas, tótems y DoTs)
    ODD.Events:Register("UNIT_HEALTH", function(event, unit)
        if not unit then return end
        if unit ~= "target" and unit ~= "pettarget" and unit ~= "focus" and unit ~= "mouseover" and not unit:match("^nameplate%d+$") then
            return
        end
        if not UnitExists(unit) or not SafeBool(UnitIsPlayer, unit) or not SafeBool(UnitIsEnemy, "player", unit) then
            return
        end

        local guid = ODD.API.Forever:SanitizeGUID(UnitGUID(unit))
        if not guid then return end

        local isDead = SafeBool(UnitIsDead, unit) or SafeBool(UnitIsDeadOrGhost, unit)
        local hpZero = false
        local okHp, rawHp = pcall(UnitHealth, unit)
        if okHp and rawHp ~= nil and not ODD.API.Forever:IsSecret(rawHp) then
            local numHp = ODD.API.Forever:SanitizeNumber(rawHp)
            if numHp and numHp <= 0 then
                hpZero = true
            end
        end

        local now = time()
        if not isDead and not hpZero then
            if SafeBool(UnitIsUnit, unit, "pettarget") then
                petEngagedTargets[guid] = now
            end
            if SafeBool(UnitIsUnit, unit, "target") and SafeBool(UnitAffectingCombat, "player") then
                playerEngagedTargets[guid] = now
            end
            return
        end

        local isTargetMatch = SafeBool(UnitIsUnit, unit, "target") or SafeBool(UnitIsUnit, unit, "pettarget")
        local wasPetEngaged = petEngagedTargets[guid] and (now - petEngagedTargets[guid]) <= 20
        local wasPlayerEngaged = playerEngagedTargets[guid] and (now - playerEngagedTargets[guid]) <= 12

        if isTargetMatch or wasPetEngaged or (not (IsInGroup and IsInGroup()) and wasPlayerEngaged) then
            if otherKillerCooldown[guid] and (now - otherKillerCooldown[guid]) < 5 then
                return
            end
            Tracker:OnKillEvent(UnitGUID("player"), guid, true, unit)
            if ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.CheckNemesisAvenged then
                local enemyName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName(unit)) or UnitName(unit)
                local _, unitClass = UnitClass(unit)
                local locRace, engRace = UnitRace(unit)
                ODD.PvP.Tracker:CheckNemesisAvenged(
                    guid,
                    enemyName,
                    ODD.API.Forever:SanitizeText(unitClass),
                    ODD.API.Forever:SanitizeText(engRace) or ODD.API.Forever:SanitizeText(locRace)
                )
            end
        end
    end)

    ODD:Debug("Módulo Gnomómetro inicializado escuchando PARTY_KILL, UNIT_HEALTH, placas y GetPlayerInfoByGUID.")
end
