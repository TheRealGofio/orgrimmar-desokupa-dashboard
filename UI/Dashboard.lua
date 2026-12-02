local addonName, addonTable = ...
local ODD = addonTable.ODD
local L = addonTable.L

local Dashboard = {}
ODD.UI.Dashboard = Dashboard

local mainFrame = nil
local activeTab = 1
local tabFrames = {}
local tabButtons = {}

local TAB_DEFS = {
    { name = "HQ", labelKey = "TAB_HQ", creator = function(p) return ODD.UI.HQTab:Create(p) end },
    { name = "Gnomometer", labelKey = "TAB_GNOMOMETER", creator = function(p) return ODD.UI.GnomometerTab:Create(p) end },
    { name = "PvP", labelKey = "TAB_PVP", creator = function(p) return ODD.UI.PvPTab:Create(p) end },
    { name = "Medals", labelKey = "TAB_MEDALS", creator = function(p) return ODD.UI.MedalsTab:Create(p) end },
    { name = "History", labelKey = "TAB_HISTORY", creator = function(p) return ODD.UI.HistoryTab:Create(p) end },
    { name = "Roster", labelKey = "TAB_ROSTER", creator = function(p) return ODD.UI.RosterTab:Create(p) end },
    { name = "Soundboard", labelKey = "TAB_SOUNDBOARD", creator = function(p) return ODD.UI.SoundboardTab:Create(p) end },
    { name = "Settings", labelKey = "TAB_SETTINGS", creator = function(p) return ODD.UI.SettingsTab:Create(p) end },
}

local THEME_PALETTES = {
    classic = {
        name = "Orco Clásico",
        tabActive = { 0.52, 0.12, 0.12, 0.95 },   -- Rojo Horda
        tabBorder = { 0.40, 0.10, 0.10, 0.70 },
        accentHex = "FFFFD100",                   -- Oro Orgrimmar
        highlight = { 1.0, 0.82, 0.0 },
    },
    molten = {
        name = "Hierro y Magma",
        tabActive = { 0.75, 0.22, 0.05, 0.95 },   -- Naranja Magma Ardiente
        tabBorder = { 0.80, 0.30, 0.05, 0.75 },
        accentHex = "FFFF4500",                   -- Naranja Fuego
        highlight = { 1.0, 0.35, 0.0 },
    },
    fel = {
        name = "Añublo Vil",
        tabActive = { 0.12, 0.48, 0.14, 0.95 },   -- Verde Vil Tóxico
        tabBorder = { 0.20, 0.65, 0.20, 0.75 },
        accentHex = "FF00FF66",                   -- Verde Vil brillante
        highlight = { 0.1, 1.0, 0.3 },
    },
    frost = {
        name = "Hielo Rasganorte",
        tabActive = { 0.08, 0.32, 0.58, 0.95 },   -- Azul Gélido Cobalto
        tabBorder = { 0.15, 0.45, 0.75, 0.75 },
        accentHex = "FF00CCFF",                   -- Cian Escarcha
        highlight = { 0.2, 0.8, 1.0 },
    },
    troll = {
        name = "Vudú Trol",
        tabActive = { 0.45, 0.10, 0.55, 0.95 },   -- Púrpura Mojo Vudú
        tabBorder = { 0.60, 0.15, 0.75, 0.75 },
        accentHex = "FFBA55D3",                   -- Orquídea / Púrpura Vudú
        highlight = { 0.8, 0.3, 0.9 },
    },
    druid = {
        name = "Espíritu Druida",
        tabActive = { 0.45, 0.25, 0.08, 0.95 },   -- Ámbar / Cuero Druida
        tabBorder = { 0.65, 0.40, 0.12, 0.80 },
        accentHex = "FFFF7D0A",                   -- Naranja Druida clásico de WoW
        highlight = { 1.0, 0.49, 0.04 },
    },
    paladin = {
        name = "Luz Sagrada (Paladín)",
        tabActive = { 0.55, 0.42, 0.10, 0.95 },   -- Oro Luz Sagrada radiante
        tabBorder = { 0.85, 0.70, 0.18, 0.85 },   -- Borde dorado resplandeciente
        accentHex = "FFFFE040",                   -- Amarillo brillante de la Luz Sagrada
        highlight = { 1.0, 0.88, 0.25 },          -- Destello de la Luz
    },
}

function Dashboard:GetActivePalette()
    local curKey = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
    return THEME_PALETTES[curKey] or THEME_PALETTES.classic
end

local function SwitchTab(tabIndex)
    activeTab = tabIndex
    local palette = Dashboard:GetActivePalette()

    for i, f in ipairs(tabFrames) do
        if i == tabIndex then
            f:Show()
        else
            f:Hide()
        end
    end
    for i, btn in ipairs(tabButtons) do
        if i == tabIndex then
            if btn.SetBackdropColor then
                btn:SetBackdropColor(palette.tabActive[1], palette.tabActive[2], palette.tabActive[3], palette.tabActive[4])
                btn:SetBackdropBorderColor(palette.tabBorder[1], palette.tabBorder[2], palette.tabBorder[3], 0.95)
            end
            btn.fs:SetTextColor(1, 1, 1, 1)
        else
            if btn.SetBackdropColor then
                btn:SetBackdropColor(0.10, 0.10, 0.12, 0.85) -- Inactivo negro carbón
                btn:SetBackdropBorderColor(0.25, 0.25, 0.28, 0.50)
            end
            btn.fs:SetTextColor(0.80, 0.80, 0.80, 1)
        end
    end
end

function Dashboard:SwitchTabByName(tabName)
    if not tabName then return end
    for i, def in ipairs(TAB_DEFS) do
        if def.name:lower() == tabName:lower() then
            SwitchTab(i)
            break
        end
    end
end

-- Helper global para habilitar arrastre suave desde cualquier frame o pestaña hija
function Dashboard:EnableFrameDrag(f)
    if not f or f == mainFrame then return end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:HookScript("OnDragStart", function()
        if mainFrame and mainFrame:IsShown() then
            mainFrame:StartMoving()
        end
    end)
    f:HookScript("OnDragStop", function()
        if mainFrame then
            mainFrame:StopMovingOrSizing()
        end
    end)
end

function Dashboard:Create()
    if mainFrame then return mainFrame end

    -- Ventana principal sin plantilla metálica gris para mimetizar totalmente con el fondo negro de frame_4
    mainFrame = CreateFrame("Frame", "ODD_MainDashboardFrame", UIParent)
    mainFrame:SetSize(830, 520)
    mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    mainFrame:SetFrameStrata("HIGH")
    mainFrame:SetToplevel(true)
    mainFrame:SetMovable(true)
    mainFrame:SetClampedToScreen(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:Hide()

    -- Función pública para aplicar escala (zoom)
    function Dashboard:ApplyScale(customScale)
        if not mainFrame then return end
        local scale = customScale or (ODD.Database and ODD.Database:GetSetting("uiScale"))
        
        -- Si no hay escala configurada, calcular escala inteligente según altura de pantalla
        if not scale or scale == 0 then
            local screenH = UIParent and UIParent:GetHeight() or 768
            if screenH < 800 then
                scale = 0.75 -- Portátiles pequeños (720p / 768p)
            elseif screenH < 960 then
                scale = 0.85 -- Pantallas medianas o UI Scale elevada
            else
                scale = 1.0  -- 1080p, 1440p o superior
            end
        end

        scale = math.max(0.65, math.min(1.25, scale))
        mainFrame:SetScale(scale)
        if customScale and ODD.Database then
            ODD.Database:SetSetting("uiScale", scale)
        end
        return scale
    end

    -- Fondo negro sólido nativo (mimetizado con el fondo negro de frame_4)
    local solidBlackBg = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -8)
    solidBlackBg:SetAllPoints(mainFrame)
    solidBlackBg:SetColorTexture(0, 0, 0, 1)
    mainFrame.solidBlackBg = solidBlackBg

    -- Registrar la ventana en el gestor nativo de ESC de World of Warcraft
    _G["ODD_MainDashboardFrame"] = mainFrame
    table.insert(UISpecialFrames, "ODD_MainDashboardFrame")

    -- Botón de cierre elegante estilo Horda (ubicado en el remache de piedra superior derecho del marco)
    local closeBtn = CreateFrame("Button", "ODD_MainCloseBtn", mainFrame, "UIPanelCloseButton")
    closeBtn:SetSize(32, 32)
    closeBtn:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", 50, 112)
    closeBtn:SetFrameLevel(mainFrame:GetFrameLevel() + 25)
    closeBtn:SetScript("OnClick", function()
        mainFrame:Hide()
    end)
    mainFrame.CloseButton = closeBtn

    -- Contenedor interior de pestañas perfectamente encuadrado dentro del fondo negro de frame_4
    -- Pestañas subidas al interior del lienzo negro (BOTTOMLEFT a 70px)
    local contentFrame = CreateFrame("Frame", "ODD_DashboardContentFrame", mainFrame)
    contentFrame:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 14, 36)
    contentFrame:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -14, 102)
    contentFrame:SetFrameLevel(mainFrame:GetFrameLevel() + 2)
    Dashboard:EnableFrameDrag(contentFrame)

    -- Generar botones de pestañas con textura y borde nativo biselado estilo WoW (BackdropTemplate)
    local prevBtn = nil
    for i, def in ipairs(TAB_DEFS) do
        local btn = CreateFrame("Button", "ODD_TabBtn_" .. i, mainFrame, "BackdropTemplate")
        btn:SetID(i)
        btn:SetSize(90, 26)
        btn:SetFrameLevel(mainFrame:GetFrameLevel() + 10)
        
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 8,
            edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        btn:SetBackdropColor(0.10, 0.10, 0.12, 0.85)
        btn:SetBackdropBorderColor(0.25, 0.25, 0.28, 0.50)

        -- Resaltado hover nativo suave
        local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints(btn)
        highlight:SetColorTexture(1.0, 1.0, 1.0, 0.12)
        btn:SetHighlightTexture(highlight)

        -- Texto de la pestaña
        local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
        fs:SetText(L[def.labelKey] or def.name)
        btn.fs = fs

        if i == 1 then
            btn:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 50, 70)
        else
            btn:SetPoint("LEFT", prevBtn, "RIGHT", 3, 0)
        end

        btn:SetScript("OnClick", function(self)
            SwitchTab(self:GetID())
        end)

        local tabContent = def.creator(contentFrame)
        tabContent:SetFrameLevel(contentFrame:GetFrameLevel() + 2)
        tabContent:Hide()
        Dashboard:EnableFrameDrag(tabContent)

        table.insert(tabFrames, tabContent)
        table.insert(tabButtons, btn)
        prevBtn = btn
    end

    -- ========================================================
    -- MARCO TEMÁTICO ORNAMENTAL HORDA (frame_4.png: 1600x1600)
    -- ========================================================
    -- Capa de fondo que dibuja la ilustración completa (marco de madera + fondo negro)
    -- Se ubica en BACKGROUND (subnivel -5) detrás del contentFrame para que los textos y estadísticas se pinten encima
    local hordeFrameTex = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -5)
    local activeTheme = (ODD.Database and ODD.Database:GetSetting("theme")) or "classic"
    local THEME_TEXTURES = {
        classic = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_4.png",
        molten  = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_molten.png",
        fel     = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_fel.png",
        frost   = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_frost.png",
        troll   = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_troll.png",
        druid   = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_druid.png",
        paladin = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\Art\\frame_paladin.png",
    }
    local texPath = THEME_TEXTURES[activeTheme] or THEME_TEXTURES.classic
    hordeFrameTex:SetTexture(texPath)
    hordeFrameTex:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", -173, 340)
    hordeFrameTex:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", 173, -316)
    mainFrame.hordeFrameTex = hordeFrameTex

    -- Función pública para cambiar el tema en tiempo real
    function Dashboard:SetTheme(themeKey)
        local path = THEME_TEXTURES[themeKey] or THEME_TEXTURES.classic
        if hordeFrameTex then
            hordeFrameTex:SetTexture(path)
        end
        if ODD.Database then
            ODD.Database:SetSetting("theme", themeKey)
        end
        local palette = Dashboard:GetActivePalette()
        -- 1. Actualizar de inmediato las cabeceras de todas las pestañas
        if ODD.UI and ODD.UI.Components and ODD.UI.Components.UpdateHeadersTheme then
            ODD.UI.Components:UpdateHeadersTheme(palette)
        end
        -- 2. Refrescar inmediatamente el estilo cromático de los botones de pestañas
        SwitchTab(activeTab)
        -- 3. Refrescar la pestaña actual si tiene elementos temáticos
        if tabFrames[activeTab] and tabFrames[activeTab].Refresh then
            tabFrames[activeTab]:Refresh()
        end
        -- 4. Actualizar las tarjetas si usan el color de énfasis dinámico del tema
        if ODD.UI and ODD.UI.HQTab and ODD.UI.HQTab.UpdateCardColors then
            ODD.UI.HQTab:UpdateCardColors()
        end
    end

    -- Frame interactivo que abarca todo el tamaño exterior de la imagen para permitir arrastre desde la madera
    local artDragFrame = CreateFrame("Frame", "ODD_ArtDragFrame", mainFrame)
    artDragFrame:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", -173, 340)
    artDragFrame:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", 173, -316)
    artDragFrame:SetFrameLevel(mainFrame:GetFrameLevel() - 1)
    Dashboard:EnableFrameDrag(artDragFrame)

    SwitchTab(1)
    return mainFrame
end

function Dashboard:SwitchToTab(tabName)
    for i, def in ipairs(TAB_DEFS) do
        if def.name:lower() == tabName:lower() then
            SwitchTab(i)
            return true
        end
    end
    return false
end

function ODD.UI:Initialize()
    Dashboard:Create()
    if ODD.UI.MinimapBtn and ODD.UI.MinimapBtn.Initialize then
        ODD.UI.MinimapBtn:Initialize()
    end
    if ODD.UI.HUD and ODD.Database:GetSetting("showHUD") then
        ODD.UI.HUD:SetShown(true)
    end

    -- Hook nativo a SetItemRef para enlaces interactivos en el chat
    if not ODD.UI.ItemRefHooked and type(hooksecurefunc) == "function" then
        ODD.UI.ItemRefHooked = true
        hooksecurefunc("SetItemRef", function(link, text, button)
            if not link then return end
            local linkType, id, a1, a2, a3, a4, a5, a6 = strsplit(":", link)
            if linkType ~= "item" then return end

            if id == "ODDACH" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                -- Clic en enlace de logro interactivo: |Hitem:ODDACH:medalId:points:playerName:timestamp[:curProg[:maxGoal]]|h
                if ODD.UI and ODD.UI.AchievementModal and ODD.UI.AchievementModal.Show then
                    ODD.UI.AchievementModal:Show(a1, a3, tonumber(a4), tonumber(a2), tonumber(a5), tonumber(a6))
                end
            elseif id == "ODDNEMADD" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                -- Clic en enlace [Añadir a Némesis]: |Hitem:ODDNEMADD:guid:name:class:race:zone|h
                if ODD.UI and ODD.UI.NemesisModal and ODD.UI.NemesisModal.ShowAdd then
                    ODD.UI.NemesisModal:ShowAdd(a1, a2, a3, a4, a5)
                end
            elseif id == "ODDNEMVIEW" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                -- Clic en enlace [Ver info] de Némesis de Hermandad: |Hitem:ODDNEMVIEW:guid|h
                if ODD.UI and ODD.UI.NemesisModal and ODD.UI.NemesisModal.ShowGuildView then
                    ODD.UI.NemesisModal:ShowGuildView(a1)
                end
            elseif id == "ODDQSTVIEW" then
                if ItemRefTooltip and ItemRefTooltip.Hide then ItemRefTooltip:Hide() end
                -- Clic en enlace [Ver Misión]: |Hitem:ODDQSTVIEW:questId|h
                if ODD.UI and ODD.UI.QuestModal and ODD.UI.QuestModal.ShowView then
                    ODD.UI.QuestModal:ShowView(a1)
                end
            end
        end)
    end

    -- Filtro de chat nativo: intercepta {ODD:achId:pts:time:prog:maxReq} [Nombre] y lo convierte en enlace interactivo local
    if not ODD.UI.ChatFilterRegistered and type(ChatFrame_AddMessageEventFilter) == "function" then
        ODD.UI.ChatFilterRegistered = true
        local function ODD_ChatLinkFilter(self, event, msg, sender, ...)
            if msg and msg:find("{ODD:") then
                local cleanSender = sender and Ambiguate(sender, "none") or "Compañero"
                -- 1. Intentar patrón completo con progreso: {ODD:id:pts:time:prog:maxReq} [Nombre]
                local newMsg = msg:gsub("{ODD:([%w_]+):(%d+):(%d+):(%d+):(%d+)}%s*%[([^%]]+)%]", function(achId, pts, t, prog, goal, achName)
                    return string.format("|cFF00FFCC|Hitem:ODDACH:%s:%s:%s:%s:%s:%s|h[%s]|h|r", achId, pts, cleanSender, t, prog, goal, achName)
                end)
                -- 2. Compatibilidad con patrón clásico previo de 3 argumentos: {ODD:id:pts:time} [Nombre]
                newMsg = newMsg:gsub("{ODD:([%w_]+):(%d+):(%d+)}%s*%[([^%]]+)%]", function(achId, pts, t, achName)
                    return string.format("|cFF00FFCC|Hitem:ODDACH:%s:%s:%s:%s:0:0|h[%s]|h|r", achId, pts, cleanSender, t, achName)
                end)
                return false, newMsg, sender, ...
            end
            return false
        end

        local chatEvents = {
            "CHAT_MSG_GUILD",
            "CHAT_MSG_OFFICER",
            "CHAT_MSG_PARTY",
            "CHAT_MSG_PARTY_LEADER",
            "CHAT_MSG_RAID",
            "CHAT_MSG_RAID_LEADER",
            "CHAT_MSG_SAY",
            "CHAT_MSG_YELL",
            "CHAT_MSG_WHISPER",
            "CHAT_MSG_WHISPER_INFORM",
            "CHAT_MSG_CHANNEL",
        }
        for _, ev in ipairs(chatEvents) do
            ChatFrame_AddMessageEventFilter(ev, ODD_ChatLinkFilter)
        end
    end
end

function ODD.UI:Toggle()
    local f = Dashboard:Create()
    if f:IsShown() then
        f:Hide()
    else
        Dashboard:ApplyScale()
        f:Show()
        -- Al abrir la ventana, disparar sincronización en vivo con la hermandad
        if ODD.Network and ODD.Network.Sync then
            ODD.Network.Sync:RequestGuildSync()
        end
    end
end
