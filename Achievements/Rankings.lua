local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Rankings = {}
ODD.Achievements = ODD.Achievements or {}
ODD.Achievements.Rankings = Rankings

-- Catálogo completo de títulos honoríficos (ordenados por prestigio automático descendente)
local TITLE_CATALOG = {
    {
        id = "rank_kills",
        name = "El Fumigador Jefe",
        hex = "FFFFD100",
        desc = "Ir Top #1 en bajas de gnomos de la hermandad (mínimo 5 bajas).",
        check = function(s) return s.isRank1Kills and (s.kills or 0) >= 5 end,
    },
    {
        id = "rank_points",
        name = "Inspector de Desokupaciones",
        hex = "FF00FFCC",
        desc = "Ir Top #1 en puntos de logro de la hermandad (mínimo 20 puntos).",
        check = function(s) return s.isRank1Points and (s.points or 0) >= 20 end,
    },
    {
        id = "kills_1000",
        name = "Gnomocida Legendario",
        hex = "FFFF4500",
        desc = "Alcanzar 1000 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 1000 end,
    },
    {
        id = "pts_750",
        name = "Gran Maestre de Orgrimmar",
        hex = "FFFFD100",
        desc = "Alcanzar 750 puntos de logro.",
        check = function(s) return (s.points or 0) >= 750 end,
    },
    {
        id = "kills_500",
        name = "Leyenda Desokupa",
        hex = "FFFF5520",
        desc = "Alcanzar 500 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 500 end,
    },
    {
        id = "nem_25",
        name = "Justiciero Implacable",
        hex = "FFFF1E56",
        desc = "Abatir 25 Némesis (personales o de hermandad).",
        check = function(s) return (s.nemAvenged or 0) >= 25 end,
    },
    {
        id = "quest_10",
        name = "Cazarrecompensas Legendario",
        hex = "FFFFC300",
        desc = "Completar 10 misiones de caza de hermandad.",
        check = function(s) return (s.questsCompleted or 0) >= 10 end,
    },
    {
        id = "kills_250",
        name = "Exterminador Supremo",
        hex = "FFFF2020",
        desc = "Alcanzar 250 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 250 end,
    },
    {
        id = "pts_400",
        name = "Señor de las Medallas",
        hex = "FFE066FF",
        desc = "Alcanzar 400 puntos de logro.",
        check = function(s) return (s.points or 0) >= 400 end,
    },
    {
        id = "nem_10",
        name = "Vengador de la Horda",
        hex = "FFFF4D6D",
        desc = "Abatir 10 Némesis.",
        check = function(s) return (s.nemAvenged or 0) >= 10 end,
    },
    {
        id = "kills_100",
        name = "Terror de Gnomeregan",
        hex = "FFFF3838",
        desc = "Alcanzar 100 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 100 end,
    },
    {
        id = "quest_3",
        name = "Sicario de la Horda",
        hex = "FFFFD644",
        desc = "Completar 3 misiones de caza de hermandad.",
        check = function(s) return (s.questsCompleted or 0) >= 3 end,
    },
    {
        id = "pts_200",
        name = "Héroe Condecorado",
        hex = "FFBA55D3",
        desc = "Alcanzar 200 puntos de logro.",
        check = function(s) return (s.points or 0) >= 200 end,
    },
    {
        id = "kills_50",
        name = "Azote de Manitas",
        hex = "FFFF5050",
        desc = "Alcanzar 50 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 50 end,
    },
    {
        id = "nem_share_5",
        name = "Vigía de Orgrimmar",
        hex = "FFFFAA33",
        desc = "Compartir 5 Némesis con la hermandad.",
        check = function(s) return (s.sharedCount or 0) >= 5 end,
    },
    {
        id = "quest_patron",
        name = "Patrón de Cacerías",
        hex = "FF5CE07E",
        desc = "Publicar 3 misiones de caza o confirmar 1 pago de recompensa.",
        check = function(s) return (s.questsCreated or 0) >= 3 or (s.paidQuestsAsCreator or 0) >= 1 end,
    },
    {
        id = "duel_10",
        name = "Duelista de Orgrimmar",
        hex = "FF3FC7EB",
        desc = "Ganar 10 duelos (Duelista de Orgrimmar).",
        check = function(s) return (s.medals or {})["duel_win_10"] == true end,
    },
    {
        id = "duel_25",
        name = "Señor de la Arena",
        hex = "FFFFD100",
        desc = "Ganar 25 duelos (Señor de la Arena).",
        check = function(s) return (s.medals or {})["duel_win_25"] == true end,
    },
    {
        id = "duel_streak",
        name = "Invicto de Durotar",
        hex = "FFFF8822",
        desc = "Alcanzar una racha de 5 duelos ganados seguidos.",
        check = function(s) return (s.medals or {})["duel_streak_5"] == true end,
    },
    {
        id = "duel_loss",
        name = "Saco de Boxeo",
        hex = "FFAAAAAA",
        desc = "Perder 5 duelos (Saco de Boxeo).",
        check = function(s) return (s.medals or {})["duel_loss_5"] == true end,
    },
    {
        id = "pts_75",
        name = "Veterano Laureado",
        hex = "FF9370DB",
        desc = "Alcanzar 75 puntos de logro.",
        check = function(s) return (s.points or 0) >= 75 end,
    },
    {
        id = "kills_25",
        name = "Desalojador Élite",
        hex = "FFFF8000",
        desc = "Alcanzar 25 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 25 end,
    },
    {
        id = "nem_3",
        name = "Cobrador de Deudas",
        hex = "FFFF758F",
        desc = "Abatir 3 Némesis.",
        check = function(s) return (s.nemAvenged or 0) >= 3 end,
    },
    {
        id = "quest_1",
        name = "Mercenario Desokupa",
        hex = "FFE6C255",
        desc = "Completar 1 misión de caza de hermandad.",
        check = function(s) return (s.questsCompleted or 0) >= 1 end,
    },
    {
        id = "kills_10",
        name = "Cazarratas",
        hex = "FF00FF00",
        desc = "Alcanzar 10 bajas de gnomos.",
        check = function(s) return (s.kills or 0) >= 10 end,
    },
    {
        id = "pts_15",
        name = "Coleccionista de Medallas",
        hex = "FFA330C9",
        desc = "Alcanzar 15 puntos de logro.",
        check = function(s) return (s.points or 0) >= 15 end,
    },
    {
        id = "nem_1",
        name = "Ojo por Ojo",
        hex = "FFFF99AA",
        desc = "Saldar tu primera venganza contra un Némesis.",
        check = function(s) return (s.nemAvenged or 0) >= 1 end,
    },
    {
        id = "kills_1",
        name = "Desokupador Novato",
        hex = "FF69CCF0",
        desc = "Conseguir tu primera baja de gnomo.",
        check = function(s) return (s.kills or 0) >= 1 end,
    },
    {
        id = "aspirante",
        name = "Aspirante",
        hex = "FF888888",
        desc = "Título inicial para miembros de la hermandad.",
        check = function() return true end,
    },
}

local TITLE_BY_ID = {}
for _, def in ipairs(TITLE_CATALOG) do
    TITLE_BY_ID[def.id] = def
end

local FRAME_BASE_PATH = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Frames\\"

local FRAME_CATALOG = {
    {
        id = "gold_winged",
        name = "Dragón Alado Áureo",
        hex = "FFFFD100",
        texture = FRAME_BASE_PATH .. "frame_gold_winged.tga",
        desc = "Liderar el Ranking Top 1 (con ≥ 250 bajas o ≥ 200 puntos) o lograr Exterminador de Bolsillo (1000 bajas).",
        check = function(s)
            local m = s.medals or {}
            local r1Qualified = (s.isRank1Kills and (s.kills or 0) >= 250) or (s.isRank1Points and (s.points or 0) >= 200)
            return r1Qualified or (s.kills or 0) >= 1000 or m["gnome_1000"] == true
        end,
    },
    {
        id = "magma",
        name = "Dragón de Magma",
        hex = "FFFF5500",
        texture = FRAME_BASE_PATH .. "frame_magma.tga",
        desc = "Alcanzar 500 bajas de gnomo (Genocida de Gnomeregan) o 300 puntos de logro.",
        check = function(s)
            local m = s.medals or {}
            return (s.kills or 0) >= 500 or (s.points or 0) >= 300 or m["gnome_500"] == true
        end,
    },
    {
        id = "platinum",
        name = "Dragón de Platino",
        hex = "FFE6F4FF",
        texture = FRAME_BASE_PATH .. "frame_platinum.tga",
        desc = "Alcanzar 200 puntos de logro o completar Desokupa Global (10 zonas).",
        check = function(s)
            local m = s.medals or {}
            return (s.points or 0) >= 200 or m["gnome_zones_10"] == true
        end,
    },
    {
        id = "gold",
        name = "Dragón Dorado",
        hex = "FFFFB800",
        texture = FRAME_BASE_PATH .. "frame_gold.tga",
        desc = "Alcanzar 100 bajas de gnomo o 100 puntos de logro.",
        check = function(s)
            local m = s.medals or {}
            return (s.kills or 0) >= 100 or (s.points or 0) >= 100 or m["gnome_100"] == true
        end,
    },
    {
        id = "storm",
        name = "Dragón de Tormenta",
        hex = "FF3FC7EB",
        texture = FRAME_BASE_PATH .. "frame_storm.tga",
        desc = "Completar Ojo del Radar, Desokupación Exprés o alcanzar 50 bajas de gnomo.",
        check = function(s)
            local m = s.medals or {}
            return (s.kills or 0) >= 50 or m["nemesis_radar_eye"] == true or m["gnome_quick_triple"] == true or m["gnome_50"] == true
        end,
    },
    {
        id = "void",
        name = "Dragón del Vacío",
        hex = "FFB666FF",
        texture = FRAME_BASE_PATH .. "frame_void.tga",
        desc = "Completar Cazador de Sombras (Némesis Pícaro/Druida) o David contra Goliat al Revés.",
        check = function(s)
            local m = s.medals or {}
            return m["nemesis_stealth"] == true or m["gnome_skull"] == true
        end,
    },
    {
        id = "fel",
        name = "Dragón Vil",
        hex = "FF40FF40",
        texture = FRAME_BASE_PATH .. "frame_fel.tga",
        desc = "Completar ¿Gnomo y Encima Némesis? o Visita a Domicilio (Dun Morogh / Gnomeregan).",
        check = function(s)
            local m = s.medals or {}
            return m["nemesis_gnome"] == true or m["gnome_home"] == true
        end,
    },
    {
        id = "crimson",
        name = "Dragón Carmesí",
        hex = "FFE03030",
        texture = FRAME_BASE_PATH .. "frame_crimson.tga",
        desc = "Saldar 5 venganzas contra Némesis o completar Veterano de Batalla (10 BGs).",
        check = function(s)
            local m = s.medals or {}
            return (s.nemAvenged or 0) >= 5 or m["nemesis_avenged_5"] == true or m["bg_10"] == true
        end,
    },
    {
        id = "silver",
        name = "Dragón Plateado",
        hex = "FFC8D4E6",
        texture = FRAME_BASE_PATH .. "frame_silver.tga",
        desc = "Conseguir 10 bajas de gnomo o tu primera venganza contra un Némesis.",
        check = function(s)
            local m = s.medals or {}
            return (s.kills or 0) >= 10 or (s.nemAvenged or 0) >= 1 or m["gnome_10"] == true or m["nemesis_avenged_1"] == true
        end,
    },
    {
        id = "spain",
        name = "Dragón Hispano",
        hex = "FFFFCC00",
        texture = FRAME_BASE_PATH .. "frame_spain.tga",
        desc = "Abate a tu primer gnomo en mundo abierto (Primer Desalojo).",
        check = function(s)
            local m = s.medals or {}
            return (s.kills or 0) >= 1 or m["gnome_1"] == true
        end,
    },
    {
        id = "contract_5",
        name = "Dragón Gran Desokupador",
        hex = "FFFF4433",
        texture = FRAME_BASE_PATH .. "frame_contract_5.tga",
        desc = "Completa 5 Contratos Semanales de hermandad (Gran Desokupador).",
        check = function(s)
            local m = s.medals or {}
            return m["contract_5"] == true
        end,
    },
    {
        id = "contract_3",
        name = "Dragón Ejecutor",
        hex = "FFFF8822",
        texture = FRAME_BASE_PATH .. "frame_contract_3.tga",
        desc = "Completa 3 Contratos Semanales de hermandad (Ejecutor Semanal).",
        check = function(s)
            local m = s.medals or {}
            return m["contract_3"] == true
        end,
    },
    {
        id = "contract_1",
        name = "Dragón Mercenario",
        hex = "FFCD7F32",
        texture = FRAME_BASE_PATH .. "frame_contract_1.tga",
        desc = "Completa 1 Contrato Semanal de hermandad (Mercenario de la Horda).",
        check = function(s)
            local m = s.medals or {}
            return m["contract_1"] == true
        end,
    },
    {
        id = "jungle",
        name = "Dragón Gurubashi",
        hex = "FF2ECC71",
        texture = FRAME_BASE_PATH .. "frame_jungle.tga",
        desc = "Completa Señor de la Selva Desokupa (25 gnomos en Vega de Tuercespina).",
        check = function(s)
            local m = s.medals or {}
            return m["zone_stv_25"] == true
        end,
    },
    {
        id = "obsidian",
        name = "Dragón de Obsidiana",
        hex = "FFFF7733",
        texture = FRAME_BASE_PATH .. "frame_obsidian.tga",
        desc = "Completa Abuso de Poder Desokupa (25 gnomos de nivel gris).",
        check = function(s)
            local m = s.medals or {}
            return m["gnome_gray_25"] == true
        end,
    },
    {
        id = "bounty",
        name = "Dragón Cazarrecompensas",
        hex = "FFCC2233",
        texture = FRAME_BASE_PATH .. "frame_bounty.tga",
        desc = "Completa Sicario de Orgrimmar (5 misiones de caza de hermandad).",
        check = function(s)
            local m = s.medals or {}
            return m["nemesis_quest_complete_5"] == true
        end,
    },
    {
        id = "arcane_quad",
        name = "Dragón Interdisciplinar",
        hex = "FF33CCFF",
        texture = FRAME_BASE_PATH .. "frame_arcane_quad.tga",
        desc = "Completa Desalojo Interdisciplinar (1 gnomo de cada clase).",
        check = function(s)
            local m = s.medals or {}
            return m["class_all"] == true
        end,
    },
    {
        id = "warlord",
        name = "Dragón Señor de la Guerra",
        hex = "FFE02020",
        texture = FRAME_BASE_PATH .. "frame_warlord.tga",
        desc = "Completa 15 Venganzas de Hermandad (nemesis_guild_avenged_15).",
        check = function(s)
            local m = s.medals or {}
            return m["nemesis_guild_avenged_15"] == true
        end,
    },
}

local FRAME_BY_ID = {}
for _, def in ipairs(FRAME_CATALOG) do
    FRAME_BY_ID[def.id] = def
end

function Rankings:GetTitleCatalog()
    return TITLE_CATALOG
end

function Rankings:GetTitleById(titleId)
    if not titleId then return nil end
    return TITLE_BY_ID[titleId]
end

function Rankings:GetSelectedTitleId()
    local charDB = ODD.Database and ODD.Database:GetChar()
    local tid = charDB and charDB.identity and charDB.identity.selectedTitleId
    if tid and tid ~= "" and (tid == "auto" or TITLE_BY_ID[tid]) then
        return tid
    end
    return "auto"
end

function Rankings:GetFrameCatalog()
    return FRAME_CATALOG
end

function Rankings:GetFrameById(frameId)
    if not frameId then return nil end
    return FRAME_BY_ID[frameId]
end

function Rankings:GetSelectedFrameId()
    local charDB = ODD.Database and ODD.Database:GetChar()
    local fid = charDB and charDB.identity and charDB.identity.selectedFrameId
    if fid == "none" then
        return "none"
    end
    if fid and fid ~= "" and (fid == "auto" or FRAME_BY_ID[fid]) then
        return fid
    end
    return "auto"
end

function Rankings:GetCompletedMedalSet()
    local set = {}
    if ODD.Achievements and ODD.Achievements.Medals and ODD.Achievements.Medals.GetPlayerMedals then
        local ok, medals = pcall(function() return ODD.Achievements.Medals:GetPlayerMedals() end)
        if ok and type(medals) == "table" then
            for _, m in ipairs(medals) do
                if m.completed and m.id then
                    set[m.id] = true
                end
            end
        end
    end
    return set
end

function Rankings:ResolveHonoraryFrame(stats)
    local chosenId = stats and stats.selectedFrameId
    if chosenId == "none" then
        return nil, nil, "none", nil
    end

    if chosenId and chosenId ~= "" and chosenId ~= "auto" then
        local chosenDef = FRAME_BY_ID[chosenId]
        if chosenDef then
            if (stats and stats.allowChosenRemote) or chosenDef.check(stats) then
                return chosenDef.name, chosenDef.hex, chosenDef.id, chosenDef.texture
            end
        end
    end

    for _, def in ipairs(FRAME_CATALOG) do
        if def.check(stats) then
            return def.name, def.hex, def.id, def.texture
        end
    end

    return nil, nil, nil, nil
end

-- Calcula el título honorífico interno de hermandad según méritos (o elección activa desbloqueada)
function Rankings:GetHonoraryTitle(kills, points, isRank1Kills, isRank1Points, extraStats)
    local stats = {
        kills = kills or 0,
        points = points or 0,
        isRank1Kills = isRank1Kills == true,
        isRank1Points = isRank1Points == true,
        nemAvenged = extraStats and extraStats.nemAvenged or 0,
        questsCompleted = extraStats and extraStats.questsCompleted or 0,
        sharedCount = extraStats and extraStats.sharedCount or 0,
        questsCreated = extraStats and extraStats.questsCreated or 0,
        paidQuestsAsCreator = extraStats and extraStats.paidQuestsAsCreator or 0,
    }

    local chosenId = extraStats and extraStats.selectedTitleId
    if chosenId and chosenId ~= "" and chosenId ~= "auto" then
        local chosenDef = TITLE_BY_ID[chosenId]
        if chosenDef then
            if (extraStats and extraStats.allowChosenRemote) or chosenDef.check(stats) then
                return chosenDef.name, chosenDef.hex, chosenDef.id
            end
        end
    end

    for _, def in ipairs(TITLE_CATALOG) do
        if def.check(stats) then
            return def.name, def.hex, def.id
        end
    end

    return "Aspirante", "FF888888", "aspirante"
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
                    origin = string.format("Sincronizado por %s", name),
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
function Rankings:GetPlayerHonoraryInfo(playerName, allowGuildFallback)
    if not ODD.Database then return nil end

    local charDB = ODD.Database:GetChar()
    local globalDB = ODD.Database:GetGlobal()
    local profiles = (globalDB and globalDB.profiles) or {}

    local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or ""
    local myShort = UnitName("player") or myName
    if not playerName or playerName == "" then
        playerName = (myName ~= "" and myName) or myShort
    end
    if not playerName or playerName == "" then return nil end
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
    local sharedCount, questsCreated, paidQuestsAsCreator = 0, 0, 0
    local selectedTitleId = nil
    local selectedFrameId = nil
    local medalsSet = nil
    local allowChosenRemote = false
    local resolvedName = playerName
    if isSelf then
        resolvedName = (myName ~= "" and myName) or myShort
        selectedTitleId = charDB and charDB.identity and charDB.identity.selectedTitleId
        selectedFrameId = charDB and charDB.identity and charDB.identity.selectedFrameId
        medalsSet = self:GetCompletedMedalSet()
        if charDB and charDB.observations and charDB.observations.gnomes then
            kills = charDB.observations.gnomes.kills or 0
        end
        if charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.nemesisStats then
            local nst = charDB.observations.pvp.nemesisStats
            nemAvenged = (nst.personalAvenged or 0) + (nst.guildAvenged or 0)
            nemQuests = nst.questsCompleted or 0
            sharedCount = nst.sharedCount or 0
            questsCreated = nst.questsCreated or 0
            paidQuestsAsCreator = nst.paidQuestsAsCreator or 0
        end
        if ODD.Achievements and ODD.Achievements.Medals then
            points = ODD.Achievements.Medals:GetPlayerAchievementPoints()
        end
    else
        local prof = profiles[playerName] or profiles[cleanInput]
        if prof then
            resolvedName = profiles[playerName] and playerName or cleanInput
        else
            for pName, pData in pairs(profiles) do
                if isSameFn and isSameFn(ODD.API.Forever, pName, playerName) then
                    prof = pData
                    resolvedName = pName
                    break
                end
                local pClean = Ambiguate(pName, "none"):lower()
                if pClean == lowerInput then
                    prof = pData
                    resolvedName = pName
                    break
                end
            end
        end
        if not prof then
            local inGuildRoster = false
            if allowGuildFallback then
                inGuildRoster = true
            elseif ODD.Guild and ODD.Guild.Roster and ODD.Guild.Roster.GetCachedMembers then
                for _, gm in ipairs(ODD.Guild.Roster:GetCachedMembers() or {}) do
                    if gm.name and ((isSameFn and isSameFn(ODD.API.Forever, gm.name, playerName)) or Ambiguate(gm.name, "none"):lower() == lowerInput) then
                        inGuildRoster = true
                        break
                    end
                end
            end
            if not inGuildRoster then
                return nil
            end
            prof = {}
        end
        kills = prof.gnomeKills or 0
        points = prof.achievementPoints or 0
        nemAvenged = prof.nemesisAvenged or 0
        nemQuests = prof.nemesisQuests or 0
        selectedTitleId = prof.selectedTitleId
        selectedFrameId = prof.selectedFrameId
        allowChosenRemote = true
    end

    local now = time()
    if (now - cachedTopAt) >= 2 then
        cachedR1Kills = nil
        cachedR1Points = nil
        local kBoard = self:GetGnomeLeaderboard("kills")
        if kBoard and kBoard[1] and (kBoard[1].kills or 0) > 0 then
            cachedR1Kills = kBoard[1].name
        end
        local pBoard = self:GetGnomeLeaderboard("points")
        if pBoard and pBoard[1] and (pBoard[1].points or 0) > 0 then
            cachedR1Points = pBoard[1].name
        end
        cachedTopAt = now
    end

    local resolvedLower = Ambiguate(resolvedName or "", "none"):lower()
    local isR1K = (cachedR1Kills ~= nil) and (
        (isSameFn and isSameFn(ODD.API.Forever, resolvedName, cachedR1Kills))
        or resolvedLower == Ambiguate(cachedR1Kills, "none"):lower()
    )
    local isR1P = (cachedR1Points ~= nil) and (
        (isSameFn and isSameFn(ODD.API.Forever, resolvedName, cachedR1Points))
        or resolvedLower == Ambiguate(cachedR1Points, "none"):lower()
    )
    local title, colorHex, titleId = self:GetHonoraryTitle(kills, points, isR1K, isR1P, {
        nemAvenged = nemAvenged,
        questsCompleted = nemQuests,
        sharedCount = sharedCount,
        questsCreated = questsCreated,
        paidQuestsAsCreator = paidQuestsAsCreator,
        selectedTitleId = selectedTitleId,
        allowChosenRemote = allowChosenRemote,
    })

    local frameName, frameHex, frameId, framePath = self:ResolveHonoraryFrame({
        kills = kills,
        points = points,
        isRank1Kills = isR1K,
        isRank1Points = isR1P,
        nemAvenged = nemAvenged,
        questsCompleted = nemQuests,
        sharedCount = sharedCount,
        questsCreated = questsCreated,
        paidQuestsAsCreator = paidQuestsAsCreator,
        medals = medalsSet,
        selectedFrameId = selectedFrameId,
        allowChosenRemote = allowChosenRemote,
    })

    return {
        title = title,
        titleId = titleId,
        colorHex = colorHex,
        frameId = frameId,
        frameName = frameName,
        frameHex = frameHex,
        framePath = framePath,
        selectedFrameId = selectedFrameId or "auto",
        kills = kills,
        points = points,
        nemAvenged = nemAvenged,
        nemQuests = nemQuests,
        sharedCount = sharedCount,
        questsCreated = questsCreated,
        paidQuestsAsCreator = paidQuestsAsCreator,
        isRank1Kills = isR1K,
        isRank1Points = isR1P,
        isSelf = isSelf,
    }
end

function Rankings:BuildStatsSnapshot(playerName, includeMedals)
    local target = playerName or (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player")
    local info = self:GetPlayerHonoraryInfo(target) or {
        kills = 0, points = 0, nemAvenged = 0, nemQuests = 0,
        sharedCount = 0, questsCreated = 0, paidQuestsAsCreator = 0,
        isRank1Kills = false, isRank1Points = false, isSelf = true,
    }
    return {
        kills = info.kills or 0,
        points = info.points or 0,
        nemAvenged = info.nemAvenged or 0,
        questsCompleted = info.nemQuests or 0,
        sharedCount = info.sharedCount or 0,
        questsCreated = info.questsCreated or 0,
        paidQuestsAsCreator = info.paidQuestsAsCreator or 0,
        isRank1Kills = info.isRank1Kills == true,
        isRank1Points = info.isRank1Points == true,
        medals = includeMedals and (info.isSelf and self:GetCompletedMedalSet() or {}) or nil,
    }
end

function Rankings:GetPlayerAvailableTitles(playerName)
    local stats = self:BuildStatsSnapshot(playerName, false)
    local list = {}
    local unlockedCount = 0
    for _, def in ipairs(TITLE_CATALOG) do
        local isUnlocked = def.check(stats) == true
        if isUnlocked then
            unlockedCount = unlockedCount + 1
        end
        table.insert(list, {
            id = def.id,
            name = def.name,
            hex = def.hex,
            desc = def.desc,
            unlocked = isUnlocked,
        })
    end

    return list, unlockedCount, #TITLE_CATALOG
end

function Rankings:GetPlayerAvailableFrames(playerName)
    local stats = self:BuildStatsSnapshot(playerName, true)
    local list = {}
    local unlockedCount = 0
    for _, def in ipairs(FRAME_CATALOG) do
        local isUnlocked = def.check(stats) == true
        if isUnlocked then
            unlockedCount = unlockedCount + 1
        end
        table.insert(list, {
            id = def.id,
            name = def.name,
            hex = def.hex,
            desc = def.desc,
            texture = def.texture,
            unlocked = isUnlocked,
        })
    end

    return list, unlockedCount, #FRAME_CATALOG
end

local function ApplyIdentitySelection(fieldName, storedValue)
    local charDB = ODD.Database and ODD.Database:GetChar()
    if not charDB then return false end

    charDB.identity = charDB.identity or {}
    charDB.identity[fieldName] = storedValue
    _G["ODDCharacterDB"] = charDB

    if ODD.Guild and ODD.Guild.Profiles and ODD.Guild.Profiles.SaveToGlobalProfiles then
        pcall(function() ODD.Guild.Profiles:SaveToGlobalProfiles() end)
    end
    Rankings:InvalidateTopCache()

    if ODD.UI then
        if ODD.UI.UnitBadge then
            if ODD.UI.UnitBadge.RefreshAllBadges then
                ODD.UI.UnitBadge:RefreshAllBadges()
            elseif ODD.UI.UnitBadge.RefreshTargetBadge then
                ODD.UI.UnitBadge:RefreshTargetBadge()
            end
        end
        if ODD.UI.RosterTab and ODD.UI.RosterTab.Refresh then
            ODD.UI.RosterTab:Refresh()
        end
    end
    if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastHello then
        ODD.Network.Sync:BroadcastHello()
    end

    return true
end

function Rankings:SetSelectedTitleId(titleId)
    local normalized = (type(titleId) == "string" and titleId ~= "" and TITLE_BY_ID[titleId]) and titleId or "auto"
    local stored = (normalized == "auto") and nil or normalized
    return ApplyIdentitySelection("selectedTitleId", stored)
end

function Rankings:SetSelectedFrameId(frameId)
    local normalized = "auto"
    if frameId == "none" then
        normalized = "none"
    elseif type(frameId) == "string" and frameId ~= "" and FRAME_BY_ID[frameId] then
        local stats = self:BuildStatsSnapshot(nil, true)
        if not FRAME_BY_ID[frameId].check(stats) then
            return false
        end
        normalized = frameId
    end

    local stored = (normalized == "auto") and nil or normalized
    return ApplyIdentitySelection("selectedFrameId", stored)
end

-- Mapeo de logros (Medals) hacia recompensas cosméticas (Títulos y Marcos de dragón)
local MEDAL_REWARDS = {
    gnome_1                = { titles = { "kills_1" },   frames = { "spain" } },
    gnome_10               = { titles = { "kills_10" },  frames = { "silver" } },
    gnome_25               = { titles = { "kills_25" } },
    gnome_50               = { titles = { "kills_50" },  frames = { "storm" } },
    gnome_100              = { titles = { "kills_100" }, frames = { "gold" } },
    gnome_250              = { titles = { "kills_250" } },
    gnome_500              = { titles = { "kills_500" }, frames = { "magma" } },
    gnome_1000             = { titles = { "kills_1000" }, frames = { "gold_winged" } },
    gnome_skull            = { frames = { "void" } },
    gnome_zones_10         = { frames = { "platinum" } },
    gnome_home             = { frames = { "fel" } },
    gnome_quick_triple     = { frames = { "storm" } },
    bg_10                  = { frames = { "crimson" } },
    nemesis_avenged_1      = { titles = { "nem_1" },     frames = { "silver" } },
    nemesis_avenged_5      = { frames = { "crimson" } },
    nemesis_share_5        = { titles = { "nem_share_5" } },
    nemesis_gnome          = { frames = { "fel" } },
    nemesis_stealth        = { frames = { "void" } },
    nemesis_radar_eye      = { frames = { "storm" } },
    nemesis_quest_complete_1 = { titles = { "quest_1" } },
    nemesis_quest_paid     = { titles = { "quest_patron" } },
    contract_1             = { frames = { "contract_1" } },
    contract_3             = { frames = { "contract_3" } },
    contract_5             = { frames = { "contract_5" } },
    zone_stv_25            = { frames = { "jungle" } },
    gnome_gray_25          = { frames = { "obsidian" } },
    nemesis_quest_complete_5 = { frames = { "bounty" } },
    class_all              = { frames = { "arcane_quad" } },
    nemesis_guild_avenged_15 = { frames = { "warlord" } },
    duel_win_10            = { titles = { "duel_10" } },
    duel_win_25            = { titles = { "duel_25" } },
    duel_streak_5          = { titles = { "duel_streak" } },
    duel_loss_5            = { titles = { "duel_loss" } },
}

function Rankings:GetRewardsForMedal(medalId)
    local out = { titles = {}, frames = {} }
    local map = medalId and MEDAL_REWARDS[medalId]
    if not map then return out end

    for _, tid in ipairs(map.titles or {}) do
        local def = TITLE_BY_ID[tid]
        if def then
            table.insert(out.titles, def)
        end
    end
    for _, fid in ipairs(map.frames or {}) do
        local def = FRAME_BY_ID[fid]
        if def then
            table.insert(out.frames, def)
        end
    end
    return out
end

-- Catálogo de fondos temáticos por clase para el modelo 3D en Cuartel General
local MODEL_BG_BASE_PATH = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\ClassBGs\\"
local MODEL_BG_CATALOG = {
    { id = "WARRIOR", name = "Forja de Orgrimmar",     classLabel = "Guerrero",  hex = "FFC79C6E", texture = MODEL_BG_BASE_PATH .. "bg_warrior.tga", desc = "Temática de Guerrero: forjas de hierro y estandartes de Orgrimmar." },
    { id = "PALADIN", name = "Sagrario de Lunargenta", classLabel = "Paladín",   hex = "FFF58CBA", texture = MODEL_BG_BASE_PATH .. "bg_paladin.tga", desc = "Temática de Paladín: santuario carmesí y luz dorada de Lunargenta." },
    { id = "HUNTER",  name = "Claro de los Baldíos",   classLabel = "Cazador",   hex = "FFABD473", texture = MODEL_BG_BASE_PATH .. "bg_hunter.tga",  desc = "Temática de Cazador: claros salvajes y fogatas en la espesura." },
    { id = "ROGUE",   name = "Callejón de Sombras",    classLabel = "Pícaro",    hex = "FFFFF569", texture = MODEL_BG_BASE_PATH .. "bg_rogue.tga",   desc = "Temática de Pícaro: callejones ocultos y neblina de veneno." },
    { id = "PRIEST",  name = "Templo Crepuscular",     classLabel = "Sacerdote", hex = "FFFFFFFF", texture = MODEL_BG_BASE_PATH .. "bg_priest.tga",  desc = "Temática de Sacerdote: equilibrio entre luz lunar y sombras." },
    { id = "SHAMAN",  name = "Altar de Durotar",       classLabel = "Chamán",    hex = "FF0070DE", texture = MODEL_BG_BASE_PATH .. "bg_shaman.tga",  desc = "Temática de Chamán: tótems ancestrales y relámpagos sobre Durotar." },
    { id = "MAGE",    name = "Observatorio Arcano",    classLabel = "Mago",      hex = "FF69CCF0", texture = MODEL_BG_BASE_PATH .. "bg_mage.tga",    desc = "Temática de Mago: runas arcanas y cristales de escarcha." },
    { id = "WARLOCK", name = "Cámara de Ritual Vil",   classLabel = "Brujo",     hex = "FF9482C9", texture = MODEL_BG_BASE_PATH .. "bg_warlock.tga", desc = "Temática de Brujo: cámara subterránea con fuego vil y runas." },
    { id = "DRUID",   name = "Arboleda Lunar",         classLabel = "Druida",    hex = "FFFF7D0A", texture = MODEL_BG_BASE_PATH .. "bg_druid.tga",   desc = "Temática de Druida: bosque sagrado bajo la luz de la luna." },
}

local MODEL_BG_BY_ID = {}
for _, bgDef in ipairs(MODEL_BG_CATALOG) do
    bgDef.texRatioV = 910 / 1024
    MODEL_BG_BY_ID[bgDef.id] = bgDef
end

function Rankings:GetModelBgCatalog()
    local list = {}
    for _, bgDef in ipairs(MODEL_BG_CATALOG) do
        table.insert(list, {
            id = bgDef.id,
            name = string.format("%s (%s)", bgDef.classLabel, bgDef.name),
            shortName = bgDef.name,
            classLabel = bgDef.classLabel,
            hex = bgDef.hex,
            texture = bgDef.texture,
            texCoord = { 0.04, 0.96, 0.08, 0.62 },
            desc = bgDef.desc,
            unlocked = true,
        })
    end
    return list
end

function Rankings:GetSelectedModelBgId()
    local charDB = ODD.Database and ODD.Database:GetChar()
    local sel = charDB and charDB.identity and charDB.identity.selectedModelBg
    if sel == "none" then
        return "none"
    end
    if type(sel) == "string" then
        local upper = sel:upper()
        if MODEL_BG_BY_ID[upper] then
            return upper
        end
    end
    return "auto"
end

function Rankings:SetSelectedModelBgId(bgId)
    local charDB = ODD.Database and ODD.Database:GetChar()
    if not charDB then return false end

    local stored = nil
    if bgId == "none" then
        stored = "none"
    elseif type(bgId) == "string" then
        local upper = bgId:upper()
        if MODEL_BG_BY_ID[upper] then
            stored = upper
        end
    end

    charDB.identity = charDB.identity or {}
    charDB.identity.selectedModelBg = stored
    _G["ODDCharacterDB"] = charDB
    if ODD.UI and ODD.UI.Dashboard then
        if ODD.UI.Dashboard.ApplyVisualTheme then
            ODD.UI.Dashboard:ApplyVisualTheme()
        elseif ODD.UI.Dashboard.RefreshWindowBackdrop then
            ODD.UI.Dashboard:RefreshWindowBackdrop()
        end
    end
    return true
end

function Rankings:ResolvePlayerModelBg(playerClass)
    local selId = self:GetSelectedModelBgId()
    if selId == "none" then
        return nil, "none", false
    end

    if selId ~= "auto" and MODEL_BG_BY_ID[selId] then
        return MODEL_BG_BY_ID[selId], selId, false
    end

    local rawClass = playerClass or select(2, UnitClass("player")) or "WARRIOR"
    local cUpper = type(rawClass) == "string" and rawClass:upper() or "WARRIOR"
    return MODEL_BG_BY_ID[cUpper], "auto", true
end
