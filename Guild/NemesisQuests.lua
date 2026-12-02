local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local NemesisQuests = {}
ODD.Guild = ODD.Guild or {}
ODD.Guild.NemesisQuests = NemesisQuests

local MAX_GUILD_QUESTS = 30
local MAX_REWARD_BYTES = 60
local KILL_DEDUPE_SECONDS = 12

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

local questSeq = 0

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

local function SanitizeReward(rewardText)
    if type(rewardText) ~= "string" then return "Gloria de la Horda" end
    local clean = rewardText:gsub("[%c|\r\n]", " "):gsub("%^", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
    if not clean or clean == "" then
        return "Gloria de la Horda"
    end
    if #clean > MAX_REWARD_BYTES then
        clean = TrimUTF8Bytes(clean, MAX_REWARD_BYTES)
    end
    return (clean ~= "") and clean or "Gloria de la Horda"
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

local function IsGuildMasterName(playerName, isLocalPlayer)
    if isLocalPlayer and type(IsGuildLeader) == "function" and IsGuildLeader() then
        return true
    end
    if not playerName or playerName == "" then return false end
    local members = (ODD.API and ODD.API.Guild and ODD.API.Guild.GetMembers and ODD.API.Guild:GetMembers())
        or (ODD.Guild and ODD.Guild.Roster and ODD.Guild.Roster.GetCachedMembers and ODD.Guild.Roster:GetCachedMembers())
    if members then
        for _, m in ipairs(members) do
            if m.rankIndex == 0 and IsSamePerson(m.name, playerName) then
                return true
            end
        end
    end
    return false
end

function NemesisQuests:CanLocalPlayerCancelGlobally(questOrId)
    local q = type(questOrId) == "string" and self:GetQuestByID(questOrId) or questOrId
    if not q then return false end
    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
    if IsSamePerson(myName, q.createdBy) then
        return true
    end
    return IsGuildMasterName(myName, true)
end

local function CanActorCancelGlobally(actorName, questRecord)
    if not actorName or actorName == "" then return false end
    if questRecord and questRecord.createdBy and IsSamePerson(actorName, questRecord.createdBy) then
        return true
    end
    return IsGuildMasterName(actorName, false)
end

local function RefreshUI()
    if ODD.UI and ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then
        ODD.UI.PvPTab:Refresh()
    end
end

local function PruneQuestsTable(qTable)
    if not qTable then return end
    local count = 0
    local list = {}
    for id, q in pairs(qTable) do
        count = count + 1
        table.insert(list, { id = id, q = q })
    end
    if count <= MAX_GUILD_QUESTS then return end

    table.sort(list, function(a, b)
        if a.q.status ~= b.q.status then
            return a.q.status == "COMPLETED"
        end
        return (a.q.updatedAt or 0) < (b.q.updatedAt or 0)
    end)

    local toRemove = count - MAX_GUILD_QUESTS
    for i = 1, toRemove do
        qTable[list[i].id] = nil
    end
end

local function BuildQuestChatLink(questId, label)
    local safeId = tostring(questId or ""):gsub("[:|^\r\n]", "")
    return string.format("|cFF00FFCC|Hitem:ODDQSTVIEW:%s|h[%s]|h|r", safeId, label or "Ver Misión")
end

local function NotifyQuestCompleted(q, executorName)
    local cCol = CLASS_COLORS[q.enemyClass] or "FFFF4444"
    local enemyColored = string.format("|c%s%s|r", cCol, q.enemyName or "Némesis")
    local who = executorName or q.completedBy or "La Horda"
    local reward = q.reward or "Gloria de la Horda"
    local link = BuildQuestChatLink(q.id, "Ver Misión")

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r |cFF00FF00¡MISIÓN COMPLETADA!|r %s ha rematado a %s (%d/%d). Recompensa: |cFFFFD100%s|r %s",
        who, enemyColored, q.targetKills or 1, q.targetKills or 1, reward, link))

    if ODD.UI and ODD.UI.Toast and ODD.UI.Toast.Show then
        ODD.UI.Toast:Show(
            string.format("%s (%d/%d)", q.enemyName or "Némesis", q.targetKills or 1, q.targetKills or 1),
            string.format("Recompensa: %s • Por %s", reward, who),
            "Interface\\Icons\\INV_BannerPVP_01",
            "|cFF00FFCC¡MISIÓN DE CAZA COMPLETADA!|r"
        )
    end
end

-- Crea una nueva misión de caza sobre un Némesis de hermandad
function NemesisQuests:CreateQuest(nemesisRecord, targetKills, rewardText)
    if not nemesisRecord or not nemesisRecord.guid then return nil end

    local globalDB = ODD.Database:GetGlobal()
    if not globalDB then return nil end
    globalDB.guildQuests = globalDB.guildQuests or {}
    globalDB.guildQuestsDismissed = globalDB.guildQuestsDismissed or {}

    local killsGoal = math.floor(tonumber(targetKills) or 1)
    if killsGoal < 1 then killsGoal = 1 end
    if killsGoal > 99 then killsGoal = 99 end

    local pInfo = ODD.API.Forever:GetPlayerInfo()
    local myName = pInfo.name or UnitName("player") or "Compañero"
    local now = time()
    questSeq = (questSeq + 1) % 100
    local suffix = (nemesisRecord.guid:sub(-4)):gsub("[^%w]", "")
    local questId = string.format("Q%d%s%02d", now % 1000000, suffix, questSeq)

    local quest = {
        id = questId,
        enemyGuid = nemesisRecord.guid,
        enemyName = nemesisRecord.name or "Enemigo",
        enemyClass = nemesisRecord.class or "UNKNOWN",
        enemyRace = nemesisRecord.race or "Alianza",
        targetKills = killsGoal,
        currentKills = 0,
        reward = SanitizeReward(rewardText),
        createdBy = myName,
        createdAt = now,
        updatedAt = now,
        lastKillAt = 0,
        completedBy = nil,
        completedAt = nil,
        status = "ACTIVE",
        origin = "Observado localmente",
    }

    globalDB.guildQuests[questId] = quest
    globalDB.guildQuestsDismissed[questId] = nil
    PruneQuestsTable(globalDB.guildQuests)
    _G["ODDDB"] = globalDB
    RefreshUI()

    local cCol = CLASS_COLORS[quest.enemyClass] or "FFFF4444"
    local enemyColored = string.format("|c%s%s|r", cCol, quest.enemyName)
    local link = BuildQuestChatLink(quest.id, "Ver Misión")

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r Nueva misión creada: Matar |cFFFFD100%d|r veces a %s (Recompensa: |cFF00FFCC%s|r) %s",
        quest.targetKills, enemyColored, quest.reward, link))

    if ODD.API.Forever:IsInGuild() and ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastGuildQuest then
        ODD.Network.Sync:BroadcastGuildQuest(quest, false)
    end

    return quest
end

function NemesisQuests:GetQuestByID(questId)
    local globalDB = ODD.Database:GetGlobal()
    local qTable = globalDB and globalDB.guildQuests
    return (qTable and questId) and qTable[questId] or nil
end

-- Comprueba si existe alguna misión activa sobre este enemigo (para mantener el radar alerta)
function NemesisQuests:HasActiveQuestForEnemy(guid, name)
    local globalDB = ODD.Database:GetGlobal()
    local qTable = globalDB and globalDB.guildQuests
    if not qTable then return false end

    local normName = NormalizeMatchName(name)
    for _, q in pairs(qTable) do
        if q.status == "ACTIVE" then
            if guid and q.enemyGuid == guid then
                return true
            end
            if normName ~= "" and NormalizeMatchName(q.enemyName) == normName then
                return true
            end
        end
    end
    return false
end

-- Procesa una baja verificada en mundo abierto contra las misiones de caza activas
-- Devuelve true si queda al menos una misión activa pendiente para este enemigo
function NemesisQuests:OnNemesisKilled(victimGuid, victimName, killerName)
    local globalDB = ODD.Database:GetGlobal()
    local qTable = globalDB and globalDB.guildQuests
    if not qTable then return false end

    local now = time()
    local normName = NormalizeMatchName(victimName)
    local who = killerName or (ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Compañero"
    local anyUpdated = false
    local anyRemainingActive = false

    for _, q in pairs(qTable) do
        if q.status == "ACTIVE" then
            local matches = (victimGuid and q.enemyGuid == victimGuid)
                or (normName ~= "" and NormalizeMatchName(q.enemyName) == normName)

            if matches then
                if (now - (q.lastKillAt or 0)) >= KILL_DEDUPE_SECONDS then
                    q.currentKills = math.min(q.targetKills or 1, (q.currentKills or 0) + 1)
                    q.lastKillAt = now
                    q.updatedAt = now
                    anyUpdated = true

                    if q.currentKills >= (q.targetKills or 1) then
                        q.status = "COMPLETED"
                        q.completedBy = who
                        q.completedAt = now
                        NotifyQuestCompleted(q, who)
                    else
                        local cCol = CLASS_COLORS[q.enemyClass] or "FFFF4444"
                        local link = BuildQuestChatLink(q.id, "Ver Misión")
                        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r [Misión de Caza] |c%s%s|r abatido: |cFFFFD100%d / %d|r (Recompensa: %s) %s",
                            cCol, q.enemyName or "Némesis", q.currentKills, q.targetKills or 1, q.reward or "", link))
                        anyRemainingActive = true
                    end

                    if ODD.API.Forever:IsInGuild() and not ODD.Database:GetSetting("muteGuildAnnouncements") then
                        if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastGuildQuest then
                            ODD.Network.Sync:BroadcastGuildQuest(q, false)
                        end
                    end
                else
                    anyRemainingActive = true
                end
            end
        end
    end

    if anyUpdated then
        _G["ODDDB"] = globalDB
        RefreshUI()
    end

    return anyRemainingActive
end

-- Ingresa/fusiona una misión recibida por red P2P desde un compañero de hermandad
function NemesisQuests:IngestRemoteQuest(entry, senderName, isSync)
    if not entry or not entry.id or entry.id == "" or not entry.enemyGuid then return end

    local globalDB = ODD.Database:GetGlobal()
    if not globalDB then return end
    globalDB.guildQuests = globalDB.guildQuests or {}
    globalDB.guildQuestsDismissed = globalDB.guildQuestsDismissed or {}
    globalDB.guildQuestsCancelled = globalDB.guildQuestsCancelled or {}

    local incomingUpdated = tonumber(entry.updatedAt) or time()
    local existing = globalDB.guildQuests[entry.id]

    -- 1. Si llega una cancelación autorizada (del creador o Guild Master), eliminarla también aquí
    if entry.status == "CANCELLED" then
        local authorized = (not existing) or CanActorCancelGlobally(senderName, existing)
        if not authorized then return end

        local targetName = (existing and existing.enemyName) or ODD.API.Forever:SanitizeText(entry.enemyName) or "Némesis"
        globalDB.guildQuests[entry.id] = nil
        globalDB.guildQuestsDismissed[entry.id] = incomingUpdated
        globalDB.guildQuestsCancelled[entry.id] = {
            id = entry.id,
            enemyGuid = entry.enemyGuid,
            enemyName = targetName,
            at = incomingUpdated,
            by = senderName,
        }
        _G["ODDDB"] = globalDB
        RefreshUI()

        if existing and not isSync and not ODD.Database:GetSetting("muteGuildAnnouncements") then
            ODD:Log("|cFFFF8000[ODD]|r |cFFFFD100%s|r ha cancelado la misión de hermandad sobre %s.", senderName or "Un compañero", targetName)
        end
        return
    end

    -- 2. Si esta misión ya fue cancelada globalmente por su creador/GM, ignorar ecos viejos y avisar al par rezagado
    local cancelled = globalDB.guildQuestsCancelled[entry.id]
    if cancelled and (cancelled.at or 0) >= incomingUpdated then
        if isSync and ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastGuildQuest then
            ODD.Network.Sync:BroadcastGuildQuest({
                id = entry.id,
                enemyGuid = entry.enemyGuid,
                enemyName = cancelled.enemyName or entry.enemyName or "Némesis",
                status = "CANCELLED",
                updatedAt = cancelled.at,
                createdBy = cancelled.by or senderName,
            }, true, senderName)
        end
        return
    end

    local dismissedAt = tonumber(globalDB.guildQuestsDismissed[entry.id]) or 0
    if dismissedAt >= incomingUpdated then
        return
    end

    local targetKills = math.max(1, math.min(99, tonumber(entry.targetKills) or 1))
    local inKills = math.max(0, math.min(targetKills, tonumber(entry.currentKills) or 0))
    local inStatus = (entry.status == "COMPLETED" or inKills >= targetKills) and "COMPLETED" or "ACTIVE"

    if existing then
        local mergedKills = math.max(existing.currentKills or 0, inKills)
        local mergedStatus = (existing.status == "COMPLETED" or inStatus == "COMPLETED" or mergedKills >= targetKills) and "COMPLETED" or "ACTIVE"
        if mergedKills == (existing.currentKills or 0) and mergedStatus == existing.status and incomingUpdated <= (existing.updatedAt or 0) then
            return
        end

        local justCompleted = (existing.status ~= "COMPLETED" and mergedStatus == "COMPLETED")
        existing.currentKills = mergedKills
        existing.status = mergedStatus
        existing.lastKillAt = math.max(existing.lastKillAt or 0, tonumber(entry.lastKillAt) or 0)
        existing.updatedAt = math.max(existing.updatedAt or 0, incomingUpdated)
        if mergedStatus == "COMPLETED" then
            existing.completedBy = ODD.API.Forever:SanitizeText(entry.completedBy) or existing.completedBy or senderName
            existing.completedAt = existing.completedAt or incomingUpdated
        end
        _G["ODDDB"] = globalDB
        RefreshUI()

        if justCompleted and not isSync and not ODD.Database:GetSetting("muteGuildAnnouncements") then
            NotifyQuestCompleted(existing, existing.completedBy)
        end
    else
        local creator = ODD.API.Forever:SanitizeText(entry.createdBy) or senderName or "Compañero"
        local newQuest = {
            id = entry.id,
            enemyGuid = entry.enemyGuid,
            enemyName = ODD.API.Forever:SanitizeText(entry.enemyName) or "Enemigo",
            enemyClass = ODD.API.Forever:SanitizeText(entry.enemyClass) or "UNKNOWN",
            enemyRace = ODD.API.Forever:SanitizeText(entry.enemyRace) or "Alianza",
            targetKills = targetKills,
            currentKills = inKills,
            reward = SanitizeReward(entry.reward),
            createdBy = creator,
            createdAt = tonumber(entry.createdAt) or incomingUpdated,
            updatedAt = incomingUpdated,
            lastKillAt = tonumber(entry.lastKillAt) or 0,
            completedBy = (inStatus == "COMPLETED") and (ODD.API.Forever:SanitizeText(entry.completedBy) or senderName) or nil,
            completedAt = (inStatus == "COMPLETED") and incomingUpdated or nil,
            status = inStatus,
            origin = string.format("Declarado por %s", creator),
        }

        globalDB.guildQuests[entry.id] = newQuest
        PruneQuestsTable(globalDB.guildQuests)
        _G["ODDDB"] = globalDB
        RefreshUI()

        if not isSync and not ODD.Database:GetSetting("muteGuildAnnouncements") then
            if newQuest.status == "COMPLETED" then
                NotifyQuestCompleted(newQuest, newQuest.completedBy)
            else
                local cCol = CLASS_COLORS[newQuest.enemyClass] or "FFFF4444"
                local link = BuildQuestChatLink(newQuest.id, "Ver Misión")
                DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF8000[ODD]|r |cFFFFD100%s|r publicó una misión: Matar |cFFFFD100%d|r veces a |c%s%s|r (Recompensa: |cFF00FFCC%s|r) %s",
                    creator, newQuest.targetKills, cCol, newQuest.enemyName, newQuest.reward, link))
            end
        end
    end
end

function NemesisQuests:GetQuestsList(filter)
    filter = filter or "all" -- "all", "active"|"wanted", "completed"|"avenged"
    local globalDB = ODD.Database:GetGlobal()
    local qTable = (globalDB and globalDB.guildQuests) or {}
    local list = {}

    local wantActive = (filter == "active" or filter == "wanted")
    local wantComp = (filter == "completed" or filter == "avenged")

    for _, q in pairs(qTable) do
        if filter == "all" then
            table.insert(list, q)
        elseif wantActive and q.status == "ACTIVE" then
            table.insert(list, q)
        elseif wantComp and q.status == "COMPLETED" then
            table.insert(list, q)
        end
    end

    table.sort(list, function(a, b)
        if a.status ~= b.status then
            return a.status == "ACTIVE"
        end
        return (a.updatedAt or 0) > (b.updatedAt or 0)
    end)

    return list
end

function NemesisQuests:RemoveQuest(questId)
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.guildQuests and questId then
        local existing = globalDB.guildQuests[questId]
        local now = time()
        local cancelGlobally = existing and self:CanLocalPlayerCancelGlobally(existing)

        globalDB.guildQuests[questId] = nil
        globalDB.guildQuestsDismissed = globalDB.guildQuestsDismissed or {}
        globalDB.guildQuestsDismissed[questId] = now

        if cancelGlobally then
            local pInfo = ODD.API.Forever:GetPlayerInfo()
            local myName = pInfo.name or UnitName("player") or "Creador"
            globalDB.guildQuestsCancelled = globalDB.guildQuestsCancelled or {}
            globalDB.guildQuestsCancelled[questId] = {
                id = questId,
                enemyGuid = existing.enemyGuid,
                enemyName = existing.enemyName,
                at = now,
                by = myName,
            }
            _G["ODDDB"] = globalDB

            if ODD.API.Forever:IsInGuild() and ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastGuildQuest then
                ODD.Network.Sync:BroadcastGuildQuest({
                    id = questId,
                    enemyGuid = existing.enemyGuid,
                    enemyName = existing.enemyName,
                    enemyClass = existing.enemyClass,
                    enemyRace = existing.enemyRace,
                    targetKills = existing.targetKills,
                    currentKills = existing.currentKills,
                    createdBy = existing.createdBy,
                    createdAt = existing.createdAt,
                    updatedAt = now,
                    lastKillAt = existing.lastKillAt,
                    status = "CANCELLED",
                    reward = existing.reward,
                }, false)
            end

            ODD:Log("|cFFFF8000[MISIÓN CANCELADA]|r Has cancelado la misión sobre |cFFFFD100%s|r para toda la hermandad.",
                existing.enemyName or "Némesis")
        else
            _G["ODDDB"] = globalDB
            if existing then
                ODD:Log("Misión ocultada de tu lista local (creada por %s).", existing.createdBy or "otro compañero")
            end
        end

        RefreshUI()
    end
end

function NemesisQuests:ClearCompletedQuests()
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.guildQuests then
        local removed = 0
        local now = time()
        globalDB.guildQuestsDismissed = globalDB.guildQuestsDismissed or {}
        for id, q in pairs(globalDB.guildQuests) do
            if q.status == "COMPLETED" then
                globalDB.guildQuests[id] = nil
                globalDB.guildQuestsDismissed[id] = now
                removed = removed + 1
            end
        end
        _G["ODDDB"] = globalDB
        ODD:Log("Se han limpiado %d misiones completadas.", removed)
        RefreshUI()
    end
end

function NemesisQuests:ClearAllQuests()
    local globalDB = ODD.Database:GetGlobal()
    if globalDB and globalDB.guildQuests then
        local count = 0
        local now = time()
        globalDB.guildQuestsDismissed = globalDB.guildQuestsDismissed or {}
        for id in pairs(globalDB.guildQuests) do
            count = count + 1
            globalDB.guildQuestsDismissed[id] = now
        end
        globalDB.guildQuests = {}
        _G["ODDDB"] = globalDB
        ODD:Log("Se han limpiado %d misiones de hermandad.", count)
        RefreshUI()
    end
end
