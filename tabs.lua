local _, addon = ...
if not addon.hasWIM then return end

local path = "Interface\\AddOns\\WIM_Max\\Textures\\"
local gold = {1, 0.83, 0.48}
local goldHover = {1, 0.92, 0.70}

-- WIM draws each 32-texel cap of the Max artwork at 16 UI units.
local faceLeft, faceRight = 4, 125
local leftInset, rightInset = faceLeft / 2, (128 - faceRight) / 2
local innerTop = 3.75

local function readDraft(box)
    box.wimMaxTabDraft = (box:GetText() or ""):find("%S") ~= nil
end

local function hasDraft(box, rebuild)
    if not box then return false end
    if box.wimMaxTabDraft == nil then
        box:HookScript("OnTextChanged", readDraft)
        rebuild = true
    end
    if rebuild then readDraft(box) end
    return box.wimMaxTabDraft
end

local function stopPulse(controls)
    if not controls.baseColor then return end
    controls:SetScript("OnUpdate", nil)
    for _, fill in ipairs(controls.fills) do fill:Hide() end
    for _, hover in ipairs(controls.hoverPieces) do hover:Hide() end
    if controls.nativeHighlight then
        controls.nativeHighlight:SetAlpha(controls.highlightAlpha)
        controls.nativeHighlight, controls.highlightAlpha = nil, nil
    end
    controls:GetParent().text:SetTextColor(unpack(controls.baseColor))
    controls.baseColor, controls.pulseOwner = nil, nil
end

local function pulseTab(controls)
    local tab = controls:GetParent()
    local wave
    if controls.pulseOwner.wimMaxDemo then
        wave = 1
    elseif (controls.pulseOwner.unreadCount or 0) > 0 then
        -- Follow the same one-second phases as WIM's tab highlight.
        local phase = math.min(1, tab.tabStrip.flashTrack_elapsed or 0)
        wave = math.sin(math.pi * phase) * (tab.flashOn and 1 or -1)
    else
        wave = math.cos((GetTime() - controls.pulseStart) * math.pi / 0.8)
    end
    local brightness = (1 + wave) * 0.5
    tab.text:SetTextColor(1, 0.69 + 0.23 * brightness, 0.22 + 0.44 * brightness, controls.baseColor[4])
    local alpha = 0.03 + 0.39 * brightness
    for _, fill in ipairs(controls.fills) do fill:SetAlpha(alpha) end
end

-- WIM uses the same highlight for hover and for its on/off unread flash.
-- While the smooth pulse is active, show that highlight only on actual hover.
local function setNativeHover(controls, overTab)
    if controls.nativeHighlight then
        if controls.family == "WIM Max" then
            controls.nativeHighlight:SetAlpha(overTab and controls.highlightAlpha or 0)
        else
            controls.nativeHighlight:SetAlpha(0)
            for _, hover in ipairs(controls.hoverPieces) do
                hover:SetAlpha(controls.highlightAlpha)
                hover:SetShown(overTab)
            end
        end
    end
end

local function setHovered(controls, over, showClose)
    controls.close:SetShown(over and showClose and not IsShiftKeyDown())
    if controls.hovered ~= over then
        controls.hovered = over
        setNativeHover(controls, over)
        controls.draft:SetVertexColor(unpack(over and goldHover or gold))
    end
end

local function positionUnreadFill(controls, tab, family)
    stopPulse(controls)
    if family == "WIM Max" then
        controls.fills = controls.maxFills
        return
    end
    -- WIM keeps each cap 16 units wide and stretches only the middle.
    -- Both atlas bands follow the face inside the bevel, including on hover.
    local file = path .. (family == "WIM Classic" and "tab_pulse_classic.png" or "tab_pulse_modern.png")
    local function band(parts, i, tile, v, isHover)
        local tex = parts[i]
        if not tex then
            tex = tab:CreateTexture(nil, "ARTWORK", nil, isHover and 1 or 0)
            parts[i] = tex
            tex:SetAllPoints(tile)
            if isHover then tex:SetBlendMode("ADD") end
            tex:Hide()
        end
        local u1, _, _, _, u2 = tile:GetTexCoord()
        tex:SetTexture(file, "CLAMP", "CLAMP", "LINEAR")
        tex:SetTexCoord(u1, u2, v / 128, (v + 32) / 128)
    end
    for i, tile in ipairs({tab.left, tab.middle, tab.right}) do
        band(controls.nativeFills, i, tile, 1, false)
        band(controls.hoverPieces, i, tile, 65, true)
    end
    controls.fills = controls.nativeFills
end

local function makeControls(tab)
    local click = tab:GetScript("OnClick")
    tab:SetScript("OnClick", function(self, button, ...)
        if button == "RightButton" and addon.ConfirmWindowClose(self.childObj) then
            self:UnlockHighlight()
            return
        end
        return click(self, button, ...)
    end)
    local controls = CreateFrame("Frame", nil, tab)
    controls:SetAllPoints()
    controls:EnableMouse(false)
    tab.wimMaxTabControls = controls
    -- Measure the natural title width when reserving room for the controls.
    local measure = tab:CreateFontString(nil, "ARTWORK")
    measure:SetAlpha(0)
    measure:SetWordWrap(false)
    measure:SetPoint("CENTER", tab.text, "CENTER")
    controls.nameMeasure = measure
    local fill = tab:CreateTexture(nil, "ARTWORK")
    fill:SetColorTexture(1, 0.64, 0.20, 1)
    fill:SetPoint("TOPLEFT", tab, "TOPLEFT", leftInset, -innerTop)
    fill:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -rightInset, 1.5)
    fill:Hide()
    controls.maxFills, controls.nativeFills, controls.hoverPieces = {fill}, {}, {}
    local draft = controls:CreateTexture(nil, "ARTWORK")
    controls.draft = draft
    draft:SetTexture(path .. "tab_draft.tga")
    draft:SetTexCoord(2/16, 14/16, 2/16, 14/16)
    draft:SetSize(12, 12)
    draft:Hide()

    local close = CreateFrame("Button", nil, controls)
    controls.close = close
    close.tabStrip = tab.tabStrip -- WIM keeps the selected window bright over tab controls.
    close:Hide()
    close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    close:SetScript("OnMouseDown", function(self)
        self.pressedWindow = not IsShiftKeyDown() and tab.childObj or nil
        self.pressedName = tab.childName
    end)
    close:SetScript("OnClick", function(self)
        -- Scrolling or incoming messages can reassign a tab during a click.
        local same = self.pressedWindow and self.pressedWindow == tab.childObj and self.pressedName == tab.childName
        self.pressedWindow, self.pressedName = nil, nil
        if same and addon.Option("showTabClose") and not IsShiftKeyDown() then tab:Click("RightButton") end
    end)
    close:EnableMouseWheel(true)
    close:SetScript("OnMouseWheel", function(_, delta)
        tab:GetScript("OnMouseWheel")(tab, delta)
    end)
    close:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Close conversation")
        GameTooltip:Show()
    end)
    local function hideTip(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    close:SetScript("OnLeave", hideTip)
    close:SetScript("OnHide", function(self)
        self.pressedWindow, self.pressedName = nil, nil
        hideTip(self)
    end)
    tab:HookScript("OnEnter", function()
        if controls:IsVisible() and tab.childObj then setHovered(controls, true, addon.Option("showTabClose")) end
    end)
    tab:HookScript("OnLeave", function()
        if not tab:IsMouseOver() then setHovered(controls, false) end
    end)
    controls:SetScript("OnHide", function()
        setHovered(controls, false)
        stopPulse(controls)
        controls.draft:Hide()
        controls.draftShown = nil
    end)
    -- WIM sets the tab art before applying the new skin's font and color.
    hooksecurefunc(tab, "SetTexture", function() stopPulse(controls) end)
    return controls
end

local function skinClose(button, art)
    if button.closeArt == art then return end
    button.closeArt = art
    -- Moving from a Modern fallback atlas to a file texture needs the full UVs.
    for _, tex in ipairs({button:GetNormalTexture(), button:GetPushedTexture(), button:GetHighlightTexture()}) do
        tex:SetTexCoord(0, 1, 0, 1)
    end
    local utils = WIM.utils.skin
    utils.applyNormalTexture(button, art.NormalTexture)
    utils.applyPushedTexture(button, art.PushedTexture)
    utils.applyHighlightTexture(button, art.HighlightTexture, art.HighlightAlphaMode)
    for _, tex in ipairs({button:GetNormalTexture(), button:GetPushedTexture(), button:GetHighlightTexture()}) do
        tex:ClearAllPoints()
        tex:SetAllPoints(button)
    end
end

local function updateTab(tab, padding, art, family, focus, force)
    local win = tab.childObj
    local controls = tab.wimMaxTabControls
    if not (padding and art and win) then
        if controls then controls:Hide() end
        return
    end
    local demo = win.wimMaxDemo
    if demo and tab.text:GetText() ~= demo.tabName then tab.text:SetText(demo.tabName) end
    controls = controls or makeControls(tab)
    controls:Show()
    local background = addon.IsBackgroundTab(win)
    local whisper = background and addon.WindowKind(win) == "whisper"
    -- WIM reassigns childObj when it rebuilds a strip. Read that window's
    -- EditBox even if it is hidden or its draft reminder is inactive.
    local draft = whisper and addon.Option("showTabDraft", win)
        and hasDraft(win.widgets.msg_box, force or controls.draftShown == nil) or false
    local unread = false
    if whisper and addon.Option("showTabUnread", win) then
        unread = (demo and demo.tabUnread) or (win.unreadCount or 0) > 0
            or (win.wimMaxUnreadRim and win.wimMaxUnreadRim:IsShown())
            or (win.wimMaxHasScrollUnread and win.wimMaxHasScrollUnread())
    elseif background and addon.WindowKind(win) == "chat" and addon.Option("showTabUnread", win) then
        unread = (win.unreadCount or 0) > 0
    end
    if not unread or controls.pulseOwner ~= win then
        stopPulse(controls)
    end

    local showClose = addon.Option("showTabClose", win)
    setHovered(controls, (demo and demo.tabHover) or focus == tab or focus == controls.close, showClose)
    local title = tab.text:GetText()
    local font, fontHeight, flags = tab.text:GetFont()
    if not (tab:IsVisible() and title and title ~= "" and font and fontHeight) then
        stopPulse(controls)
        return
    end
    local measure = controls.nameMeasure
    local newBinding = controls.boundWindow ~= win or measure:GetText() ~= title
    local newFont = controls.font ~= font or controls.fontHeight ~= fontHeight or controls.fontFlags ~= flags
    if newFont then
        measure:SetFont(font, fontHeight, flags)
        controls.font, controls.fontHeight, controls.fontFlags = font, fontHeight, flags
    end
    if newBinding then
        measure:SetText(title)
        controls.boundWindow = win
    end
    local sameLayout = not (force or newBinding or newFont) and controls.padding == padding and controls.family == family
        and controls.draftShown == draft and controls.showClose == showClose and controls.close.closeArt == art
    local tabWidth = tab:GetWidth()
    local nameWidth = measure:GetStringWidth()
    if sameLayout and controls.tabWidth == tabWidth
        and controls.nameWidth == nameWidth and (not unread or controls.pulseOwner == win) then return end
    controls.tabWidth, controls.nameWidth = tabWidth, nameWidth
    if controls.family ~= family then positionUnreadFill(controls, tab, family) end
    controls.family = family
    controls.padding, controls.draftShown = padding, draft
    controls.showClose = showClose
    local classic = family == "WIM Classic"
    local inset = classic and 9 or 5
    local y = classic and -2 or 0
    local closeSize = classic and 20 or 16
    local pixel = PixelUtil and PixelUtil.GetPixelToUIUnitFactor() / tab:GetEffectiveScale() or 1
    local close = controls.close
    skinClose(close, art)
    -- Exclude Classic's transparent texture padding from mouse clicks.
    local artSize, margin = closeSize, 0
    local closeX = -inset - closeSize / 2
    if classic then
        local faceFraction = 20 / 32
        artSize = closeSize + 2 * pixel / faceFraction
        margin = artSize * (1 - faceFraction) / 2
        closeX = closeX + 2 * pixel
    end
    close:SetSize(artSize, artSize)
    close:SetHitRectInsets(margin, margin, margin, margin)
    close:SetPoint("CENTER", tab, "RIGHT", closeX, family == "WIM Max" and -pixel or y)
    controls.draft:SetPoint("LEFT", tab, "LEFT", inset, y)
    controls.draft:SetShown(draft)
    -- Reserve room for enabled controls in both hover states to keep the name still.
    local left = math.max(padding[1] or 0, draft and inset + 15 or 0)
    local right = math.max(padding[2] or 0, showClose and inset + closeSize + 2 or 0)
    local centered = math.max(left, right)
    if nameWidth + centered * 2 <= tabWidth then left, right = centered, centered end
    tab.text:SetPoint("TOPLEFT", tab, "TOPLEFT", left, -(padding[3] or 0))
    tab.text:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -right, padding[4] or 0)
    if unread and controls.pulseOwner ~= win then
        controls.baseColor = {tab.text:GetTextColor()}
        controls.nativeHighlight = tab:GetHighlightTexture()
        if controls.nativeHighlight then
            controls.highlightAlpha = controls.nativeHighlight:GetAlpha()
            setNativeHover(controls, focus == tab or focus == close)
        end
        controls.pulseOwner, controls.pulseStart = win, GetTime()
        pulseTab(controls)
        for _, fill in ipairs(controls.fills) do fill:Show() end
        controls:SetScript("OnUpdate", pulseTab)
    end
end

local function updateSelectedEdge(tab, selected, pixel, color)
    local line = tab.wimMaxSelectedLine
    local left, right, middle = tab.sleft, tab.sright, tab.smiddle
    if not selected then
        if not line or not line:IsShown() then return end
        line:Hide()
        left:SetWidth(tab.left:GetWidth())
        right:SetWidth(tab.right:GetWidth())
        left:SetTexCoord(tab.left:GetTexCoord())
        right:SetTexCoord(tab.right:GetTexCoord())
        middle:ClearAllPoints()
        middle:SetPoint("TOPLEFT", tab.left, "TOPRIGHT")
        middle:SetPoint("BOTTOMRIGHT", tab.right, "BOTTOMLEFT")
        return
    end

    if not line then
        line = tab:CreateTexture(nil, "BORDER", nil, 2)
        -- The inner rule starts at row 5 of the 32-texel art in a 24-unit tab.
        line:SetPoint("TOPLEFT", tab, "TOPLEFT", leftInset, -innerTop)
        line:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -rightInset, -innerTop)
        line:Hide()
        tab.wimMaxSelectedLine = line
    end
    if not line:IsShown() then
        left:SetWidth(leftInset)
        right:SetWidth(rightInset)
        left:SetTexCoord(0, faceLeft / 128, 0, 1)
        right:SetTexCoord(faceRight / 128, 1, 0, 1)
        middle:ClearAllPoints()
        middle:SetPoint("TOPLEFT", tab, "TOPLEFT", leftInset, 0)
        middle:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -rightInset, 0)
    end
    if color then
        line:SetColorTexture(color[1]*0.60, color[2]*0.60, color[3]*0.60, 1)
    else
        line:SetColorTexture(106/255, 96/255, 72/255, 1)
    end
    line:SetHeight(pixel)
    line:Show()
end

local function paintTabBorder(tab, selected, color)
    local edges = tab.wimMaxBorderPieces
    if not color then
        if edges then
            for _, edge in ipairs(edges) do edge:Hide() end
        end
        return
    end
    if not edges then
        edges = {}
        tab.wimMaxBorderPieces = edges
        for i = 1, 3 do
            local edge = tab:CreateTexture(nil, "BORDER", nil, 1)
            edge:SetTexture(path .. "class_tab_border.png")
            edges[i] = edge
        end
    end
    -- The selected caps have different widths and UVs from the idle caps.
    local tiles = selected and {tab.sleft, tab.smiddle, tab.sright} or {tab.left, tab.middle, tab.right}
    local shade = selected and 1 or 0.80
    for i, tile in ipairs(tiles) do
        local edge = edges[i]
        edge:ClearAllPoints()
        edge:SetAllPoints(tile)
        edge:SetTexCoord(tile:GetTexCoord())
        edge:SetVertexColor(color[1]*shade, color[2]*shade, color[3]*shade)
        edge:Show()
    end
end

local function updateTabEdge(tab, maxSkin, selected, color)
    local bevel = tab.wimMaxBevel
    local pixel = maxSkin and (PixelUtil and PixelUtil.GetPixelToUIUnitFactor() / tab:GetEffectiveScale() or 1)
    updateSelectedEdge(tab, selected, pixel, color)
    paintTabBorder(tab, selected, color)
    if not maxSkin then
        if bevel then bevel:Hide() end
        return
    end

    -- Keep the bevel above the border artwork at fractional UI scales.
    if not bevel then
        bevel = tab:CreateTexture(nil, "BORDER", nil, 2)
        bevel:SetPoint("BOTTOMLEFT", tab, "TOPLEFT", leftInset, -innerTop)
        bevel:SetPoint("BOTTOMRIGHT", tab, "TOPRIGHT", -rightInset, -innerTop)
        tab.wimMaxBevel = bevel
    end
    if color then
        local shade = selected and 0.72 or 0.48
        bevel:SetColorTexture(color[1]*shade, color[2]*shade, color[3]*shade, 1)
    elseif selected then
        bevel:SetColorTexture(124/255, 102/255, 66/255, 1)
    else
        bevel:SetColorTexture(72/255, 65/255, 53/255, 1)
    end
    bevel:SetHeight(math.min(pixel, innerTop - 1.5))
    bevel:Show()

    -- WIM resets highlight anchors when applying a skin.
    local highlight = tab:GetHighlightTexture()
    if highlight then
        local edge = selected and tab.wimMaxSelectedLine or bevel
        highlight:ClearAllPoints()
        highlight:SetPoint("TOPLEFT", edge, "BOTTOMLEFT")
        highlight:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -rightInset, 1.5)
    end
end

local zeroPadding = {0, 0, 0, 0}
local function refresh(strip, force)
    local family = addon.SkinFamily()
    local skin = WIM.GetSelectedSkin()
    local style = skin and skin.tab_strip and skin.tab_strip.text
    local close = family and skin.message_window.widgets.close
    local padding = family and ((style and style.padding) or zeroPadding)
    local focus
    local maxSkin = family == "WIM Max"
    if GetMouseFoci then focus = GetMouseFoci()[1] else focus = GetMouseFocus() end
    for _, tab in ipairs(strip.tabs) do
        if tab:IsShown() then
            local color = maxSkin and tab.childObj and tab.childObj.wimMaxBorderAccent or nil
            if force or color ~= tab.wimMaxBorderAccent then
                tab.wimMaxBorderAccent = color
                local selected = maxSkin and tab.childObj == strip.selected.obj
                updateTabEdge(tab, maxSkin, selected, color)
            end
            updateTab(tab, padding, close and close.state_close, family, focus, force)
        end
    end
end

-- WIM attaches the drop target first and sorts the members inside Attach.
-- Excluding the incoming window keeps it from overriding the receiving group.
local function syncJoinedTab(strip, incoming)
    local receiver, whisperReceiver
    for _, member in ipairs(strip.attached) do
        if member ~= incoming then
            if not receiver or member == strip.selected.obj then receiver = member end
            if member.type == "whisper" and (not whisperReceiver or member == strip.selected.obj) then
                whisperReceiver = member
            end
        end
    end
    addon.SyncTabLock(strip, receiver or strip.attached[1])
    if whisperReceiver and (not incoming or incoming.type == "whisper") and addon.SkinFamily() then
        addon.ShareWhisperPin(whisperReceiver)
    end
end

-- WIM numbers its pooled strips consecutively and reassigns childObj on every UpdateTabs.
local nextStrip = 1
local function attachStrips()
    while _G["WIM_TabStrip" .. nextStrip] do
        local strip = _G["WIM_TabStrip" .. nextStrip]
        nextStrip = nextStrip + 1
        hooksecurefunc(strip, "Attach", syncJoinedTab)
        hooksecurefunc(strip, "Detach", function(self)
            addon.SyncTabLock(self, self.attached[1])
        end)
        hooksecurefunc(strip, "UpdateTabs", function(self) refresh(self, true) end)
        local elapsed = 0
        strip:HookScript("OnUpdate", function(self, dt)
            elapsed = elapsed + dt
            if elapsed >= 0.1 then
                elapsed = 0
                refresh(self, false)
            end
        end)
        syncJoinedTab(strip)
        refresh(strip, true)
    end
end
hooksecurefunc(WIM, "GetAvailableTabGroup", attachStrips)
attachStrips()
