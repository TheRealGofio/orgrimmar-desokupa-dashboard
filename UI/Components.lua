local addonName, addonTable = ...
local ODD = addonTable.ODD

local Components = {}
ODD.UI.Components = Components

local sectionHeaders = {}
local registeredThemedFrames = {}
local registeredNativeButtons = {}

local MEDIA_PATH = "Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\"
local ROUND_ASSETS = {
    ["12thick"] = { fill = MEDIA_PATH .. "UI_Round12_Fill.tga", border = MEDIA_PATH .. "UI_Round12Thick_Border.tga", uv = 0.25, corner = 13 },
    [12]        = { fill = MEDIA_PATH .. "UI_Round12_Fill.tga", border = MEDIA_PATH .. "UI_Round12_Border.tga",      uv = 0.25, corner = 13 },
    [8]         = { fill = MEDIA_PATH .. "UI_Round8_Fill.tga",  border = MEDIA_PATH .. "UI_Round8_Border.tga",       uv = 0.25, corner = 9  },
    [6]         = { fill = MEDIA_PATH .. "UI_Round6_Fill.tga",  border = MEDIA_PATH .. "UI_Round6_Border.tga",       uv = 0.3125, corner = 6 },
}
local GLOSS_TEXTURE = MEDIA_PATH .. "UI_Gloss_Grad.tga"

local function CreateNineSliceLayer(frame, texPath, uv, cSize, drawLayer, subLevel)
    local t = {}
    local function mk(x0, x1, y0, y1)
        local tex = frame:CreateTexture(nil, drawLayer, nil, subLevel or 0)
        tex:SetTexture(texPath)
        tex:SetTexCoord(x0, x1, y0, y1)
        return tex
    end

    local u1 = 1 - uv
    t.TL = mk(0,  uv, 0,  uv)
    t.TR = mk(u1, 1,  0,  uv)
    t.BL = mk(0,  uv, u1, 1)
    t.BR = mk(u1, 1,  u1, 1)
    t.T  = mk(uv, u1, 0,  uv)
    t.B  = mk(uv, u1, u1, 1)
    t.L  = mk(0,  uv, uv, u1)
    t.R  = mk(u1, 1,  uv, u1)
    t.C  = mk(uv, u1, uv, u1)

    t.TL:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    t.TL:SetSize(cSize, cSize)

    t.TR:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    t.TR:SetSize(cSize, cSize)

    t.BL:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    t.BL:SetSize(cSize, cSize)

    t.BR:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    t.BR:SetSize(cSize, cSize)

    t.T:SetPoint("TOPLEFT", t.TL, "TOPRIGHT", 0, 0)
    t.T:SetPoint("BOTTOMRIGHT", t.TR, "BOTTOMLEFT", 0, 0)

    t.B:SetPoint("TOPLEFT", t.BL, "TOPRIGHT", 0, 0)
    t.B:SetPoint("BOTTOMRIGHT", t.BR, "BOTTOMLEFT", 0, 0)

    t.L:SetPoint("TOPLEFT", t.TL, "BOTTOMLEFT", 0, 0)
    t.L:SetPoint("BOTTOMRIGHT", t.BL, "TOPRIGHT", 0, 0)

    t.R:SetPoint("TOPLEFT", t.TR, "BOTTOMLEFT", 0, 0)
    t.R:SetPoint("BOTTOMRIGHT", t.BR, "TOPRIGHT", 0, 0)

    t.C:SetPoint("TOPLEFT", t.TL, "BOTTOMRIGHT", 0, 0)
    t.C:SetPoint("BOTTOMRIGHT", t.BR, "TOPLEFT", 0, 0)

    return t
end

local function SetNineSliceColor(sliceGroup, r, g, b, a)
    if not sliceGroup then return end
    local cr, cg, cb, ca = r or 1, g or 1, b or 1, a or 1
    for _, tex in pairs(sliceGroup) do
        tex:SetVertexColor(cr, cg, cb, ca)
    end
end

-- Aplica acabado redondeado suave (9-slice RGBA nativo) y brillo opcional a cualquier Frame/Button
function Components:ApplyRoundedSurface(frame, radiusTag, opts)
    if not frame then return frame end
    opts = opts or {}

    local asset = ROUND_ASSETS[radiusTag] or ROUND_ASSETS[8]
    local cSize = opts.corner or asset.corner
    if frame.SetBackdrop then
        pcall(frame.SetBackdrop, frame, nil)
    end

    local fillSlices = nil
    if opts.noFill ~= true then
        fillSlices = CreateNineSliceLayer(frame, asset.fill, asset.uv, cSize, "BACKGROUND", -4)
    end
    local borderSlices = nil
    if opts.noBorder ~= true then
        borderSlices = CreateNineSliceLayer(frame, asset.border, asset.uv, cSize, "BORDER", 1)
    end

    frame._oddRoundedFill = fillSlices
    frame._oddRoundedBorder = borderSlices
    frame._oddRoundedCorner = cSize

    if opts.withGloss and not frame._oddGlossTex then
        local gloss = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
        gloss:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
        gloss:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
        gloss:SetTexture(GLOSS_TEXTURE)
        gloss:SetVertexColor(1, 1, 1, opts.glossAlpha or 0.72)
        frame._oddGlossTex = gloss
    end

    function frame:SetRoundedColor(r, g, b, a)
        SetNineSliceColor(self._oddRoundedFill, r, g, b, a)
    end
    function frame:SetRoundedBorderColor(r, g, b, a)
        SetNineSliceColor(self._oddRoundedBorder, r, g, b, a)
    end

    -- Compatibilidad transparente con código que invoca SetBackdropColor / SetBackdropBorderColor
    frame.SetBackdropColor = frame.SetRoundedColor
    frame.SetBackdropBorderColor = frame.SetRoundedBorderColor

    local bg = opts.bgColor or { 0.105, 0.098, 0.125, 0.94 }
    local bd = opts.borderColor or { 0.30, 0.28, 0.35, 0.55 }
    frame:SetRoundedColor(bg[1], bg[2], bg[3], bg[4])
    frame:SetRoundedBorderColor(bd[1], bd[2], bd[3], bd[4])

    return frame
end

-- Preserva compatibilidad evitando florituras gruesas en el nuevo diseño limpio
function Components:AttachCornerFlourishes(frame)
    return {}
end

-- Crea un contenedor/tarjeta estilizado en obsidiana oscura redondeada (8px)
function Components:CreateSectionBox(parent, width, height, withFlourishes, bgAlpha)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(width, height)

    local alpha = bgAlpha or 0.92
    Components:ApplyRoundedSurface(box, 8, {
        bgColor = { 0.105, 0.098, 0.125, alpha },
        borderColor = { 0.30, 0.28, 0.35, 0.52 },
    })

    local smokeBg = box:CreateTexture(nil, "BORDER", nil, -2)
    smokeBg:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
    smokeBg:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
    smokeBg:SetTexture("Interface\\AddOns\\OrgrimmarDesokupaDashboard\\Media\\UI_Panel_Smoke_BG.tga")
    smokeBg:SetAlpha(0.38)

    table.insert(registeredThemedFrames, { frame = box, alpha = alpha })
    Components:ApplyThemeToFrame(box, nil, alpha)
    return box
end

-- Registra cualquier frame existente para actualizar sus colores al cambiar de tema
function Components:RegisterThemedFrame(frame, corners, bgAlpha)
    local alpha = bgAlpha or 0.92
    table.insert(registeredThemedFrames, { frame = frame, corners = corners, alpha = alpha })
    Components:ApplyThemeToFrame(frame, corners, alpha)
end

-- Aplica superficie oscura pizarra con matiz sutil del tema en el borde (sin bordes chillones)
function Components:ApplyThemeToFrame(box, corners, alpha)
    local p = ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette()
    local cardRGBA = (p and p.cardBorder) or { 0.34, 0.30, 0.38, 0.52 }
    -- Mezcla 75% pizarra neutro + 25% acento del tema para evitar marcos chillones en sub-cajas
    local br = 0.25 * 0.75 + cardRGBA[1] * 0.25
    local bg = 0.23 * 0.75 + cardRGBA[2] * 0.25
    local bb = 0.29 * 0.75 + cardRGBA[3] * 0.25
    local ba = cardRGBA[4] or 0.52

    if box then
        if box.SetRoundedBorderColor then
            box:SetRoundedBorderColor(br, bg, bb, ba)
            box:SetRoundedColor(0.105, 0.098, 0.125, alpha or 0.92)
        elseif box.SetBackdropBorderColor then
            box:SetBackdropBorderColor(br, bg, bb, ba)
            box:SetBackdropColor(0.105, 0.098, 0.125, alpha or 0.92)
        end
    end
    if corners and p and p.highlight then
        for _, c in ipairs(corners) do
            c:SetVertexColor(p.highlight[1], p.highlight[2], p.highlight[3], 0.95)
        end
    end
end

-- Crea cabecera de sección limpia con el color de acento del tema
function Components:CreateSectionHeader(parent, title, yOffset, xOffset)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", xOffset or 0, yOffset or 0)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.85)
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

-- Barra de progreso tipo cápsula redondeada con brillo 3D suave y texto con sombra
function Components:CreateProgressBar(parent, width, height, r, g, b)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width or 220, height or 16)
    Components:ApplyRoundedSurface(bar, 6, {
        corner = 5,
        bgColor = { 0.065, 0.060, 0.080, 0.96 },
        borderColor = { 0.28, 0.26, 0.33, 0.72 },
    })

    local fill = CreateFrame("Frame", nil, bar)
    fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
    fill:SetWidth(8)
    Components:ApplyRoundedSurface(fill, 6, {
        corner = 5,
        noBorder = true,
        withGloss = true,
        glossAlpha = 0.85,
        bgColor = { r or 0.78, g or 0.56, b or 0.22, 0.95 },
    })
    fill:Hide()
    bar.fill = fill

    local textLayer = CreateFrame("Frame", nil, bar)
    textLayer:SetAllPoints(bar)
    textLayer:SetFrameLevel(fill:GetFrameLevel() + 2)

    local text = textLayer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER", textLayer, "CENTER", 0, 0)
    text:SetShadowOffset(1, -1)
    text:SetShadowColor(0, 0, 0, 0.98)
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
            self.fill:SetRoundedColor(fillR, fillG, fillB, 0.95)
        end

        if pct <= 0 then
            self.fill:Hide()
        else
            self.fill:SetWidth(math.max(10, math.floor(innerW * pct)))
            self.fill:Show()
        end

        if labelText ~= nil then
            self.text:SetText(labelText)
        end
    end

    return bar
end

-- Añade hover 9-slice exacto con la misma curvatura que el botón o sección (sin deformar esquinas)
function Components:AttachRoundedHover(frame, radiusTag, cornerDraw, hoverRGBA)
    if not frame then return frame end
    local asset = ROUND_ASSETS[radiusTag] or ROUND_ASSETS[6]
    local cSize = cornerDraw or asset.corner

    local hoverSlices = CreateNineSliceLayer(frame, asset.fill, asset.uv, cSize, "ARTWORK", 2)
    local hc = hoverRGBA or { 1, 0.90, 0.60, 0.10 }
    for _, tex in pairs(hoverSlices) do
        if tex.SetBlendMode then
            tex:SetBlendMode("ADD")
        end
        tex:SetVertexColor(hc[1], hc[2], hc[3], hc[4] or 0.10)
        tex:Hide()
    end
    frame._oddRoundedHover = hoverSlices

    function frame:SetRoundedHoverColor(r, g, b, a)
        if not self._oddRoundedHover then return end
        for _, tex in pairs(self._oddRoundedHover) do
            tex:SetVertexColor(r or 1, g or 0.9, b or 0.6, a or 0.10)
        end
    end

    frame:HookScript("OnEnter", function(self)
        if self._oddRoundedHover then
            for _, tex in pairs(self._oddRoundedHover) do
                tex:Show()
            end
        end
    end)
    local function hideHover(self)
        if self._oddRoundedHover then
            for _, tex in pairs(self._oddRoundedHover) do
                tex:Hide()
            end
        end
    end
    frame:HookScript("OnLeave", hideHover)
    frame:HookScript("OnHide", hideHover)
    return frame
end

-- Crea un botón tipo pill redondeado mate con contraste equilibrado y tema coherente
function Components:CreateNativeButton(parent, text, width, height, globalName, opts)
    opts = opts or {}
    local w = width or 96
    local h = height or 22

    local btn = CreateFrame("Button", globalName, parent)
    btn:SetSize(w, h)
    Components:ApplyRoundedSurface(btn, opts.radius or 6, {
        corner = opts.corner or 6,
        withGloss = true,
        glossAlpha = 0.55,
        bgColor = { 0.145, 0.138, 0.172, 0.96 },
        borderColor = { 0.36, 0.34, 0.42, 0.72 },
    })
    Components:AttachRoundedHover(btn, opts.radius or 6, opts.corner or 6, { 1, 0.88, 0.55, 0.10 })

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.90)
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
        if self._oddGlossTex then
            self._oddGlossTex:SetAlpha(0.55)
        end
    end

    btn:SetScript("OnMouseDown", function(self)
        if self.fs then
            self.fs:ClearAllPoints()
            self.fs:SetPoint("CENTER", self, "CENTER", 0, -1)
        end
        if self._oddGlossTex then
            self._oddGlossTex:SetAlpha(0.20)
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
    if fillRGBA then
        if btn.SetRoundedColor then
            btn:SetRoundedColor(fillRGBA[1], fillRGBA[2], fillRGBA[3], fillRGBA[4] or 0.96)
        elseif btn.SetBackdropColor then
            btn:SetBackdropColor(fillRGBA[1], fillRGBA[2], fillRGBA[3], fillRGBA[4] or 0.96)
        end
    end
    if borderRGBA then
        if btn.SetRoundedBorderColor then
            btn:SetRoundedBorderColor(borderRGBA[1], borderRGBA[2], borderRGBA[3], borderRGBA[4] or 0.85)
        elseif btn.SetBackdropBorderColor then
            btn:SetBackdropBorderColor(borderRGBA[1], borderRGBA[2], borderRGBA[3], borderRGBA[4] or 0.85)
        end
    end
    if highlightRGB and btn.SetRoundedHoverColor then
        btn:SetRoundedHoverColor(highlightRGB[1], highlightRGB[2], highlightRGB[3], highlightRGB[4] or 0.10)
    end
end

-- Aplica los colores del tema activo al botón respetando contraste alto en activos e inactivos
function Components:ApplyThemeToNativeButton(btn, palette)
    if not btn or btn.skipThemeTint then return end
    palette = palette or (ODD.UI and ODD.UI.Dashboard and ODD.UI.Dashboard.GetActivePalette and ODD.UI.Dashboard:GetActivePalette())

    local activeFill = (palette and palette.tabActive) or { 0.42, 0.16, 0.12, 0.96 }
    local normalFill = (palette and palette.btnNormal) or activeFill
    local inactiveFill = (palette and palette.btnInactive) or { 0.145, 0.138, 0.172, 0.96 }
    local border = (palette and (palette.btnBorder or palette.tabBorder)) or { 0.78, 0.58, 0.24, 0.90 }
    local hl = (palette and palette.highlight) or { 1.0, 0.88, 0.50 }

    if btn.isToggleButton then
        if btn.isThemedActive then
            Components:TintNativeButton(btn, activeFill, { border[1], border[2], border[3], 0.96 }, hl)
        else
            Components:TintNativeButton(btn, inactiveFill, { 0.34, 0.32, 0.40, 0.68 }, hl)
        end
    else
        Components:TintNativeButton(btn, normalFill, { border[1] * 0.92, border[2] * 0.92, border[3] * 0.92, 0.88 }, hl)
    end
end

-- Resalta visualmente un botón cuando representa la pestaña o filtro activo
function Components:SetNativeButtonActive(btn, isActive, label, activeHex)
    if not btn then return end
    btn.isToggleButton = true
    btn.isThemedActive = (isActive == true)

    if label ~= nil then
        local colorHex = isActive and (activeHex or "FFFFFFFF") or "FFD4D0DC"
        btn:SetText(string.format("|c%s%s|r", colorHex, label))
    end
    if not btn.skipThemeTint then
        Components:ApplyThemeToNativeButton(btn)
    end
end
