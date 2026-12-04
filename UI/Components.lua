local addonName, addonTable = ...
local ODD = addonTable.ODD

local Components = {}
ODD.UI.Components = Components

local sectionHeaders = {}
local registeredThemedFrames = {}
local registeredNativeButtons = {}

-- Preserva compatibilidad de API evitando florituras gruesas en el nuevo diseño limpio
function Components:AttachCornerFlourishes(frame)
    return {}
end

-- Crea un contenedor/tarjeta estilizado en obsidiana oscura con borde nítido de 1px
function Components:CreateSectionBox(parent, width, height, withFlourishes, bgAlpha)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(width, height)
    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    local alpha = bgAlpha or 0.88
    box:SetBackdropColor(0.09, 0.08, 0.10, alpha)
    box:SetBackdropBorderColor(0.24, 0.21, 0.24, 0.90)

    table.insert(registeredThemedFrames, { frame = box, alpha = alpha })
    Components:ApplyThemeToFrame(box, nil, alpha)
    return box
end

-- Registra cualquier frame existente para actualizar sus colores al cambiar de tema
function Components:RegisterThemedFrame(frame, corners, bgAlpha)
    local alpha = bgAlpha or 0.88
    table.insert(registeredThemedFrames, { frame = frame, corners = corners, alpha = alpha })
    Components:ApplyThemeToFrame(frame, corners, alpha)
end

-- Aplica la paleta oscura obsidiana + borde sutil del tema a una caja
function Components:ApplyThemeToFrame(box, corners, alpha)
    local p = ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local borderRGBA, highlightRGB
    if p and p.cardBorder then
        borderRGBA = p.cardBorder
        highlightRGB = p.highlight or { borderRGBA[1], borderRGBA[2], borderRGBA[3] }
    elseif p and p.tabBorder then
        borderRGBA = { p.tabBorder[1] * 0.65, p.tabBorder[2] * 0.65, p.tabBorder[3] * 0.65, 0.78 }
        highlightRGB = p.highlight or { borderRGBA[1], borderRGBA[2], borderRGBA[3] }
    else
        borderRGBA = { 0.30, 0.22, 0.18, 0.85 }
        highlightRGB = { 0.90, 0.72, 0.25 }
    end

    if box and box.SetBackdropBorderColor then
        box:SetBackdropBorderColor(borderRGBA[1], borderRGBA[2], borderRGBA[3], borderRGBA[4] or 0.85)
        box:SetBackdropColor(0.09, 0.08, 0.10, alpha or 0.88)
    end
    if corners then
        for _, c in ipairs(corners) do
            c:SetVertexColor(highlightRGB[1], highlightRGB[2], highlightRGB[3], 0.95)
        end
    end
end

-- Crea cabecera de sección limpia con el color de acento del tema
function Components:CreateSectionHeader(parent, title, yOffset, xOffset)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", xOffset or 0, yOffset or 0)
    fs:SetText(title)

    table.insert(sectionHeaders, fs)

    if ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette then
        local p = ODD.UI.Dashboard:GetActivePalette()
        if p and p.highlight then
            fs:SetTextColor(p.highlight[1], p.highlight[2], p.highlight[3], 1)
        end
    end
    return fs
end

-- Actualiza todos los elementos visuales registrados al cambiar de tema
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

-- Mensaje de estado estándar
function Components:CreateStatusLabel(parent, text, yOffset, colorHex)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, yOffset)
    if colorHex then
        fs:SetText(string.format("|c%s%s|r", colorHex, text))
    else
        fs:SetText(text)
    end
    return fs
end

-- Aplica máscara circular nativa de WoW si el cliente la soporta
function Components:ApplyCircularMask(parent, tex)
    if not parent or not tex or not parent.CreateMaskTexture or not tex.AddMaskTexture then
        return nil
    end
    local mask = parent:CreateMaskTexture()
    mask:SetAllPoints(tex)
    mask:SetTexture("Interface\\masks\\circlemask.blp", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    tex:AddMaskTexture(mask)
    return mask
end

-- Barra de progreso limpia reutilizable con borde de 1px y texto centrado
function Components:CreateProgressBar(parent, width, height, r, g, b)
    local bar = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    bar:SetSize(width or 220, height or 16)
    bar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    bar:SetBackdropColor(0.06, 0.06, 0.08, 0.95)
    bar:SetBackdropBorderColor(0.24, 0.22, 0.26, 0.90)

    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
    fill:SetWidth(0)
    fill:SetColorTexture(r or 0.78, g or 0.56, b or 0.20, 0.92)
    fill:Hide()
    bar.fill = fill

    local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER", bar, "CENTER", 0, 0)
    text:SetText("")
    bar.text = text

    function bar:SetProgress(current, goal, labelText, fillR, fillG, fillB)
        local maxVal = (goal and goal > 0) and goal or 1
        local curVal = math.max(0, math.min(maxVal, tonumber(current) or 0))
        local pct = math.min(1, math.max(0, curVal / maxVal))
        local totalW = self:GetWidth()
        if not totalW or totalW < 10 then totalW = width or 220 end
        local innerW = math.max(0, totalW - 2)

        if fillR and fillG and fillB then
            self.fill:SetColorTexture(fillR, fillG, fillB, 0.92)
        end

        if pct <= 0 then
            self.fill:Hide()
        else
            self.fill:SetWidth(math.max(2, math.floor(innerW * pct)))
            self.fill:Show()
        end

        if labelText ~= nil then
            self.text:SetText(labelText)
        end
    end

    return bar
end

-- Crea un botón biselado 3D limpio de 1px adaptado al tema activo
function Components:CreateNativeButton(parent, text, width, height, globalName, opts)
    opts = opts or {}
    local w = width or 96
    local h = height or 22

    local btn = CreateFrame("Button", globalName, parent, "BackdropTemplate")
    btn:SetSize(w, h)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    btn:SetBackdropColor(0.14, 0.12, 0.16, 0.94)
    btn:SetBackdropBorderColor(0.35, 0.30, 0.34, 0.90)

    local topGloss = btn:CreateTexture(nil, "BORDER")
    topGloss:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    topGloss:SetPoint("BOTTOMRIGHT", btn, "RIGHT", -1, 0)
    topGloss:SetColorTexture(1, 1, 1, 0.08)
    btn.topGloss = topGloss

    local bottomShade = btn:CreateTexture(nil, "BORDER")
    bottomShade:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
    bottomShade:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", -1, 4)
    bottomShade:SetColorTexture(0, 0, 0, 0.22)
    btn.bottomShade = bottomShade

    local hlFill = btn:CreateTexture(nil, "HIGHLIGHT")
    hlFill:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    hlFill:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    hlFill:SetColorTexture(1, 0.82, 0, 0.22)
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
            self.topGloss:SetColorTexture(1, 1, 1, 0.08)
        end
    end

    btn:SetScript("OnMouseDown", function(self)
        if self.fs then
            self.fs:ClearAllPoints()
            self.fs:SetPoint("CENTER", self, "CENTER", 1, -1)
        end
        if self.topGloss then
            self.topGloss:SetColorTexture(0, 0, 0, 0.16)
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

-- Pinta fondo, borde y brillo hover de un botón
function Components:TintNativeButton(btn, fillRGBA, borderRGBA, highlightRGB)
    if not btn then return end
    if fillRGBA and btn.SetBackdropColor then
        btn:SetBackdropColor(fillRGBA[1], fillRGBA[2], fillRGBA[3], fillRGBA[4] or 0.94)
    end
    if borderRGBA and btn.SetBackdropBorderColor then
        btn:SetBackdropBorderColor(borderRGBA[1], borderRGBA[2], borderRGBA[3], borderRGBA[4] or 0.90)
    end
    if highlightRGB and btn.hlFill then
        btn.hlFill:SetColorTexture(highlightRGB[1], highlightRGB[2], highlightRGB[3], highlightRGB[4] or 0.22)
    end
end

-- Aplica los colores del tema activo al botón
function Components:ApplyThemeToNativeButton(btn, palette)
    if not btn or btn.skipThemeTint then return end
    palette = palette or (ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette())

    local activeFill = (palette and palette.tabActive) or { 0.42, 0.12, 0.12, 0.96 }
    local normalFill = (palette and palette.btnNormal) or activeFill
    local inactiveFill = (palette and palette.btnInactive) or { 0.12, 0.11, 0.14, 0.92 }
    local border = (palette and (palette.btnBorder or palette.tabBorder)) or { 0.78, 0.58, 0.20, 0.95 }
    local hl = (palette and palette.highlight) or { 1.0, 0.82, 0.0 }

    if btn.isToggleButton then
        if btn.isThemedActive then
            Components:TintNativeButton(btn, activeFill, { border[1], border[2], border[3], 1.0 }, hl)
        else
            Components:TintNativeButton(btn, inactiveFill, { 0.28, 0.25, 0.28, 0.85 }, hl)
        end
    else
        Components:TintNativeButton(btn, normalFill, { border[1] * 0.9, border[2] * 0.9, border[3] * 0.9, 0.95 }, hl)
    end
end

-- Resalta visualmente un botón cuando representa la pestaña o filtro activo
function Components:SetNativeButtonActive(btn, isActive, label, activeHex)
    if not btn then return end
    btn.isToggleButton = true
    btn.isThemedActive = (isActive == true)

    if label ~= nil then
        local colorHex = isActive and (activeHex or "FFFFFFFF") or "FFB8B4BC"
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
        btn:SetAlpha(0.94)
    end
end
