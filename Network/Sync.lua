local addonName, addonTable = ...
local ODD = addonTable.ODD

local Sync = {}
ODD.Network.Sync = Sync

-- Historial de mensajes recientes recibidos para evitar duplicados (sender:msgId)
local seenMessages = {}
local presenceList = {} -- miembros con ODD detectados online
local versionWarned = false -- flag para alertar de versión desactualizada solo una vez por sesión
local lastGossipTime = 0 -- control de frecuencia de réplica de caché global
local lastNemGossipTime = 0 -- control de frecuencia de réplica de némesis y misiones de hermandad
local lastQuestReqTime = -999 -- control de frecuencia de solicitud de misiones propias al conectar
local lastQuestReqReply = {} -- control de tormentas al responder QREQ por solicitante

local function SplitCaretPayload(payload)
    local parts = {}
    local startIdx = 1
    while true do
        local pos = payload:find("^", startIdx, true)
        if not pos then
            table.insert(parts, payload:sub(startIdx))
            break
        end
        table.insert(parts, payload:sub(startIdx, pos - 1))
        startIdx = pos + 1
    end
    return parts
end

local function CleanNemField(val)
    local s = tostring(val or "")
    return s:gsub("[%c|\r\n]", " "):gsub("%^", " "):match("^%s*(.-)%s*$") or ""
end

local function TrimUTF8Bytes(str, maxBytes)
    if not str or #str <= maxBytes then return str or "" end
    local cut = maxBytes
    while cut > 0 do
        local b = string.byte(str, cut)
        if b < 128 or b >= 192 then
            if b >= 192 then cut = cut - 1 end
            break
        end
        cut = cut - 1
    end
    return str:sub(1, math.max(0, cut))
end

-- Helper semántico para comparar versiones (ej: "0.3.10-alpha" vs "0.3.9-alpha")
-- Devuelve 1 si verA > verB, -1 si verA < verB, 0 si son iguales
local function CompareVersions(verA, verB)
    if not verA or not verB then return 0 end
    if verA == verB then return 0 end

    local function parse(vStr)
        local major, minor, patch, pre = tostring(vStr):match("^(%d+)%.(%d+)%.(%d+)-?(%w*)")
        return tonumber(major) or 0, tonumber(minor) or 0, tonumber(patch) or 0, pre or ""
    end

    local majA, minA, patA = parse(verA)
    local majB, minB, patB = parse(verB)

    if majA ~= majB then return (majA > majB) and 1 or -1 end
    if minA ~= minB then return (minA > minB) and 1 or -1 end
    if patA ~= patB then return (patA > patB) and 1 or -1 end
    return 0
end

function Sync:Initialize()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        C_ChatInfo.RegisterAddonMessagePrefix(ODD.Network.Protocol.PREFIX)
    elseif _G["RegisterAddonMessagePrefix"] then
        _G["RegisterAddonMessagePrefix"](ODD.Network.Protocol.PREFIX)
    end

    ODD.Events:Register("CHAT_MSG_ADDON", function(event, prefix, text, channel, sender)
        if prefix ~= ODD.Network.Protocol.PREFIX then return end
        Sync:OnMessageReceived(text, channel, sender)
    end)

    ODD:Debug("Módulo de Red y Sincronización inicializado.")
end

-- Envía HELLO con presencia y versión de ODD con jitter aleatorio
function Sync:BroadcastHello(delaySeconds)
    delaySeconds = delaySeconds or (math.random(1, 5)) -- Jitter de 1 a 5s

    C_Timer.After(delaySeconds, function()
        if not ODD.API.Forever:IsInGuild() then return end
        if not ODD.Database:GetSetting("sharePresence") then return end

        local pInfo = ODD.API.Forever:GetPlayerInfo()
        local data = {
            ver = ODD.version,
            cls = pInfo.className,
            lvl = pInfo.level,
        }
        
        -- Añadir main o rol si está configurado compartir perfil
        if ODD.Database:GetSetting("shareProfile") then
            local profile = ODD.Guild.Profiles:GetLocalProfile()
            if profile.mainCharacter then data.main = profile.mainCharacter end
            if profile.customRole then data.role = profile.customRole end
            if ODD.Achievements and ODD.Achievements.Rankings and ODD.Achievements.Rankings.GetSelectedTitleId then
                local selTid = ODD.Achievements.Rankings:GetSelectedTitleId()
                if selTid and selTid ~= "auto" then
                    data.tid = selTid
                end
            end
            if ODD.Achievements and ODD.Achievements.Rankings and ODD.Achievements.Rankings.GetSelectedFrameId then
                local selFid = ODD.Achievements.Rankings:GetSelectedFrameId()
                if selFid and selFid ~= "auto" then
                    data.fid = selFid
                end
            end
        end

        -- Añadir estadísticas de bajas del Gnomómetro, puntos de logro y top zonas si está configurado compartir estadísticas
        if ODD.Database:GetSetting("shareStats") then
            local charDB = ODD.Database:GetChar()
            if charDB and charDB.observations and charDB.observations.gnomes then
                data.gk = charDB.observations.gnomes.kills or 0

                -- Calcular las 2 zonas más frecuentes del jugador para el mapa de zonas calientes colectivo
                local zoneCounts = {}
                local records = charDB.observations.gnomes.records or {}
                for _, r in ipairs(records) do
                    local z = r.zone or "Desconocida"
                    zoneCounts[z] = (zoneCounts[z] or 0) + 1
                end
                local sortedZones = {}
                for zName, count in pairs(zoneCounts) do
                    table.insert(sortedZones, { name = zName, count = count })
                end
                table.sort(sortedZones, function(a, b) return a.count > b.count end)

                local topList = {}
                for idx = 1, math.min(2, #sortedZones) do
                    table.insert(topList, string.format("%s:%d", sortedZones[idx].name, sortedZones[idx].count))
                end
                if #topList > 0 then
                    data.tz = table.concat(topList, ";")
                end
            end
            if ODD.Achievements and ODD.Achievements.Medals then
                data.ap = ODD.Achievements.Medals:GetPlayerAchievementPoints()
            end
            if charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesisStats then
                local nst = charDB.observations.pvp.nemesisStats
                data.na = (tonumber(nst.personalAvenged) or 0) + (tonumber(nst.guildAvenged) or 0)
                data.nq = tonumber(nst.questsCompleted) or 0
            end
        end

        -- Añadir bajas de contratos semanales para sincronización P2P
        -- Limitamos a un máximo de 1-2 firmas recientes por contrato para no saturar el cable (250 bytes)
        if ODD.Guild and ODD.Guild.Contracts then
            local store = ODD.Guild.Contracts:EnsureStorage()
            local weekID = ODD.Guild.Contracts:GetCurrentWeekID()
            if store and (next(store.zoneKills or {}) or next(store.classKills or {})) then
                data.cw = weekID
                -- Serializar como mucho 1 firma por contrato en el HELLO para mantener el paquete ultraligero
                local zSigs = {}
                for sig, _ in pairs(store.zoneKills or {}) do
                    table.insert(zSigs, sig)
                    if #zSigs >= 1 then break end
                end
                if #zSigs > 0 then data.czk = table.concat(zSigs, "|") end

                local cSigs = {}
                for sig, _ in pairs(store.classKills or {}) do
                    table.insert(cSigs, sig)
                    if #cSigs >= 1 then break end
                end
                if #cSigs > 0 then data.cck = table.concat(cSigs, "|") end
            end
        end

        local codec, encoded = ODD.Network.Codec:Encode(data)
        local msgId = ODD.Network.Protocol:GenerateMsgId()
        local line = ODD.Network.Protocol:FormatLine("HELLO", msgId, "*", codec, encoded)

        -- Si la línea empaquetada excede el límite de cable (por ejemplo si el codec CB1/Base64 infla el tamaño),
        -- forzamos fallback al serializador plano 'S1' para garantizar que viaje en un único paquete seguro
        if #line > ODD.Network.Protocol.MAX_WIRE_BYTES and codec ~= "S1" then
            local _, s1Encoded = ODD.Network.Codec:EncodeSimple(data)
            local fallbackLine = ODD.Network.Protocol:FormatLine("HELLO", msgId, "*", "S1", s1Encoded)
            if #fallbackLine <= ODD.Network.Protocol.MAX_WIRE_BYTES then
                line = fallbackLine
            end
        end

        -- Saneamiento preventivo de seguridad: asegurar que line jamás exceda MAX_WIRE_BYTES (250 bytes)
        if #line > ODD.Network.Protocol.MAX_WIRE_BYTES then
            -- 1. Intentar primero con S1 sin contratos
            data.czk = nil
            data.cck = nil
            data.cw = nil
            local _, s1NoContracts = ODD.Network.Codec:EncodeSimple(data)
            local trimmedLine = ODD.Network.Protocol:FormatLine("HELLO", msgId, "*", "S1", s1NoContracts)
            if #trimmedLine <= ODD.Network.Protocol.MAX_WIRE_BYTES then
                line = trimmedLine
            else
                -- 2. Si todavía excediera (por nombres o zonas excesivamente largas), podar campos secundarios no críticos
                data.tz = nil
                data.main = nil
                data.role = nil
                local _, minimalEncoded = ODD.Network.Codec:EncodeSimple(data)
                line = ODD.Network.Protocol:FormatLine("HELLO", msgId, "*", "S1", minimalEncoded)
            end
        end

        ODD.Network.Queue:Enqueue(line, "GUILD")
        ODD:Debug("Enviado anuncio de presencia HELLO.")
    end)
end

-- Réplica de Caché Gossip P2P: Envía a la hermandad las filas de miembros que
-- tenemos en nuestra base de datos local y que podrían faltarle a otros
function Sync:BroadcastGossipCache(targetRequester)
    if not ODD.API.Forever:IsInGuild() then return end
    local globalDB = ODD.Database:GetGlobal()
    if not globalDB or not globalDB.profiles then return end

    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
    local myShort = Ambiguate(myName or "", "none"):lower()

    local batch = {}
    local currentLen = 0

    local function FlushBatch()
        if #batch == 0 then return end
        local payload = table.concat(batch, "#")
        local msgId = ODD.Network.Protocol:GenerateMsgId()
        -- Siempre enviar con target "*" a nivel de hermandad para evitar rechazos de nombres cortos/apellidos
        local line = ODD.Network.Protocol:FormatLine("GOSSIP", msgId, "*", "RAW", payload)
        ODD.Network.Queue:Enqueue(line, "GUILD")
        batch = {}
        currentLen = 0
    end

    for name, p in pairs(globalDB.profiles) do
        local clean = Ambiguate(name, "none"):lower()
        if clean ~= myShort and ((p.gnomeKills and p.gnomeKills > 0) or (p.achievementPoints and p.achievementPoints > 0)) then
            -- Formato compacto: Nombre=Clase,Bajas,Puntos,UpdatedAt
            local entry = string.format("%s=%s,%d,%d,%d", name, p.className or "WARRIOR", p.gnomeKills or 0, p.achievementPoints or 0, p.updatedAt or 0)
            -- Límite conservador de 120 bytes para que nunca exceda el cable format
            if (currentLen + #entry + 2) > 120 then
                FlushBatch()
            end
            table.insert(batch, entry)
            currentLen = currentLen + #entry + 1
        end
    end
    FlushBatch()
end

-- Emite un Némesis de Hermandad a través del canal addon sin exceder 250 bytes
function Sync:BroadcastNemesis(entry, isSync, target)
    if not entry or not entry.guid or not ODD.API.Forever:IsInGuild() then return end

    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local tgt = target or "*"
    local statusCode = (entry.status == "AVENGED") and "A" or "W"
    local syncFlag = isSync and "1" or "0"

    local baseFields = {
        CleanNemField(entry.guid),
        CleanNemField(entry.name),
        CleanNemField(entry.class or "UNKNOWN"),
        CleanNemField(entry.race or "Alianza"),
        CleanNemField(entry.zone or "Mundo Abierto"),
        CleanNemField(entry.reportedBy or "Compañero"),
        statusCode,
        tostring(tonumber(entry.updatedAt) or time()),
        tostring(tonumber(entry.deathsTo) or 1),
        tostring(tonumber(entry.killsOn) or 0),
        CleanNemField(entry.avengedBy or ""),
        syncFlag,
    }

    local noteStr = CleanNemField(entry.note or "")
    local basePrefix = table.concat(baseFields, "^") .. "^"
    local headerProbe = ODD.Network.Protocol:FormatLine("NEM", msgId, tgt, "RAW", basePrefix)
    local maxNoteBytes = ODD.Network.Protocol.MAX_WIRE_BYTES - #headerProbe
    if maxNoteBytes < 0 then maxNoteBytes = 0 end

    if #noteStr > maxNoteBytes then
        if maxNoteBytes >= 4 then
            noteStr = TrimUTF8Bytes(noteStr, maxNoteBytes - 3) .. "..."
        else
            noteStr = ""
        end
    end

    local payload = basePrefix .. noteStr
    local line = ODD.Network.Protocol:FormatLine("NEM", msgId, tgt, "RAW", payload)
    if #line <= ODD.Network.Protocol.MAX_WIRE_BYTES then
        ODD.Network.Queue:Enqueue(line, "GUILD")
        ODD:Debug("Emitido NEM (%s) isSync=%s (%d bytes)", entry.name or "?", syncFlag, #line)
    end
end

-- Réplica Gossip de Némesis de Hermandad (activos o vengados recientemente, máx. 8 para no saturar el canal)
function Sync:BroadcastGuildNemesisCache(targetRequester)
    if not ODD.API.Forever:IsInGuild() then return end
    if not ODD.PvP or not ODD.PvP.Tracker or not ODD.PvP.Tracker.GetGuildNemesisList then return end

    local list = ODD.PvP.Tracker:GetGuildNemesisList("all")
    local now = time()
    local sent = 0
    for i = 1, #list do
        local item = list[i]
        if item.status == "WANTED" or (now - (item.updatedAt or 0)) < 86400 then
            self:BroadcastNemesis(item, true, "*")
            sent = sent + 1
            if sent >= 8 then break end
        end
    end
end

-- Emite una Misión de Caza sobre Némesis de Hermandad sin exceder 250 bytes
function Sync:BroadcastGuildQuest(quest, isSync, target)
    if not quest or not quest.id or not ODD.API.Forever:IsInGuild() then return end

    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local tgt = target or "*"
    local statusCode = "A"
    if quest.status == "COMPLETED" then
        statusCode = "C"
    elseif quest.status == "CANCELLED" then
        statusCode = "D"
    elseif quest.status == "PAID_CLOSED" then
        statusCode = "P"
    end
    local syncFlag = isSync and "1" or "0"

    local baseFields = {
        CleanNemField(quest.id),
        CleanNemField(quest.enemyGuid),
        CleanNemField(quest.enemyName),
        CleanNemField(quest.enemyClass or "UNKNOWN"),
        CleanNemField(quest.enemyRace or "Alianza"),
        tostring(tonumber(quest.targetKills) or 1),
        tostring(tonumber(quest.currentKills) or 0),
        statusCode,
        CleanNemField(quest.createdBy or "Compañero"),
        tostring(tonumber(quest.createdAt) or time()),
        tostring(tonumber(quest.updatedAt) or time()),
        tostring(tonumber(quest.lastKillAt) or 0),
        CleanNemField(quest.completedBy or ""),
        syncFlag,
    }

    local rewardStr = CleanNemField(quest.reward or "Gloria de la Horda")
    local basePrefix = table.concat(baseFields, "^") .. "^"
    local headerProbe = ODD.Network.Protocol:FormatLine("QST", msgId, tgt, "RAW", basePrefix)
    local maxRewardBytes = ODD.Network.Protocol.MAX_WIRE_BYTES - #headerProbe
    if maxRewardBytes < 0 then maxRewardBytes = 0 end

    if #rewardStr > maxRewardBytes then
        if maxRewardBytes >= 4 then
            rewardStr = TrimUTF8Bytes(rewardStr, maxRewardBytes - 3) .. "..."
        else
            rewardStr = ""
        end
    end

    local line = ODD.Network.Protocol:FormatLine("QST", msgId, tgt, "RAW", basePrefix .. rewardStr)
    if #line <= ODD.Network.Protocol.MAX_WIRE_BYTES then
        ODD.Network.Queue:Enqueue(line, "GUILD")
        ODD:Debug("Emitido QST (%s) isSync=%s (%d bytes)", quest.id, syncFlag, #line)
    end
end

-- Réplica Gossip de Misiones de Hermandad (activas o completadas en las últimas 24h, máx. 6)
function Sync:BroadcastGuildQuestsCache(targetRequester)
    if not ODD.API.Forever:IsInGuild() then return end
    if not ODD.Guild or not ODD.Guild.NemesisQuests or not ODD.Guild.NemesisQuests.GetQuestsList then return end

    local list = ODD.Guild.NemesisQuests:GetQuestsList("all")
    local now = time()
    local sent = 0
    for i = 1, #list do
        local q = list[i]
        if q.status == "ACTIVE" or (now - (q.updatedAt or 0)) < 86400 then
            self:BroadcastGuildQuest(q, true, "*")
            sent = sent + 1
            if sent >= 6 then break end
        end
    end
end

-- Solicita al resto de la hermandad el estado actual de las misiones creadas por este jugador (al conectar)
function Sync:RequestMyQuestsSync(delaySeconds, force)
    if not ODD.API.Forever:IsInGuild() then return false end
    local now = GetTime()
    if not force and (now - lastQuestReqTime) < 60 then return false end
    lastQuestReqTime = now

    local function dispatchRequest()
        if not ODD.API.Forever:IsInGuild() then return end

        if ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests.NotifyPendingCreatorQuests then
            ODD.Guild.NemesisQuests:NotifyPendingCreatorQuests()
        end

        local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or ""
        local payload = CleanNemField(myName)
        local msgId = ODD.Network.Protocol:GenerateMsgId()
        local line = ODD.Network.Protocol:FormatLine("QREQ", msgId, "*", "RAW", payload)
        if #line <= ODD.Network.Protocol.MAX_WIRE_BYTES then
            ODD.Network.Queue:Enqueue(line, "GUILD")
            ODD:Debug("Emitido QREQ para comprobar misiones propias (%s)", payload)
        end
    end

    local delay = tonumber(delaySeconds) or (math.random(35, 55) / 10)
    if delay <= 0 then
        dispatchRequest()
    else
        C_Timer.After(delay, dispatchRequest)
    end
    return true
end

-- Responde únicamente con las misiones (activas o completadas, sin límite 24h) cuyo creador sea requesterName
function Sync:BroadcastQuestsForCreator(creatorName, targetRequester)
    if not ODD.API.Forever:IsInGuild() then return end
    if not creatorName or creatorName == "" then return end
    if not ODD.Guild or not ODD.Guild.NemesisQuests or not ODD.Guild.NemesisQuests.GetQuestsForCreator then return end

    local list = ODD.Guild.NemesisQuests:GetQuestsForCreator(creatorName, 6)
    for i = 1, #list do
        self:BroadcastGuildQuest(list[i], true, targetRequester or "*")
    end
end

-- Emite anuncio de baja mortal a través del canal de addon silencioso
function Sync:BroadcastKill(killRecord, totalKills)
    if not ODD.API.Forever:IsInGuild() then return end

    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myClass = pInfo.classFile or select(2, UnitClass("player")) or "WARRIOR"
    local myFullName = pInfo.name or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Desconocido"

    local data = {
        k = myFullName,
        kc = myClass,
        v = killRecord.victimName or "Gnomo",
        vc = killRecord.victimClass or "MAGE",
        vl = tostring(killRecord.victimLevel or "??"),
        z = killRecord.zone or "Mundo Abierto",
        tk = totalKills or 1,
    }

    local codec, encoded = ODD.Network.Codec:EncodeSimple(data)
    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local line = ODD.Network.Protocol:FormatLine("KILL", msgId, "*", codec, encoded)
    if #line > ODD.Network.Protocol.MAX_WIRE_BYTES then
        data.z = TrimUTF8Bytes(data.z, 24)
        data.v = TrimUTF8Bytes(data.v, 24)
        codec, encoded = ODD.Network.Codec:EncodeSimple(data)
        line = ODD.Network.Protocol:FormatLine("KILL", msgId, "*", codec, encoded)
    end
    ODD.Network.Queue:Enqueue(line, "GUILD")

    -- Imprimir también en el chat local propio si no tiene anuncios silenciados
    if not ODD.Database:GetSetting("muteGuildAnnouncements") then
        self:DisplayKillInChat(data.k, data.kc, data.v, data.vc, data.vl, data.z, data.tk, true)
    end
end

-- Emite anuncio de logro desbloqueado a través del canal de addon silencioso
local function ShowSOSAlert(sender, zone, x, y, note)
    local alert = _G["ODD_SOSAlertFrame"]
    if not alert then
        alert = CreateFrame("Frame", "ODD_SOSAlertFrame", UIParent)
        alert:SetSize(420, 102)
        alert:SetPoint("TOP", UIParent, "TOP", 0, -110)
        alert:SetFrameStrata("DIALOG")
        if ODD.UI and ODD.UI.Components and ODD.UI.Components.ApplyRoundedSurface then
            ODD.UI.Components:ApplyRoundedSurface(alert, 8, {
                bgColor = { 0.09, 0.08, 0.12, 0.96 },
                borderColor = { 1.0, 0.50, 0.10, 0.92 },
            })
        end

        local title = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", alert, "TOP", 0, -14)
        title:SetWidth(360)
        title:SetJustifyH("CENTER")
        alert.title = title

        local body = alert:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        body:SetPoint("TOP", title, "BOTTOM", 0, -10)
        body:SetWidth(388)
        body:SetJustifyH("CENTER")
        if body.SetSpacing then body:SetSpacing(4) end
        alert.body = body

        local close = ODD.UI.Components:CreateNativeButton(alert, "X", 22, 22)
        close:SetPoint("TOPRIGHT", alert, "TOPRIGHT", -8, -8)
        if close.label then
            close.label:ClearAllPoints()
            close.label:SetPoint("CENTER", close, "CENTER", 0, 0)
        end
        close:SetScript("OnClick", function() alert:Hide() end)
    end

    local coordStr = (x and y and (x > 0 or y > 0)) and string.format(" (%.1f, %.1f)", x, y) or ""
    alert.title:SetText(string.format("|cFFFF3333[SOS HERMANDAD]|r |cFFFFD100%s|r", sender or "Compañero"))
    local msgText = string.format("Zona: |cFF00FFCC%s%s|r", zone or "Desconocida", coordStr)
    if note and note ~= "" then
        msgText = msgText .. "\n" .. note
    end
    alert.body:SetText(msgText)
    alert:Show()

    if ODD.Audio and ODD.Audio.PlayNemesisWarningSound then
        ODD.Audio:PlayNemesisWarningSound(false)
    elseif PlaySound then
        pcall(PlaySound, 8959)
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(12, function()
            if alert and alert:IsShown() then alert:Hide() end
        end)
    end
end

function Sync:BroadcastSOS(zone, x, y, note)
    if not ODD.API.Forever:IsInGuild() then return end
    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myFullName = pInfo.name or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Compañero"
    local data = {
        p = myFullName,
        z = zone or "Desconocida",
        x = x or 0,
        y = y or 0,
        n = note or "",
        t = time(),
    }
    local codec, encoded = ODD.Network.Codec:EncodeSimple(data)
    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local line = ODD.Network.Protocol:FormatLine("SOS", msgId, "*", codec, encoded)
    if #line > ODD.Network.Protocol.MAX_WIRE_BYTES then
        data.n = TrimUTF8Bytes(data.n, 48)
        data.z = TrimUTF8Bytes(data.z, 28)
        codec, encoded = ODD.Network.Codec:EncodeSimple(data)
        line = ODD.Network.Protocol:FormatLine("SOS", msgId, "*", codec, encoded)
    end
    ODD.Network.Queue:Enqueue(line, "GUILD")
    ShowSOSAlert(myFullName, data.z, data.x, data.y, data.n)
    if type(SendChatMessage) == "function" then
        local coordStr = (data.x > 0 or data.y > 0) and string.format(" (%.1f, %.1f)", data.x, data.y) or ""
        local chatMsg = string.format("[SOS ODD] %s%s: %s", data.z, coordStr, data.n)
        pcall(SendChatMessage, chatMsg, "GUILD")
    end
    ODD:Log("|cFFFF3333[SOS enviado]|r %s (%.1f, %.1f) %s", data.z, data.x, data.y, data.n)
end

function Sync:BroadcastDuel(winner, loser)
    if not ODD.API.Forever:IsInGuild() then return end
    if not winner or not loser then return end
    local data = { w = winner, l = loser, t = time() }
    local codec, encoded = ODD.Network.Codec:EncodeSimple(data)
    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local line = ODD.Network.Protocol:FormatLine("DUEL", msgId, "*", codec, encoded)
    ODD.Network.Queue:Enqueue(line, "GUILD")
end

function Sync:BroadcastKillstreak(mode, streak, killerName)
    if not ODD.API.Forever:IsInGuild() then return end
    if ODD.Database:GetSetting("muteGuildAnnouncements") then return end
    local s = tonumber(streak) or 0
    if s < 3 then return end
    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myFullName = pInfo.name or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Compañero"
    local myClass = pInfo.classFile or select(2, UnitClass("player")) or "WARRIOR"
    local data = {
        p = myFullName,
        c = myClass,
        m = mode or "UP",
        s = s,
        k = killerName or "",
        t = time(),
    }
    local codec, encoded = ODD.Network.Codec:EncodeSimple(data)
    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local line = ODD.Network.Protocol:FormatLine("STREAK", msgId, "*", codec, encoded)
    ODD.Network.Queue:Enqueue(line, "GUILD")
end

function Sync:BroadcastAchievement(achievementId, achievementName, points)
    if not ODD.API.Forever:IsInGuild() then return end

    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myClass = pInfo.classFile or select(2, UnitClass("player")) or "WARRIOR"
    local myFullName = pInfo.name or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Desconocido"

    local data = {
        p = myFullName,
        pc = myClass,
        aid = achievementId or "gnome_1",
        an = achievementName or "Logro",
        pts = points or 10,
        t = time(),
    }

    local codec, encoded = ODD.Network.Codec:EncodeSimple(data)
    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local line = ODD.Network.Protocol:FormatLine("ACHIEVE", msgId, "*", codec, encoded)
    if #line > ODD.Network.Protocol.MAX_WIRE_BYTES then
        data.an = TrimUTF8Bytes(data.an, 28)
        codec, encoded = ODD.Network.Codec:EncodeSimple(data)
        line = ODD.Network.Protocol:FormatLine("ACHIEVE", msgId, "*", codec, encoded)
    end
    ODD.Network.Queue:Enqueue(line, "GUILD")

    -- Imprimir en el chat local propio con enlace interactivo si no está silenciado
    if not ODD.Database:GetSetting("muteGuildAnnouncements") then
        self:DisplayAchievementInChat(data.p, data.pc, data.aid, data.an, data.pts, data.t, true)
    end
end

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

function Sync:DisplayKillInChat(killer, killerClass, victim, victimClass, victimLvl, zone, totalKills, isSelf)
    local kColor = CLASS_COLORS[killerClass] or "FFFFFFFF"
    local vColor = CLASS_COLORS[victimClass] or "FFFFFFFF"
    local killerStr = string.format("|c%s%s|r", kColor, killer)
    local victimStr = string.format("|c%s%s (%s Nivel %s)|r", vColor, victim, victimClass or "?", tostring(victimLvl or "?"))

    local outMsg = string.format("|cFFFF8000[ODD]|r %s ha desalojado a %s en |cFFFFFFFF%s|r. |cFF00FF00(Total: %d)|r",
        killerStr, victimStr, zone or "Mundo Abierto", tonumber(totalKills) or 1)

    DEFAULT_CHAT_FRAME:AddMessage(outMsg)
end

function Sync:DisplayAchievementInChat(playerName, playerClass, achId, achName, points, timestamp, isSelf)
    local pColor = CLASS_COLORS[playerClass] or "FFFFFFFF"
    local playerStr = string.format("|c%s%s|r", pColor, playerName)
    local t = timestamp or time()
    
    -- Enlace interactivo con protocolo nativo de WoW: |Hitem:ODDACH:id:points:player:timestamp|h[Nombre del logro]|h
    local achLink = string.format("|cFF00FFCC|Hitem:ODDACH:%s:%d:%s:%d|h[%s]|h|r", tostring(achId), tonumber(points) or 10, playerName or "Compañero", t, achName or "Logro")

    local outMsg = string.format("|cFFFF8000[ODD]|r %s ha conseguido el logro %s |cFFFFD100(+%d pts)|r",
        playerStr, achLink, tonumber(points) or 10)

    DEFAULT_CHAT_FRAME:AddMessage(outMsg)
end

-- Solicitud de sincronización de hermandad
local lastWindowSyncTime = 0

function Sync:RequestGuildSync()
    if not ODD.API.Forever:IsInGuild() then return end

    local now = GetTime()
    -- Throttle de seguridad: como máximo 1 ráfaga cada 3 segundos si el usuario abre y cierra la ventana rápidamente
    if (now - lastWindowSyncTime) < 3 then
        return
    end
    lastWindowSyncTime = now

    ODD:Debug("Sincronización en vivo activada.")
    -- 1. Emitir nuestro estado actual de inmediato
    self:BroadcastHello(0)

    -- 2. Emitir solicitud de ping (REQ) para que todos los compañeros online respondan con sus datos actuales
    local msgId = ODD.Network.Protocol:GenerateMsgId()
    local line = ODD.Network.Protocol:FormatLine("REQ", msgId, "*", "RAW", "SYNC")
    ODD.Network.Queue:Enqueue(line, "GUILD")
end

function Sync:TriggerManualSync()
    if not ODD.API.Forever:IsInGuild() then
        ODD:Log("No estás en una hermandad para sincronizar.")
        return
    end

    local globalDB = ODD.Database:GetGlobal()
    local count = 0
    if globalDB and globalDB.profiles then
        for _ in pairs(globalDB.profiles) do count = count + 1 end
    end
    ODD:Log("Sincronizando con la hermandad... (%d perfiles en tu base de datos local).", count)
    lastWindowSyncTime = 0 -- Forzar sin throttle
    self:RequestGuildSync()
    -- Emitir también un barrido de nuestra caché a la hermandad
    C_Timer.After(0.5, function()
        Sync:BroadcastGossipCache("*")
        Sync:BroadcastGuildNemesisCache("*")
        Sync:BroadcastGuildQuestsCache("*")
    end)
end

-- Helper para refrescar vistas abiertas en la interfaz
local function RefreshAllOpenTabs()
    if ODD.Achievements and ODD.Achievements.Rankings and ODD.Achievements.Rankings.InvalidateTopCache then
        ODD.Achievements.Rankings:InvalidateTopCache()
    end
    if ODD.UI.UnitBadge and ODD.UI.UnitBadge.RefreshTargetBadge then
        ODD.UI.UnitBadge:RefreshTargetBadge()
    end
    if ODD.UI.HQTab and ODD.UI.HQTab.RefreshStats then
        ODD.UI.HQTab:RefreshStats()
    end
    if ODD.UI.HQTab and ODD.UI.HQTab.RefreshPresence then
        ODD.UI.HQTab:RefreshPresence()
    end
    if ODD.UI.HQTab and ODD.UI.HQTab.RefreshContracts then
        ODD.UI.HQTab:RefreshContracts()
    end
    if ODD.UI.GnomometerTab and ODD.UI.GnomometerTab.Refresh then
        ODD.UI.GnomometerTab:Refresh()
    end
    if ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then
        ODD.UI.PvPTab:Refresh()
    end
    if ODD.UI.HistoryTab and ODD.UI.HistoryTab.Refresh then
        ODD.UI.HistoryTab:Refresh()
    end
    if ODD.UI.RosterTab and ODD.UI.RosterTab.Refresh then
        ODD.UI.RosterTab:Refresh()
    end
    if ODD.UI.HUD and ODD.UI.HUD.Refresh then
        ODD.UI.HUD:Refresh()
    end
end

function Sync:OnMessageReceived(text, channel, sender)
    -- Limpieza de reino en el sender
    local senderName = Ambiguate(sender, "none")
    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
    local myFullName, myRealm = UnitFullName("player")
    local myCombinedName = (myFullName and myRealm and myRealm ~= "") and (myFullName .. "-" .. myRealm) or (myFullName or myName)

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
        return (cName == cMyName) or (name:lower() == cComb)
    end

    if IsMe(senderName) or IsMe(sender) then return end -- Ignorar mensajes propios reflejados por el canal de hermandad

    local parsed, err = ODD.Network.Protocol:ParseLine(text)
    if not parsed then
        ODD:Debug("Mensaje de addon descartado: %s", tostring(err))
        return
    end

    -- Deduplicación con limpieza periódica (TTL 180s)
    local nowGt = GetTime()
    if not Sync._lastSeenPrune or (nowGt - Sync._lastSeenPrune) > 60 then
        Sync._lastSeenPrune = nowGt
        for k, ts in pairs(seenMessages) do
            if (nowGt - ts) > 180 then
                seenMessages[k] = nil
            end
        end
    end
    local dedupeKey = senderName .. ":" .. parsed.msgId
    if seenMessages[dedupeKey] then return end
    seenMessages[dedupeKey] = nowGt

    -- Comprobación de destinatario: aceptar broadcasts "*" y mensajes dirigidos por nombre completo exacto
    if parsed.target ~= "*" and parsed.target ~= myName and parsed.target ~= senderName then
        local shortTarget = Ambiguate(parsed.target, "none"):lower()
        local shortMy = Ambiguate(myName, "none"):lower()
        if shortTarget ~= shortMy then
            return
        end
    end

    if parsed.type == "HELLO" then
        local data = ODD.Network.Codec:Decode(parsed.codec, parsed.payload)
        if data then
            presenceList[senderName] = {
                version = data.ver,
                class = data.cls,
                level = data.lvl,
                main = data.main,
                role = data.role,
                selectedTitleId = (type(data.tid) == "string" and data.tid ~= "") and data.tid or nil,
                selectedFrameId = (type(data.fid) == "string" and data.fid ~= "") and data.fid or nil,
                lastSeen = time(),
                origin = string.format("Sincronizado por %s", senderName),
            }

            -- Comprobación de versión desactualizada P2P
            if data.ver and not versionWarned then
                local cmp = CompareVersions(data.ver, ODD.version)
                if cmp > 0 then
                    versionWarned = true
                    ODD.newerVersionAvailable = data.ver
                    local warnMsg = string.format("|cFFFF8000[ODD]|r |cFFFF2020¡Nueva versión disponible!|r Tienes una versión desactualizada (|cFFFFD100v%s|r). Ya puedes descargar la nueva versión (|cFF00FF00v%s|r) desde GitHub o WowUp.",
                        tostring(ODD.version), tostring(data.ver))
                    DEFAULT_CHAT_FRAME:AddMessage(warnMsg)
                end
            end
            -- Registrar/actualizar siempre al compañero con ODD en globalDB.profiles aunque shareStats esté desactivado
            local globalDB = ODD.Database:GetGlobal()
            if globalDB then
                globalDB.profiles = globalDB.profiles or {}
                globalDB.profiles[senderName] = globalDB.profiles[senderName] or {}
                local prof = globalDB.profiles[senderName]
                prof.name = senderName
                if data.cls then prof.className = data.cls end
                prof.selectedTitleId = (type(data.tid) == "string" and data.tid ~= "") and data.tid or nil
                prof.selectedFrameId = (type(data.fid) == "string" and data.fid ~= "") and data.fid or nil

                if data.gk or data.ap or data.na or data.nq then
                    local inGk = tonumber(data.gk) or 0
                    local inAp = tonumber(data.ap) or 0
                    local inNa = tonumber(data.na) or 0
                    local inNq = tonumber(data.nq) or 0

                    presenceList[senderName].gnomeKills = math.max(prof.gnomeKills or 0, inGk)
                    presenceList[senderName].achievementPoints = math.max(prof.achievementPoints or 0, inAp)
                    presenceList[senderName].nemesisAvenged = math.max(prof.nemesisAvenged or 0, inNa)
                    presenceList[senderName].nemesisQuests = math.max(prof.nemesisQuests or 0, inNq)
                    presenceList[senderName].topZones = data.tz

                    if data.gk ~= nil then prof.gnomeKills = math.max(prof.gnomeKills or 0, inGk) end
                    if data.ap ~= nil then prof.achievementPoints = math.max(prof.achievementPoints or 0, inAp) end
                    if data.na ~= nil then prof.nemesisAvenged = math.max(prof.nemesisAvenged or 0, inNa) end
                    if data.nq ~= nil then prof.nemesisQuests = math.max(prof.nemesisQuests or 0, inNq) end
                    if data.tz then
                        prof.topZones = data.tz
                    end
                end
                prof.updatedAt = time()
                _G["ODDDB"] = globalDB
                if ODD.UI and ODD.UI.UnitBadge and ODD.UI.UnitBadge.RefreshTargetBadge then
                    ODD.UI.UnitBadge:RefreshTargetBadge()
                end
            end

            -- Procesar sincronización de contratos semanales
            if data.cw and (data.czk or data.cck) and ODD.Guild and ODD.Guild.Contracts then
                local remoteZ = {}
                if data.czk then
                    for sig in string.gmatch(data.czk, "([^|]+)") do
                        remoteZ[sig] = { killer = senderName, timestamp = time() }
                    end
                end
                local remoteC = {}
                if data.cck then
                    for sig in string.gmatch(data.cck, "([^|]+)") do
                        remoteC[sig] = { killer = senderName, timestamp = time() }
                    end
                end
                ODD.Guild.Contracts:MergeRemoteKills(data.cw, remoteZ, remoteC)
            end

            ODD:Debug("Compañero con ODD detectado: %s (v%s)", senderName, tostring(data.ver))
            RefreshAllOpenTabs()
        end

    elseif parsed.type == "REQ" then
        -- Un compañero solicitó sincronización:
        -- 1. Respondemos anunciando nuestros datos propios con micro-jitter
        Sync:BroadcastHello(math.random(1, 10) / 10)

        -- 2. Réplica de Caché Gossip: Si tenemos datos de otros miembros en nuestra base de datos,
        -- se los enviamos al compañero que acaba de pedir la sincronización
        local now = GetTime()
        if (now - lastGossipTime) > 4 then
            lastGossipTime = now
            C_Timer.After(math.random(12, 25) / 10, function()
                Sync:BroadcastGossipCache(senderName)
            end)
        end

        -- 3. Réplica de Némesis y Misiones de Hermandad activos (con control de tormentas >= 15s)
        if (now - lastNemGossipTime) > 15 then
            lastNemGossipTime = now
            C_Timer.After(math.random(18, 35) / 10, function()
                Sync:BroadcastGuildNemesisCache(senderName)
                Sync:BroadcastGuildQuestsCache(senderName)
            end)
        end

    elseif parsed.type == "QREQ" then
        -- Un compañero acaba de conectar y consulta si alguna misión creada por él fue completada
        local requester = (parsed.payload and parsed.payload ~= "" and parsed.payload) or senderName
        if requester and requester ~= "" and ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests.GetQuestsForCreator then
            local matches = ODD.Guild.NemesisQuests:GetQuestsForCreator(requester, 6)
            if #matches > 0 then
                local now = GetTime()
                local reqKey = string.lower(requester)
                if (now - (lastQuestReqReply[reqKey] or -999)) > 15 then
                    lastQuestReqReply[reqKey] = now
                    C_Timer.After(math.random(5, 22) / 10, function()
                        Sync:BroadcastQuestsForCreator(requester, senderName)
                    end)
                end
            end
        end

    elseif parsed.type == "GOSSIP" then
        -- Recibido paquete con datos de compañeros de hermandad replicados por un par
        local globalDB = ODD.Database:GetGlobal()
        if globalDB and parsed.payload and parsed.payload ~= "" then
            globalDB.profiles = globalDB.profiles or {}
            local hasChanges = false

            for entry in string.gmatch(parsed.payload, "([^#]+)") do
                -- Formato: Nombre=Clase,Bajas,Puntos,UpdatedAt
                local mName, mRest = entry:match("^([^=]+)=(.*)$")
                if mName and mRest then
                    local mCls, mKills, mPts, mUpd = mRest:match("^([^,]+),(%d+),(%d+),(%d+)$")
                    mKills = tonumber(mKills) or 0
                    mPts = tonumber(mPts) or 0
                    mUpd = tonumber(mUpd) or 0

                    local existing = globalDB.profiles[mName]
                    -- Solo actualizar si no existe o si el registro entrante es más reciente / tiene más bajas
                    if not existing or (mKills > (existing.gnomeKills or 0)) or (mPts > (existing.achievementPoints or 0)) then
                        globalDB.profiles[mName] = existing or {}
                        local prof = globalDB.profiles[mName]
                        prof.name = mName
                        prof.className = mCls or prof.className or "WARRIOR"
                        prof.gnomeKills = math.max(prof.gnomeKills or 0, mKills)
                        prof.achievementPoints = math.max(prof.achievementPoints or 0, mPts)
                        prof.updatedAt = math.max(prof.updatedAt or 0, mUpd, time())
                        hasChanges = true
                    end

                    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or ""
                    local isMe = (ODD.API and ODD.API.Forever and ODD.API.Forever.IsSamePlayer and ODD.API.Forever:IsSamePlayer(mName, myName)) or (mName:lower() == myName:lower())
                    if isMe and mKills > 0 then
                        local charDB = ODD.Database and ODD.Database:GetChar()
                        local gnomes = charDB and charDB.observations and charDB.observations.gnomes
                        local localKills = (gnomes and tonumber(gnomes.kills)) or 0
                        if mKills > localKills and gnomes then
                            gnomes.kills = mKills
                            _G["ODDCharacterDB"] = charDB
                            ODD:Log("|cFF00FFCC[Sincronización]|r Se ha detectado que tu copia local tenía menos bajas (%d) que las registradas en la hermandad (%d). ¡Recuperadas automáticamente!", localKills, mKills)
                            if ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals.CheckNewAchievements then
                                ODD.Achievements.Medals:CheckNewAchievements()
                            end
                        end
                    end
                end
            end

            if hasChanges then
                _G["ODDDB"] = globalDB
                RefreshAllOpenTabs()
                ODD:Debug("Caché de hermandad actualizada vía Gossip desde %s.", senderName)
            end
        end

    elseif parsed.type == "KILL" then
        local data = ODD.Network.Codec:Decode(parsed.codec, parsed.payload)
        if data then
            local kName = data.k or senderName
            local tk = tonumber(data.tk)
            if kName and tk and tk > 0 then
                local globalDB = ODD.Database:GetGlobal()
                if globalDB then
                    globalDB.profiles = globalDB.profiles or {}
                    globalDB.profiles[kName] = globalDB.profiles[kName] or {}
                    local prof = globalDB.profiles[kName]
                    prof.name = kName
                    prof.className = data.kc or prof.className or "WARRIOR"
                    prof.gnomeKills = math.max(prof.gnomeKills or 0, tk)
                    prof.updatedAt = time()
                    _G["ODDDB"] = globalDB
                    RefreshAllOpenTabs()
                end
            end

            if not ODD.Database:GetSetting("muteGuildAnnouncements") then
                Sync:DisplayKillInChat(kName, data.kc or "WARRIOR", data.v or "Gnomo", data.vc or "MAGE", data.vl or "??", data.z or "Mundo Abierto", data.tk or 1, false)
            end
            if ODD.UI and ODD.UI.HistoryTab and ODD.UI.HistoryTab.OnRemoteKillReceived then
                ODD.UI.HistoryTab:OnRemoteKillReceived(data, senderName)
            end
        end
    elseif parsed.type == "SOS" then
        local data = ODD.Network.Codec:Decode(parsed.codec, parsed.payload)
        if data and data.p then
            if not ODD.Database:GetSetting("muteSOSAlerts") then
                ShowSOSAlert(data.p, data.z, tonumber(data.x), tonumber(data.y), data.n)
            end
            ODD:Log("|cFFFF3333[SOS]|r |cFFFFD100%s|r pide ayuda en |cFF00FFCC%s (%.1f, %.1f)|r: %s",
                data.p, data.z or "?", tonumber(data.x) or 0, tonumber(data.y) or 0, data.n or "")
        end
    elseif parsed.type == "STREAK" then
        local data = ODD.Network.Codec:Decode(parsed.codec, parsed.payload)
        if data and data.p and data.s and ODD.PvP and ODD.PvP.Killstreaks and ODD.PvP.Killstreaks.DisplayInChat then
            ODD.PvP.Killstreaks:DisplayInChat(data.p, data.c, data.m, tonumber(data.s), data.k, false)
        end
    elseif parsed.type == "DUEL" then
        local data = ODD.Network.Codec:Decode(parsed.codec, parsed.payload)
        if data and data.w and data.l and ODD.PvP and ODD.PvP.Duels and ODD.PvP.Duels.RecordDuel then
            ODD.PvP.Duels:RecordDuel(data.w, data.l, true)
        end
    elseif parsed.type == "ACHIEVE" then
        local data = ODD.Network.Codec:Decode(parsed.codec, parsed.payload)
        if data and not ODD.Database:GetSetting("muteGuildAnnouncements") then
            Sync:DisplayAchievementInChat(data.p or senderName, data.pc or "WARRIOR", data.aid or "gnome_1", data.an or "Logro", data.pts or 10, data.t or time(), false)
        end
    elseif parsed.type == "NEM" then
        if parsed.codec == "RAW" and parsed.payload and parsed.payload ~= "" then
            local parts = SplitCaretPayload(parsed.payload)
            if #parts >= 12 and ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.IngestGuildNemesis then
                local entry = {
                    guid = parts[1],
                    name = parts[2],
                    class = parts[3],
                    race = parts[4],
                    zone = parts[5],
                    reportedBy = (parts[6] ~= "" and parts[6]) or senderName,
                    status = (parts[7] == "A") and "AVENGED" or "WANTED",
                    updatedAt = tonumber(parts[8]) or time(),
                    deathsTo = tonumber(parts[9]) or 1,
                    killsOn = tonumber(parts[10]) or 0,
                    avengedBy = (parts[11] ~= "" and parts[11]) or nil,
                    note = (parts[13] and parts[13] ~= "") and parts[13] or nil,
                }
                local isSync = (parts[12] == "1")
                ODD.PvP.Tracker:IngestGuildNemesis(entry, senderName, isSync)
            end
        end
    elseif parsed.type == "QST" then
        if parsed.codec == "RAW" and parsed.payload and parsed.payload ~= "" then
            local parts = SplitCaretPayload(parsed.payload)
            if #parts >= 14 and ODD.Guild and ODD.Guild.NemesisQuests and ODD.Guild.NemesisQuests.IngestRemoteQuest then
                local entry = {
                    id = parts[1],
                    enemyGuid = parts[2],
                    enemyName = parts[3],
                    enemyClass = parts[4],
                    enemyRace = parts[5],
                    targetKills = tonumber(parts[6]) or 1,
                    currentKills = tonumber(parts[7]) or 0,
                    status = (parts[8] == "P" and "PAID_CLOSED") or (parts[8] == "D" and "CANCELLED") or (parts[8] == "C" and "COMPLETED") or "ACTIVE",
                    createdBy = (parts[9] ~= "" and parts[9]) or senderName,
                    createdAt = tonumber(parts[10]) or time(),
                    updatedAt = tonumber(parts[11]) or time(),
                    lastKillAt = tonumber(parts[12]) or 0,
                    completedBy = (parts[13] ~= "" and parts[13]) or nil,
                    reward = (parts[15] and parts[15] ~= "") and parts[15] or nil,
                }
                local isSync = (parts[14] == "1")
                ODD.Guild.NemesisQuests:IngestRemoteQuest(entry, senderName, isSync)
            end
        end
    elseif parsed.type == "SB" then
        -- Mensaje de Soundboard: solo procesar si llega por canal de grupo o banda (ignorar hermandad)
        if channel == "PARTY" or channel == "RAID" then
            local soundId = parsed.payload
            if soundId and soundId ~= "" and ODD.Soundboard and ODD.Soundboard.PlaySound then
                ODD.Soundboard:PlaySound(soundId, senderName)
            end
        end
    end
end

function Sync:GetOnlinePeers()
    return presenceList
end
