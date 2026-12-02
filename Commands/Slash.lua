local addonName, addonTable = ...
local ODD = addonTable.ODD
local L = addonTable.L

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
                    ODD.Network.Sync.DisplayAchievementInChat(nil, pName, pClass or "SHAMAN", "gnome_25", "Fumigador Oficial", 15, time(), false)
                end
            elseif arg == "update" or arg == "version" then
                ODD:Log("Simulando detección P2P de versión desactualizada...")
                local warnMsg = string.format("|cFFFF8000[ODD]|r |cFFFF2020¡Nueva versión disponible!|r Tienes una versión desactualizada (|cFFFFD100v%s|r). Ya puedes descargar la nueva versión (|cFF00FF00v0.4.0-alpha|r) desde GitHub o WowUp.",
                    tostring(ODD.version))
                DEFAULT_CHAT_FRAME:AddMessage(warnMsg)
            elseif arg == "nemesis" then
                ODD:Log("Simulando muerte ante jugador enemigo para probar [Añadir a Némesis]...")
                if ODD.PvP and ODD.PvP.Tracker and ODD.PvP.Tracker.RecordNemesisKillOnPlayer then
                    ODD.PvP.Tracker:RecordNemesisKillOnPlayer("Player-Test-Nem01", "Gankerman")
                end
            elseif arg and arg:lower():find("^questkill") then
                local qTarget = arg:match("^%S+%s+(.+)$")
                if ODD.Guild and ODD.Guild.NemesisQuests then
                    local list = ODD.Guild.NemesisQuests:GetQuestsList("active")
                    local targetQ = list[1]
                    if qTarget then
                        for _, q in ipairs(list) do
                            if q.enemyName and q.enemyName:lower() == qTarget:lower() then
                                targetQ = q
                                break
                            end
                        end
                    end
                    if targetQ then
                        targetQ.lastKillAt = 0 -- bypass dedupe para prueba manual
                        local killerName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
                        ODD.Guild.NemesisQuests:OnNemesisKilled(targetQ.enemyGuid, targetQ.enemyName, killerName)
                    else
                        ODD:Log("No hay misiones activas. Crea una primero desde PvP -> Hermandad -> [+Misión].")
                    end
                end
            else
                ODD:Log("Comandos de simulación: /odd testmsg kill | achieve | nemesis | questkill | update")
            end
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
