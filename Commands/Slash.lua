local addonName, addonTable = ...
local ODD = addonTable.ODD
local L = addonTable.L

local function PrintQuestTestHelp()
    ODD:Log("=== Pruebas de Némesis, Misiones y Sync Offline (/odd qtest) ===")
    print("  |cFFFFD100/odd qtest status|r - Lista las misiones actuales en ODDDB y si el creador fue avisado")
    print("  |cFFFFD100/odd qtest nemesis|r - Simula muerte ante enemigo con [Añadir a Némesis]")
    print("  |cFFFFD100/odd qtest radar|r - Simula alerta de Radar de Némesis de hermandad")
    print("  |cFFFFD100/odd qtest create [Nombre] [global]|r - Crea misión de 2 kills (local salvo 'global')")
    print("  |cFFFFD100/odd qtest kill [Nombre]|r - Simula 1 kill sobre una misión activa")
    print("  |cFFFFD100/odd qtest completer|r - Simula completar misión de otro + botón de pago")
    print("  |cFFFFD100/odd qtest creator|r - Simula reconectar y recibir por sync que otro completó tu misión")
    print("  |cFFFFD100/odd qtest paid|r - Simula el cierre global tras confirmar el pago del ejecutor")
    print("  |cFFFFD100/odd qtest qreq|r - Envía petición real QREQ ahora mismo a compañeros conectados")
    print("  |cFFFFD100/odd qtest clean|r - Borra todas las misiones y némesis de prueba (QT* / Test)")
end

local function HandleQuestTestCommand(rawArg)
    local sub, rest = (rawArg or ""):match("^(%S*)%s*(.-)$")
    sub = (sub or ""):lower()
    rest = (rest or ""):match("^%s*(.-)%s*$") or ""

    local nq = ODD.Guild and ODD.Guild.NemesisQuests
    if not nq then
        ODD:Log("Módulo NemesisQuests no disponible.")
        return
    end

    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "Jugador"

    if sub == "" or sub == "help" then
        PrintQuestTestHelp()
    elseif sub == "status" then
        local list = nq:GetQuestsList("all")
        ODD:Log("=== Estado de Misiones de Hermandad (%d) ===", #list)
        if #list == 0 then
            print("  (No hay misiones guardadas)")
            return
        end
        for _, q in ipairs(list) do
            local tag = q.isTest and "|cFF00FFCC[TEST]|r " or ""
            local stCol = (q.status == "COMPLETED") and "|cFF00FF00COMPLETADA|r" or "|cFFFF8000ACTIVA|r"
            local notified = q.creatorNotifiedAt and "|cFF00FF00SI|r" or "|cFFFF4444NO|r"
            print(string.format("  %s[%s] %s (%d/%d) | Creador: %s | Exec: %s | Avisado: %s | ID: %s",
                tag, stCol, q.enemyName or "?", q.currentKills or 0, q.targetKills or 1,
                q.createdBy or "?", q.completedBy or "-", notified, q.id or "?"))
        end
    elseif sub == "nemesis" then
        local enemy = (rest ~= "") and rest or "Gankerman"
        ODD:Log("Simulando muerte ante %s para probar [Añadir a Némesis]...", enemy)
        if ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.RecordNemesisKillOnPlayer then
            ODD.PvP.Tracker:RecordNemesisKillOnPlayer("Player-Test-Nem01", enemy)
        end
    elseif sub == "radar" then
        SlashCmdList["ODD"]("radarnemesis " .. rest)
    elseif sub == "create" then
        local isGlobal = false
        local enemy = rest
        if enemy:lower():match("^global$") then
            isGlobal = true
            enemy = ""
        elseif enemy:lower():match("%s+global$") then
            isGlobal = true
            enemy = enemy:gsub("%s+[Gg][Ll][Oo][Bb][Aa][Ll]$", "")
        end
        if enemy == "" then enemy = "Gankerman" end

        local q = nq:CreateQuest({
            guid = "Player-Test-Nem01",
            name = enemy,
            class = "PALADIN",
            race = "Humano",
        }, 2, "50g (Prueba)", {
            isTest = not isGlobal,
            localOnly = not isGlobal,
            idPrefix = "QT",
        })
        if q then
            ODD:Log("Misión de prueba creada (%s). Modo: %s", q.id, isGlobal and "|cFFFF8000GLOBAL (hermandad)|r" or "|cFF00FFCCLOCAL|r")
        end
    elseif sub == "kill" then
        local list = nq:GetQuestsList("active")
        local targetQ = list[1]
        if rest ~= "" then
            for _, q in ipairs(list) do
                if q.enemyName and q.enemyName:lower() == rest:lower() then
                    targetQ = q
                    break
                end
            end
        end
        if targetQ then
            targetQ.lastKillAt = 0
            nq:OnNemesisKilled(targetQ.enemyGuid, targetQ.enemyName, myName)
        else
            ODD:Log("No hay misiones activas. Usa |cFFFFD100/odd qtest create|r para crear una de prueba.")
        end
    elseif sub == "completer" then
        local enemy = (rest ~= "") and rest or "Gankerman"
        local targetQ = nil
        local list = nq:GetQuestsList("active")
        for _, q in ipairs(list) do
            if q.createdBy and q.createdBy:lower() ~= myName:lower() then
                targetQ = q
                break
            end
        end
        if not targetQ then
            targetQ = nq:CreateQuest({
                guid = "Player-Test-Nem01",
                name = enemy,
                class = "ROGUE",
                race = "Humano",
            }, 1, "75g por recompensa (Prueba)", {
                isTest = true,
                localOnly = true,
                createdBy = "ThrallPrueba",
                idPrefix = "QT",
            })
        end
        if targetQ then
            targetQ.lastKillAt = 0
            nq:OnNemesisKilled(targetQ.enemyGuid, targetQ.enemyName, myName)
            ODD:Log("|cFF00FF00[TEST OK]|r Completaste la misión de %s. Abre |cFFFFD100/odd|r -> PvP -> Misiones para probar |cFF00FFCC[Confirmar Pago y Cerrar]|r.",
                targetQ.createdBy or "otro jugador")
        end
    elseif sub == "creator" then
        local enemy = (rest ~= "") and rest or "Gankerman"
        local targetQ = nil
        local list = nq:GetQuestsList("all")
        for _, q in ipairs(list) do
            if q.isTest and q.createdBy and q.createdBy:lower() == myName:lower() and q.status == "ACTIVE" then
                targetQ = q
                break
            end
        end
        if not targetQ then
            targetQ = nq:CreateQuest({
                guid = "Player-Test-Nem01",
                name = enemy,
                class = "MAGE",
                race = "Gnomo",
            }, 1, "100g por su cabeza (Prueba)", {
                isTest = true,
                localOnly = true,
                createdBy = myName,
                idPrefix = "QT",
            })
        end
        if targetQ then
            targetQ.status = "ACTIVE"
            targetQ.currentKills = 0
            targetQ.creatorNotifiedAt = nil
            local simTime = time() + 2
            local syncPayload = {
                id = targetQ.id,
                enemyGuid = targetQ.enemyGuid,
                enemyName = targetQ.enemyName,
                enemyClass = targetQ.enemyClass,
                enemyRace = targetQ.enemyRace,
                targetKills = targetQ.targetKills or 1,
                currentKills = targetQ.targetKills or 1,
                status = "COMPLETED",
                createdBy = targetQ.createdBy,
                createdAt = targetQ.createdAt,
                updatedAt = simTime,
                lastKillAt = simTime,
                completedBy = "SaurfangPrueba",
                reward = targetQ.reward,
            }
            ODD:Log("Simulando respuesta QST (isSync=true) al reconectar...")
            nq:IngestRemoteQuest(syncPayload, "SaurfangPrueba", true)

            -- Segunda respuesta simulada para verificar deduplicación anti-spam del modal
            syncPayload.updatedAt = simTime + 1
            nq:IngestRemoteQuest(syncPayload, "RehgarPrueba", true)

            if targetQ.creatorNotifiedAt then
                ODD:Log("|cFF00FF00[TEST OK]|r Creador avisado 1 sola vez (creatorNotifiedAt=%d) y 2ª respuesta sync ignorada.", targetQ.creatorNotifiedAt)
            else
                ODD:Log("|cFFFF4444[TEST FALLIDO]|r No se marcó creatorNotifiedAt en la misión.")
            end
        end
    elseif sub == "paid" then
        local targetQ = nil
        local list = nq:GetQuestsList("completed")
        for _, q in ipairs(list) do
            if q.isTest then
                targetQ = q
                break
            end
        end
        if not targetQ then
            ODD:Log("No hay misiones de prueba completadas. Ejecuta antes |cFFFFD100/odd qtest creator|r o |cFFFFD100/odd qtest completer|r.")
            return
        end
        local actor = targetQ.completedBy or myName
        nq:IngestRemoteQuest({
            id = targetQ.id,
            enemyGuid = targetQ.enemyGuid,
            enemyName = targetQ.enemyName,
            status = "PAID_CLOSED",
            completedBy = actor,
            updatedAt = time() + 5,
        }, actor, false)
    elseif sub == "qreq" then
        if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.RequestMyQuestsSync then
            local sent = ODD.Network.Sync:RequestMyQuestsSync(0, true)
            if sent then
                ODD:Log("|cFF00FF00[QREQ ENVIADO]|r Petición real lanzada a la hermandad. Si algún compañero conectado tiene misiones tuyas completadas, te responderá en ~0.5-2.2s.")
            else
                ODD:Log("No se pudo enviar QREQ (¿no estás en hermandad?).")
            end
        end
    elseif sub == "clean" then
        local qRemoved = nq:ClearTestQuests()
        local nemRemoved = 0
        local globalDB = ODD.Database and ODD.Database:GetGlobal()
        if globalDB then
            if globalDB.nemesis and globalDB.nemesis["Player-Test-Nem01"] then
                globalDB.nemesis["Player-Test-Nem01"] = nil
                nemRemoved = nemRemoved + 1
            end
            if globalDB.guildNemesis and globalDB.guildNemesis["Player-Test-Nem01"] then
                globalDB.guildNemesis["Player-Test-Nem01"] = nil
                nemRemoved = nemRemoved + 1
            end
            _G["ODDDB"] = globalDB
        end
        if ODD.UI and ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then
            ODD.UI.PvPTab:Refresh()
        end
        ODD:Log("Limpieza completada: %d misiones de prueba y %d entradas Némesis de prueba eliminadas.", qRemoved, nemRemoved)
    else
        PrintQuestTestHelp()
    end
end

SLASH_ODD1 = "/odd"
SlashCmdList["ODD"] = function(msg)
    local success, err = pcall(function()
        local cmd, arg = (msg or ""):match("^(%S*)%s*(.-)$")
        cmd = (cmd or ""):lower()

        if cmd == "" or cmd == "show" or cmd == "toggle" then
            ODD.UI:Toggle()
        elseif cmd == "hud" then
            if ODD.UI and ODD.UI.HUD then
                ODD.UI.HUD:Toggle()
            end
        elseif cmd == "sync" then
            if ODD.Network and ODD.Network.Sync then
                ODD.Network.Sync:TriggerManualSync()
            end
        elseif cmd == "reset" or cmd == "wipe" or cmd == "clear" then
            ODD.Database:ResetAllData()
            if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.RefreshAll then
                ODD.UI.Dashboard:RefreshAll()
            end
            ReloadUI()
        elseif cmd == "export" then
            local function EscJson(s)
                s = tostring(s or "")
                s = s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '')
                return '"' .. s .. '"'
            end

            local globalDB = ODD.Database and ODD.Database:GetGlobal()
            local charDB = ODD.Database and ODD.Database:GetChar()
            local gnomes = (charDB and charDB.observations and charDB.observations.gnomes) or {}

            local rosterByName = {}
            if ODD.Guild and ODD.Guild.Roster and ODD.Guild.Roster.GetCachedMembers then
                local cached = ODD.Guild.Roster:GetCachedMembers() or {}
                if #cached == 0 and ODD.Guild.Roster.Refresh then
                    cached = ODD.Guild.Roster:Refresh() or {}
                end
                for _, m in ipairs(cached) do
                    if m.name then
                        rosterByName[m.name:lower()] = m
                    end
                end
            end

            local profParts = {}
            for name, p in pairs((globalDB and globalDB.profiles) or {}) do
                local rm = rosterByName[name:lower()]
                local pClass = (p.class and p.class ~= "" and p.class ~= "-") and p.class or (rm and (rm.classFile or rm.class or rm.className or rm.classToken or rm.englishClass)) or "-"
                local pLevel = (tonumber(p.level) and tonumber(p.level) > 0) and tonumber(p.level) or (rm and tonumber(rm.level)) or 0
                table.insert(profParts, string.format(
                    '{"name":%s,"class":%s,"level":%d,"gnomeKills":%d,"achievementPoints":%d,"nemesisAvenged":%d}',
                    EscJson(name), EscJson(pClass), pLevel,
                    tonumber(p.gnomeKills) or 0, tonumber(p.achievementPoints) or 0, tonumber(p.nemesisAvenged) or 0
                ))
            end

            local gnomeStats = gnomes.stats or {}
            local zoneParts = {}
            for z, c in pairs(gnomeStats.zones or gnomes.byZone or {}) do
                table.insert(zoneParts, string.format('{"name":%s,"count":%d}', EscJson(z), tonumber(c) or 0))
            end

            local classParts = {}
            for cl, c in pairs(gnomeStats.classes or gnomes.byClass or {}) do
                table.insert(classParts, string.format('{"name":%s,"count":%d}', EscJson(cl), tonumber(c) or 0))
            end

            local guildNemParts = {}
            for _, n in pairs((globalDB and globalDB.guildNemesis) or {}) do
                table.insert(guildNemParts, string.format(
                    '{"name":%s,"class":%s,"level":%d,"zone":%s,"deathsTo":%d,"status":%s,"reportedBy":%s}',
                    EscJson(n.name or "?"), EscJson(n.class or "-"), tonumber(n.level) or 0,
                    EscJson(n.zone or "-"), tonumber(n.deathsTo) or 0, EscJson(n.status or "WANTED"),
                    EscJson(n.reportedBy or "-")
                ))
            end

            local questParts = {}
            for _, q in pairs((globalDB and (globalDB.guildQuests or globalDB.nemesisQuests)) or {}) do
                table.insert(questParts, string.format(
                    '{"target":%s,"class":%s,"creator":%s,"progress":%d,"goal":%d,"reward":%s,"status":%s}',
                    EscJson(q.enemyName or q.targetName or q.name or "?"),
                    EscJson(q.enemyClass or q.targetClass or "-"),
                    EscJson(q.createdBy or q.creator or "-"),
                    tonumber(q.currentKills or q.kills or q.progress) or 0,
                    tonumber(q.targetKills or q.goal) or 1,
                    EscJson(q.reward or "-"),
                    EscJson(q.status or "ACTIVE")
                ))
            end

            local cData = (globalDB and globalDB.contracts) or {}
            local zc, cc = 0, 0
            for _ in pairs(cData.zoneKills or {}) do zc = zc + 1 end
            for _ in pairs(cData.classKills or {}) do cc = cc + 1 end
            local contractsJson = string.format(
                '{"weekID":%d,"totalCompleted":%d,"zoneKills":%d,"classKills":%d}',
                tonumber(cData.weekID) or 0, tonumber(cData.totalCompleted) or 0, zc, cc
            )

            local histParts = {}
            for i, h in ipairs((globalDB and globalDB.guildHistory) or {}) do
                if i > 100 then break end
                table.insert(histParts, string.format(
                    '{"killer":%s,"victim":%s,"class":%s,"zone":%s,"ts":%d}',
                    EscJson(h.killerName or "-"), EscJson(h.victimName or "Gnomo"),
                    EscJson(h.victimClass or "-"), EscJson(h.zone or "-"), tonumber(h.timestamp) or 0
                ))
            end

            local coordParts = {}
            for _, r in ipairs(gnomes.records or {}) do
                if r.mapID and r.x and r.y then
                    table.insert(coordParts, string.format(
                        '{"name":%s,"zone":%s,"mapID":%d,"x":%.1f,"y":%.1f,"ts":%d}',
                        EscJson(r.victimName or r.name or "Gnomo"), EscJson(r.zone or "-"),
                        tonumber(r.mapID) or 0, tonumber(r.x) or 0, tonumber(r.y) or 0, tonumber(r.timestamp) or 0
                    ))
                end
            end

            local eGuildKillParts = {}
            for g, c in pairs((globalDB and globalDB.enemyGuildKills) or {}) do
                table.insert(eGuildKillParts, string.format('{"name":%s,"count":%d}', EscJson(g), tonumber(c) or 0))
            end

            local eGuildDeathParts = {}
            for g, c in pairs((globalDB and globalDB.enemyGuildDeaths) or {}) do
                table.insert(eGuildDeathParts, string.format('{"name":%s,"count":%d}', EscJson(g), tonumber(c) or 0))
            end

            local jsonOut = string.format(
                '{"version":%s,"kills":%d,"profiles":[%s],"byZone":[%s],"byClass":[%s],"guildNemesis":[%s],"nemesisQuests":[%s],"contracts":%s,"guildHistory":[%s],"coords":[%s],"enemyGuildKills":[%s],"enemyGuildDeaths":[%s]}',
                EscJson(ODD.version or "1.4.3"),
                tonumber(gnomes.kills) or 0,
                table.concat(profParts, ","),
                table.concat(zoneParts, ","),
                table.concat(classParts, ","),
                table.concat(guildNemParts, ","),
                table.concat(questParts, ","),
                contractsJson,
                table.concat(histParts, ","),
                table.concat(coordParts, ","),
                table.concat(eGuildKillParts, ","),
                table.concat(eGuildDeathParts, ",")
            )

            if not _G["ODD_ExportWebFrame"] then
                local f = CreateFrame("Frame", "ODD_ExportWebFrame", UIParent, "BackdropTemplate")
                f:SetSize(520, 320)
                f:SetPoint("CENTER")
                f:SetFrameStrata("DIALOG")
                f:SetBackdrop({
                    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                    tile = true, tileSize = 32, edgeSize = 16,
                    insets = { left = 4, right = 4, top = 4, bottom = 4 }
                })
                local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                t:SetPoint("TOPLEFT", 16, -14)
                t:SetText("Exportar JSON para Web (Ctrl+C para copiar)")

                local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
                closeBtn:SetPoint("TOPRIGHT", -4, -4)

                local sf = CreateFrame("ScrollFrame", "ODD_ExportWebScroll", f, "UIPanelScrollFrameTemplate")
                sf:SetPoint("TOPLEFT", 14, -38)
                sf:SetPoint("BOTTOMRIGHT", -32, 14)

                local eb = CreateFrame("EditBox", "ODD_ExportWebEditBox", sf)
                eb:SetMultiLine(true)
                eb:SetAutoFocus(true)
                eb:SetFontObject("ChatFontNormal")
                eb:SetWidth(465)
                eb:SetScript("OnEscapePressed", function() f:Hide() end)
                sf:SetScrollChild(eb)
                f.eb = eb
            end

            local expFrame = _G["ODD_ExportWebFrame"]
            expFrame:Show()
            expFrame.eb:SetText(jsonOut)
            expFrame.eb:HighlightText()
            expFrame.eb:SetFocus()
        elseif cmd == "debug" or cmd == "testing" then
            local current = ODD.Database:GetSetting("showTestingTools")
            ODD.Database:SetSetting("showTestingTools", not current)
            ODD:Log("Modo de herramientas de prueba: %s", not current and "|cFF00FF00ACTIVADO|r" or "|cFFFF0000DESACTIVADO|r")
            if ODD.UI.GnomometerTab and ODD.UI.GnomometerTab.Refresh then ODD.UI.GnomometerTab:Refresh() end
            if ODD.UI.PvPTab and ODD.UI.PvPTab.Refresh then ODD.UI.PvPTab:Refresh() end
            if ODD.UI.HistoryTab and ODD.UI.HistoryTab.Refresh then ODD.UI.HistoryTab:Refresh() end
            if ODD.UI.HQTab and ODD.UI.HQTab.RefreshMedals then ODD.UI.HQTab:RefreshMedals() end
        elseif cmd == "radar" or cmd == "testradar" or cmd == "radarnemesis" or cmd == "nemesisradar" then
            if ODD.Gnomes and ODD.Gnomes.Radar and ODD.Gnomes.Radar.TriggerAlert then
                local rawArg = (arg or ""):match("^%s*(.-)%s*$")
                local isNemCmd = (cmd == "radarnemesis" or cmd == "nemesisradar") or (rawArg:lower():find("^nemesis") ~= nil)

                if isNemCmd then
                    local customName = rawArg:match("^%S+%s+(.+)$")
                    if cmd == "radarnemesis" or cmd == "nemesisradar" then
                        customName = (rawArg ~= "") and rawArg or nil
                    end

                    local matchedNem = nil
                    if customName and ODD.PvP and ODD.PvP.Tracker then
                        matchedNem = ODD.PvP.Tracker:GetRadarNemesisInfo(nil, customName)
                    elseif ODD.PvP and ODD.PvP.Tracker then
                        local gList = ODD.PvP.Tracker:GetGuildNemesisList("wanted")
                        if gList and gList[1] then
                            matchedNem = { isGuild = true, guild = gList[1] }
                        else
                            local pList = ODD.PvP.Tracker:GetNemesisList("wanted")
                            if pList and pList[1] then
                                matchedNem = { isPersonal = true, personal = pList[1] }
                            end
                        end
                    end

                    local rec = matchedNem and (matchedNem.guild or matchedNem.personal)
                    local testGuid = (rec and rec.guid) or "Player-Test-Nem01"
                    local testName = customName or (rec and rec.name) or "Varianne"
                    local testClass = (rec and rec.class and rec.class ~= "UNKNOWN") and rec.class or "PALADIN"
                    local override = (not matchedNem) and {
                        isGuild = true,
                        guild = {
                            guid = testGuid,
                            name = testName,
                            class = testClass,
                            race = "Humano",
                            reportedBy = UnitName("player") or "Compañero",
                            note = "Me campeó en Bahía del Botín (Prueba de Radar)",
                            status = "WANTED",
                        }
                    } or nil

                    ODD:Log("Disparando prueba de alerta de Radar de Némesis...")
                    ODD.Gnomes.Radar:TriggerAlert(testGuid, testName, testClass, 60, nil, false, {
                        bypassCooldown = true,
                        nemesisOverride = override,
                    })
                else
                    local testName = (rawArg ~= "") and rawArg or "Argemus"
                    local matched = (ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.GetRadarNemesisInfo)
                        and ODD.PvP.Tracker:GetRadarNemesisInfo(nil, testName) or nil

                    if matched then
                        local rec = matched.guild or matched.personal
                        local isGnome = (rec and rec.race and rec.race:lower():find("gnom")) ~= nil
                        local cls = (rec and rec.class and rec.class ~= "UNKNOWN") and rec.class or "ROGUE"
                        ODD:Log("Disparando prueba de alerta de Radar para tu Némesis (%s)...", rec and rec.name or testName)
                        ODD.Gnomes.Radar:TriggerAlert(rec and rec.guid or "Player-Test-Nem01", rec and rec.name or testName, cls, 60, nil, isGnome, {
                            bypassCooldown = true,
                        })
                    else
                        ODD:Log("Disparando prueba de alerta de radar...")
                        ODD.Gnomes.Radar:TriggerAlert("Player-Test-01", testName, "PRIEST", 37, "target", true, {
                            bypassCooldown = true,
                        })
                    end
                end
            end
        elseif cmd == "contract" or cmd == "contrato" then
            if ODD.Guild and ODD.Guild.Contracts then
                local p = ODD.Guild.Contracts:GetProgress()
                ODD:Log("=== CONTRATOS SEMANALES DE HERMANDAD (%s) ===", p.timeRemaining or "--")
                print(string.format("  1. |cFF00FFCC%s|r: %s -> |cFFFFD100%d/%d (%d%%)|r", p.zone.title, p.zone.zone, p.zone.current, p.zone.target, p.zone.percent))
                print(string.format("  2. |cFFFF8000%s|r: Gnomo %s -> |cFFFFD100%d/%d (%d%%)|r", p.class.title, p.class.className, p.class.current, p.class.target, p.class.percent))
            end
        elseif cmd == "testmsg" or cmd == "testchat" or cmd == "sim" then
            if arg == "kill" then
                ODD:Log("Simulando mensaje de baja silencioso...")
                if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.DisplayKillInChat then
                    local pName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "TuPersonaje"
                    local _, pClass = UnitClass("player")
                    ODD.Network.Sync:DisplayKillInChat(pName, pClass or "SHAMAN", "Manitas", "MAGE", 42, "Laderas de Trabalomas", 19, false)
                end
            elseif arg == "achieve" or arg == "logro" then
                ODD:Log("Simulando mensaje de logro con enlace interactivo...")
                if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.DisplayAchievementInChat then
                    local pName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or "TuPersonaje"
                    local _, pClass = UnitClass("player")
                    ODD.Network.Sync:DisplayAchievementInChat(pName, pClass or "SHAMAN", "gnome_25", "Fumigador Oficial", 15, time(), false)
                end
            elseif arg == "update" or arg == "version" then
                ODD:Log("Simulando detección P2P de versión desactualizada...")
                local warnMsg = string.format("|cFFFF8000[ODD]|r |cFFFF2020¡Nueva versión disponible!|r Tienes una versión desactualizada (|cFFFFD100v%s|r). Ya puedes descargar la nueva versión (|cFF00FF00v0.4.0-alpha|r) desde GitHub o WowUp.",
                    tostring(ODD.version))
                DEFAULT_CHAT_FRAME:AddMessage(warnMsg)
            elseif arg == "nemesis" then
                HandleQuestTestCommand("nemesis")
            elseif arg and arg:lower():find("^questkill") then
                local qTarget = arg:match("^%S+%s+(.+)$") or ""
                HandleQuestTestCommand("kill " .. qTarget)
            elseif arg and arg:lower():find("^quest") then
                local qSub = arg:lower():gsub("^quest", "")
                HandleQuestTestCommand(qSub)
            elseif arg and arg:lower():find("^qreq") then
                HandleQuestTestCommand("qreq")
            else
                ODD:Log("Simulación: /odd testmsg kill | achieve | nemesis | questkill | update | /odd qtest")
            end
        elseif cmd == "qtest" or cmd == "questtest" then
            HandleQuestTestCommand(arg)
        elseif cmd == "sound" or cmd == "sonido" then
            if arg == "kill" then
                ODD:Log("Reproduciendo sonido de Kill...")
                if ODD.Audio and ODD.Audio.PlayKillSound then ODD.Audio:PlayKillSound() end
            elseif arg == "achieve" or arg == "logro" then
                ODD:Log("Reproduciendo sonido de Logro...")
                if ODD.Audio and ODD.Audio.PlayAchievementSound then ODD.Audio:PlayAchievementSound() end
            elseif arg == "quest" or arg == "mision" then
                ODD:Log("Reproduciendo sonido nativo de Misión Completada...")
                if ODD.Audio and ODD.Audio.PlayQuestCompleteSound then ODD.Audio:PlayQuestCompleteSound() end
            elseif arg == "nemesis" then
                ODD:Log("Reproduciendo sonido genérico de Némesis (Radar)...")
                if ODD.Audio and ODD.Audio.PlayNemesisAlertSound then ODD.Audio:PlayNemesisAlertSound() end
            elseif arg == "radar" or arg == "gnomo" or arg == "male" then
                ODD:Log("Reproduciendo sonido de Gnomo Macho (Radar)...")
                if ODD.Audio and ODD.Audio.PlayRadarAlertSound then ODD.Audio:PlayRadarAlertSound(2) end
            elseif arg == "female" or arg == "gnoma" then
                ODD:Log("Reproduciendo sonido de Gnoma Hembra (Radar)...")
                if ODD.Audio and ODD.Audio.PlayRadarAlertSound then ODD.Audio:PlayRadarAlertSound(3) end
            else
                ODD:Log("Comandos de sonido: /odd sound kill | /odd sound achieve | /odd sound nemesis | /odd sound male | /odd sound female")
                if ODD.Audio and ODD.Audio.PlayRadarAlertSound then ODD.Audio:PlayRadarAlertSound() end
            end
        elseif cmd == "sb" or cmd == "soundboard" then
            if arg and arg ~= "" then
                if arg == "mute" then
                    local isMuted = ODD.Database:GetSetting("muteSoundboard") or false
                    ODD.Database:SetSetting("muteSoundboard", not isMuted)
                    ODD:Log("Soundboard: %s", not isMuted and "|cFFFF2020SILENCIADO|r" or "|cFF00FF00ACTIVADO|r")
                elseif arg == "mini" or arg == "modal" or arg == "popout" or arg == "float" then
                    if ODD.UI and ODD.UI.SoundboardModal then
                        ODD.UI.SoundboardModal:Toggle()
                    end
                elseif arg:find("^play ") then
                    local sId = arg:sub(6):match("^%s*(.-)%s*$")
                    if ODD.Soundboard then ODD.Soundboard:TriggerSound(sId) end
                else
                    if ODD.Soundboard then ODD.Soundboard:TriggerSound(arg) end
                end
            else
                if ODD.UI and ODD.UI.SoundboardModal then
                    ODD.UI.SoundboardModal:Toggle()
                end
            end
        elseif cmd == "nemdiag" then
            if ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.DiagnoseDeathRecap then
                ODD.PvP.Tracker:DiagnoseDeathRecap()
            end
        elseif cmd == "status" then
            ODD:Log("=== Estado de ODD (%s) ===", ODD.version)
            local caps = ODD.Capabilities:GetAll()
            for k, v in pairs(caps) do
                print(string.format("  - %s: |cFF00FF00%s|r", k, tostring(v)))
            end
        elseif cmd == "photo" or cmd == "foto" or cmd == "screenshot" then
            local isPhoto = ODD._photoMode or false
            ODD._photoMode = not isPhoto
            local frame = ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard:Create()
            if frame then
                if ODD._photoMode then
                    -- Al emparentar a WorldFrame, heredamos la escala 1.0 de la pantalla completa (haciéndolo gigante).
                    -- Multiplicamos por la escala efectiva de UIParent para mantener exactamente el mismo tamaño visual.
                    local uScale = UIParent:GetEffectiveScale() or 1
                    frame:SetParent(WorldFrame)
                    frame:ClearAllPoints()
                    frame:SetPoint("CENTER", WorldFrame, "CENTER", 0, 0)
                    local baseScale = (ODD.Database and ODD.Database:GetSetting("uiScale")) or 1.0
                    frame:SetScale(baseScale * uScale)
                    frame:SetFrameStrata("HIGH")
                    frame:Show()

                    -- Registrar monitor de visibilidad: si el motor de WoW intenta ocultarlo por Alt+Z, forzar Show()
                    if not ODD._photoHooked then
                        ODD._photoHooked = true
                        frame:HookScript("OnHide", function(self)
                            if ODD._photoMode then
                                self:Show()
                            end
                        end)
                    end

                    ODD:Log("|cFF00FF00Modo Foto ACTIVADO|r: El dashboard mantendrá su tamaño y permanecerá visible con Alt+Z.")
                else
                    frame:SetParent(UIParent)
                    frame:ClearAllPoints()
                    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
                    local baseScale = (ODD.Database and ODD.Database:GetSetting("uiScale")) or 1.0
                    frame:SetScale(baseScale)
                    frame:SetFrameStrata("HIGH")
                    frame:Show()
                    ODD:Log("|cFFFF8000Modo Foto DESACTIVADO|r: El dashboard vuelve a UIParent.")
                end
            end
        elseif cmd == "mock" or cmd == "demo" then
            ODD:Log("El comando /odd mock ha sido retirado para proteger los datos reales del jugador.")
        elseif cmd == "version" then
            local ver, build, _, toc = GetBuildInfo()
            ODD:Log("ODD Version: %s | Cliente: %s (Build %s, Interface %s)", ODD.version, ver, build, tostring(toc))
        else
            ODD:Log(L["CMD_HELP_TITLE"])
            print(L["CMD_HELP_SHOW"])
            print(L["CMD_HELP_STATUS"])
            print(L["CMD_HELP_VERSION"])
        end
    end)

    if not success then
        print("|cFFFF0000[ODD Error en comando]:|r " .. tostring(err))
    end
end
