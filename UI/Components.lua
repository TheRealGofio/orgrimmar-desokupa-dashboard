local addonName, addonTable = ...
local ODD = addonTable.ODD

local Components = {}
ODD.UI.Components = Components

local sectionHeaders = {}
local registeredThemedFrames = {}
local registeredNativeButtons = {}

-- Helper para añadir florituras en las esquinas de cualquier caja
function Components:AttachCornerFlourishes(frame)
    local corners = {}
    local size = 10
    local coords = {
        TL = { x = -2, y = 2,  coord = { 0.5, 0.625, 0.0, 0.125 } },
        TR = { x = 2,  y = 2,  coord = { 0.625, 0.5, 0.0, 0.125 } },
        BL = { x = -2, y = -2, coord = { 0.5, 0.625, 0.125, 0.0 } },
        BR = { x = 2,  y = -2, coord = { 0.625, 0.5, 0.125, 0.0 } },
    }

    local positions = {
        { "TOPLEFT", frame, "TOPLEFT", coords.TL.x, coords.TL.y, coords.TL.coord },
        { "TOPRIGHT", frame, "TOPRIGHT", coords.TR.x, coords.TR.y, coords.TR.coord },
        { "BOTTOMLEFT", frame, "BOTTOMLEFT", coords.BL.x, coords.BL.y, coords.BL.coord },
        { "BOTTOMRIGHT", frame, "BOTTOMRIGHT", coords.BR.x, coords.BR.y, coords.BR.coord },
    }

    for _, p in ipairs(positions) do
        local tex = frame:CreateTexture(nil, "OVERLAY")
        tex:SetTexture("Interface\\Tooltips\\UI-Tooltip-Border")
        tex:SetSize(size, size)
        tex:SetPoint(p[1], p[2], p[3], p[4], p[5])
        tex:SetTexCoord(p[6][1], p[6][2], p[6][3], p[6][4])
        table.insert(corners, tex)
    end
    return corners
end

-- Crea un contenedor/caja estilizado con fondo negro translúcido y borde del tema
function Components:CreateSectionBox(parent, width, height, withFlourishes, bgAlpha)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(width, height)
    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 8,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    local alpha = bgAlpha or 0.50
    box:SetBackdropColor(0.0, 0.0, 0.0, alpha)

    local corners = nil
    if withFlourishes ~= false then
        corners = Components:AttachCornerFlourishes(box)
    end

    table.insert(registeredThemedFrames, { frame = box, corners = corners, alpha = alpha })
    Components:ApplyThemeToFrame(box, corners, alpha)
    return box
end

-- Registra cualquier frame existente (como botones de sonido o scrollframes) para que actualice sus bordes
function Components:RegisterThemedFrame(frame, corners, bgAlpha)
    local alpha = bgAlpha or 0.50
    table.insert(registeredThemedFrames, { frame = frame, corners = corners, alpha = alpha })
    Components:ApplyThemeToFrame(frame, corners, alpha)
end

-- Aplica el color del tema a un frame específico
function Components:ApplyThemeToFrame(box, corners, alpha)
    local p = ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local borderRGBA, highlightRGB
    if p and p.tabBorder then
        borderRGBA = { p.tabBorder[1], p.tabBorder[2], p.tabBorder[3], 0.85 }
        highlightRGB = p.highlight or { borderRGBA[1], borderRGBA[2], borderRGBA[3] }
    else
        borderRGBA = { 0.45, 0.12, 0.12, 0.85 }
        highlightRGB = { 0.90, 0.25, 0.25 }
    end

    if box and box.SetBackdropBorderColor then
        box:SetBackdropBorderColor(borderRGBA[1], borderRGBA[2], borderRGBA[3], borderRGBA[4])
        box:SetBackdropColor(0.0, 0.0, 0.0, alpha or 0.50)
    end
    if corners then
        for _, c in ipairs(corners) do
            c:SetVertexColor(highlightRGB[1], highlightRGB[2], highlightRGB[3], 0.95)
        end
    end
end

-- Crea una sección o panel con título y estado
function Components:CreateSectionHeader(parent, title, yOffset)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset)
    fs:SetText(title)

    table.insert(sectionHeaders, fs)

    -- Si hay un tema activo con color de acento, tintar la cabecera
    if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette then
        local p = ODD.UI.Dashboard:GetActivePalette()
        if p and p.highlight then
            fs:SetTextColor(p.highlight[1], p.highlight[2], p.highlight[3], 1)
        end
    end
    return fs
end

-- Actualiza todos los frames y cabeceras registrados cuando cambia el tema
function Components:UpdateHeadersTheme(palette)
    if not palette then return end
    for _, fs in ipairs(sectionHeaders) do
        if fs and fs.SetTextColor and palette.highlight then
            fs:SetTextColor(palette.highlight[1], palette.highlight[2], palette.highlight[3], 1)
        end
    end

    for _, entry in ipairs(registeredThemedFrames) do
        Components:ApplyThemeToFrame(entry.frame, entry.corners, entry.alpha)
    end

    for _, btn in ipairs(registeredNativeButtons) do
        if btn and not btn.skipThemeTint then
            Components:ApplyThemeToNativeButton(btn, palette)
        end
    end
end

-- Mensaje de estado estándar (declarado, observado, fase pendiente)
function Components:CreateStatusLabel(parent, text, yOffset, colorHex)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset)
    if colorHex then
        fs:SetText(string.format("|c%s%s|r", colorHex, text))
    else
        fs:SetText(text)
    end
    return fs
end

-- Crea un botón biselado 3D adaptado 100% al tema activo, con brillo hover y hundimiento al pulsar
function Components:CreateNativeButton(parent, text, width, height, globalName, opts)
    opts = opts or {}
    local w = width or 96
    local h = height or 22

    local btn = CreateFrame("Button", globalName, parent, "BackdropTemplate")
    btn:SetSize(w, h)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 8,
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })

    -- Relieve 3D superior e inferior usando blanco/negro puros (nunca ensucian el color del tema)
    local topGloss = btn:CreateTexture(nil, "BORDER")
    topGloss:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    topGloss:SetPoint("BOTTOMRIGHT", btn, "RIGHT", -2, 0)
    topGloss:SetColorTexture(1, 1, 1, 0.16)
    btn.topGloss = topGloss

    local bottomShade = btn:CreateTexture(nil, "BORDER")
    bottomShade:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 2)
    bottomShade:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", -2, 6)
    bottomShade:SetColorTexture(0, 0, 0, 0.28)
    btn.bottomShade = bottomShade

    -- Destello nativo de hover (capa HIGHLIGHT del motor: funciona aunque haya tooltip OnEnter)
    local hlFill = btn:CreateTexture(nil, "HIGHLIGHT")
    hlFill:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    hlFill:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
    hlFill:SetColorTexture(1, 0.82, 0, 0.26)
    if hlFill.SetBlendMode then
        hlFill:SetBlendMode("ADD")
    end
    btn:SetHighlightTexture(hlFill)
    btn.hlFill = hlFill

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetText(text or "")
    btn.fs = fs

    function btn:SetText(newText)
        if self.fs then
            self.fs:SetText(newText or "")
        end
    end
    function btn:GetText()
        return (self.fs and self.fs:GetText()) or ""
    end

    local function resetPressVisual(self)
        if self.fs then
            self.fs:ClearAllPoints()
            self.fs:SetPoint("CENTER", self, "CENTER", 0, 0)
        end
        if self.topGloss then
            self.topGloss:SetColorTexture(1, 1, 1, 0.16)
        end
    end

    btn:SetScript("OnMouseDown", function(self)
        if self.fs then
            self.fs:ClearAllPoints()
            self.fs:SetPoint("CENTER", self, "CENTER", 1, -1)
        end
        if self.topGloss then
            self.topGloss:SetColorTexture(0, 0, 0, 0.18)
        end
    end)
    btn:SetScript("OnMouseUp", resetPressVisual)
    btn:SetScript("OnHide", resetPressVisual)

    btn.skipThemeTint = opts.skipThemeTint and true or false
    btn.isToggleButton = opts.isToggle and true or false
    btn.isThemedActive = false

    if not btn.skipThemeTint then
        table.insert(registeredNativeButtons, btn)
        Components:ApplyThemeToNativeButton(btn)
    end
    return btn
end

-- Pinta fondo, borde y brillo hover de un botón (usado por temas y por el botón fijo del HUD)
function Components:TintNativeButton(btn, fillRGBA, borderRGBA, highlightRGB)
    if not btn then return end
    if fillRGBA and btn.SetBackdropColor then
        btn:SetBackdropColor(fillRGBA[1], fillRGBA[2], fillRGBA[3], fillRGBA[4] or 0.94)
    end
    if borderRGBA and btn.SetBackdropBorderColor then
        btn:SetBackdropBorderColor(borderRGBA[1], borderRGBA[2], borderRGBA[3], borderRGBA[4] or 0.90)
    end
    if highlightRGB and btn.hlFill then
        btn.hlFill:SetColorTexture(highlightRGB[1], highlightRGB[2], highlightRGB[3], highlightRGB[4] or 0.26)
    end
end

-- Aplica los colores del tema activo al botón (activo, inactivo de filtro/tab, o botón normal)
function Components:ApplyThemeToNativeButton(btn, palette)
    if not btn or btn.skipThemeTint then return end
    palette = palette or (ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette())

    local activeFill = (palette and palette.tabActive) or { 0.56, 0.12, 0.12, 0.96 }
    local normalFill = (palette and palette.btnNormal) or activeFill
    local inactiveFill = (palette and palette.btnInactive) or { 0.15, 0.08, 0.08, 0.90 }
    local border = (palette and (palette.btnBorder or palette.tabBorder)) or { 0.85, 0.58, 0.16, 0.95 }
    local hl = (palette and palette.highlight) or { 1.0, 0.82, 0.0 }

    if btn.isToggleButton then
        if btn.isThemedActive then
            Components:TintNativeButton(btn, activeFill, { border[1], border[2], border[3], 1.0 }, hl)
        else
            Components:TintNativeButton(btn, inactiveFill, { border[1] * 0.72, border[2] * 0.72, border[3] * 0.72, 0.78 }, hl)
        end
    else
        Components:TintNativeButton(btn, normalFill, { border[1], border[2], border[3], 0.92 }, hl)
    end
end

-- Resalta visualmente un botón cuando representa la pestaña o filtro activo
function Components:SetNativeButtonActive(btn, isActive, label, activeHex)
    if not btn then return end
    btn.isToggleButton = true
    btn.isThemedActive = (isActive == true)

    if label ~= nil then
        local colorHex = isActive and (activeHex or "FFFFFFFF") or "FFC8C8C8"
        btn:SetText(string.format("|c%s%s|r", colorHex, label))
    end
    if not btn.skipThemeTint then
        Components:ApplyThemeToNativeButton(btn)
    end
    if isActive then
        if btn.LockHighlight then btn:LockHighlight() end
        btn:SetAlpha(1.0)
    else
        if btn.UnlockHighlight then btn:UnlockHighlight() end
        btn:SetAlpha(0.92)
    end
end
