local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Medals = {}
ODD.Achievements = ODD.Achievements or {}
ODD.Achievements.Medals = Medals

-- Definición extensa de medallas y títulos sobre gnomos
local MEDAL_DEFS = {
    -- 1. Bajas Totales
    { id = "gnome_1", name = "Primer Desalojo", desc = "Abate a tu primer gnomo en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_1.tga", req = 1, points = 5 },
    { id = "gnome_5", name = "Control de Plagas", desc = "Abate a 5 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_5.tga", req = 5, points = 5 },
    { id = "gnome_10", name = "Cazagnomos", desc = "Abate a 10 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_10.tga", req = 10, points = 10 },
    { id = "gnome_25", name = "Fumigador Oficial", desc = "Abate a 25 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_25.tga", req = 25, points = 15 },
    { id = "gnome_50", name = "Azote de Gnomeregan", desc = "Abate a 50 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_50.tga", req = 50, points = 20 },
    { id = "gnome_75", name = "Rompeengranajes", desc = "Abate a 75 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_75.tga", req = 75, points = 20 },
    { id = "gnome_100", name = "Terror de la Alianza", desc = "Abate a 100 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_100.tga", req = 100, points = 25 },
    { id = "gnome_250", name = "Exterminador Jefe", desc = "Abate a 250 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_250.tga", req = 250, points = 35 },
    { id = "gnome_500", name = "Leyenda de Orgrimmar Desokupa", desc = "Abate a 500 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_500.tga", req = 500, points = 50 },
    { id = "gnome_1000", name = "Gnomocidio Legendario", desc = "Abate a 1000 gnomos en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_1000.tga", req = 1000, points = 75 },

    -- 2. Especialistas por Clase (Cadena de clase: 1, 5, 10, 25 de cada una)
    { id = "class_mage_1", name = "Cortahechizos", desc = "Abate a un gnomo Mago.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_mage_1.tga", reqClass = "MAGE", reqClassCount = 1, points = 5 },
    { id = "class_mage_5", name = "Disipador Nato", desc = "Abate a 5 gnomos Magos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_mage_5.tga", reqClass = "MAGE", reqClassCount = 5, points = 10 },
    { id = "class_mage_10", name = "Extintor Arcano", desc = "Abate a 10 gnomos Magos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_mage_10.tga", reqClass = "MAGE", reqClassCount = 10, points = 15 },
    { id = "class_mage_25", name = "Colapso del Kirin Tor", desc = "Abate a 25 gnomos Magos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_mage_25.tga", reqClass = "MAGE", reqClassCount = 25, points = 25 },

    { id = "class_warlock_1", name = "Pisa-diablillos", desc = "Abate a un gnomo Brujo.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warlock_1.tga", reqClass = "WARLOCK", reqClassCount = 1, points = 5 },
    { id = "class_warlock_5", name = "Purga Demoníaca", desc = "Abate a 5 gnomos Brujos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warlock_5.tga", reqClass = "WARLOCK", reqClassCount = 5, points = 10 },
    { id = "class_warlock_10", name = "Cazademonios Diminutos", desc = "Abate a 10 gnomos Brujos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warlock_10.tga", reqClass = "WARLOCK", reqClassCount = 10, points = 15 },
    { id = "class_warlock_25", name = "Exorcista de Bolsillo", desc = "Abate a 25 gnomos Brujos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warlock_25.tga", reqClass = "WARLOCK", reqClassCount = 25, points = 25 },

    { id = "class_rogue_1", name = "Descubierto de las Sombras", desc = "Abate a un gnomo Pícaro.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_rogue_1.tga", reqClass = "ROGUE", reqClassCount = 1, points = 5 },
    { id = "class_rogue_5", name = "Sentidos Aguzados", desc = "Abate a 5 gnomos Pícaros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_rogue_5.tga", reqClass = "ROGUE", reqClassCount = 5, points = 10 },
    { id = "class_rogue_10", name = "Ni Te Escondas", desc = "Abate a 10 gnomos Pícaros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_rogue_10.tga", reqClass = "ROGUE", reqClassCount = 10, points = 15 },
    { id = "class_rogue_25", name = "Luz de Bengala Permanente", desc = "Abate a 25 gnomos Pícaros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_rogue_25.tga", reqClass = "ROGUE", reqClassCount = 25, points = 25 },

    { id = "class_warrior_1", name = "Mordisco al Tobillo Evitado", desc = "Abate a un gnomo Guerrero.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warrior_1.tga", reqClass = "WARRIOR", reqClassCount = 1, points = 5 },
    { id = "class_warrior_5", name = "Escudo Roto", desc = "Abate a 5 gnomos Guerreros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warrior_5.tga", reqClass = "WARRIOR", reqClassCount = 5, points = 10 },
    { id = "class_warrior_10", name = "Peso Pluma Fuera de Combate", desc = "Abate a 10 gnomos Guerreros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warrior_10.tga", reqClass = "WARRIOR", reqClassCount = 10, points = 15 },
    { id = "class_warrior_25", name = "Aplastador de Hojalata", desc = "Abate a 25 gnomos Guerreros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_warrior_25.tga", reqClass = "WARRIOR", reqClassCount = 25, points = 25 },

    { id = "class_all", name = "Desalojo Interdisciplinar", desc = "Abate al menos a un gnomo de cada clase (Mago, Brujo, Pícaro y Guerrero).", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\class_all.tga", reqAllClasses = true, points = 20 },

    -- 3. Logros por Gnomos 'Gris' / Sin Experiencia (Sin Piedad)
    { id = "gnome_gray_1", name = "Sin Piedad", desc = "Abate a un gnomo de nivel gris (que no otorgue experiencia).", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_gray_1.tga", reqGray = 1, points = 5 },
    { id = "gnome_gray_10", name = "Bulería en Dun Morogh", desc = "Abate a 10 gnomos de nivel gris.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_gray_10.tga", reqGray = 10, points = 10 },
    { id = "gnome_gray_25", name = "Abuso de Poder Desokupa", desc = "Abate a 25 gnomos de nivel gris.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_gray_25.tga", reqGray = 25, points = 15 },

    -- 4. Hazañas de Nivel Alto
    { id = "gnome_high_level", name = "Peligro en Miniatura", desc = "Abate a un gnomo de nivel 50 o superior.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_high_level.tga", reqHighLevel = 50, points = 15 },
    { id = "gnome_skull", name = "David contra Goliat al Revés", desc = "Abate a un gnomo de nivel calavera (??) o de nivel 60.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_skull.tga", reqSkull = true, points = 25 },

    -- 5. Caza Territorial General
    { id = "gnome_zones_3", name = "Desokupador Itinerante", desc = "Abate gnomos en al menos 3 zonas diferentes.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_zones_3.tga", reqZones = 3, points = 10 },
    { id = "gnome_zones_5", name = "Limpieza Territorial", desc = "Abate gnomos en al menos 5 zonas diferentes.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_zones_5.tga", reqZones = 5, points = 15 },
    { id = "gnome_zones_10", name = "Desokupa Global", desc = "Abate gnomos en al menos 10 zonas diferentes de Azeroth.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_zones_10.tga", reqZones = 10, points = 25 },

    -- Cadenas Progresivas por Zona (1, 5, 10, 25 bajas)
    -- A) Vega de Tuercespina / Stranglethorn Vale
    { id = "zone_stv_1", name = "Turista en Tuercespina", desc = "Abate a 1 gnomo en Vega de Tuercespina.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_stv_1.tga", reqZonePattern = "stv", reqZoneCount = 1, points = 5 },
    { id = "zone_stv_5", name = "Safari en Tuercespina", desc = "Abate a 5 gnomos en Vega de Tuercespina.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_stv_5.tga", reqZonePattern = "stv", reqZoneCount = 5, points = 10 },
    { id = "zone_stv_10", name = "Cazador de Bahía del Botín", desc = "Abate a 10 gnomos en Vega de Tuercespina.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_stv_10.tga", reqZonePattern = "stv", reqZoneCount = 10, points = 15 },
    { id = "zone_stv_25", name = "Señor de la Selva Desokupa", desc = "Abate a 25 gnomos en Vega de Tuercespina.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_stv_25.tga", reqZonePattern = "stv", reqZoneCount = 25, points = 25 },

    -- B) Laderas de Trabalomas / Hillsbrad Foothills
    { id = "zone_hillsbrad_1", name = "Espía en Costasur", desc = "Abate a 1 gnomo en Laderas de Trabalomas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_hillsbrad_1.tga", reqZonePattern = "hillsbrad", reqZoneCount = 1, points = 5 },
    { id = "zone_hillsbrad_5", name = "Trabalomas No se Negocia", desc = "Abate a 5 gnomos en Laderas de Trabalomas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_hillsbrad_5.tga", reqZonePattern = "hillsbrad", reqZoneCount = 5, points = 10 },
    { id = "zone_hillsbrad_10", name = "Pesadilla de Molino Tarren", desc = "Abate a 10 gnomos en Laderas de Trabalomas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_hillsbrad_10.tga", reqZonePattern = "hillsbrad", reqZoneCount = 10, points = 15 },
    { id = "zone_hillsbrad_25", name = "Pacificador de Trabalomas", desc = "Abate a 25 gnomos en Laderas de Trabalomas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_hillsbrad_25.tga", reqZonePattern = "hillsbrad", reqZoneCount = 25, points = 25 },

    -- C) Los Baldíos / Barrens & Durotar
    { id = "zone_barrens_1", name = "¡A mi casa no entras!", desc = "Abate a 1 gnomo en Los Baldíos o Durotar.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_barrens_1.tga", reqZonePattern = "barrens", reqZoneCount = 1, points = 5 },
    { id = "zone_barrens_5", name = "Patrulla del Cruce", desc = "Abate a 5 gnomos en Los Baldíos o Durotar.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_barrens_5.tga", reqZonePattern = "barrens", reqZoneCount = 5, points = 10 },
    { id = "zone_barrens_10", name = "Guardián de los Baldíos", desc = "Abate a 10 gnomos en Los Baldíos o Durotar.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_barrens_10.tga", reqZonePattern = "barrens", reqZoneCount = 10, points = 15 },
    { id = "zone_barrens_25", name = "Muralla Infranqueable", desc = "Abate a 25 gnomos en Los Baldíos o Durotar.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_barrens_25.tga", reqZonePattern = "barrens", reqZoneCount = 25, points = 25 },

    -- D) Tierras Altas de Arathi / Arathi Highlands
    { id = "zone_arathi_1", name = "Frontera de Arathi", desc = "Abate a 1 gnomo en Tierras Altas de Arathi.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_arathi_1.tga", reqZonePattern = "arathi", reqZoneCount = 1, points = 5 },
    { id = "zone_arathi_5", name = "Disputa en Sentinela", desc = "Abate a 5 gnomos en Tierras Altas de Arathi.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_arathi_5.tga", reqZonePattern = "arathi", reqZoneCount = 5, points = 10 },
    { id = "zone_arathi_10", name = "Control de Tierras Altas", desc = "Abate a 10 gnomos en Tierras Altas de Arathi.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_arathi_10.tga", reqZonePattern = "arathi", reqZoneCount = 10, points = 15 },
    { id = "zone_arathi_25", name = "Conquistador de Arathi", desc = "Abate a 25 gnomos en Tierras Altas de Arathi.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_arathi_25.tga", reqZonePattern = "arathi", reqZoneCount = 25, points = 25 },

    -- E) Tanaris & Las Mil Agujas / Thousand Needles
    { id = "zone_tanaris_1", name = "Espejismo en Gadgetzan", desc = "Abate a 1 gnomo en Tanaris o Las Mil Agujas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_tanaris_1.tga", reqZonePattern = "tanaris", reqZoneCount = 1, points = 5 },
    { id = "zone_tanaris_5", name = "Fiebre del Oro Negro", desc = "Abate a 5 gnomos en Tanaris o Las Mil Agujas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_tanaris_5.tga", reqZonePattern = "tanaris", reqZoneCount = 5, points = 10 },
    { id = "zone_tanaris_10", name = "Dunas Libres de Gnomos", desc = "Abate a 10 gnomos en Tanaris o Las Mil Agujas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_tanaris_10.tga", reqZonePattern = "tanaris", reqZoneCount = 10, points = 15 },
    { id = "zone_tanaris_25", name = "Azote del Desierto", desc = "Abate a 25 gnomos en Tanaris o Las Mil Agujas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\zone_tanaris_25.tga", reqZonePattern = "tanaris", reqZoneCount = 25, points = 25 },

    -- Zonas Clásicas Especiales
    { id = "gnome_home", name = "Visita a Domicilio", desc = "Abate a un gnomo en Dun Morogh o en las puertas de Gnomeregan.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_home.tga", reqHome = true, points = 20 },
    { id = "gnome_ports", name = "Control Portuario", desc = "Abate a un gnomo en Bahía del Botín o Trinquete.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_ports.tga", reqPorts = true, points = 15 },

    -- 6. Situaciones Especiales y Racha
    { id = "gnome_eating", name = "Pisotón Desprevenido", desc = "Abate a un gnomo mientras esté comiendo o bebiendo.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_eating.tga", reqEating = 1, points = 10 },
    { id = "gnome_eating_5", name = "Corte de Suministros", desc = "Abate a 5 gnomos mientras estén comiendo o bebiendo.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_eating_5.tga", reqEating = 5, points = 20 },

    { id = "gnome_mounted", name = "Pisa-flores", desc = "Abate a un gnomo que se desplace en Mecazancudo.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_mounted.tga", reqMounted = 1, points = 15 },
    { id = "gnome_mounted_5", name = "Desmontando el Chiringuito", desc = "Abate a 5 gnomos montados en Mecazancudo.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_mounted_5.tga", reqMounted = 5, points = 25 },

    { id = "gnome_quick_double", name = "Doble Desahucio", desc = "Abate a 2 gnomos con menos de 60 segundos de diferencia.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_quick_double.tga", reqQuickDiff = 60, points = 20 },
    { id = "gnome_quick_triple", name = "Desokupación Exprés", desc = "Abate a 3 gnomos en menos de 5 minutos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_quick_triple.tga", reqTripleDiff = 300, points = 30 },
    { id = "gnome_session_5", name = "Jornada Laboral Completa", desc = "Abate a 5 gnomos durante una misma sesión de juego.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_session_5.tga", reqSessionKills = 5, points = 15 },
    { id = "gnome_session_10", name = "Horas Extra Desokupa", desc = "Abate a 10 gnomos durante una misma sesión de juego.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_session_10.tga", reqSessionKills = 10, points = 25 },

    -- 7. Cooperación de Hermandad
    { id = "gnome_guild_group", name = "Cuadrilla de Desahucio", desc = "Abate a un gnomo estando en grupo con al menos un compañero de la hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_guild_group.tga", reqGuildGroup = 1, points = 10 },
    { id = "gnome_guild_group_10", name = "Comité de Desahucio Masivo", desc = "Abate a 10 gnomos estando en grupo con compañeros de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_guild_group_10.tga", reqGuildGroup = 10, points = 25 },
    { id = "gnome_guild_group_25", name = "Desahucio Sindical", desc = "Abate a 25 gnomos en grupo de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\gnome_guild_group_25.tga", reqGuildGroup = 25, points = 35 },

    -- 8. Partidas PvP
    { id = "bg_10", name = "Veterano de Batalla", desc = "Participa en 10 Campos de Batalla observados.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\bg_10.tga", reqBG = 10, points = 15 },

    -- 9. Sistema Némesis y Contratos de Hermandad
    { id = "nemesis_avenged_1", name = "Deuda Saldada", desc = "Venga a tu primer Némesis personal en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_avenged_1.tga", nemStat = "personalAvenged", nemReq = 1, points = 10 },
    { id = "nemesis_avenged_5", name = "Lista Limpia", desc = "Venga a 5 Némesis personales en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_avenged_5.tga", nemStat = "personalAvenged", nemReq = 5, points = 20 },
    { id = "nemesis_avenged_15", name = "Sin Cuentas Pendientes", desc = "Venga a 15 Némesis personales en mundo abierto.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_avenged_15.tga", nemStat = "personalAvenged", nemReq = 15, points = 35 },
    { id = "nemesis_high_debt", name = "Cobrando Intereses", desc = "Venga a un Némesis personal que te hubiera matado 3 o más veces.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_high_debt.tga", nemStat = "highDebtAvenged", nemReq = 1, points = 15 },
    { id = "nemesis_positive_score", name = "No Fue Suerte", desc = "Supera al menos por +2 bajas a un mismo Némesis personal.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_positive_score.tga", nemStat = "positiveScore", nemReq = 1, points = 20 },
    { id = "nemesis_fast_revenge", name = "Sin Tiempo para Enfriarse", desc = "Véngate de un Némesis personal en menos de 30 minutos tras caer ante él.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_fast_revenge.tga", nemStat = "fastRevenge", nemReq = 1, points = 20 },
    { id = "nemesis_patient", name = "Memoria de Elefante", desc = "Véngate de un Némesis personal tras esperar al menos 24 horas desde tu derrota.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_patient.tga", nemStat = "patientRevenge", nemReq = 1, points = 25 },

    { id = "nemesis_share_1", name = "El Chivato Oficial", desc = "Comparte tu primer Némesis con la hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_share_1.tga", nemStat = "sharedCount", nemReq = 1, points = 5 },
    { id = "nemesis_share_5", name = "Red de Vigilancia", desc = "Comparte 5 Némesis distintos con la hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_share_5.tga", nemStat = "sharedCount", nemReq = 5, points = 15 },
    { id = "nemesis_guild_avenged_1", name = "Justiciero de la Horda", desc = "Abate a un Némesis de hermandad reportado por un compañero.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_guild_avenged_1.tga", nemStat = "guildAvenged", nemReq = 1, points = 10 },
    { id = "nemesis_guild_avenged_5", name = "Patrulla de Venganza", desc = "Abate a 5 Némesis de hermandad reportados por compañeros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_guild_avenged_5.tga", nemStat = "guildAvenged", nemReq = 5, points = 25 },
    { id = "nemesis_guild_avenged_15", name = "Brazo Armado de Orgrimmar", desc = "Abate a 15 Némesis de hermandad reportados por compañeros.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_guild_avenged_15.tga", nemStat = "guildAvenged", nemReq = 15, points = 40 },
    { id = "nemesis_teamwork", name = "Trabajo en Equipo", desc = "Un compañero abate en mundo abierto a un Némesis tuyo compartido.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_teamwork.tga", nemStat = "teamworkAvenged", nemReq = 1, points = 15 },

    { id = "nemesis_gnome", name = "¿Gnomo y Encima Némesis?", desc = "Abate en mundo abierto a un Némesis que sea Gnomo.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_gnome.tga", nemStat = "gnomeNemesisAvenged", nemReq = 1, points = 20 },
    { id = "nemesis_stealth", name = "Cazador de Sombras", desc = "Véngate en mundo abierto de un Némesis Pícaro o Druida.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_stealth.tga", nemStat = "stealthAvenged", nemReq = 1, points = 15 },
    { id = "nemesis_radar_eye", name = "Ojo del Radar", desc = "Abate a un Némesis dentro de los 60 segundos posteriores a la alerta del Radar.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_radar_eye.tga", nemStat = "radarNemesisKills", nemReq = 1, points = 10 },
    { id = "nemesis_races_3", name = "Enemigo Público de Azeroth", desc = "Abate a Némesis de al menos 3 razas distintas de la Alianza.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_races_3.tga", nemStat = "racesCount", nemReq = 3, points = 25 },

    { id = "nemesis_quest_create_1", name = "Se Busca", desc = "Publica tu primera misión de caza sobre un Némesis de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_quest_create_1.tga", nemStat = "questsCreated", nemReq = 1, points = 5 },
    { id = "nemesis_quest_create_5", name = "Patrocinador de Cacerías", desc = "Publica 5 misiones de caza sobre Némesis de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_quest_create_5.tga", nemStat = "questsCreated", nemReq = 5, points = 15 },
    { id = "nemesis_quest_complete_1", name = "Cazarrecompensas", desc = "Remata tu primera misión de caza de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_quest_complete_1.tga", nemStat = "questsCompleted", nemReq = 1, points = 15 },
    { id = "nemesis_quest_complete_5", name = "Sicario de Orgrimmar", desc = "Remata 5 misiones de caza de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_quest_complete_5.tga", nemStat = "questsCompleted", nemReq = 5, points = 30 },
    { id = "nemesis_quest_high_risk", name = "Contrato de Alto Riesgo", desc = "Completa una misión de caza con objetivo de 3 o más bajas.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_quest_high_risk.tga", nemStat = "highRiskQuest", nemReq = 1, points = 25 },
    { id = "nemesis_quest_paid", name = "Palabra de Orco", desc = "Cierra con pago confirmado una misión de caza creada por ti.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\nemesis_quest_paid.tga", nemStat = "paidQuestsAsCreator", nemReq = 1, points = 10 },

    -- Contratos Semanales de Hermandad
    { id = "contract_1", name = "Mercenario de la Horda", desc = "Completa 1 Contrato Semanal de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\contract_1.tga", reqContracts = 1, points = 10 },
    { id = "contract_3", name = "Ejecutor Semanal", desc = "Completa 3 Contratos Semanales de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\contract_3.tga", reqContracts = 3, points = 20 },
    { id = "contract_5", name = "Gran Desokupador", desc = "Completa 5 Contratos Semanales de hermandad.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\contract_5.tga", reqContracts = 5, points = 35 },

    -- Duelos de Hermandad
    { id = "duel_win_1", name = "Primer Duelo", desc = "Gana tu primer duelo contra otro jugador.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\duel_win_1.tga", duelField = "wins", duelReq = 1, points = 5 },
    { id = "duel_win_10", name = "Duelista de Orgrimmar", desc = "Gana 10 duelos contra otros jugadores.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\duel_win_10.tga", duelField = "wins", duelReq = 10, points = 15 },
    { id = "duel_win_25", name = "Señor de la Arena", desc = "Gana 25 duelos contra otros jugadores.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\duel_win_25.tga", duelField = "wins", duelReq = 25, points = 25 },
    { id = "duel_streak_5", name = "Invicto en Durotar", desc = "Alcanza una racha de 5 duelos ganados seguidos.", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\duel_streak_5.tga", duelField = "bestStreak", duelReq = 5, points = 20 },
    { id = "duel_loss_5", name = "Saco de Boxeo", desc = "Pierde 5 duelos (el honor también se forja cayendo).", icon = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Achievements\\duel_loss_5.tga", duelField = "losses", duelReq = 5, points = 5 },
}

local RACE_ALIASES = {
    gnome = "GNOME", gnomo = "GNOME", gnoma = "GNOME",
    human = "HUMAN", humano = "HUMAN", humana = "HUMAN",
    dwarf = "DWARF", enano = "DWARF", enana = "DWARF",
    nightelf = "NIGHTELF", elfodelanoche = "NIGHTELF", elfadelanoche = "NIGHTELF",
    draenei = "DRAENEI",
    worgen = "WORGEN", huargen = "WORGEN",
    highelf = "HIGHELF", altoelfo = "HIGHELF", altaelfa = "HIGHELF",
    elfonoble = "HIGHELF", elfanoble = "HIGHELF",
}

local function NormalizeAllianceRace(race)
    if type(race) ~= "string" or race == "" then return nil end
    local key = race:lower():gsub("[%s_%-]", "")
    return RACE_ALIASES[key]
end

local function EnsureNemesisStats()
    local charDB = ODD.Database and ODD.Database:GetChar()
    if not charDB or not charDB.observations or not charDB.observations.pvp then
        return nil, nil
    end
    charDB.observations.pvp.nemesisStats = charDB.observations.pvp.nemesisStats or {}
    local st = charDB.observations.pvp.nemesisStats
    st.sharedGuids = st.sharedGuids or {}
    st.racesAvenged = st.racesAvenged or {}
    return st, charDB
end

-- Función auxiliar para calcular si un objetivo era nivel 'gris' (sin experiencia/honor)
local function IsGrayLevel(playerLevel, victimLevel)
    if not playerLevel or not victimLevel or victimLevel == "??" then return false end
    local vNum = tonumber(victimLevel)
    if not vNum then return false end

    -- Fórmula matemática estándar de WoW para nivel gris (Trivial)
    local grayThreshold = 0
    if playerLevel <= 5 then
        grayThreshold = 0
    elseif playerLevel <= 39 then
        grayThreshold = playerLevel - math.floor(playerLevel / 10) - 5
    elseif playerLevel <= 59 then
        grayThreshold = playerLevel - math.floor(playerLevel / 5) - 1
    else
        grayThreshold = playerLevel - 9
    end

    return vNum <= grayThreshold
end

function Medals:GetMedalByID(medalID)
    if not medalID then return nil end
    for _, def in ipairs(MEDAL_DEFS) do
        if def.id == medalID then
            return def
        end
    end
    return nil
end

function Medals:GetPlayerMedals()
    local charDB = ODD.Database:GetChar()
    local gnomes = charDB and charDB.observations and charDB.observations.gnomes
    local records = (gnomes and gnomes.records) or {}
    local gnomeKills = (gnomes and gnomes.kills) or 0
    local bgMatches = (charDB and charDB.observations and charDB.observations.pvp and charDB.observations.pvp.matches and #charDB.observations.pvp.matches) or 0
    local myLevel = UnitLevel("player") or 60

    -- Conteos detallados
    local classCounts = { ["MAGE"] = 0, ["WARLOCK"] = 0, ["ROGUE"] = 0, ["WARRIOR"] = 0 }
    local killedZones = {}
    local hasSkull = false
    local maxVictimLevel = 0
    local grayKills = 0
    local hasHordeTurf = false
    local hasHome = false
    local hasPorts = false
    local stvKills = 0
    local hillsbradKills = 0
    local barrensKills = 0
    local arathiKills = 0
    local tanarisKills = 0
    local eatingKills = 0
    local mountedKills = 0
    local guildGroupKills = 0
    local sessionKills = ODD.Gnomes and ODD.Gnomes.Tracker and ODD.Gnomes.Tracker.sessionKills or 0

    -- Racha temporal: detectar dobles y triples en records ordenados
    local hasDoubleQuick = false
    local hasTripleQuick = false

    for i, r in ipairs(records) do
        if r.victimClass then
            local cUpper = r.victimClass:upper()
            if classCounts[cUpper] then
                classCounts[cUpper] = classCounts[cUpper] + 1
            end
        end
        if r.zone then
            killedZones[r.zone] = true
            local zLower = r.zone:lower()
            if zLower:find("durotar") or zLower:find("baldíos") or zLower:find("baldios") or zLower:find("barrens") then
                hasHordeTurf = true
                barrensKills = barrensKills + 1
            end
            if zLower:find("dun morogh") or zLower:find("gnomeregan") then
                hasHome = true
            end
            if zLower:find("botín") or zLower:find("botin") or zLower:find("booty bay") or zLower:find("trinquete") or zLower:find("ratchet") then
                hasPorts = true
            end
            if zLower:find("tuercespina") or zLower:find("stranglethorn") then
                stvKills = stvKills + 1
            end
            if zLower:find("trabalomas") or zLower:find("hillsbrad") then
                hillsbradKills = hillsbradKills + 1
            end
            if zLower:find("arathi") then
                arathiKills = arathiKills + 1
            end
            if zLower:find("tanaris") or zLower:find("agujas") or zLower:find("needles") then
                tanarisKills = tanarisKills + 1
            end
        end
        if r.wasEating then
            eatingKills = eatingKills + 1
        end
        if r.wasMounted then
            mountedKills = mountedKills + 1
        end
        if r.inGuildGroup then
            guildGroupKills = guildGroupKills + 1
        end

        -- Comprobar rachas de tiempo con registros anteriores
        if i >= 2 and r.timestamp and records[i-1].timestamp then
            local diff1 = math.abs(r.timestamp - records[i-1].timestamp)
            if diff1 <= 60 then
                hasDoubleQuick = true
            end
        end
        if i >= 3 and r.timestamp and records[i-2].timestamp then
            local diff2 = math.abs(r.timestamp - records[i-2].timestamp)
            if diff2 <= 300 then
                hasTripleQuick = true
            end
        end

        local lvlNum = tonumber(r.victimLevel)
        if r.victimLevel == "??" or (lvlNum and (lvlNum <= 0 or lvlNum >= 60)) then
            hasSkull = true
        end
        if lvlNum and lvlNum > 0 then
            if lvlNum > maxVictimLevel then
                maxVictimLevel = lvlNum
            end
            if IsGrayLevel(myLevel, r.victimLevel) then
                grayKills = grayKills + 1
            end
        end
    end

    -- Integrar acumuladores de por vida de gnomes.stats (para soportar metas altas >= 25 sin estar limitados por records de 50)
    local stats = gnomes and gnomes.stats
    if stats then
        if stats.eating and stats.eating > eatingKills then
            eatingKills = stats.eating
        end
        if stats.mounted and stats.mounted > mountedKills then
            mountedKills = stats.mounted
        end
        if stats.guildGroup and stats.guildGroup > guildGroupKills then
            guildGroupKills = stats.guildGroup
        end
        if stats.skullOr60 and stats.skullOr60 > 0 then
            hasSkull = true
        end
        if stats.classes then
            for c, cnt in pairs(stats.classes) do
                if cnt > (classCounts[c] or 0) then
                    classCounts[c] = cnt
                end
            end
        end
        if stats.zones then
            for z, cnt in pairs(stats.zones) do
                killedZones[z] = true
                local zL = z:lower()
                if (zL:find("tuercespina") or zL:find("stranglethorn")) and cnt > stvKills then
                    stvKills = cnt
                end
                if (zL:find("trabalomas") or zL:find("hillsbrad")) and cnt > hillsbradKills then
                    hillsbradKills = cnt
                end
                if (zL:find("durotar") or zL:find("baldíos") or zL:find("baldios") or zL:find("barrens")) and cnt > barrensKills then
                    barrensKills = cnt
                    hasHordeTurf = true
                end
                if zL:find("arathi") and cnt > arathiKills then
                    arathiKills = cnt
                end
                if (zL:find("tanaris") or zL:find("agujas") or zL:find("needles")) and cnt > tanarisKills then
                    tanarisKills = cnt
                end
                if zL:find("dun morogh") or zL:find("gnomeregan") then
                    hasHome = true
                end
                if zL:find("botín") or zL:find("botin") or zL:find("booty bay") or zL:find("trinquete") or zL:find("ratchet") then
                    hasPorts = true
                end
            end
        end
    end

    local zoneCount = 0
    for _ in pairs(killedZones) do zoneCount = zoneCount + 1 end

    -- Estadísticas del sistema Némesis (acumuladores permanentes + tabla personal activa)
    local pvpObs = charDB and charDB.observations and charDB.observations.pvp
    local nemStats = (pvpObs and pvpObs.nemesisStats) or {}
    local personalNem = (pvpObs and pvpObs.nemesis) or {}

    local tableAvenged = 0
    local tableHighDebt = false
    local tablePosScore = false
    local tableStealth = 0
    local tableGnome = 0
    local racesMap = {}
    if type(nemStats.racesAvenged) == "table" then
        for rKey, val in pairs(nemStats.racesAvenged) do
            if val then racesMap[rKey] = true end
        end
    end

    for _, rec in pairs(personalNem) do
        local kOn = tonumber(rec.killsOn) or 0
        local dTo = tonumber(rec.deathsTo) or 1
        if rec.status == "AVENGED" then
            tableAvenged = tableAvenged + 1
            if dTo >= 3 then tableHighDebt = true end
        end
        if kOn >= (dTo + 2) then
            tablePosScore = true
        end
        if kOn > 0 then
            local cls = type(rec.class) == "string" and rec.class:upper() or ""
            if cls == "ROGUE" or cls == "DRUID" then
                tableStealth = tableStealth + 1
            end
            local nRace = NormalizeAllianceRace(rec.race)
            if nRace then
                racesMap[nRace] = true
                if nRace == "GNOME" then tableGnome = tableGnome + 1 end
            end
        end
    end

    local racesCount = 0
    for _ in pairs(racesMap) do racesCount = racesCount + 1 end

    local nemValues = {
        personalAvenged     = math.max(tonumber(nemStats.personalAvenged) or 0, tableAvenged),
        guildAvenged        = tonumber(nemStats.guildAvenged) or 0,
        sharedCount         = tonumber(nemStats.sharedCount) or 0,
        questsCreated       = tonumber(nemStats.questsCreated) or 0,
        questsCompleted     = tonumber(nemStats.questsCompleted) or 0,
        paidQuestsAsCreator = tonumber(nemStats.paidQuestsAsCreator) or 0,
        stealthAvenged      = math.max(tonumber(nemStats.stealthAvenged) or 0, tableStealth),
        gnomeNemesisAvenged = math.max(tonumber(nemStats.gnomeNemesisAvenged) or 0, tableGnome),
        radarNemesisKills   = tonumber(nemStats.radarNemesisKills) or 0,
        racesCount          = racesCount,
        fastRevenge         = nemStats.fastRevenge and 1 or 0,
        patientRevenge      = nemStats.patientRevenge and 1 or 0,
        highDebtAvenged     = (nemStats.highDebtAvenged or tableHighDebt) and 1 or 0,
        positiveScore       = (nemStats.positiveScore or tablePosScore) and 1 or 0,
        highRiskQuest       = nemStats.highRiskQuest and 1 or 0,
        teamworkAvenged     = nemStats.teamworkAvenged and 1 or 0,
    }

    local results = {}
    for _, def in ipairs(MEDAL_DEFS) do
        local completed = false
        local progress = 0
        local maxReq = 1

        if def.req then
            progress = gnomeKills
            maxReq = def.req
            completed = (gnomeKills >= def.req)
        elseif def.reqClass then
            local cUpper = def.reqClass:upper()
            progress = classCounts[cUpper] or 0
            maxReq = def.reqClassCount or 1
            completed = (progress >= maxReq)
        elseif def.reqAllClasses then
            local countClasses = 0
            if classCounts["MAGE"] > 0 then countClasses = countClasses + 1 end
            if classCounts["WARLOCK"] > 0 then countClasses = countClasses + 1 end
            if classCounts["ROGUE"] > 0 then countClasses = countClasses + 1 end
            if classCounts["WARRIOR"] > 0 then countClasses = countClasses + 1 end
            progress = countClasses
            maxReq = 4
            completed = (countClasses >= 4)
        elseif def.reqGray then
            progress = grayKills
            maxReq = def.reqGray
            completed = (grayKills >= def.reqGray)
        elseif def.duelField and def.duelReq then
            local gDB = ODD.Database and ODD.Database:GetGlobal()
            local myName = (ODD.API and ODD.API.Forever and ODD.API.Forever:GetFullName("player")) or UnitName("player") or ""
            local dStats = (gDB and gDB.duels and gDB.duels.stats) or {}
            local st = dStats[myName]
            if not st then
                local mLow = myName:lower()
                for k, v in pairs(dStats) do
                    if k:lower() == mLow then st = v break end
                end
            end
            local val = (st and tonumber(st[def.duelField])) or 0
            progress = math.min(val, def.duelReq)
            maxReq = def.duelReq
            completed = (val >= def.duelReq)
        elseif def.reqContracts then
            local gDB = ODD.Database and ODD.Database:GetGlobal()
            local totalC = (gDB and gDB.contracts and gDB.contracts.totalCompleted) or 0
            progress = math.min(totalC, def.reqContracts)
            maxReq = def.reqContracts
            completed = (totalC >= def.reqContracts)
        elseif def.reqHighLevel then
            progress = (maxVictimLevel >= def.reqHighLevel or hasSkull) and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqSkull then
            progress = hasSkull and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqZones then
            progress = zoneCount
            maxReq = def.reqZones
            completed = (zoneCount >= def.reqZones)
        elseif def.reqHordeTurf then
            progress = hasHordeTurf and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqZonePattern then
            local count = 0
            if def.reqZonePattern == "stv" then
                count = stvKills
            elseif def.reqZonePattern == "hillsbrad" then
                count = hillsbradKills
            elseif def.reqZonePattern == "barrens" then
                count = barrensKills
            elseif def.reqZonePattern == "arathi" then
                count = arathiKills
            elseif def.reqZonePattern == "tanaris" then
                count = tanarisKills
            end
            progress = count
            maxReq = def.reqZoneCount or 1
            completed = (progress >= maxReq)
        elseif def.reqZoneName then
            local count = (def.reqZoneName == "Tuercespina") and stvKills or hillsbradKills
            progress = count
            maxReq = def.reqZoneCount or 1
            completed = (progress >= maxReq)
        elseif def.reqEating then
            progress = eatingKills
            maxReq = def.reqEating
            completed = (progress >= maxReq)
        elseif def.reqMounted then
            progress = mountedKills
            maxReq = def.reqMounted
            completed = (progress >= maxReq)
        elseif def.reqGuildGroup then
            progress = guildGroupKills
            maxReq = def.reqGuildGroup
            completed = (progress >= maxReq)
        elseif def.reqHome then
            progress = hasHome and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqPorts then
            progress = hasPorts and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqQuickDiff then
            progress = hasDoubleQuick and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqTripleDiff then
            progress = hasTripleQuick and 1 or 0
            maxReq = 1
            completed = (progress >= 1)
        elseif def.reqSessionKills then
            progress = sessionKills
            maxReq = def.reqSessionKills
            completed = (sessionKills >= def.reqSessionKills)
        elseif def.reqBG then
            progress = bgMatches
            maxReq = def.reqBG
            completed = (bgMatches >= def.reqBG)
        elseif def.nemStat then
            progress = nemValues[def.nemStat] or 0
            maxReq = def.nemReq or 1
            completed = (progress >= maxReq)
        end

        table.insert(results, {
            id = def.id,
            name = def.name,
            desc = def.desc,
            icon = def.icon,
            points = def.points or 10,
            completed = completed,
            progress = math.min(progress, maxReq),
            maxReq = maxReq,
            origin = "derived",
        })
    end

    return results
end

-- Calcula el total de puntos de logro del jugador y los puntos máximos alcanzables
function Medals:GetPlayerAchievementPoints()
    local medals = self:GetPlayerMedals()
    local earned = 0
    local maxPoints = 0
    for _, m in ipairs(medals) do
        local pts = m.points or 10
        maxPoints = maxPoints + pts
        if m.completed then
            earned = earned + pts
        end
    end
    return earned, maxPoints
end

-- Comprueba nuevos logros obtenidos tras una baja y dispara el Toast con sonido y anuncio a hermandad
function Medals:CheckNewAchievements()
    local charDB = ODD.Database:GetChar()
    if not charDB then return end

    charDB.unlockedMedals = charDB.unlockedMedals or {}
    local currentMedals = self:GetPlayerMedals()

    for _, m in ipairs(currentMedals) do
        if m.completed and not charDB.unlockedMedals[m.id] then
            -- Nuevo logro desbloqueado
            charDB.unlockedMedals[m.id] = time()
            _G["ODDCharacterDB"] = charDB

            local rewardText = ""
            local rankings = ODD.Achievements and ODD.Achievements.Rankings
            local rewards = (rankings and rankings.GetRewardsForMedal) and rankings:GetRewardsForMedal(m.id) or nil
            if rewards then
                local rParts = {}
                for _, tDef in ipairs(rewards.titles or {}) do
                    table.insert(rParts, string.format("|c%s<%s>|r", tDef.hex or "FFFFD100", tDef.name))
                end
                for _, fDef in ipairs(rewards.frames or {}) do
                    table.insert(rParts, string.format("|c%sMarco: %s|r", fDef.hex or "FFFFD100", fDef.name))
                end
                if #rParts > 0 then
                    rewardText = " |cFF00FFCC[Premio:|r " .. table.concat(rParts, " • ") .. "|cFF00FFCC]|r"
                end
            end

            -- Disparar Toast visual en pantalla con sonido
            if ODD.UI and ODD.UI.Toast then
                ODD.UI.Toast:Show(m.name, (m.desc or "") .. rewardText, m.icon)
            end
            ODD:Log("|cFFFFD100¡Logro desbloqueado!|r %s - %s%s", m.name, m.desc or "", rewardText)

            -- Anuncio silencioso por canal de Addon a los compañeros de hermandad
            if ODD.API.Forever:IsInGuild() and not ODD.Database:GetSetting("muteGuildAnnouncements") then
                if ODD.Network and ODD.Network.Sync and ODD.Network.Sync.BroadcastAchievement then
                    ODD.Network.Sync:BroadcastAchievement(m.id, m.name, m.points or 10)
                end
            end
        end
    end
end

local function CommitNemesisStats(self, charDB)
    _G["ODDCharacterDB"] = charDB
    self:CheckNewAchievements()
    if ODD.UI then
        if ODD.UI.MedalsTab and ODD.UI.MedalsTab.Refresh then ODD.UI.MedalsTab:Refresh() end
        if ODD.UI.HQTab and ODD.UI.HQTab.Refresh then ODD.UI.HQTab:Refresh() end
    end
end

function Medals:RecordNemesisShare(guid)
    if not guid or guid == "" then return end
    local st, charDB = EnsureNemesisStats()
    if not st or st.sharedGuids[guid] then return end
    st.sharedGuids[guid] = true
    st.sharedCount = (tonumber(st.sharedCount) or 0) + 1
    CommitNemesisStats(self, charDB)
end

function Medals:RecordNemesisTeamwork()
    local st, charDB = EnsureNemesisStats()
    if not st or st.teamworkAvenged then return end
    st.teamworkAvenged = true
    CommitNemesisStats(self, charDB)
end

function Medals:RecordNemesisAvenged(ev)
    if type(ev) ~= "table" then return end
    local st, charDB = EnsureNemesisStats()
    if not st then return end

    if ev.personalJustAvenged then
        st.personalAvenged = (tonumber(st.personalAvenged) or 0) + 1
        if (tonumber(ev.personalDeathsTo) or 1) >= 3 then
            st.highDebtAvenged = true
        end
        if ev.lastDeathAt and ev.now then
            local elapsed = ev.now - ev.lastDeathAt
            if elapsed >= 0 and elapsed <= 1800 then
                st.fastRevenge = true
            elseif elapsed >= 86400 then
                st.patientRevenge = true
            end
        end
    end

    if ev.isPersonal and (tonumber(ev.personalKillsOn) or 0) >= ((tonumber(ev.personalDeathsTo) or 1) + 2) then
        st.positiveScore = true
    end

    if ev.isGuildOtherAvenged then
        st.guildAvenged = (tonumber(st.guildAvenged) or 0) + 1
    end

    if ev.wasActiveTarget ~= false then
        local cls = type(ev.class) == "string" and ev.class:upper() or ""
        if cls == "ROGUE" or cls == "DRUID" then
            st.stealthAvenged = (tonumber(st.stealthAvenged) or 0) + 1
        end

        local normRace = NormalizeAllianceRace(ev.race)
        if normRace then
            st.racesAvenged[normRace] = true
        end
        if ev.isGnome or normRace == "GNOME" then
            st.gnomeNemesisAvenged = (tonumber(st.gnomeNemesisAvenged) or 0) + 1
        end

        if ev.radarAlertAt and ev.now and (ev.now - ev.radarAlertAt) >= 0 and (ev.now - ev.radarAlertAt) <= 60 then
            st.radarNemesisKills = (tonumber(st.radarNemesisKills) or 0) + 1
        end
    end

    CommitNemesisStats(self, charDB)
end

function Medals:RecordNemesisQuest(action, quest)
    local st, charDB = EnsureNemesisStats()
    if not st then return end

    if action == "created" then
        st.questsCreated = (tonumber(st.questsCreated) or 0) + 1
    elseif action == "completed" then
        st.questsCompleted = (tonumber(st.questsCompleted) or 0) + 1
        if quest and (tonumber(quest.targetKills) or 1) >= 3 then
            st.highRiskQuest = true
        end
    elseif action == "paid_as_creator" then
        st.paidQuestsAsCreator = (tonumber(st.paidQuestsAsCreator) or 0) + 1
    else
        return
    end

    CommitNemesisStats(self, charDB)
end
