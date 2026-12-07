local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

ODD.Database = ODD.Database or {}
local Schema = {}
ODD.Database.Schema = Schema

Schema.CURRENT_VERSION = 1

Schema.DefaultGlobalDB = {
    schemaVersion = 1,
    settings = {
        debugMode = false,
        sharePresence = true,
        shareProfile = true,
        shareStats = true,
        muteGuildAnnouncements = false, -- Si está marcado, silencia por completo el envío de anuncios al chat de hermandad
        muteSounds = false,             -- Silenciar todos los efectos de sonido de ODD
        muteErrors = true,              -- Silenciar mensajes y avisos de error del addon en el chat (activado por defecto)
        muteSoundboardChat = false,     -- Silenciar los mensajes de aviso en el chat cuando se reproducen sonidos del soundboard
        enableGnomeRadar = true,        -- Alerta sonora/visual al detectar un gnomo enemigo cercano
        showTooltipTitle = true,        -- Mostrar título honorífico ODD en el tooltip al pasar el ratón sobre compañeros
        showTargetTitle = true,         -- Mostrar insignia de título honorífico ODD en el marco de objetivo
        showHUD = false,                -- Mostrar el HUD compacto flotante en pantalla (estilo GRS)
        hudPos = nil,                   -- Posición guardada del HUD
        theme = "auto",                 -- Tema visual por clase WoW: auto (tu clase) o warrior, paladin, hunter, rogue, priest, shaman, mage, warlock, druid
        uiScale = 1.0,                  -- Escala personalizada del Dashboard (0.7 a 1.2)
    },
    profiles = {},     -- perfiles conocidos de hermandad indexados por GUID/nombre
    rosterCache = {
        updatedAt = 0,
        members = {},
    },
    syncMeta = {
        lastSyncTimestamp = 0,
    },
    guildHistory = {}, -- historial colectivo de desahucios de hermandad (locales + remotos P2P, hasta 50 registros)
    guildNemesis = {}, -- [enemyGUID] = { guid, name, class, race, zone, note, reportedBy, reportedClass, status, deathsTo, killsOn, avengedBy, firstReported, updatedAt, origin }
    guildNemesisDismissed = {}, -- [enemyGUID] = timestamp de descarte local para evitar re-sincronizar antiguos
    guildQuests = {}, -- [questId] = { id, enemyGuid, enemyName, enemyClass, enemyRace, targetKills, currentKills, reward, createdBy, createdAt, updatedAt, lastKillAt, completedBy, completedAt, status }
    guildQuestsDismissed = {}, -- [questId] = timestamp de ocultado local
    guildQuestsCancelled = {}, -- [questId] = { at, by, enemyGuid, enemyName } cancelaciones globales autorizadas
}

Schema.DefaultCharacterDB = {
    schemaVersion = 1,
    identity = {
        guid = nil,
        name = nil,
        realm = nil,
        class = nil,
        race = nil,
        mainCharacter = nil,
        customRole = nil,
    },
    observations = {
        gnomes = {
            kills = 0,
            records = {},
            stats = {}, -- contadores persistentes e incrementales de por vida: zones = {}, classes = {}, eating = 0, mounted = 0, guildGroup = 0, lvl60 = 0
        },
        pvp = {
            matches = {},
            nemesis = {}, -- [enemyGUID] = { name, class, race, deathsTo = number, killsOn = number, lastEncounter = timestamp, lastDeathAt = timestamp, zone = string, status = "WANTED"|"AVENGED", note = string, sharedAt = timestamp }
            nemesisStats = {
                personalAvenged = 0,
                guildAvenged = 0,
                sharedCount = 0,
                sharedGuids = {},
                questsCreated = 0,
                questsCompleted = 0,
                paidQuestsAsCreator = 0,
                stealthAvenged = 0,
                gnomeNemesisAvenged = 0,
                radarNemesisKills = 0,
                fastRevenge = false,
                patientRevenge = false,
                highDebtAvenged = false,
                positiveScore = false,
                highRiskQuest = false,
                teamworkAvenged = false,
                racesAvenged = {},
            },
        }
    }
}
