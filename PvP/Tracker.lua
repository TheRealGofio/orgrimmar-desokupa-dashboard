local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local PvP = {}
ODD.PvP = ODD.PvP or {}
ODD.PvP.Tracker = PvP

local deathTicket = 0

-- Constantes de límite de almacenamiento
local MAX_NEMESIS_RECORDS = 50 -- Máximo 50 rivales en base de datos
local AVENGED_TTL_SECONDS = 14 * 86400 -- 14 días para limpiar vengados inactivos
local MAX_NOTE_BYTES = 110

-- Caché en memoria de los últimos jugadores enemigos que te han matado en mundo abierto
local recentKillers = {}
-- Caché en memoria de jugadores enemigos observados recientemente (permite resolver sourceName -> GUID si DeathRecap omite GUID)
local observedEnemiesByGuid = {}
local observedEnemiesByName = {}
local lastDeathRecordedAt = 0
local DEATH_DEDUPE_SECONDS = 8
local lastDeathDiag = nil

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

local function TrimUTF8Bytes(str, maxBytes)
    if not str or #str <= maxBytes then return str or "" end
    local cut = maxBytes
    while cut > 0 do
        local b = string.byte(str, cut)
        if b < 128 or b >= 192 then
            -- cut apunta al inicio de un char multibyte o ASCII completo
            if b >= 192 then
                -- retroceder 1 para no dejar un leading byte huérfano si no cabe completo
                cut = cut - 1
            end
            break
        end
        cut = cut - 1
    end
    return str:sub(1, math.max(0, cut))
end

local function SanitizeNote(note)
    if type(note) ~= "string" then return nil end
    local clean = note:gsub("[%c|\r\n]", " "):gsub("%^", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
    if not clean or clean == "" then return nil end
    if #clean > MAX_NOTE_BYTES then
        clean = TrimUTF8Bytes(clean, MAX_NOTE_BYTES)
    end
    return clean ~= "" and clean or nil
end

local function SanitizeLinkField(val)
    local s = tostring(val or "")
    return s:gsub("[:|^\r\n]", " "):match("^%s*(.-)%s*$") or ""
end

local function NormalizeMatchName(name)
    if ODD.API and ODD.API.Forever and ODD.API.Forever.NormalizeName then
        return ODD.API.Forever:NormalizeName(name)
    end
    if type(name) ~= "string" then return "" end
    return name:gsub("%-.*$", ""):match("^%s*(.-)%s*$"):lower()
end

local function IsSamePerson(nameA, nameB)
    if not nameA or not nameB then return false end
    if ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer then
        return ODD.API.Forever:IsSamePlayer(nameA, nameB)
    end
    return NormalizeMatchName(nameA) == NormalizeMatchName(nameB)
end

-- Consulta las estadísticas oficiales de PvP del jugador local
function PvP:GetLocalStats()
    local todayHK, todayHonor = 0, 0
    local yestHK, yestHonor = 0, 0
    local lifeHK, lifeRank = 0, 0

    if type(GetPVPSessionStats) == "function" then
        todayHK, todayHonor = GetPVPSessionStats()
    end
    if type(GetPVPYesterdayStats) == "function" then
        yestHK, yestHonor = GetPVPYesterdayStats()
    end
    if type(GetPVPLifetimeStats) == "function" then
        lifeHK, lifeRank = GetPVPLifetimeStats()
    end

    local honorLevel = 0
    if type(UnitHonorLevel) == "function" then
        honorLevel = UnitHonorLevel("player") or 0
    end

    -- Obtener el título y nombre oficial de rango de la API de WoW Forever
    local rankName = "Civil"
    if lifeRank and lifeRank > 0 and type(GetPVPRankInfo) == "function" then
        local rTitle = GetPVPRankInfo(lifeRank, "player")
        if rTitle and rTitle ~= "" then
            rankName = rTitle
        end
    end

    return {
        todayHK = todayHK or 0,
        todayHonor = todayHonor or 0,
        yesterdayHK = yestHK or 0,
        yesterdayHonor = yestHonor or 0,
        lifetimeHK = lifeHK or 0,
        rank = lifeRank or 0,
        rankName = rankName,
        honorLevel = honorLevel,
        origin = "local_observed",
    }
end

-- ========================================================
-- SISTEMA DE NÉMESIS / VENGANZA (OBJETIVOS PRIORITARIOS EN MUNDO ABIERTO)
-- ========================================================

-- Comprueba si el jugador está en mundo abierto (excluye BGs, Arenas, Mazmorras y Bandas)
function PvP:IsWorldPvP()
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

-- Poda y limpieza automática de la tabla de Némesis (personal o de hermandad)
local function PruneNemesisTable(nemTable)
    if not nemTable then return end
    local now = time()

    -- 1. Eliminar vengados que tengan más de 14 días sin actividad
    for guid, record in pairs(nemTable) do
        local ts = record.lastEncounter or record.updatedAt or 0
        if record.status == "AVENGED" and (now - ts) > AVENGED_TTL_SECONDS then
            nemTable[guid] = nil
        end
    end

    -- 2. Si aún supera el límite máximo, eliminar las entradas menos relevantes
    local count = 0
    local list = {}
    for guid, record in pairs(nemTable) do
        count = count + 1
        table.insert(list, { guid = guid, record = record })
    end

    if count > MAX_NEMESIS_RECORDS then
        table.sort(list, function(a, b)
            if a.record.status ~= b.record.status then
                return a.record.status == "AVENGED" -- Eliminar primero VENGADOS
            end
            if (a.record.deathsTo or 0) ~= (b.record.deathsTo or 0) then
                return (a.record.deathsTo or 0) < (b.record.deathsTo or 0)
            end
            local tsA = a.record.lastEncounter or a.record.updatedAt or 0
            local tsB = b.record.lastEncounter or b.record.updatedAt or 0
            return tsA < tsB -- Más viejo primero
        end)

        local toRemove = count - MAX_NEMESIS_RECORDS
        for i = 1, toRemove do
            nemTable[list[i].guid] = nil
        end
    end
end

local function ResolveKillerMetadata(killerGUID, fallbackName, fallbackClass, fallbackRace)
    local enemyName = ODD.API.Forever:SanitizeText(fallbackName)
    local enemyClass = ODD.API.Forever:SanitizeText(fallbackClass)
    local enemyRace = ODD.API.Forever:SanitizeText(fallbackRace)

    local obs = killerGUID and observedEnemiesByGuid[killerGUID] or nil
    if obs then
        if not enemyName or enemyName == "" then enemyName = obs.name end
        if not enemyClass or enemyClass == "UNKNOWN" then enemyClass = obs.class end
        if not enemyRace or enemyRace == "Alianza" then enemyRace = obs.race end
    end

    if killerGUID and type(GetPlayerInfoByGUID) == "function" then
        local ok, _, classFile, locRace, engRace, _, pName = pcall(GetPlayerInfoByGUID, killerGUID)
        if ok then
            enemyClass = ODD.API.Forever:SanitizeText(classFile) or enemyClass
            enemyRace = ODD.API.Forever:SanitizeText(engRace) or ODD.API.Forever:SanitizeText(locRace) or enemyRace
            if not enemyName or enemyName == "" then
                enemyName = ODD.API.Forever:SanitizeText(pName)
            end
        end
    end

    return enemyName or "Enemigo de la Alianza", enemyClass or "UNKNOWN", enemyRace or "Alianza"
end

local function BuildNemesisAddLink(guid, name, classFile, race, zone, labelText)
    return string.format("|cFF00FFCC|Hitem:ODDNEMADD:%s:%s:%s:%s:%s|h[%s]|h|r",
        SanitizeLinkField(guid),
        SanitizeLinkField(name),
        SanitizeLinkField(classFile or "UNKNOWN"),
        SanitizeLinkField(race or "Alianza"),
        SanitizeLinkField(zone or "Mundo Abierto"),
        labelText or "Añadir a Némesis"
    )
end

local function FilterAndSortNemesis(nemTable, filter, preferUpdatedAt)
    filter = filter or "all"
    local list = {}
    if not nemTable then return list end

    for _, nem in pairs(nemTable) do
        if filter == "all" then
            table.insert(list, nem)
        elseif filter == "wanted" and nem.status == "WANTED" then
            table.insert(list, nem)
        elseif filter == "avenged" and nem.status == "AVENGED" then
            table.insert(list, nem)
        end
    end

    table.sort(list, function(a, b)
        if a.status ~= b.status then
            return a.status == "WANTED"
        end
        local tsA = preferUpdatedAt and (a.updatedAt or a.lastEncounter or 0) or (a.lastEncounter or a.updatedAt or 0)
        local tsB = preferUpdatedAt and (b.updatedAt or b.lastEncounter or 0) or (b.lastEncounter or b.updatedAt or 0)
        return tsA > tsB
    end)

    return list
end

-- Registra pasivamente jugadores enemigos vistos en mundo abierto para resolver asesinos si DeathRecap oculta sourceGUID
function PvP:ObserveEnemyPlayer(guid, name, classFile, race, zone)
    local safeGuid = ODD.API and ODD.API.Forever and ODD.API.Forever:SanitizeGUID(guid)
    if not safeGuid or not safeGuid:find("^Player%-") then return end

    local cleanName = ODD.API and ODD.API.Forever and ODD.API.Forever:SanitizeText(name)
    local cleanClass = ODD.API and ODD.API.Forever and ODD.API.Forever:SanitizeText(classFile)
    local cleanRace = ODD.API and ODD.API.Forever and ODD.API.Forever:SanitizeText(race)
    local cleanZone = ODD.API and ODD.API.Forever and ODD.API.Forever:SanitizeText(zone)
    local now = time()

    local existing = observedEnemiesByGuid[safeGuid]
    local rec = existing or { guid = safeGuid }
    rec.name = cleanName or rec.name
    rec.class = (cleanClass and cleanClass ~= "UNKNOWN") and cleanClass or rec.class
    rec.race = (cleanRace and cleanRace ~= "Alianza") and cleanRace or rec.race
    rec.zone = cleanZone or rec.zone
    rec.timestamp = now

    observedEnemiesByGuid[safeGuid] = rec
    if rec.name and rec.name ~= "" then
        local norm = NormalizeMatchName(rec.name)
        if norm ~= "" then
            observedEnemiesByName[norm] = rec
        end
    end
end

local function ResolveEnemyByName(enemyName)
    local cleanName = ODD.API and ODD.API.Forever and ODD.API.Forever:SanitizeText(enemyName)
    if not cleanName or cleanName == "" then return nil end
    local norm = NormalizeMatchName(cleanName)
    if norm == "" then return nil end

    -- 1. Tokens visibles activos
    local tokens = { "target", "targettarget", "focus", "mouseover" }
    for i = 1, 40 do
        table.insert(tokens, "nameplate" .. i)
    end
    for _, tok in ipairs(tokens) do
        if UnitExists(tok) and UnitIsPlayer(tok) and UnitIsEnemy("player", tok) then
            local tokGuid = ODD.API.Forever:SanitizeGUID(UnitGUID(tok))
            local tokName = ODD.API.Forever:GetFullName(tok) or ODD.API.Forever:SanitizeText(UnitName(tok))
            if tokGuid and tokGuid:find("^Player%-") and tokName and IsSamePerson(tokName, cleanName) then
                return { guid = tokGuid, name = tokName }
            end
        end
    end

    -- 2. Caché reciente de asesinos y némesis personales/hermandad ya registrados
    local charDB = ODD.Database and ODD.Database:GetChar()
    local nemTable = charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis
    if nemTable then
        for g, r in pairs(nemTable) do
            if r and r.name and IsSamePerson(r.name, cleanName) and type(g) == "string" and g:find("^Player%-") then
                return { guid = g, name = r.name }
            end
        end
    end

    local globalDB = ODD.Database and ODD.Database:GetGlobal()
    local guildNem = globalDB and globalDB.guildNemesis
    if guildNem then
        for g, r in pairs(guildNem) do
            if r and r.name and IsSamePerson(r.name, cleanName) and type(g) == "string" and g:find("^Player%-") then
                return { guid = g, name = r.name }
            end
        end
    end

    for g, r in pairs(recentKillers) do
        if r and r.name and IsSamePerson(r.name, cleanName) and type(g) == "string" and g:find("^Player%-") then
            return { guid = g, name = r.name }
        end
    end

    local obs = observedEnemiesByName[norm]
    if obs and (time() - (obs.timestamp or 0)) <= 1800 and obs.guid and obs.guid:find("^Player%-") then
        return { guid = obs.guid, name = obs.name or cleanName }
    end

    return nil
end

local function CollectDeathRecapEvents()
    local recapID = (DeathRecapFrame and type(DeathRecapFrame.GetRecapID) == "function") and DeathRecapFrame:GetRecapID() or nil

    if C_DeathRecap and type(C_DeathRecap.GetRecapEvents) == "function" then
        local ok, evs = pcall(C_DeathRecap.GetRecapEvents, recapID)
        if ok and type(evs) == "table" and #evs > 0 then
            return evs
        end
        if recapID ~= nil then
            local okNil, evsNil = pcall(C_DeathRecap.GetRecapEvents)
            if okNil and type(evsNil) == "table" and #evsNil > 0 then
                return evsNil
            end
        end
    end

    if type(GetDeathRecapEvents) == "function" then
        local ok, evs = pcall(GetDeathRecapEvents)
        if ok and type(evs) == "table" and #evs > 0 then
            return evs
        end
    end

    if C_DeathRecap and type(C_DeathRecap.GetMostRecentDeathRecap) == "function" then
        local ok, recap = pcall(C_DeathRecap.GetMostRecentDeathRecap)
        if ok and type(recap) == "table" then
            if type(recap.events) == "table" and #recap.events > 0 then
                return recap.events
            elseif #recap > 0 then
                return recap
            end
        end
    end

    if C_DeathRecap and type(C_DeathRecap.GetKillingBlows) == "function" then
        local ok, blows = pcall(C_DeathRecap.GetKillingBlows)
        if ok and type(blows) == "table" and #blows > 0 then
            return blows
        end
    end

    return nil
end

-- Extrae los datos del enemigo que asestó el killing blow según C_DeathRecap (adaptado a Forever 16001)
local function FindDeathRecapKiller(diedAt, diedGetTime, playerGUID, petGUID, diagEntries)
    local events = CollectDeathRecapEvents()
    if not events then return nil end

    local killerWithOverkill = nil
    local killerAtLethalSlot = nil
    local fallbackPlayerAttacker = nil

    for idx, eventInfo in ipairs(events) do
        if type(eventInfo) == "table" then
            local rawSrcGUID, rawSrcName, rawDstGUID, rawStamp, rawOverkill, rawEvent, rawHideCaster
            local okRead = pcall(function()
                rawSrcGUID = eventInfo.sourceGUID or eventInfo.casterGUID
                rawSrcName = eventInfo.sourceName or eventInfo.casterName
                rawDstGUID = eventInfo.destGUID
                rawStamp = eventInfo.timestamp
                rawOverkill = eventInfo.overkill
                rawEvent = eventInfo.event
                rawHideCaster = eventInfo.hideCaster
            end)

            if okRead then
                local srcGUID = ODD.API.Forever:SanitizeGUID(rawSrcGUID)
                local srcName = ODD.API.Forever:SanitizeText(rawSrcName)
                local dstGUID = ODD.API.Forever:SanitizeGUID(rawDstGUID)
                local stamp = ODD.API.Forever:SanitizeNumber(rawStamp)
                local overkill = ODD.API.Forever:SanitizeNumber(rawOverkill)
                local evType = ODD.API.Forever:SanitizeText(rawEvent)
                local hideCaster = (not ODD.API.Forever:IsSecret(rawHideCaster)) and (rawHideCaster == true)

                local dstValid = true
                if dstGUID then
                    if (petGUID and dstGUID == petGUID) or dstGUID:find("^Pet%-") or dstGUID:find("^Creature%-") then
                        dstValid = false
                    elseif playerGUID and dstGUID ~= playerGUID then
                        dstValid = false
                    end
                end

                local timeValid = true
                if stamp then
                    if stamp > 1000000000 then
                        timeValid = (stamp >= diedAt - 20 and stamp <= diedAt + 20)
                    elseif diedGetTime and stamp > 0 then
                        timeValid = (stamp >= diedGetTime - 20 and stamp <= diedGetTime + 20)
                    end
                end

                local notSelfOrEnv = (evType ~= "ENVIRONMENTAL_DAMAGE")
                    and (not hideCaster)
                    and (not srcGUID or (srcGUID ~= playerGUID and srcGUID ~= petGUID))

                local resolvedGuid = nil
                local resolvedName = srcName
                if dstValid and timeValid and notSelfOrEnv then
                    resolvedGuid = (srcGUID and srcGUID:find("^Player%-")) and srcGUID or nil

                    if not resolvedGuid and srcName then
                        local byName = ResolveEnemyByName(srcName)
                        if byName then
                            resolvedGuid = byName.guid
                            resolvedName = byName.name or srcName
                        end
                    end

                    if resolvedGuid and resolvedGuid ~= playerGUID then
                        local candidate = { guid = resolvedGuid, name = resolvedName, stamp = stamp or 0 }
                        if overkill and overkill >= 0 then
                            if not killerWithOverkill or (candidate.stamp >= killerWithOverkill.stamp) then
                                killerWithOverkill = candidate
                            end
                        elseif idx == 1 and not killerAtLethalSlot then
                            killerAtLethalSlot = candidate
                        elseif not fallbackPlayerAttacker or (candidate.stamp >= fallbackPlayerAttacker.stamp) then
                            fallbackPlayerAttacker = candidate
                        end
                    end
                end

                if diagEntries and idx <= 5 then
                    table.insert(diagEntries, {
                        idx = idx,
                        srcName = srcName or (ODD.API.Forever:IsSecret(rawSrcName) and "<SECRET>" or tostring(rawSrcName)),
                        srcGuid = srcGUID or (ODD.API.Forever:IsSecret(rawSrcGUID) and "<SECRET>" or tostring(rawSrcGUID)),
                        dstGuid = dstGUID or (ODD.API.Forever:IsSecret(rawDstGUID) and "<SECRET>" or tostring(rawDstGUID)),
                        overkill = tostring(overkill),
                        stamp = tostring(stamp),
                        dstValid = dstValid,
                        timeValid = timeValid,
                        notSelfOrEnv = notSelfOrEnv,
                        resolvedGuid = tostring(resolvedGuid),
                    })
                end
            end
        end
    end

    return killerWithOverkill or killerAtLethalSlot or fallbackPlayerAttacker
end

-- Procesa la muerte del jugador y busca al asesino
local function ProcessDeathRecap(ticket, diedAt, diedGetTime, attempt)
    if ticket ~= deathTicket then return end
    if lastDeathRecordedAt > 0 and (time() - lastDeathRecordedAt) < DEATH_DEDUPE_SECONDS then
        return
    end

    -- Cachear enemigos visibles justo al morir para disponer de nombre -> GUID aunque DeathRecap omita GUID
    if ODD.Gnomes and ODD.Gnomes.Tracker and ODD.Gnomes.Tracker.ScanVisible then
        pcall(function() ODD.Gnomes.Tracker:ScanVisible() end)
    end

    local isWorld = PvP:IsWorldPvP()
    local diagEntries = {}
    local playerGUID = ODD.API.Forever:SanitizeGUID(UnitGUID("player"))
    local petGUID = UnitExists("pet") and ODD.API.Forever:SanitizeGUID(UnitGUID("pet")) or nil
    local killer = isWorld and FindDeathRecapKiller(diedAt, diedGetTime, playerGUID, petGUID, diagEntries) or nil

    lastDeathDiag = {
        timestamp = time(),
        attempt = attempt,
        isWorldPvP = isWorld,
        hasRecapEvents = (C_DeathRecap and C_DeathRecap.HasRecapEvents) and select(2, pcall(C_DeathRecap.HasRecapEvents)) or "n/a",
        events = diagEntries,
        chosenGuid = killer and killer.guid or nil,
        chosenName = killer and killer.name or nil,
    }

    -- Regla estricta: Némesis NO aplica en Battlegrounds, Arenas ni Mazmorras/Bandas
    if not isWorld then return end

    -- Si aún no ha llegado el evento y quedan intentos, reintentar (idéntico al timing de GRS)
    if not killer and attempt < 4 and C_Timer and C_Timer.After then
        local wait = ({ 0.35, 0.7, 1.2 })[attempt]
        C_Timer.After(wait, function()
            ProcessDeathRecap(ticket, diedAt, diedGetTime, attempt + 1)
        end)
        return
    end

    if not killer or not killer.guid or not killer.guid:find("^Player%-") or killer.guid == playerGUID then
        return
    end

    lastDeathRecordedAt = time()
    PvP:RecordNemesisKillOnPlayer(killer.guid, killer.name, { fromDeathRecap = true })
end

function PvP:DiagnoseDeathRecap()
    local isWorld = self:IsWorldPvP()
    local diag = lastDeathDiag
    ODD:Log("=== Diagnóstico Némesis / DeathRecap ===")
    print(string.format("  WorldPvP=%s | InInstance=%s | HasRecapEvents=%s",
        tostring(isWorld),
        tostring(IsInInstance and IsInInstance() or false),
        tostring(diag and diag.hasRecapEvents or ((C_DeathRecap and C_DeathRecap.HasRecapEvents) and select(2, pcall(C_DeathRecap.HasRecapEvents)) or "n/a"))))
    if not diag then
        local liveEvents = CollectDeathRecapEvents()
        print(string.format("  Sin muerte capturada aún en sesión. Eventos actuales en C_DeathRecap: %d", liveEvents and #liveEvents or 0))
        return
    end
    print(string.format("  Último intento #%d | Elegido: %s (%s) | Eventos: %d",
        diag.attempt or 0, tostring(diag.chosenName), tostring(diag.chosenGuid), #(diag.events or {})))
    for _, e in ipairs(diag.events or {}) do
        print(string.format("  [%d] src=%s (%s) dst=%s ok=%s t=%s valid=(%s,%s,%s) -> %s",
            e.idx, tostring(e.srcName), tostring(e.srcGuid), tostring(e.dstGuid),
            tostring(e.overkill), tostring(e.stamp),
            tostring(e.dstValid), tostring(e.timeValid), tostring(e.notSelfOrEnv), tostring(e.resolvedGuid)))
    end
end

-- Helper local para refrescar PvPTab de forma segura
local function RefreshPvPUI()
    if ODD.UI and ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then
        ODD.UI.PvPTab:Refresh()
    end
end

-- Registra la muerte del jugador por otro jugador enemigo:
-- si ya era némesis, suma muerte; si es nuevo, lo añade automáticamente a Mis Némesis
function PvP:RecordNemesisKillOnPlayer(killerGUID, killerName)
    if not killerGUID or killerGUID == "" then return end

    local charDB = ODD.Database:GetChar()
    if charDB and charDB.observations and charDB.observations.pvp then
        charDB.observations.pvp.nemesis = charDB.observations.pvp.nemesis or {}
    end
    local nemTable = (charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis)
    local enemyName, enemyClass, enemyRace = ResolveKillerMetadata(killerGUID, killerName)
    local zone = GetZoneText() or "Mundo Abierto"
    local now = time()

    -- Guardar en caché temporal de sesión
    local prevCached = recentKillers[killerGUID]
    recentKillers[killerGUID] = {
        guid = killerGUID,
        name = enemyName,
        class = enemyClass,
        race = enemyRace,
        zone = zone,
        timestamp = now,
        deathsCount = (prevCached and prevCached.deathsCount or 0) + 1,
    }

    local cColor = CLASS_COLORS[enemyClass] or "FFFF4444"
    local nameColored = string.format("|c%s%s|r", cColor, enemyName)

    if nemTable then
        if nemTable[killerGUID] then
            local record = nemTable[killerGUID]
            record.name = enemyName
            record.class = (enemyClass ~= "UNKNOWN") and enemyClass or record.class
            record.race = (enemyRace ~= "Alianza") and enemyRace or record.race
            record.deathsTo = (record.deathsTo or 0) + 1
            record.lastEncounter = now
            record.lastDeathAt = now
            record.zone = zone
            record.status = "WANTED"
            _G["ODDCharacterDB"] = charDB
            RefreshPvPUI()

            local linkLabel = (record.note and record.note ~= "") and "Editar nota" or "Añadir nota"
            local noteLink = BuildNemesisAddLink(killerGUID, enemyName, record.class, record.race, zone, linkLabel)
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r Se ha actualizado a %s en tu lista de némesis (%d-%d). %s",
                nameColored, record.deathsTo, record.killsOn or 0, noteLink))
        else
            nemTable[killerGUID] = {
                guid = killerGUID,
                name = enemyName,
                class = enemyClass,
                race = enemyRace,
                deathsTo = 1,
                killsOn = 0,
                firstEncounter = now,
                lastEncounter = now,
                lastDeathAt = now,
                zone = zone,
                status = "WANTED",
                note = nil,
            }
            PruneNemesisTable(nemTable)
            _G["ODDCharacterDB"] = charDB
            RefreshPvPUI()

            local noteLink = BuildNemesisAddLink(killerGUID, enemyName, enemyClass, enemyRace, zone, "Añadir nota")
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r Se ha añadido a %s a tu lista de némesis. %s",
                nameColored, noteLink))
        end

        if enemyRace and (enemyRace == "Gnome" or enemyRace == "Gnomo") and ODD.Core and ODD.Core.Audio and ODD.Core.Audio.PlayGnomeKilledYouSound then
            local enemySex = nil
            if type(GetPlayerInfoByGUID) == "function" and killerGUID then
                local okSex, _, _, _, _, s = pcall(GetPlayerInfoByGUID, killerGUID)
                if okSex then enemySex = s end
            end
            ODD.Core.Audio:PlayGnomeKilledYouSound(enemySex)
        end

        if ODD.PvP and ODD.PvP.Killstreaks and ODD.PvP.Killstreaks.OnPlayerDeath then
            ODD.PvP.Killstreaks:OnPlayerDeath(enemyName)
        end

        if killerGUID and type(GetGuildInfo) == "function" then
            local tok = nil
            if type(UnitTokenFromGUID) == "function" then
                local okT, t = pcall(UnitTokenFromGUID, killerGUID)
                if okT and t and UnitExists(t) then tok = t end
            end
            if not tok and UnitExists("target") and ODD.API.Forever:SanitizeGUID(UnitGUID("target")) == killerGUID then
                tok = "target"
            end
            if tok then
                local okG, gName = pcall(GetGuildInfo, tok)
                gName = ODD.API.Forever:SanitizeText(gName)
                if okG and gName and gName ~= "" then
                    local gDB = ODD.Database:GetGlobal()
                    if gDB then
                        gDB.enemyGuildDeaths = gDB.enemyGuildDeaths or {}
                        gDB.enemyGuildDeaths[gName] = (gDB.enemyGuildDeaths[gName] or 0) + 1
                        _G["ODDDB"] = gDB
                    end
                end
            end
        end
    end
end

function PvP:GetRecentKiller(guid)
    return guid and recentKillers[guid] or nil
end

function PvP:GetPersonalNemesis(guid)
    local charDB = ODD.Database:GetChar()
    local nemTable = charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis
    return (nemTable and guid) and nemTable[guid] or nil
end

function PvP:GetGuildNemesis(guid)
    local globalDB = ODD.Database:GetGlobal()
    local guildNem = globalDB and globalDB.guildNemesis
    return (guildNem and guid) and guildNem[guid] or nil
end

-- Añade o actualiza un enemigo en la lista personal de Némesis (con nota de lo que hizo)
function PvP:AddOrUpdatePersonalNemesis(info)
    if not info or not info.guid or info.guid == "" then return nil end

    local charDB = ODD.Database:GetChar()
    if not charDB or not charDB.observations or not charDB.observations.pvp then return nil end

    charDB.observations.pvp.nemesis = charDB.observations.pvp.nemesis or {}
    local nemTable = charDB.observations.pvp.nemesis
    local guid = info.guid
    local now = time()

    local cached = recentKillers[guid]
    local enemyName, enemyClass, enemyRace = ResolveKillerMetadata(
        guid,
        info.name or (cached and cached.name),
        info.class or (cached and cached.class),
        info.race or (cached and cached.race)
    )
    local zone = ODD.API.Forever:SanitizeText(info.zone) or (cached and cached.zone) or GetZoneText() or "Mundo Abierto"
    local cleanNote = SanitizeNote(info.note)

    local existing = nemTable[guid]
    if existing then
        existing.name = enemyName
        existing.class = (enemyClass ~= "UNKNOWN") and enemyClass or existing.class
        existing.race = (enemyRace ~= "Alianza") and enemyRace or existing.race
        existing.zone = zone
        existing.lastEncounter = now
        if info.note ~= nil then
            existing.note = cleanNote
        end
        if info.incrementDeath then
            existing.deathsTo = (existing.deathsTo or 0) + 1
            existing.lastDeathAt = now
            existing.status = "WANTED"
        end
    else
        local initialDeaths = tonumber(info.deathsTo) or (cached and cached.deathsCount) or 1
        nemTable[guid] = {
            guid = guid,
            name = enemyName,
            class = enemyClass,
            race = enemyRace,
            deathsTo = initialDeaths,
            killsOn = 0,
            firstEncounter = now,
            lastEncounter = now,
            lastDeathAt = (cached and cached.timestamp) or now,
            zone = zone,
            status = "WANTED",
            note = cleanNote,
        }
    end

    PruneNemesisTable(nemTable)
    _G["ODDCharacterDB"] = charDB
    RefreshPvPUI()

    ODD:Log("|cFFFF0000[NÉMESIS]|r |cFFFFD100%s|r guardado en tu lista de Némesis%s.",
        enemyName, cleanNote and (" (Nota: " .. cleanNote .. ")") or "")

    return nemTable[guid]
end

-- Comparte un némesis con la hermandad (almacena en ODDDB.guildNemesis y envía por canal P2P)
function PvP:ShareNemesisToGuild(guid, noteOverride, fallbackInfo)
    if not guid or guid == "" then return nil end

    local globalDB = ODD.Database:GetGlobal()
    if not globalDB then return nil end
    globalDB.guildNemesis = globalDB.guildNemesis or {}
    globalDB.guildNemesisDismissed = globalDB.guildNemesisDismissed or {}

    local personal = self:GetPersonalNemesis(guid)
    local cached = recentKillers[guid]
    local base = personal or fallbackInfo or cached
    if not base then return nil end

    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myName = pInfo.name or UnitName("player") or "Compañero"
    local myClass = pInfo.className or select(2, UnitClass("player")) or "WARRIOR"
    local now = time()

    local note = (noteOverride ~= nil) and SanitizeNote(noteOverride) or SanitizeNote(base.note)
    if personal and noteOverride ~= nil then
        personal.note = note
        personal.sharedAt = now
        local charDB = ODD.Database:GetChar()
        if charDB then _G["ODDCharacterDB"] = charDB end
    end

    local enemyName, enemyClass, enemyRace = ResolveKillerMetadata(guid, base.name, base.class, base.race)
    local existingGuild = globalDB.guildNemesis[guid]

    local entry = {
        guid = guid,
        name = enemyName,
        class = enemyClass,
        race = enemyRace,
        zone = ODD.API.Forever:SanitizeText(base.zone) or GetZoneText() or "Mundo Abierto",
        note = note,
        reportedBy = myName,
        reportedClass = myClass,
        status = (base.status == "AVENGED") and "AVENGED" or "WANTED",
        deathsTo = tonumber(base.deathsTo) or 1,
        killsOn = tonumber(base.killsOn) or 0,
        avengedBy = base.avengedBy,
        firstReported = (existingGuild and existingGuild.firstReported) or now,
        updatedAt = now,
        lastEncounter = now,
        origin = "Registro propio",
    }

    globalDB.guildNemesis[guid] = entry
    globalDB.guildNemesisDismissed[guid] = nil
    PruneNemesisTable(globalDB.guildNemesis)
    _G["ODDDB"] = globalDB
    RefreshPvPUI()

    if ODD.API.Forever:IsInGuild() then
        if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastNemesis then
            ODD.Network.Sync:BroadcastNemesis(entry, false)
        end
        ODD:Log("|cFF00FFCC[NÉMESIS HERMANDAD]|r Has compartido a |cFFFFD100%s|r con la hermandad.", entry.name)
    else
        ODD:Log("|cFF00FFCC[NÉMESIS]|r Guardado en la lista compartida local (no estás en hermandad para emitirlo).")
    end

    if ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals.RecordNemesisShare then
        ODD.Achievements.Medals:RecordNemesisShare(guid)
    end

    return entry
end

-- Ingresa un némesis recibido de un compañero de hermandad vía P2P
function PvP:IngestGuildNemesis(entry, senderName, isSync)
    if not entry or not entry.guid or entry.guid == "" then return end

    local globalDB = ODD.Database:GetGlobal()
    if not globalDB then return end
    globalDB.guildNemesis = globalDB.guildNemesis or {}
    globalDB.guildNemesisDismissed = globalDB.guildNemesisDismissed or {}

    local incomingTs = tonumber(entry.updatedAt) or time()
    local dismissedAt = tonumber(globalDB.guildNemesisDismissed[entry.guid]) or 0
    if dismissedAt >= incomingTs then
        return
    end

    local existing = globalDB.guildNemesis[entry.guid]
    if existing and (existing.updatedAt or 0) > incomingTs then
        return
    end

    local reporter = ODD.API.Forever:SanitizeText(entry.reportedBy) or senderName or "Compañero"
    local cleanNote = SanitizeNote(entry.note)
    local enemyName = ODD.API.Forever:SanitizeText(entry.name) or "Enemigo"
    local enemyClass = ODD.API.Forever:SanitizeText(entry.class) or "UNKNOWN"
    local enemyRace = ODD.API.Forever:SanitizeText(entry.race) or "Alianza"
    local zone = ODD.API.Forever:SanitizeText(entry.zone) or "Mundo Abierto"
    local status = (entry.status == "AVENGED") and "AVENGED" or "WANTED"

    local isOriginalAuthorUpdate = (not isSync) and existing and existing.reportedBy and IsSamePerson(reporter, existing.reportedBy)
    local mergedNote = cleanNote
    if not mergedNote and not isOriginalAuthorUpdate then
        mergedNote = existing and existing.note
    end

    globalDB.guildNemesis[entry.guid] = {
        guid = entry.guid,
        name = enemyName,
        class = enemyClass,
        race = enemyRace,
        zone = zone,
        note = mergedNote,
        reportedBy = reporter,
        reportedClass = ODD.API.Forever:SanitizeText(entry.reportedClass) or (existing and existing.reportedClass) or "WARRIOR",
        status = status,
        deathsTo = math.max(tonumber(entry.deathsTo) or 1, existing and existing.deathsTo or 1),
        killsOn = math.max(tonumber(entry.killsOn) or 0, existing and existing.killsOn or 0),
        avengedBy = ODD.API.Forever:SanitizeText(entry.avengedBy) or (existing and existing.avengedBy),
        firstReported = (existing and existing.firstReported) or incomingTs,
        updatedAt = incomingTs,
        lastEncounter = incomingTs,
        origin = string.format("Reportado por %s", reporter),
    }

    PruneNemesisTable(globalDB.guildNemesis)
    _G["ODDDB"] = globalDB
    RefreshPvPUI()

    if status == "AVENGED" and ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals.RecordNemesisTeamwork then
        local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
        local avenger = entry.avengedBy or senderName
        if avenger and not IsSamePerson(myName, avenger) then
            local charDB = ODD.Database and ODD.Database:GetChar()
            local pvpObs = charDB and charDB.observations and charDB.observations.pvp
            local hasPersonal = (pvpObs and pvpObs.nemesis and pvpObs.nemesis[entry.guid]) ~= nil
            local hasShared = (pvpObs and pvpObs.nemesisStats and pvpObs.nemesisStats.sharedGuids and pvpObs.nemesisStats.sharedGuids[entry.guid]) == true
            local reportedByMe = IsSamePerson(myName, entry.reportedBy) or (existing and IsSamePerson(myName, existing.reportedBy))
            if hasPersonal or hasShared or reportedByMe then
                ODD.Achievements.Medals:RecordNemesisTeamwork()
            end
        end
    end

    if not isSync and not ODD.Database:GetSetting("muteGuildAnnouncements") then
        local cColor = CLASS_COLORS[enemyClass] or "FFFF4444"
        local enemyColored = string.format("|c%s%s|r", cColor, enemyName)
        if status == "AVENGED" then
            ODD:Log("|cFF00FF00[NÉMESIS HERMANDAD]|r |cFFFFD100%s|r ha abatido al némesis %s.",
                entry.avengedBy or senderName or "Un compañero", enemyColored)
        else
            local viewLink = string.format("|cFF00FFCC|Hitem:ODDNEMVIEW:%s|h[Ver info]|h|r", SanitizeLinkField(entry.guid))
            local noteHint = cleanNote and string.format(" — \"%s\"", cleanNote) or ""
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r |cFFFFD100%s|r compartió un Némesis de Hermandad: %s en |cFFFFFFFF%s|r%s %s",
                reporter, enemyColored, zone, noteHint, viewLink))
        end
    end
end

-- Registra cuando te vengas y abates a un enemigo de la lista de Némesis (personal, hermandad y misiones)
local recentAvenged = {}

function PvP:CheckNemesisAvenged(victimGUID, victimName, victimClass, victimRace)
    -- Regla estricta: Las venganzas de Némesis solo computan en Mundo Abierto (no en BGs ni estancias)
    if not self:IsWorldPvP() or not victimGUID then return end

    local now = time()
    if recentAvenged[victimGUID] and (now - recentAvenged[victimGUID]) < 10 then
        return
    end
    recentAvenged[victimGUID] = now

    local changed = false
    local zone = GetZoneText() or "Mundo Abierto"
    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myName = pInfo.name or UnitName("player") or "Compañero"

    local isPersonal = false
    local personalJustAvenged = false
    local personalKillsOn = 0
    local personalDeathsTo = 0
    local lastDeathAt = nil
    local nemClass = (victimClass and victimClass ~= "UNKNOWN") and victimClass or nil
    local nemRace = (victimRace and victimRace ~= "Alianza") and victimRace or nil
    local wasActiveTarget = false

    -- 1. Comprobar Némesis personal (por GUID o por nombre si fuera necesario)
    local charDB = ODD.Database:GetChar()
    local nemTable = charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis
    local personalKey = (nemTable and nemTable[victimGUID]) and victimGUID or nil
    if not personalKey and nemTable and victimName and victimName ~= "" then
        local normV = NormalizeMatchName(victimName)
        if normV ~= "" then
            for k, r in pairs(nemTable) do
                if r.status ~= "AVENGED" and NormalizeMatchName(r.name) == normV then
                    personalKey = k
                    break
                end
            end
        end
    end

    if nemTable and personalKey and nemTable[personalKey] then
        local record = nemTable[personalKey]
        local wasWanted = (record.status ~= "AVENGED")
        if wasWanted then wasActiveTarget = true end
        isPersonal = true
        record.killsOn = (record.killsOn or 0) + 1
        record.lastEncounter = now
        record.zone = zone
        if nemClass and (not record.class or record.class == "UNKNOWN") then record.class = nemClass end
        if nemRace and (not record.race or record.race == "Alianza") then record.race = nemRace end
        nemClass = nemClass or ((record.class ~= "UNKNOWN") and record.class or nil)
        nemRace = nemRace or ((record.race ~= "Alianza") and record.race or nil)
        personalKillsOn = record.killsOn
        personalDeathsTo = record.deathsTo or 1
        lastDeathAt = record.lastDeathAt

        if record.killsOn >= (record.deathsTo or 1) then
            record.status = "AVENGED"
            if wasWanted then
                personalJustAvenged = true
            end
            ODD:Log("|cFF00FF00[¡VENGANZA CUMPLIDA!]|r Has eliminado a tu némesis |cFFFFD100%s|r (Marcador: %d - %d).",
                record.name or victimName or "Enemigo", record.killsOn, record.deathsTo or 1)
        else
            ODD:Log("|cFFFFD100[REPRESALIA]|r Has abatido a tu némesis %s. Te faltan %d bajas para saldar la deuda.",
                record.name or victimName or "Enemigo", (record.deathsTo or 1) - record.killsOn)
        end
        _G["ODDCharacterDB"] = charDB
        changed = true
    end

    -- 2. Actualizar Misiones de Caza activas sobre este Némesis
    local globalDB = ODD.Database:GetGlobal()
    local guildNem = globalDB and globalDB.guildNemesis
    local resolvedName = victimName or (guildNem and guildNem[victimGUID] and guildNem[victimGUID].name) or (nemTable and personalKey and nemTable[personalKey] and nemTable[personalKey].name)
    local hasRemainingQuest = false
    if ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests.OnNemesisKilled then
        hasRemainingQuest = ODD.Guild.NemesisQuests:OnNemesisKilled(victimGUID, resolvedName, myName)
        if hasRemainingQuest then
            wasActiveTarget = true
        end
    end

    -- 3. Comprobar Némesis de Hermandad (por GUID o por nombre activo)
    local isGuildKill = false
    local isGuildOtherAvenged = false
    local guildKey = (guildNem and guildNem[victimGUID]) and victimGUID or nil
    if not guildKey and guildNem and resolvedName and resolvedName ~= "" then
        local normG = NormalizeMatchName(resolvedName)
        if normG ~= "" then
            for k, r in pairs(guildNem) do
                if r.status ~= "AVENGED" and NormalizeMatchName(r.name) == normG then
                    guildKey = k
                    break
                end
            end
        end
    end

    if guildNem and guildKey and guildNem[guildKey] then
        local gRecord = guildNem[guildKey]
        isGuildKill = true
        if not nemClass or nemClass == "UNKNOWN" then nemClass = gRecord.class end
        if not nemRace or nemRace == "Alianza" then nemRace = gRecord.race end

        if not hasRemainingQuest and gRecord.status ~= "AVENGED" then
            wasActiveTarget = true
            if gRecord.reportedBy and not IsSamePerson(myName, gRecord.reportedBy) then
                isGuildOtherAvenged = true
            end
            gRecord.killsOn = (gRecord.killsOn or 0) + 1
            gRecord.status = "AVENGED"
            gRecord.avengedBy = myName
            gRecord.lastEncounter = now
            gRecord.updatedAt = now
            gRecord.zone = zone
            _G["ODDDB"] = globalDB
            changed = true

            ODD:Log("|cFF00FF00[¡NÉMESIS DE HERMANDAD ABATIDO!]|r Has eliminado al objetivo de hermandad |cFFFFD100%s|r.",
                gRecord.name or resolvedName or "Enemigo")

            if ODD.API.Forever:IsInGuild() and not ODD.Database:GetSetting("muteGuildAnnouncements") then
                if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastNemesis then
                    ODD.Network.Sync:BroadcastNemesis(gRecord, false)
                end
            end
        elseif hasRemainingQuest then
            gRecord.killsOn = (gRecord.killsOn or 0) + 1
            gRecord.status = "WANTED"
            gRecord.lastEncounter = now
            gRecord.updatedAt = now
            gRecord.zone = zone
            _G["ODDDB"] = globalDB
            changed = true
        end
    end

    if (isPersonal or isGuildKill) and ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals.RecordNemesisAvenged then
        local _, resClass, resRace = ResolveKillerMetadata(victimGUID, resolvedName, nemClass, nemRace)
        local radarAt = ODD.Gnomes and ODD.Gnomes.Radar and ODD.Gnomes.Radar.GetRecentAlertTime and ODD.Gnomes.Radar:GetRecentAlertTime(victimGUID)
        ODD.Achievements.Medals:RecordNemesisAvenged({
            guid = victimGUID,
            now = now,
            class = resClass,
            race = resRace,
            isPersonal = isPersonal,
            personalJustAvenged = personalJustAvenged,
            personalKillsOn = personalKillsOn,
            personalDeathsTo = personalDeathsTo,
            lastDeathAt = lastDeathAt,
            isGuildOtherAvenged = isGuildOtherAvenged,
            radarAlertAt = radarAt,
            wasActiveTarget = wasActiveTarget,
        })
    end

    if changed then
        RefreshPvPUI()
    end
end

-- Permite limpiar manualmente o borrar un némesis específico
function PvP:RemoveNemesis(guid)
    local charDB = ODD.Database:GetChar()
    if charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis then
        charDB.observations.pvp.nemesis[guid] = nil
        _G["ODDCharacterDB"] = charDB
        RefreshPvPUI()
    end
end

function PvP:RemoveGuildNemesis(guid)
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.guildNemesis then
        globalDB.guildNemesis[guid] = nil
        globalDB.guildNemesisDismissed = globalDB.guildNemesisDismissed or {}
        globalDB.guildNemesisDismissed[guid] = time()
        _G["ODDDB"] = globalDB
        RefreshPvPUI()
    end
end

-- Limpia todos los némesis personales
function PvP:ClearAllNemesis()
    local charDB = ODD.Database:GetChar()
    if charDB and charDB.observations and charDB.observations.pvp then
        local count = 0
        if charDB.observations.pvp.nemesis then
            for _ in pairs(charDB.observations.pvp.nemesis) do count = count + 1 end
        end
        charDB.observations.pvp.nemesis = {}
        _G["ODDCharacterDB"] = charDB
        ODD:Log("Se han eliminado todos los rivales (%d) de tu lista de Némesis.", count)
        RefreshPvPUI()
    end
end

function PvP:ClearAllGuildNemesis()
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.guildNemesis then
        local count = 0
        globalDB.guildNemesisDismissed = globalDB.guildNemesisDismissed or {}
        local now = time()
        for guid in pairs(globalDB.guildNemesis) do
            count = count + 1
            globalDB.guildNemesisDismissed[guid] = now
        end
        globalDB.guildNemesis = {}
        _G["ODDDB"] = globalDB
        ODD:Log("Se han limpiado %d Némesis de Hermandad de tu vista local.", count)
        RefreshPvPUI()
    end
end

-- Limpia todos los némesis que ya han sido vengados
function PvP:ClearAvengedNemesis()
    local charDB = ODD.Database:GetChar()
    if charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis then
        local removed = 0
        for guid, r in pairs(charDB.observations.pvp.nemesis) do
            if r.status == "AVENGED" then
                charDB.observations.pvp.nemesis[guid] = nil
                removed = removed + 1
            end
        end
        _G["ODDCharacterDB"] = charDB
        ODD:Log("Se han limpiado %d objetivos vengados de tu lista de Némesis.", removed)
        RefreshPvPUI()
    end
end

function PvP:ClearAvengedGuildNemesis()
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.guildNemesis then
        local removed = 0
        globalDB.guildNemesisDismissed = globalDB.guildNemesisDismissed or {}
        local now = time()
        for guid, r in pairs(globalDB.guildNemesis) do
            if r.status == "AVENGED" then
                globalDB.guildNemesis[guid] = nil
                globalDB.guildNemesisDismissed[guid] = now
                removed = removed + 1
            end
        end
        _G["ODDDB"] = globalDB
        ODD:Log("Se han limpiado %d objetivos vengados de la lista de Hermandad.", removed)
        RefreshPvPUI()
    end
end

-- Obtiene la lista filtrada y ordenada de Némesis personales
function PvP:GetNemesisList(filter)
    local charDB = ODD.Database:GetChar()
    local nemTable = (charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis) or {}
    return FilterAndSortNemesis(nemTable, filter, false)
end

-- Obtiene la lista filtrada y ordenada de Némesis de Hermandad
function PvP:GetGuildNemesisList(filter)
    local globalDB = ODD.Database:GetGlobal()
    local nemTable = (globalDB and globalDB.guildNemesis) or {}
    return FilterAndSortNemesis(nemTable, filter, true)
end

-- Consulta si una unidad detectada por el Radar corresponde a un Némesis activo (personal y/o de hermandad)
local function FindActiveNemesisMatch(nemTable, guid, normName)
    if not nemTable then return nil end
    if guid and nemTable[guid] and nemTable[guid].status ~= "AVENGED" then
        return nemTable[guid]
    end
    if normName and normName ~= "" then
        for _, r in pairs(nemTable) do
            if r.status ~= "AVENGED" and NormalizeMatchName(r.name) == normName then
                return r
            end
        end
    end
    return nil
end

-- Clasifica el nivel de amenaza por reincidencia de muertes sufridas ante un Némesis
function PvP:GetThreatTier(deathsTo, killsOn)
    local d = tonumber(deathsTo) or 1
    if d >= 5 then
        return {
            level = 3,
            label = "PRIORIDAD HORDA",
            hex = "FFFF2020",
            border = { 1.0, 0.14, 0.14, 0.98 },
            strip = { 1.0, 0.15, 0.15, 1 },
        }
    elseif d >= 3 then
        return {
            level = 2,
            label = "PELIGRO",
            hex = "FFFF7F00",
            border = { 0.98, 0.46, 0.12, 0.96 },
            strip = { 1.0, 0.50, 0.12, 1 },
        }
    end
    return {
        level = 1,
        label = "RIVAL",
        hex = "FFFFB040",
        border = nil,
        strip = nil,
    }
end

function PvP:GetRadarNemesisInfo(guid, name)
    local normName = NormalizeMatchName(name)
    local charDB = ODD.Database:GetChar()
    local personalTable = charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesis
    local globalDB = ODD.Database:GetGlobal()
    local guildTable = globalDB and globalDB.guildNemesis

    local personalMatch = FindActiveNemesisMatch(personalTable, guid, normName)
    local guildMatch = FindActiveNemesisMatch(guildTable, guid, normName)

    local hasQuest, activeQ = false, nil
    if ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests.HasActiveQuestForEnemy then
        hasQuest, activeQ = ODD.Guild.NemesisQuests:HasActiveQuestForEnemy(guid, name)
        if hasQuest and not guildMatch then
            guildMatch = (guildTable and guid and guildTable[guid]) or {
                guid = guid,
                name = name,
                reportedBy = (activeQ and activeQ.createdBy) or "Misión Activa",
            }
        end
    end

    if not personalMatch and not guildMatch and not activeQ then
        return nil
    end

    local maxDeaths = math.max(
        personalMatch and (tonumber(personalMatch.deathsTo) or 1) or 0,
        guildMatch and (tonumber(guildMatch.deathsTo) or 1) or 0
    )

    return {
        isPersonal = (personalMatch ~= nil),
        isGuild = (guildMatch ~= nil),
        personal = personalMatch,
        guild = guildMatch,
        activeQuest = activeQ,
        threat = self:GetThreatTier(maxDeaths),
    }
end

-- ========================================================
-- INICIALIZACIÓN Y EVENTOS
-- ========================================================
function PvP:Initialize()
    -- Actualización de estadísticas tras muertes con honor
    ODD.Events:Register("PLAYER_PVP_KILLS_CHANGED", function()
        ODD:Debug("Estadísticas PvP actualizadas por PLAYER_PVP_KILLS_CHANGED.")
        if ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then
            ODD.UI.PvPTab:Refresh()
        end
    end)

    -- Fin de campo de batalla verificado
    ODD.Events:Register("PVP_MATCH_COMPLETE", function(event, winner, duration)
        PvP:OnMatchComplete(winner, duration)
    end)

    -- Detección de muerte del jugador para capturar Némesis (deduplicado por ventana de 8s si el cliente dispara PLAYER_DEAD doble)
    ODD.Events:Register("PLAYER_DEAD", function()
        local now = time()
        if lastDeathRecordedAt > 0 and (now - lastDeathRecordedAt) < DEATH_DEDUPE_SECONDS then
            return
        end
        deathTicket = deathTicket + 1
        local gt = (type(GetTime) == "function") and GetTime() or nil
        ProcessDeathRecap(deathTicket, now, gt, 1)
    end)

    -- También enganchar PARTY_KILL para comprobar si la víctima era Némesis (con fallback si targetGUID viene secreto)
    ODD.Events:Register("PARTY_KILL", function(event, attackerGUID, targetGUID)
        local safeT = ODD.API.Forever:SanitizeGUID(targetGUID)
        local resolvedName, resolvedClass, resolvedRace = nil, nil, nil
        local srcTok = nil
        if not safeT then
            local tDead = UnitExists("target") and UnitIsEnemy("player", "target") and (UnitIsDead("target") or UnitIsDeadOrGhost("target"))
            local ptDead = UnitExists("pettarget") and UnitIsEnemy("player", "pettarget") and (UnitIsDead("pettarget") or UnitIsDeadOrGhost("pettarget"))
            if ptDead then
                srcTok = "pettarget"
            elseif tDead then
                srcTok = "target"
            end
            if srcTok then
                safeT = ODD.API.Forever:SanitizeGUID(UnitGUID(srcTok))
            end
        elseif type(UnitTokenFromGUID) == "function" then
            local okTok, tok = pcall(UnitTokenFromGUID, safeT)
            if okTok and tok then
                srcTok = ODD.API.Forever:SanitizeText(tok)
            end
        end
        if srcTok and UnitExists(srcTok) then
            resolvedName = ODD.API.Forever:GetFullName(srcTok) or ODD.API.Forever:SanitizeText(UnitName(srcTok))
            local _, cls = UnitClass(srcTok)
            local locR, engR = UnitRace(srcTok)
            resolvedClass = ODD.API.Forever:SanitizeText(cls)
            resolvedRace = ODD.API.Forever:SanitizeText(engR) or ODD.API.Forever:SanitizeText(locR)

            if UnitIsPlayer(srcTok) then
                local gName = nil
                if type(GetGuildInfo) == "function" then
                    local okG, gn = pcall(GetGuildInfo, srcTok)
                    gn = ODD.API.Forever:SanitizeText(gn)
                    if okG and gn and gn ~= "" then gName = gn end
                end
                local gDB = ODD.Database:GetGlobal()
                if gDB then
                    if gName then
                        gDB.enemyGuildKills = gDB.enemyGuildKills or {}
                        gDB.enemyGuildKills[gName] = (gDB.enemyGuildKills[gName] or 0) + 1
                    end
                    if resolvedRace ~= "Gnome" and resolvedRace ~= "Gnomo" then
                        gDB.guildHistory = gDB.guildHistory or {}
                        local pName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Tú"
                        local _, pClass = UnitClass("player")
                        table.insert(gDB.guildHistory, 1, {
                            killerName = pName,
                            killerClass = pClass or "WARRIOR",
                            victimName = resolvedName or "Enemigo",
                            victimClass = resolvedClass or "WARRIOR",
                            victimRace = resolvedRace or "Alianza",
                            victimLevel = UnitLevel(srcTok) or 0,
                            victimGuild = gName,
                            zone = (GetRealZoneText and GetRealZoneText()) or "",
                            timestamp = time(),
                            isGnome = false,
                        })
                        while #gDB.guildHistory > 50 do table.remove(gDB.guildHistory) end
                    end
                    _G["ODDDB"] = gDB
                end
                if ODD.PvP and ODD.PvP.Killstreaks and ODD.PvP.Killstreaks.OnPlayerKill then
                    ODD.PvP.Killstreaks:OnPlayerKill(safeT, resolvedName)
                end
            end
        end
        if safeT then
            PvP:CheckNemesisAvenged(safeT, resolvedName, resolvedClass, resolvedRace)
        end
    end)

    ODD:Debug("Módulo PvP Tracker inicializado con límite de 50 rivales y purga de vengados.")
end
