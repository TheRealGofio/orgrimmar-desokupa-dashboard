local addonName, addonTable = ...
local ODD = addonTable.ODD or _G["ODD"]

local Audio = {}
ODD.Audio = Audio

-- Rutas de audio relativas al directorio de Interface de WoW (soporta mp3 y ogg)
local SOUND_KILL_MP3 = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\kill.mp3"
local SOUND_KILL_OGG = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\kill.ogg"
local SOUND_ACHIEVEMENT_MP3 = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\achievement.mp3"
local SOUND_ACHIEVEMENT_OGG = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\achievement.ogg"
local SOUND_RADAR_MP3 = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\radar.mp3"
local SOUND_RADAR_OGG = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\radar.ogg"
local SOUND_NEMESIS_MP3 = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis.mp3"
local SOUND_NEMESIS_OGG = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis.ogg"

-- Rutas directas a los gritos de batalla nativos de Gnomo del cliente de WoW
local GNOME_MALE_VOICES = {
    "Sound\\character\\Gnome\\GnomeVocalMale\\GnomeMaleCharge01.ogg",
    "Sound\\character\\Gnome\\GnomeVocalMale\\GnomeMaleCharge02.ogg",
    "Sound\\character\\Gnome\\GnomeVocalMale\\GnomeMaleCharge03.ogg",
    "Sound\\character\\Gnome\\GnomeVocalMale\\GnomeMaleCheer01.ogg",
}

local GNOME_FEMALE_VOICES = {
    "Sound\\character\\Gnome\\GnomeVocalFemale\\GnomeFemaleCharge01.ogg",
    "Sound\\character\\Gnome\\GnomeVocalFemale\\GnomeFemaleCharge02.ogg",
    "Sound\\character\\Gnome\\GnomeVocalFemale\\GnomeFemaleCheer01.ogg",
}

local GNOME_MALE_DEATH_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_3.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_4.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_5.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_6.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_7.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_8.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_9.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_death_10.mp3",
}

local GNOME_FEMALE_DEATH_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_3.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_4.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_5.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_6.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_7.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_8.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_9.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_death_10.mp3",
}

local GNOME_MALE_KILLED_YOU_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_killed_you_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_killed_you_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_killed_you_3.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_killed_you_4.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_male_killed_you_5.mp3",
}

local GNOME_FEMALE_KILLED_YOU_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_killed_you_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_killed_you_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_killed_you_3.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_killed_you_4.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_female_killed_you_5.mp3",
}

local GNOME_MALE_RAGEBAIT_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_male_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_male_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_male_3.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_male_4.mp3",
}

local GNOME_FEMALE_RAGEBAIT_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_female_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_female_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_female_3.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\gnome_ragebait_female_4.mp3",
}

local NEMESIS_WARNING_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis_warning_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis_warning_2.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis_warning_3.mp3",
}

local NEMESIS_WITH_QUEST_SOUNDS = {
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis_with_quest_1.mp3",
    "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Sounds\\nemesis_with_quest_2.mp3",
}

local function ResolveIsFemale(sex)
    -- En WoW UnitSex / GetPlayerInfoByGUID: 1 = Neutro/Desconocido, 2 = Male, 3 = Female
    if sex == 3 or sex == "FEMALE" or sex == "female" then
        return true
    elseif sex == 2 or sex == "MALE" or sex == "male" then
        return false
    end
    return math.random(1, 2) == 2
end

-- Identificadores de sonido nativos de WoW (SoundKit IDs)
-- 2828: Gnome Male Charge ("¡Por Gnomeregan!" auténtico)
-- 2840: Gnome Female Charge (Grito de guerra gnoma auténtica)
-- 8458: PVP_THROUGH_QUEUE (trompeta de batalla PvP)
-- 888:  UI_EPICLOOT_TOAST (fanfarria de botín/logro)
-- 8959: RAID_WARNING (alerta genérica de aviso de banda para Némesis)
-- 878:  IG_QUEST_LIST_COMPLETE (sonido nativo de completar misión)
local SOUNDKIT_IDS = {
    GNOME_MALE_CHARGE   = 2828,
    GNOME_FEMALE_CHARGE = 2840,
    PVP_KILL            = (SOUNDKIT and SOUNDKIT.PVP_THROUGH_QUEUE) or (SOUNDKIT and SOUNDKIT.IG_PVP_UPDATE) or 8458,
    ACHIEVEMENT         = (SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST) or (SOUNDKIT and SOUNDKIT.ACHIEVEMENT_UNLOCKED) or 888,
    NEMESIS_ALERT       = (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959,
    QUEST_COMPLETE      = (SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE) or 878,
}

-- Reproduce un sonido de archivo o sonido nativo
-- Intenta canales "Master" y "Dialog" para asegurar audibilidad independientemente de cvars de SFX
function Audio:Play(filePaths, fallbackSoundKitId, ignoreGlobalMute)
    if not ignoreGlobalMute and ODD.Database and ODD.Database:GetSetting("muteSounds") then
        return false
    end

    local played = false
    local paths = (type(filePaths) == "table") and filePaths or (filePaths and { filePaths } or {})

    -- 1. Intentar archivo custom con PlaySoundFile en Master
    if type(PlaySoundFile) == "function" then
        for _, path in ipairs(paths) do
            if path and not played then
                local ok, handle = pcall(PlaySoundFile, path, "Master")
                if ok and handle ~= false and handle ~= nil then
                    played = true
                    break
                end
            end
        end
    end

    -- 2. Fallback o sonido nativo SOUNDKIT
    if not played and fallbackSoundKitId and type(PlaySound) == "function" then
        -- En WoW moderno/Forever, PlaySound(id, channel)
        local ok, handle = pcall(PlaySound, fallbackSoundKitId, "Master")
        if not ok or handle == false then
            -- Intentar sin canal o en Dialog
            pcall(PlaySound, fallbackSoundKitId, "Dialog")
        end
        played = true
    end

    return played
end

local function PlayRandomPool(pool, fallbackPaths, fallbackSoundKitId, ignoreGlobalMute)
    if not ignoreGlobalMute and ODD.Database and ODD.Database:GetSetting("muteSounds") then
        return false
    end

    if type(PlaySoundFile) == "function" and pool and #pool > 0 then
        local pickPath = pool[math.random(1, #pool)]
        local ok, handle = pcall(PlaySoundFile, pickPath, "Master")
        if ok and handle ~= false and handle ~= nil then
            return true
        end
    end

    return Audio:Play(fallbackPaths, fallbackSoundKitId, ignoreGlobalMute)
end

-- Sonido aleatorio de muerte de gnomo según su sexo (con fallback a trompeta PvP)
function Audio:PlayGnomeDeathSound(sex, ignoreGlobalMute)
    local pool = ResolveIsFemale(sex) and GNOME_FEMALE_DEATH_SOUNDS or GNOME_MALE_DEATH_SOUNDS
    return PlayRandomPool(pool, { SOUND_KILL_OGG, SOUND_KILL_MP3 }, SOUNDKIT_IDS.PVP_KILL, ignoreGlobalMute)
end

-- Sonido al abatir un gnomo
function Audio:PlayKillSound(sex)
    return self:PlayGnomeDeathSound(sex, false)
end

-- Sonido cuando un gnomo te mata en mundo abierto
function Audio:PlayGnomeKilledYouSound(sex, ignoreGlobalMute)
    local pool = ResolveIsFemale(sex) and GNOME_FEMALE_KILLED_YOU_SOUNDS or GNOME_MALE_KILLED_YOU_SOUNDS
    return PlayRandomPool(pool, nil, nil, ignoreGlobalMute)
end

-- Sonido al desbloquear un logro
function Audio:PlayAchievementSound()
    return self:Play({ SOUND_ACHIEVEMENT_OGG, SOUND_ACHIEVEMENT_MP3 }, SOUNDKIT_IDS.ACHIEVEMENT)
end

-- Sonido aleatorio (ragebait) al detectar un gnomo enemigo cercano en el Radar según su sexo
function Audio:PlayRadarAlertSound(sex, ignoreGlobalMute)
    local isFemale = ResolveIsFemale(sex)
    local pool = isFemale and GNOME_FEMALE_RAGEBAIT_SOUNDS or GNOME_MALE_RAGEBAIT_SOUNDS
    local fallbackVoices = isFemale and GNOME_FEMALE_VOICES or GNOME_MALE_VOICES
    local fallbackKit = isFemale and SOUNDKIT_IDS.GNOME_FEMALE_CHARGE or SOUNDKIT_IDS.GNOME_MALE_CHARGE
    local fallbackList = {}
    for _, p in ipairs(fallbackVoices) do
        table.insert(fallbackList, p)
    end
    table.insert(fallbackList, SOUND_RADAR_OGG)
    table.insert(fallbackList, SOUND_RADAR_MP3)
    return PlayRandomPool(pool, fallbackList, fallbackKit, ignoreGlobalMute)
end

-- Alarma aleatoria al detectar un Némesis (personal o de hermandad) en el Radar
function Audio:PlayNemesisAlertSound(ignoreGlobalMute)
    return PlayRandomPool(NEMESIS_WARNING_SOUNDS, { SOUND_NEMESIS_OGG, SOUND_NEMESIS_MP3 }, SOUNDKIT_IDS.NEMESIS_ALERT, ignoreGlobalMute)
end

-- Alarma aleatoria prioritaria cuando el Némesis detectado tiene una Misión de Caza activa
function Audio:PlayRewardNemesisAlertSound(ignoreGlobalMute)
    return PlayRandomPool(NEMESIS_WITH_QUEST_SOUNDS, { SOUND_ACHIEVEMENT_OGG, SOUND_ACHIEVEMENT_MP3 }, SOUNDKIT_IDS.ACHIEVEMENT, ignoreGlobalMute)
end

-- Sonido nativo de WoW al completar una misión de caza
function Audio:PlayQuestCompleteSound()
    return self:Play("Sound\\Interface\\iQuestComplete.ogg", SOUNDKIT_IDS.QUEST_COMPLETE)
end
