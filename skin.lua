-- The companion integrates through WIM skin registration and window lifecycle hooks.
-- RegisterSkin inherits unspecified tables from the bundled WIM Classic skin.

local _, addon = ...
if not addon.hasWIM then return end
local WIM = WIM
if not WIM or type(WIM.RegisterSkin) ~= "function" then return end

-- Use the family for behavior and the selected skin itself for its artwork.
local skinFamilies = {}
for _, choice in ipairs(addon.SkinChoices) do
    skinFamilies[choice.name] = choice.family
end
function addon.SkinFamily()
    local selected = WIM.GetSelectedSkin()
    return selected and skinFamilies[selected.title]
end

local path = "Interface\\AddOns\\WIM_Max\\Textures\\"

-- Forbidden frames, such as the trade window's money boxes, raise on any call
-- from addon code. None of them is inside a WIM window.
local function parentOf(frame)
    local ok, parent = pcall(frame.GetParent, frame)
    if ok then return parent end
end

-- Bounds of the single-line text box in the 256-texel skin artwork.
local cornerWidth, cornerHeight = 18, 38
local boxArt = {
    size = 256, left = 42, right = 214, top = 200, bottom = 239,
    scaleX = cornerWidth / 64, scaleY = cornerHeight / 64,
}
addon.maxTextboxArt = boxArt
local resizeArea = 13
local contentInset = boxArt.left * boxArt.scaleX
local closeOffset = 23 * 2 / 32 - contentInset
local arrowOffset = 18 * 6 / 64 - contentInset
addon.maxPortraitTopOffset = 2
WIM.RegisterSkin({
    title = "WIM Max",
    version = C_AddOns.GetAddOnMetadata("WIM_Max", "Version"),
    schema_version = 1,
    author = "Nicola Farina (Angor)",
    message_window = {
        texture = path .. "aragorn_r8.png",
        min_width = 256,
        min_height = 190,
        backdrop = {
            top_left     = { width = 18, height = 51 },
            top_right    = { width = 18, height = 51 },
            bottom_left  = { width = cornerWidth, height = cornerHeight },
            bottom_right = { width = cornerWidth, height = cornerHeight },
        },
        widgets = {
            -- Small class portrait in the header, rather than the
            -- large, projecting circular crest of WIM Classic.
            class_icon = {
                width = 48, height = 48,
                is_round = false,
                points = { {"TOPLEFT", "window", "TOPLEFT", 1, addon.maxPortraitTopOffset} },
            },
            -- The 28-unit highlight fits inside the 36-unit roster ring.
            chat_info = {
                HighlightTexture = path .. "roster_hover.png",
                HighlightAlphaMode = "ADD",
                points = {
                    {"TOPLEFT", "class_icon", 10, -10},
                    {"BOTTOMRIGHT", "class_icon", -10, 10},
                },
            },
            client_icon = {
                width = 48, height = 48,
                is_round = false,
                points = { {"TOPLEFT", "window", "TOPLEFT", 1, 2} },
            },
            from = {
                points = { {"TOPLEFT", "window", "TOPLEFT", 51, -8} },
                font = "GameFontNormal",
                font_height = 13,
                font_color = "f5d9a2",
                use_class_color = true,
            },
            char_info = {
                points = { {"TOPLEFT", "window", "TOPLEFT", 51, -25} },
                font = "GameFontHighlightSmall",
                font_height = 10,
                font_color = "c1c6cd",
            },
            close = {
                state_close = {
                    NormalTexture = path .. "close.png",
                    PushedTexture = path .. "close_hover.png",
                    HighlightTexture = path .. "close_hover.png",
                    HighlightAlphaMode = "ADD",
                },
                state_hide = {
                    NormalTexture = path .. "minimize.png",
                    PushedTexture = path .. "minimize_hover.png",
                    HighlightTexture = path .. "minimize_hover.png",
                    HighlightAlphaMode = "ADD",
                },
                width = 23, height = 23,
                points = { {"TOPRIGHT", "window", "TOPRIGHT", closeOffset, -10} },
            },
            chat_display = {
                points = {
                    {"TOPLEFT", "window", "TOPLEFT", 18, -52},
                    {"BOTTOMRIGHT", "window", "BOTTOMRIGHT", -40, 39},
                },
                font = "ChatFontNormal",
            },
            msg_box = {
                points = {
                    {"TOPLEFT", "window", "BOTTOMLEFT", 20, 30},
                    {"BOTTOMRIGHT", "window", "BOTTOMRIGHT", -20, 12},
                },
                font = "ChatFontNormal",
                font_height = 13,
            },
            scroll_up = {
                NormalTexture = path .. "angor7_up_Normal.png",
                PushedTexture = path .. "angor7_up_Pushed.png",
                DisabledTexture = path .. "angor7_up_Disabled.png",
                HighlightTexture = path .. "angor7_up_Highlight.png",
                width = 18, height = 18,
                points = { {"TOPRIGHT", "window", "TOPRIGHT", arrowOffset, -47} },
            },
            scroll_down = {
                NormalTexture = path .. "angor7_down_Normal.png",
                PushedTexture = path .. "angor7_down_Pushed.png",
                DisabledTexture = path .. "angor7_down_Disabled.png",
                HighlightTexture = path .. "angor7_down_Highlight.png",
                width = 18, height = 18,
                points = { {"BOTTOMRIGHT", "window", "BOTTOMRIGHT", arrowOffset, 38} },
            },
            resize = {
                NormalTexture = path .. "resize_blank.tga",
                width = resizeArea, height = resizeArea,
                points = { {"BOTTOMRIGHT", "window", "BOTTOMRIGHT", 0, 0} },
            },
            history = {
                NormalTexture = path .. "header_history.png",
                PushedTexture = path .. "header_history.png",
                HighlightTexture = path .. "header_hover.png",
                HighlightAlphaMode = "ADD",
            },
            shortcuts = {
                buttons = {
                    NormalTexture = path .. "header_clear.png",
                    PushedTexture = path .. "header_pressed.png",
                    HighlightTexture = path .. "header_hover.png",
                    HighlightAlphaMode = "ADD",
                    icons = {
                        location = path .. "header_location.png",
                        invite = path .. "header_invite.png",
                        friend = path .. "header_friend.png",
                        guild = path .. "header_guild.png",
                        ignore = path .. "header_ignore.png",
                        rpprofile = path .. "header_rpprofile.png",
                    },
                },
                stack = "LEFT",
                spacing = 3,
                points = {
                    {"TOPLEFT", "window", "TOPRIGHT", -120, -12},
                    {"BOTTOMRIGHT", "window", "TOPRIGHT", -76, -32},
                },
            },
        },
    },
    tab_strip = {
        scrollMargin = 2,
        textures = {
            prev = {
                width = 16, height = 16,
                NormalTexture = path .. "tab_prev_normal.tga",
                PushedTexture = path .. "tab_prev_down.tga",
                DisabledTexture = path .. "tab_prev_disabled.tga",
                HighlightTexture = path .. "tab_prev_hover.tga",
                HighlightAlphaMode = "ADD",
            },
            next = {
                width = 16, height = 16,
                NormalTexture = path .. "tab_next_normal.tga",
                PushedTexture = path .. "tab_next_down.tga",
                DisabledTexture = path .. "tab_next_disabled.tga",
                HighlightTexture = path .. "tab_next_hover.tga",
                HighlightAlphaMode = "ADD",
            },
            tab = {
                NormalTexture = path .. "tab_idle.png",
                PushedTexture = path .. "tab_active.png",
                HighlightTexture = path .. "tab_flash.png",
                HighlightAlphaMode = "ADD",
            },
        },
        height = 24,
        gap = 2,
        points = {
            {"BOTTOMLEFT", "window", "TOPLEFT", 18, -2},
            {"BOTTOMRIGHT", "window", "TOPRIGHT", -18, -2},
        },
        text = {
            font = "ChatFontNormal",
            font_height = 11,
            padding = {6, 6, 1, 0},
        },
    },
})

-- WIM selects the incoming window before hiding the outgoing tab.
function addon.IsBackgroundTab(window)
    local strip = window.tabStrip
    return strip and strip.selected.obj and strip.selected.obj ~= window
end

local alerts = setmetatable({}, {__mode = "k"})
function addon.RefreshWindowAlerts()
    for _, refresh in pairs(alerts) do refresh() end
end

local function spanAlertEdge(tex, first, firstPoint, last, lastPoint)
    tex:SetPoint("TOPLEFT", first, firstPoint)
    tex:SetPoint("BOTTOMRIGHT", last, lastPoint)
end

-- The Modern sheets have an 80-unit reference window and a 24-unit outer margin.
-- Map each piece to the window itself. The portrait variant only changes its art.
local modernAlertOrigin = {
    TOPLEFT = {24, 24}, TOPRIGHT = {104, 24},
    BOTTOMLEFT = {24, 104}, BOTTOMRIGHT = {104, 104},
}
local function layoutModernAlert(edges, window, compact)
    local file = path .. (compact and "modern_compact_alert.png" or "modern_alert.png")
    local function section(key, firstPoint, lastPoint, u1, v1, u2, v2)
        local tex = edges[key]
        local first, last = modernAlertOrigin[firstPoint], modernAlertOrigin[lastPoint]
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", window, firstPoint, u1 - first[1], first[2] - v1)
        tex:SetPoint("BOTTOMRIGHT", window, lastPoint, u2 - last[1], last[2] - v2)
        tex:SetTexture(file, "CLAMP", "CLAMP", "LINEAR")
        tex:SetTexCoord(u1 / 128, u2 / 128, v1 / 128, v2 / 128)
        tex:SetVertexColor(1, 1, 1, 1)
    end
    section("tl", "TOPLEFT", "TOPLEFT", 0, 0, 84, 84)
    section("tr", "TOPRIGHT", "TOPRIGHT", 88, 0, 128, 84)
    section("bl", "BOTTOMLEFT", "BOTTOMLEFT", 0, 86, 40, 128)
    section("br", "BOTTOMRIGHT", "BOTTOMRIGHT", 88, 86, 128, 128)
    -- Only the straight strips stretch. Their inner edge is six units inside the frame.
    section("t", "TOPLEFT", "TOPRIGHT", 84, 0, 88, 30)
    section("b", "BOTTOMLEFT", "BOTTOMRIGHT", 40, 98, 88, 128)
    section("l", "TOPLEFT", "BOTTOMLEFT", 0, 84, 30, 86)
    section("r", "TOPRIGHT", "BOTTOMRIGHT", 98, 84, 128, 86)
end

local function layoutClassicAlert(edges, backdrop)
    -- Coordinates are in UI units on a 2x atlas, with 16 units for the outer glow.
    local pad, size = 16, 256
    local top, bottomWidth, bottomHeight = pad + 64, pad + 64, pad + 16
    local file = path .. "classic_alert.png"
    local function region(key, x, y, w, h)
        local tex = edges[key]
        tex:ClearAllPoints()
        tex:SetTexture(file, "CLAMP", "CLAMP", "LINEAR")
        tex:SetVertexColor(1, 1, 1, 1)
        tex:SetTexCoord(x / size, (x + w) / size, y / size, (y + h) / size)
        return tex
    end
    local function cap(key, anchor, dx, dy, x, y, w, h)
        local tex = region(key, x, y, w, h)
        tex:SetPoint(anchor, backdrop[key], anchor, dx, dy)
        -- The status row extends the bottom tiles, but not their outer corners.
        tex:SetSize(w, h)
    end
    cap("tl", "TOPLEFT", -pad, pad, 0, 0, top, top)
    cap("tr", "TOPRIGHT", pad, pad, size-top, 0, top, top)
    cap("bl", "BOTTOMLEFT", -pad, -pad, 0, size-bottomHeight, bottomWidth, bottomHeight)
    cap("br", "BOTTOMRIGHT", pad, -pad, size-bottomWidth, size-bottomHeight, bottomWidth, bottomHeight)
    -- Stretch a half-unit (one texel) of each straight rail between its corners.
    spanAlertEdge(region("t", 128, 0, 0.5, top), edges.tl, "TOPRIGHT", edges.tr, "BOTTOMLEFT")
    spanAlertEdge(region("b", 128, size-bottomHeight, 0.5, bottomHeight), edges.bl, "TOPRIGHT", edges.br, "BOTTOMLEFT")
    spanAlertEdge(region("l", 0, 190, bottomWidth, 0.5), edges.tl, "BOTTOMLEFT", edges.bl, "TOPRIGHT")
    spanAlertEdge(region("r", size-top, 190, top, 0.5), edges.tr, "BOTTOMLEFT", edges.br, "TOPRIGHT")
end

local function attachWindowAlert(window)
    if not addon.SkinFamily() then
        if window.wimMaxClearUnreadRim then window.wimMaxClearUnreadRim() end
        return
    end
    if window.type ~= "whisper" then return end
    if window.wimMaxStyleAlert then window.wimMaxStyleAlert() return end
    local widgets = window.widgets
    local chat = widgets.chat_display
    local rim = CreateFrame("Frame", nil, window)
    window.wimMaxUnreadRim = rim
    rim:SetAllPoints(window)
    rim:EnableMouse(false)
    local edges, halo = {}, {}
    for _, key in ipairs({"tl", "tr", "bl", "br", "t", "b", "l", "r"}) do
        edges[key] = rim:CreateTexture(nil, "ARTWORK")
    end
    -- Each quadrant includes 14 units outside and 4 inside the frame.
    -- Sides sample the same quadrant on its tangent to avoid corner seams.
    local function piece(u1, u2, v1, v2)
        local tex = rim:CreateTexture(nil, "BACKGROUND")
        halo[#halo + 1] = tex
        tex:SetTexture(path .. "unread_halo.png")
        tex:SetTexCoord(u1, u2, v1, v2)
        return tex
    end
    local lo, hi = 0.5 / 64, 1 - 0.5 / 64
    local function corner(anchor, x, y, u1, u2, v1, v2)
        local tex = piece(u1, u2, v1, v2)
        tex:SetSize(18, 18)
        tex:SetPoint(anchor, rim, anchor, x, y)
        return tex
    end
    local tl = corner("TOPLEFT", -14, 14, lo, hi, lo, hi)
    local tr = corner("TOPRIGHT", 14, 14, hi, lo, lo, hi)
    local bl = corner("BOTTOMLEFT", -14, -14, lo, hi, hi, lo)
    local br = corner("BOTTOMRIGHT", 14, -14, hi, lo, hi, lo)
    spanAlertEdge(piece(hi - 0.5 / 64, hi, lo, hi), tl, "TOPRIGHT", tr, "BOTTOMLEFT")
    spanAlertEdge(piece(hi - 0.5 / 64, hi, hi, lo), bl, "TOPRIGHT", br, "BOTTOMLEFT")
    spanAlertEdge(piece(lo, hi, hi - 0.5 / 64, hi), tl, "BOTTOMLEFT", bl, "TOPRIGHT")
    spanAlertEdge(piece(hi, lo, hi - 0.5 / 64, hi), tr, "BOTTOMLEFT", br, "TOPRIGHT")
    rim:Hide()
    local rimPulse = rim:CreateAnimationGroup()
    rimPulse:SetLooping("BOUNCE")
    local rimFade = rimPulse:CreateAnimation("Alpha")
    rimFade:SetFromAlpha(0.28)
    rimFade:SetToAlpha(0.90)
    rimFade:SetDuration(0.8)
    rimFade:SetSmoothing("IN_OUT")
    local function hideRim()
        rimPulse:Stop()
        rim:Hide()
    end
    local function clearRim()
        window.wimMaxUnreadForClose = nil
        hideRim()
    end
    window.wimMaxClearUnreadRim = clearRim
    -- GetTime is constant within a frame. WIM can show and autofocus
    -- a popup before or after delivering its first message to the window.
    local shownAt = window:IsVisible() and GetTime() or nil
    window:HookScript("OnShow", function() shownAt = GetTime() end)
    local arrivedAboveBottom = false
    local alertOption
    local function shouldFlash()
        if not window:IsVisible() or shownAt == GetTime() then return "flashOpened" end
        return not widgets.msg_box:HasFocus() and not window:IsMouseOver() and "flashIdle"
    end
    rim:SetScript("OnShow", function()
        if window.wimMaxDemo then rim:SetAlpha(0.90) return end
        rim:SetAlpha(1)
        if not rimPulse:IsPlaying() then rimPulse:Play() end
    end)
    local function markRead()
        if window.wimMaxUnreadForClose and chat:AtBottom() then clearRim() end
    end
    for _, target in ipairs({window, chat, widgets.msg_box}) do
        target:HookScript("OnMouseDown", markRead)
    end
    widgets.msg_box:HookScript("OnChar", markRead)
    widgets.msg_box:HookScript("OnEditFocusGained", function()
        -- WIM may focus the input itself while opening a whisper.
        if window:IsVisible() and shownAt ~= GetTime() and window:IsMouseOver() then markRead() end
    end)
    -- Recycled WIM windows must not inherit the previous contact's alert.
    window:HookScript("OnHide", function()
        if not addon.IsBackgroundTab(window) then clearRim() end
    end)
    local function onWheel()
        if not window.wimMaxUnreadForClose then return end
        if not arrivedAboveBottom or chat:AtBottom() then clearRim() end
    end
    window:HookScript("OnMouseWheel", onWheel)
    chat:HookScript("OnMouseWheel", onWheel)
    for _, widget in pairs(widgets) do
        if widget ~= chat and widget ~= window and type(widget) == "table"
            and widget.GetScript and widget:HasScript("OnMouseWheel")
            and widget:GetScript("OnMouseWheel") then
            widget:HookScript("OnMouseWheel", onWheel)
        end
    end
    hooksecurefunc(window, "AddEventMessage", function(_, _, _, _, event)
        if event ~= "CHAT_MSG_WHISPER" and event ~= "CHAT_MSG_BN_WHISPER" then return end
        if not addon.SkinFamily() then return end
        arrivedAboveBottom = not chat:AtBottom()
        local reason = shouldFlash()
        if reason then window.wimMaxUnreadForClose = true end
        if reason and addon.Option(reason) then
            alertOption = reason
            -- Keep the alert active until the user reaches the message.
            rim:Show()
        end
    end)

    window.wimMaxMarkRead = markRead
    local function style()
        local family = addon.SkinFamily()
        local custom = family == "WIM Max"
        local chrome = family == "WIM Modern" and window.wimChrome
        local metal = chrome and chrome:IsShown() and chrome.TopLeftCorner and chrome.TopRightCorner
            and chrome.BottomLeftCorner and chrome.BottomRightCorner and chrome.TopLeftCorner:IsShown()
        local native = family == "WIM Classic" or metal == true
        for _, tex in ipairs(halo) do tex:SetShown(not native) end
        if metal then
            layoutModernAlert(edges, window, WIM.GetSelectedSkin().title == "WIM Modern - Compact")
        elseif family == "WIM Classic" then
            layoutClassicAlert(edges, widgets.Backdrop)
        elseif custom then
            for key, edge in pairs(edges) do
                local tile = widgets.Backdrop[key]
                edge:SetTexture(path .. "unread_rim.png")
                edge:SetVertexColor(1, 0.76, 0.30, 0.8)
                edge:ClearAllPoints()
                edge:SetAllPoints(tile)
                edge:SetTexCoord(tile:GetTexCoord())
            end
        end
        for _, edge in pairs(edges) do edge:SetShown(custom or native) end
    end
    window.wimMaxStyleAlert = style
    alerts[window] = function()
        if alertOption and not addon.Option(alertOption) then hideRim() end
    end
    rim:RegisterEvent("GLOBAL_MOUSE_DOWN")
    rim:SetScript("OnEvent", function()
        if not window.wimMaxUnreadForClose or not window:IsVisible() then return end
        local target = WIM.utils.compat.GetMouseTopFocus()
        while target and target ~= window do
            if target == widgets.close and (addon.Option("confirmCloseUnread") or addon.Option("confirmCloseDraft")) then return end
            if target == widgets.close or target == widgets.history or target == widgets.shortcuts then
                clearRim()
                return
            end
            target = parentOf(target)
        end
    end)
    style()
end
hooksecurefunc(WIM, "ApplySkinToWindow", attachWindowAlert)

-- Share the live scroll offset with WIM's wheel and step buttons.
-- Classic paints the chat and edit borders into one three-piece bottom edge.
-- Insert the status row between those borders while preserving both caps.
local function layoutClassicArtwork(window, classic)
    local pieces = window.wimMaxClassicPieces or {}
    window.wimMaxClassicPieces = pieces
    for _, tex in ipairs(pieces) do tex:Hide() end
    if not classic then return end
    local backdrop = window.widgets.Backdrop
    local skin = WIM.GetSelectedSkin().message_window
    local index = 0
    for _, key in ipairs({"bl", "br", "b"}) do
        local source = backdrop[key]
        local left, right = 0, 0.25
        if key == "br" then left, right = 0.75, 1
        elseif key == "b" then left, right = 0.25, 0.75 end
        if key ~= "b" then source:SetHeight(86) end
        source:SetTexture(nil)
        local layer, level = source:GetDrawLayer()
        local function slice(offset, height, top, bottom)
            index = index + 1
            local tex = pieces[index] or source:GetParent():CreateTexture(nil, layer, nil, level)
            pieces[index] = tex
            tex:ClearAllPoints()
            tex:SetTexture(skin.texture)
            tex:SetTexCoord(left, right, top, bottom)
            tex:SetPoint("BOTTOMLEFT", source, "BOTTOMLEFT", 0, offset)
            tex:SetPoint("BOTTOMRIGHT", source, "BOTTOMRIGHT", 0, offset)
            tex:SetHeight(height)
            tex:Show()
        end
        local seam = 1 - 29 / 256
        slice(0, 29, seam, 1)
        -- The Classic outer bevel starts at texel 8, beyond its transparent
        -- gutter. Extend the complete separator scanline, including its alpha.
        local separatorY = 226.5 / 256
        slice(29, 22, separatorY, separatorY)
        slice(51, 35, 0.75, seam)
    end
end

-- Count WIM's outgoing chunks without touching its send queue. Link placeholders
-- retain their byte length and protect spaces inside the displayed link name.
local function countWhispers(text, limit)
    text = text:gsub("|r|c", "|r |c"):gsub("|t|T", "|t |T"):gsub("|h|H", "|h |H")
    text = text:gsub("|H[^|]+|h.-|h|r", function(link) return string.rep("x", #link) end)
    local count, used, hasText = 0, 0, false
    local function append(length)
        if used + length > limit then
            if hasText then count = count + 1 end
            used, hasText = 0, false
        end
        used = used + length + 1
        hasText = hasText or length > 0
    end
    for word in (text .. " "):gmatch("(%S*)%s") do
        local length = #word
        while length > limit do
            append(limit)
            length = length - limit
        end
        append(length)
    end
    return count + (hasText and 1 or 0)
end

local function attachScrollThumb(window)
    local bar = window.wimMaxScrollSlider
    if not addon.SkinFamily() then
        if bar then
            bar:Hide()
            bar.range = nil
            window.wimMaxStatusStrip:Hide()
            window.wimMaxRefreshAlert()
            layoutClassicArtwork(window, false)
            local chrome = window.wimChrome
            local counter = chrome and chrome.input and chrome.input.counter
            if counter and counter.wimMaxAlpha ~= nil then
                counter:SetAlpha(counter.wimMaxAlpha)
                counter.wimMaxAlpha = nil
            end
        end
        return
    end
    if window.type ~= "whisper" then return end

    local widgets = window.widgets
    local chat = widgets.chat_display
    if not (chat and chat.GetMaxScrollRange and chat.GetScrollOffset and chat.SetScrollOffset
        and widgets.scroll_up and widgets.scroll_down) then return end

    if not bar then
        bar = CreateFrame("Slider", nil, window)
        bar.parentWindow = window
        window.wimMaxScrollSlider = bar
        bar:SetOrientation("VERTICAL")
        bar:SetWidth(12)
        bar:SetFrameLevel(window:GetFrameLevel() + 3)
        bar:SetPoint("TOP", widgets.scroll_up, "BOTTOM", 0, -1)
        bar:SetPoint("BOTTOM", widgets.scroll_down, "TOP", 0, 1)
        local track = bar:CreateTexture(nil, "BACKGROUND")
        bar.wimMaxTrack = track
        local lowerTrack = bar:CreateTexture(nil, "BACKGROUND")
        bar.wimMaxLowerTrack = lowerTrack
        lowerTrack:SetColorTexture(0.48, 0.40, 0.28, 0.95)
        lowerTrack:SetWidth(1.5)
        lowerTrack:SetPoint("BOTTOM", bar, "BOTTOM")
        lowerTrack:Hide()
        track:SetColorTexture(0.48, 0.40, 0.28, 0.95)
        track:SetWidth(1.5)
        track:SetPoint("TOP", bar, "TOP", 0, 0)
        track:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
        bar:SetMinMaxValues(0, 1)
        bar:SetValueStep(1)
        bar:SetThumbTexture(path .. "angor7_thumb.png")
        bar:GetThumbTexture():SetSize(11, 25)
        bar:SetScript("OnValueChanged", function(self, value)
            if self.syncing or not self.range or self.range == 0 then return end
            local offset = self.range - math.floor(value + 0.5)
            if offset ~= chat:GetScrollOffset() then chat:SetScrollOffset(offset) end
        end)
        -- WIM recalculates each arrow independently after wheel input.
        for _, arrow in ipairs({widgets.scroll_up, widgets.scroll_down}) do
            hooksecurefunc(arrow, "Enable", function(button)
                if addon.SkinFamily() and bar:IsShown() and bar.range == 0 then button:Disable() end
            end)
        end
        local jump = CreateFrame("Button", nil, window)
        jump.parentWindow = window
        window.wimMaxJump = jump
        jump:SetFrameLevel(bar:GetFrameLevel() + 1)
        jump:SetSize(widgets.scroll_down:GetWidth(), widgets.scroll_down:GetHeight())
        jump:SetPoint("RIGHT", widgets.scroll_down, "LEFT", -2, 0)
        jump:Hide()
        local light = CreateFrame("Frame", nil, jump)
        light:SetAllPoints()
        light:EnableMouse(false)
        jump.wimMaxGlyphLight = light
        light.arrow = light:CreateTexture(nil, "ARTWORK")
        light.arrow:SetBlendMode("ADD")
        light.line = light:CreateTexture(nil, "ARTWORK")
        light.line:SetColorTexture(1, 0.88, 0.62, 0.65)
        jump.endLine = jump:CreateTexture(nil, "OVERLAY")
        jump.endLineHover = jump:CreateTexture(nil, "HIGHLIGHT")
        jump.endLineHover:SetAllPoints(jump.endLine)
        light.line:SetAllPoints(jump.endLine)
        jump:HookScript("OnEnter", function() if not jump.modernEndLine then jump.endLine:SetAlpha(1) end end)
        jump:HookScript("OnLeave", function() if not jump.modernEndLine then jump.endLine:SetAlpha(0.8) end end)
        light:Hide()
        local pulse = light:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        light.fade = fade
        fade:SetFromAlpha(0.35)
        fade:SetToAlpha(1)
        fade:SetDuration(0.6)
        fade:SetSmoothing("IN_OUT")

        local markRead = window.wimMaxMarkRead or function() end
        local badge = CreateFrame("Button", nil, window)
        badge.parentWindow = window
        badge:SetFrameLevel(jump:GetFrameLevel())
        badge:SetSize(16, 16)
        badge:SetPoint("RIGHT", jump, "LEFT", -4, 0)
        badge:SetNormalTexture(path .. "unread_badge.png")
        local countText = badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        countText:SetPoint("CENTER")
        countText:SetTextColor(0.18, 0.12, 0.07)
        countText:SetShadowOffset(0, 0)
        badge:Hide()
        -- Reserve the strip once per skin layout, independent of scroll state.
        local strip = CreateFrame("Frame", nil, window)
        window.wimMaxStatusStrip = strip
        strip:SetHeight(22)
        strip:SetFrameLevel(jump:GetFrameLevel())
        strip:EnableMouse(false)
        local meter = CreateFrame("Frame", nil, strip)
    strip.meter, strip.badge = meter, badge
        meter.parentWindow = window
        meter:SetPoint("LEFT", 1, 0)
        meter:SetHeight(18)
        meter:EnableMouse(true)
        local icon = meter:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT")
        icon:SetTexture(path .. "message_length.png")
        local progress = meter:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        progress:SetPoint("LEFT", icon, "RIGHT", 3, 0)
        local parts = meter:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        parts:SetPoint("LEFT", progress, "RIGHT", 4, 0)
        local red, green, blue = 214/255, 191/255, 153/255
        parts:SetTextColor(red, green, blue)
        icon:SetVertexColor(red, green, blue)
        local box = widgets.msg_box
        local bytes, limit
        local function showTip(owner)
            GameTooltip:SetOwner(owner, "ANCHOR_TOP")
            GameTooltip:SetText(string.format("Whisper length: %d of %d bytes used", bytes, limit))
            GameTooltip:Show()
        end
        local function hideTip(owner)
            if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        end
        meter:SetScript("OnEnter", showTip)
        meter:SetScript("OnLeave", hideTip)
        meter:SetScript("OnHide", hideTip)
        local function updateProgress()
            local text = addon.EmoticonMessageText(box:GetText() or "")
            bytes = #text
            limit = window.isBN and 800 or 255
            meter:SetShown(bytes > 0)
            if bytes == 0 then return end
            local percent = math.floor(bytes * 100 / limit)
            progress:SetFormattedText("%d%%", math.max(1, percent))
            local count = text:sub(1, 1) ~= "/" and countWhispers(text, limit) or 0
            local width = icon:GetWidth() + 3 + progress:GetStringWidth()
            parts:SetShown(count > 1)
            if count > 1 then
                parts:SetFormattedText("(%d whispers)", count)
                width = width + 4 + parts:GetStringWidth()
            end
            meter:SetWidth(math.ceil(width) + 1)
            if percent >= 100 then
                progress:SetTextColor(1, 0.32, 0.28)
            elseif percent >= 80 then
                progress:SetTextColor(1, 0.64, 0.20)
            else
                progress:SetTextColor(0.45, 0.88, 0.40)
            end
            if GameTooltip:IsOwned(meter) then showTip(meter) end
        end
        box:HookScript("OnTextChanged", updateProgress)
        window:HookScript("OnShow", updateProgress)
        window.wimMaxFooter = function()
            local family = addon.SkinFamily()
            -- In previews leave some air under the last message. Classic
            -- anchors the meter to the log, so compensate to keep it still.
            local historyPad = window.wimMaxDemo and 3 or 0
            meter:ClearAllPoints()
            if family == "WIM Classic" then
                meter:SetPoint("TOPLEFT", chat, "BOTTOMLEFT", 0, -4 - historyPad)
            else
                meter:SetPoint("LEFT", strip, "LEFT", family == "WIM Max" and -1 or 1, 0)
            end
            for i = 1, chat:GetNumPoints() do
                local point, relative, anchor, x, y = chat:GetPoint(i)
                if point == "BOTTOMRIGHT" and relative == window then
                    local chrome = window.wimChrome
                    local inset = chrome and chrome:IsShown() and chrome.scrollBar and 6 or 0
                    local strip = window.wimMaxStatusStrip
                    local input = window.wimMaxInputView or (chrome and chrome:IsShown() and chrome.input) or box
                    local gap = family == "WIM Max" and 3 or 1
                    local skin = WIM.GetSelectedSkin()
                    if family == "WIM Modern" and chrome and chrome:IsShown() then
                        -- WIM anchors the wrapped art to the window; single-line art follows the EditBox.
                        local host = window.wimBoxInScroll and input or box
                        local points = skin.message_window.widgets.msg_box.points
                        local topY, bottomY
                        for _, p in ipairs(points) do
                            if p[1] == "TOPLEFT" then topY = p[5] end
                            if p[1] == "BOTTOMRIGHT" then bottomY = p[5] end
                        end
                        for n = 1, host:GetNumPoints() do
                            local side, parent, relativePoint, dx, dy = host:GetPoint(n)
                            local baseY = bottomY
                            if side == "TOPLEFT" then baseY = topY end
                            if parent == window and baseY and math.abs(dy - (baseY + 3)) > 0.01 then
                                host:SetPoint(side, parent, relativePoint, dx, baseY + 3)
                            end
                        end
                        gap = gap - 3
                    end
                    strip:SetPoint("BOTTOMLEFT", input, "TOPLEFT", 0, gap)
                    strip:SetPoint("BOTTOMRIGHT", input, "TOPRIGHT", 0, gap)
                    local top, base = strip:GetTop(), window:GetBottom()
                    if not top or not base then return end
                    local target = top - base + inset + 2 + historyPad
                    if math.abs(y - target) > 0.05 then
                        window.wimMaxStatusY = target
                        local atBottom = chat:AtBottom()
                        chat:SetPoint(point, relative, anchor, x, window.wimMaxStatusY)
                        if atBottom then chat:ScrollToBottom() end
                    end
                    break
                end
            end
            local input = window.wimChrome and window.wimChrome.input
            if input and input.counter then
                local counter = input.counter
                if counter.wimMaxAlpha == nil then counter.wimMaxAlpha = counter:GetAlpha() end
                counter:SetAlpha(0)
            end
        end
        updateProgress()
        local unread = 0
        window.wimMaxHasScrollUnread = function() return unread > 0 end
        local firstUnread
        local function showBadgeTip()
            if not firstUnread then return end
            GameTooltip:SetOwner(badge, "ANCHOR_TOP")
            GameTooltip:SetText(string.format(unread == 1 and "%d unread message" or "%d unread messages", unread))
            GameTooltip:AddLine("Oldest unread: " .. date("%H:%M", firstUnread), 1, 1, 1)
            GameTooltip:Show()
        end
        badge:SetScript("OnEnter", showBadgeTip)
        badge:SetScript("OnLeave", hideTip)
        badge:SetScript("OnHide", hideTip)
        local function refreshJump()
            if not addon.SkinFamily() or chat:AtBottom() or chat:GetMaxScrollRange() == 0 then
                if unread > 0 then markRead() end
                unread, firstUnread = 0, nil
                badge:Hide()
                light:Hide()
                pulse:Stop()
                jump:Hide()
                return
            end
        if window.wimMaxDemo and window.wimMaxDemo.unread then
            unread, firstUnread = window.wimMaxDemo.unread, window.wimMaxDemo.firstUnread
            countText:SetText(tostring(unread))
            badge:SetWidth(math.max(16, countText:GetStringWidth() + 6))
        end
            jump:SetShown(addon.Option("showJump", window))
            badge:SetShown(unread > 0 and addon.Option("showJump", window) and addon.Option("showCount", window))
            if unread > 0 and addon.Option("showJump", window) and addon.Option("pulseJump", window) then
                light:Show()
                if not window.wimMaxDemo and not pulse:IsPlaying() then pulse:Play() end
            else
                pulse:Stop()
                light:Hide()
            end
        end
        window.wimMaxRefreshAlert = function()
            refreshJump()
        end
        local function jumpToBottom()
            chat:ScrollToBottom()
            markRead()
            refreshJump()
        end
        jump:SetScript("OnClick", jumpToBottom)
        badge:SetScript("OnClick", jumpToBottom)
        jump:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(unread > 0 and "New messages - jump to bottom" or "Jump to bottom")
            GameTooltip:Show()
        end)
        jump:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local function resetUnread()
            unread, firstUnread = 0, nil
            pulse:Stop()
            light:Hide()
            badge:Hide()
            jump:Hide()
        end
        window.wimMaxResetUnread = resetUnread
        window:HookScript("OnHide", function()
            if addon.IsBackgroundTab(window) then
                pulse:Stop()
            else
                resetUnread()
            end
        end)
        window:HookScript("OnShow", refreshJump)
        hooksecurefunc(window, "AddEventMessage", function(_, _, _, _, event)
            if not addon.SkinFamily() then return end
            local visible = window:IsVisible()
            if not visible and not addon.IsBackgroundTab(window) then return end
            if event == "CHAT_MSG_WHISPER_INFORM" or event == "CHAT_MSG_BN_WHISPER_INFORM" then
                if visible then jumpToBottom() end
                return
            end
            if event ~= "CHAT_MSG_WHISPER" and event ~= "CHAT_MSG_BN_WHISPER" then return end
            if not chat:AtBottom() then
                if unread == 0 then firstUnread = time() end
                unread = unread + 1
                if GameTooltip:IsOwned(badge) then showBadgeTip() end
                countText:SetText(tostring(unread))
                badge:SetWidth(math.max(16, countText:GetStringWidth() + 6))
            end
            if visible then refreshJump() end
        end)
        local elapsedSinceSync = 1
        window:HookScript("OnUpdate", function(_, elapsed)
            if not strip:IsShown() then return end
            local self = bar
            elapsedSinceSync = elapsedSinceSync + elapsed
            if elapsedSinceSync < 0.06 then return end
            elapsedSinceSync = 0
            if window.wimMaxAlignJump then window.wimMaxAlignJump() end
            if window.wimChrome and window.wimChrome:IsShown() then window.wimMaxFooter() end
            local chrome = window.wimChrome
            local native = chrome and chrome:IsShown() and chrome.scrollBar and chrome.scrollBar:IsShown()
            if bar.wimMaxClassic then
                refreshJump()
                return
            end
            bar:SetShown(not native)
            if native then
                chrome.scrollBar.parentWindow = window
                bar.range = nil
                refreshJump()
                return
            end
            if addon.SkinFamily() == "WIM Max" then addon.SyncTextboxFocus(window) end
            if window.wimMaxDraftButton then window.wimMaxDraftButton.refresh() end
            local range = math.max(0, chat:GetMaxScrollRange())
            local count = chat:GetNumMessages()
            local empty = count == 0
            if range > 0 and count > 0 and chat.GetMessageInfo then
                empty = true
                for i = count, 1, -1 do
                    local message = chat:GetMessageInfo(i)
                    if message and message:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("%S") then
                        empty = false
                        break
                    end
                end
            end
            if empty or (chat:AtTop() and chat:AtBottom()) then
                range = 0
            end
            self.syncing = true
            if self.range ~= range then
                self.range = range
                self:SetMinMaxValues(0, math.max(1, range))
                if range == 0 then
                    widgets.scroll_up:Disable()
                    widgets.scroll_down:Disable()
                else
                    if chat:AtTop() then widgets.scroll_up:Disable() else widgets.scroll_up:Enable() end
                    if chat:AtBottom() then widgets.scroll_down:Disable() else widgets.scroll_down:Enable() end
                end
                if range > 0 then self:Enable() else self:Disable() end
                self:EnableMouse(range > 0)
                self:SetAlpha(range > 0 and 1 or 0.35)
            end
            if range == 0 and chat:GetScrollOffset() ~= 0 then chat:ScrollToBottom() end
            self:SetValue(range > 0 and range - chat:GetScrollOffset() or 1)
            self.syncing = false
            refreshJump()
        end)
    end
    window.wimMaxStatusStrip:Show()
    layoutClassicArtwork(window, addon.SkinFamily() == "WIM Classic")
    window.wimMaxFooter()
    local jump = window.wimMaxJump
    jump:ClearAllPoints()
    jump:SetSize(18, 18)
    local strip, down = window.wimMaxStatusStrip, widgets.scroll_down
    local skinTitle = addon.SkinFamily()
    -- Reuse the stepper as rendered by the current skin, including Modern's atlas.
    local source = down:GetNormalTexture()
    local atlas = source:GetAtlas()
    local modern = skinTitle == "WIM Modern" and atlas
    local width, height = down:GetSize()
    local function renderedSize(region)
        local scale = down:GetEffectiveScale() / jump:GetEffectiveScale()
        return region:GetWidth() * scale, region:GetHeight() * scale
    end
    if modern then width, height = renderedSize(source) end
    local normal = jump:GetNormalTexture()
    if not normal then
        normal = jump:CreateTexture(nil, "ARTWORK")
        jump:SetNormalTexture(normal)
    end
    local hover = jump:GetHighlightTexture()
    if not hover then
        hover = jump:CreateTexture(nil, "HIGHLIGHT")
        jump:SetHighlightTexture(hover, "ADD")
    end
    local light = jump.wimMaxGlyphLight
    if light.classicMask and light.arrow:GetNumMaskTextures() > 0 then
        light.arrow:RemoveMaskTexture(light.classicMask)
    end
    light.line:SetShown(skinTitle ~= "WIM Max")
    light.fade:SetFromAlpha(skinTitle == "WIM Max" and 0 or 0.35)
    light.line:SetTexCoord(0, 1, 0, 1)
    light.arrow:SetBlendMode("ADD")
    for _, tex in ipairs({normal, hover, light.arrow}) do
        if atlas then tex:SetAtlas(atlas) else tex:SetTexture(source:GetTexture()) end
        tex:SetTexCoord(source:GetTexCoord())
        tex:ClearAllPoints()
        tex:SetSize(width, height)
        tex:SetPoint("CENTER", jump, "CENTER", 0, modern and 2 or 0)
    end
    if not modern then
        -- Illuminate only the triangle inside the button's metal housing.
        local classic = skinTitle == "WIM Classic"
        local u1, u2 = classic and 0.35 or 0.34, classic and 0.65 or 0.66
        local v1, v2 = classic and 0.42 or 0.37, classic and 0.59 or 0.62
        for _, tex in ipairs({hover, light.arrow}) do
            tex:SetTexture(path .. "jump_triangle_mask.tga")
            tex:SetTexCoord(0, 1, 0, 1)
            tex:SetSize(width * (u2-u1), height * (v2-v1))
            tex:SetPoint("CENTER", jump, "CENTER", 0, height * (0.5-(v1+v2)/2))
            tex:SetVertexColor(1, 0.80, 0.47)
        end
    else
        jump:SetSize(width, math.max(16, height + 4))
        hover:SetVertexColor(1, 1, 1)
        light.arrow:SetVertexColor(1, 1, 1)
    end
    hover:SetAlpha(0.45)
    light.arrow:SetAlpha(0.65)
    local line = jump.endLine
    jump.modernEndLine = modern
    jump.endLineHover:SetShown(modern and true or false)
    if modern then
        local over = down:GetHighlightTexture()
        hover:SetAtlas(over:GetAtlas() or atlas)
        hover:SetTexCoord(over:GetTexCoord())
        hover:SetSize(renderedSize(over))
        hover:SetVertexColor(over:GetVertexColor())
        hover:SetBlendMode(over:GetBlendMode())
        hover:SetAlpha(over:GetAlpha())
        normal:SetVertexColor(source:GetVertexColor())
        normal:SetAlpha(source:GetAlpha())
        -- The Modern atlas has transparent side bearings around the chevron.
        line:SetSize(width * 0.80, 2)
        line:SetColorTexture(0.46, 0.34, 0.25)
        line:SetAlpha(1)
        jump.endLineHover:SetTexCoord(0, 1, 0, 1)
        jump.endLineHover:SetVertexColor(1, 1, 1)
        jump.endLineHover:SetAlpha(1)
        jump.endLineHover:SetBlendMode("BLEND")
        jump.endLineHover:SetColorTexture(0.60, 0.46, 0.35)
        light.line:SetColorTexture(0.46, 0.34, 0.25, 0.65)
        light.line:SetBlendMode("ADD")
    else
        normal:SetVertexColor(1, 1, 1)
        normal:SetAlpha(1)
        hover:SetBlendMode("ADD")
        line:SetVertexColor(1, 1, 1)
        line:SetSize(skinTitle == "WIM Classic" and 10 or 7, 1.5)
        line:SetColorTexture(1, 0.80, 0.47)
        line:SetAlpha(0.8)
        light.line:SetColorTexture(1, 0.88, 0.62, 0.65)
        light.line:SetVertexColor(1, 1, 1)
        light.line:SetAlpha(1)
        light.line:SetBlendMode("BLEND")
    end
    if skinTitle == "WIM Classic" then
        local over = down:GetHighlightTexture()
        hover:SetTexture(over:GetTexture())
        hover:SetTexCoord(over:GetTexCoord())
        hover:SetSize(renderedSize(over))
        hover:SetPoint("CENTER", jump, "CENTER", 0, 0)
        hover:SetVertexColor(over:GetVertexColor())
        hover:SetBlendMode(over:GetBlendMode())
        hover:SetAlpha(over:GetAlpha())
        -- Carry the center of the same Blizzard highlight onto the end bar.
        local lineHover = jump.endLineHover
        lineHover:SetTexture(over:GetTexture())
        lineHover:SetTexCoord(0.47, 0.53, 0.47, 0.53)
        lineHover:SetVertexColor(over:GetVertexColor())
        lineHover:SetAlpha(over:GetAlpha())
        lineHover:SetBlendMode(over:GetBlendMode())
        lineHover:Show()

        -- Pulse the native highlight at its original scale, clipped to the glyph.
        if not light.classicMask then
            light.classicMask = light:CreateMaskTexture()
            light.classicMask:SetTexture(path .. "jump_triangle_mask.tga")
        end
        local mask = light.classicMask
        mask:ClearAllPoints()
        mask:SetSize(light.arrow:GetSize())
        mask:SetPoint(light.arrow:GetPoint(1))
        light.arrow:SetTexture(over:GetTexture())
        light.arrow:SetTexCoord(over:GetTexCoord())
        light.arrow:ClearAllPoints()
        light.arrow:SetAllPoints(hover)
        light.arrow:AddMaskTexture(mask)
        light.arrow:SetVertexColor(over:GetVertexColor())
        light.arrow:SetBlendMode(over:GetBlendMode())
        light.arrow:SetAlpha(over:GetAlpha())
        light.line:SetTexture(over:GetTexture())
        light.line:SetTexCoord(lineHover:GetTexCoord())
        light.line:SetVertexColor(over:GetVertexColor())
        light.line:SetBlendMode(over:GetBlendMode())
        light.line:SetAlpha(over:GetAlpha())
    end
    if skinTitle == "WIM Max" then
        light.arrow:SetTexture(path .. "jump_max_inverted.png")
        light.arrow:SetTexCoord(source:GetTexCoord())
        light.arrow:ClearAllPoints()
        light.arrow:SetAllPoints(normal)
        light.arrow:SetVertexColor(1, 1, 1)
        light.arrow:SetBlendMode("BLEND")
        light.arrow:SetAlpha(1)
        -- The inverted artwork contains both the arrow and its end bar.
    end
    line:SetPoint("CENTER", jump, "CENTER", 0, modern and -5 or skinTitle == "WIM Classic" and -5 or -4)
    if skinTitle == "WIM Classic" then
        -- The lower socket belongs to the bottom artwork raised by the strip.
        down:ClearAllPoints()
        down:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -4, 24 + strip:GetHeight())
    elseif skinTitle == "WIM Max" then
        local _, relative, _, x = down:GetPoint(1)
        if relative == window then window.wimMaxStepperX = x end
        x = window.wimMaxStepperX or x
        down:ClearAllPoints()
        -- Keep the skin's horizontal stepper position above the status row.
        local boxRight = widgets.msg_box:GetRight()
        local windowRight = window:GetRight()
        local gutter = windowRight and boxRight and windowRight - boxRight or 0
        down:SetPoint("BOTTOMRIGHT", strip, "TOPRIGHT", x + gutter, 1)
    end
    -- Follow the actual stepper center, including Modern's native scrollbar.
    local function alignJump()
        local center, left = down:GetCenter(), strip:GetLeft()
        if center and left then
            jump:SetPoint("CENTER", strip, "LEFT", center - left, skinTitle == "WIM Max" and 2 or 0)
        end
    end
    window.wimMaxAlignJump = alignJump
    alignJump()
    -- Classic uses its native steppers, with no draggable track.
    bar.wimMaxClassic = skinTitle == "WIM Classic"
    if bar.wimMaxClassic then
        bar:Hide()
        bar.range = nil
        return
    end
    local track, lowerTrack = bar.wimMaxTrack, bar.wimMaxLowerTrack
    local thumb = bar:GetThumbTexture()
    track:ClearAllPoints()
    track:SetPoint("TOP", bar, "TOP")
    track:SetPoint("BOTTOM", thumb, "TOP", 0, -1)
    lowerTrack:SetPoint("TOP", thumb, "BOTTOM", 0, 1)
    lowerTrack:Show()
    bar:ClearAllPoints()
    if skinTitle == "WIM Max" then
        bar:SetPoint("TOP", widgets.scroll_up, "BOTTOM", 0, -1)
        bar:SetPoint("BOTTOM", widgets.scroll_down, "TOP", 0, 1)
    else
        bar:SetPoint("TOPRIGHT", chat, "TOPRIGHT", 0, -2)
        bar:SetPoint("BOTTOMRIGHT", chat, "BOTTOMRIGHT", 0, 2)
    end
    local chrome = window.wimChrome
    bar:SetShown(not (chrome and chrome:IsShown() and chrome.scrollBar and chrome.scrollBar:IsShown()))
end

hooksecurefunc(WIM, "ApplySkinToWindow", attachScrollThumb)

-- WIM owns button visibility. Pack only the displayed actions beside close.
local function sizeHeaderHighlight(button)
    local highlight = button and button:GetHighlightTexture()
    if highlight then
        highlight:ClearAllPoints()
        highlight:SetSize(23, 23)
        highlight:SetPoint("CENTER", button, "CENTER")
    end
end

local function drawHeaderToggle(button, name, enabled)
    local family = addon.SkinFamily()
    local native = family == "WIM Classic" or family == "WIM Modern"
    local state = enabled and "on" or "off"
    local base = path .. name .. (native and "_modern_" or "_") .. state
    button:SetNormalTexture(base .. (native and "_normal.png" or ".png"))
    local icon = button:GetNormalTexture()
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 0, native and -1 or 0)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT")
    if native then
        button:SetHighlightTexture(base .. "_hover.png", "BLEND")
        local highlight = button:GetHighlightTexture()
        highlight:ClearAllPoints()
        highlight:SetAllPoints(icon)
    else
        button:SetHighlightTexture(path .. "header_hover.png", "ADD")
        sizeHeaderHighlight(button)
    end
end

-- WIM clears initialized when it returns a frame to the pool. Refreshing a
-- hidden header must not assign the next conversation its default early.
local function isPinned(window)
    if window.wimMaxPinned == nil and window.initialized then
        window.wimMaxPinned = addon.Option("keepVisibleDefault", window)
    end
    return window.wimMaxPinned == true
end

local function setPinned(window, enabled)
    if window.wimMaxPinned == enabled then return end
    window.wimMaxPinned = enabled
    if window.wimMaxPin then window.wimMaxPin.sync() end
end

local function setConversationPin(window, enabled)
    if window.type == "whisper" and window.tabStrip then
        for _, member in ipairs(window.tabStrip.attached) do
            if member.type == "whisper" then setPinned(member, enabled) end
        end
    else
        setPinned(window, enabled)
    end
end

function addon.ShareWhisperPin(receiver)
    setConversationPin(receiver, isPinned(receiver))
end

local function resetPin(window)
    window.wimMaxPinned = nil
    if window.wimMaxPin then window.wimMaxPin.release() end
end

local function headerToggleTarget(window, pin)
    local tabs = window.tabStrip and window.tabStrip.attached
    if not tabs or #tabs < 2 then return "window" end
    if not pin then return "tab group" end
    if window.type ~= "whisper" then return "window" end
    -- WIM can optionally mix chat and whisper tabs. Only whispers share the pin.
    local whispers = 0
    for _, member in ipairs(tabs) do
        if member.type == "whisper" then whispers = whispers + 1 end
    end
    if whispers == #tabs then return "tab group" end
    return whispers > 1 and "whisper tabs" or "window"
end

local function showHeaderToggleTip(button)
    local window = button.parentWindow
    local pin = button == window.wimMaxPin
    local action, detail
    if pin then
        local enabled = isPinned(window)
        action = enabled and "Unpin" or "Pin"
        detail = enabled and "Allow fading when idle." or "Keep fully visible when idle."
    else
        action = window.wimMaxLocked and "Unlock" or "Lock"
        detail = window.wimMaxLocked and "Allow moving and resizing." or "Prevent moving and resizing."
    end
    if not GameTooltip:IsOwned(button) then GameTooltip:SetOwner(button, "ANCHOR_LEFT") end
    GameTooltip:SetText(action .. " " .. headerToggleTarget(window, pin))
    GameTooltip:AddLine(detail, 1, 1, 1)
    GameTooltip:Show()
end

local function hideHeaderToggleTip(button)
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

local function bindHeaderToggle(button, toggle)
    button.UpdateTooltip = showHeaderToggleTip
    button:SetScript("OnEnter", showHeaderToggleTip)
    button:SetScript("OnLeave", hideHeaderToggleTip)
    button:SetScript("OnHide", hideHeaderToggleTip)
    button:SetScript("OnClick", function(self)
        toggle(self.parentWindow)
        if GameTooltip:IsOwned(self) then showHeaderToggleTip(self) end
    end)
end

local function headerPin(window)
    if window.wimMaxPin then return window.wimMaxPin end
    local pin = CreateFrame("Button", nil, window)
    window.wimMaxPin = pin
    pin:SetSize(20, 20)
    pin:SetPoint("RIGHT", window.widgets.close, "LEFT", -3, 0)
    pin.parentWindow = window
    local function keepBright()
        if pin.originalFadeIn then
            if window:GetAlpha() ~= 1 then window:SetAlpha(1) end
            return
        end
        pin.originalFadeIn, pin.originalFadeOut = window.fadeIn, window.fadeOut
        window.fadeIn = function() pin.lastFadeIn = true end
        window.fadeOut = function() pin.lastFadeIn = false end
        pin.lastFadeIn = window.fadedIn ~= false
        local fade = window.animators.fade
        if fade:IsPlaying() then fade:Stop() end
        window:SetAlpha(1)
    end
    local function release()
        if not pin.originalFadeIn then return end
        window.fadeIn, window.fadeOut = pin.originalFadeIn, pin.originalFadeOut
        pin.originalFadeIn, pin.originalFadeOut = nil, nil
        if pin.lastFadeIn or not WIM.db.winFade then
            window:fadeIn(true)
        else
            window:fadeOut(true)
        end
    end
    local function sync()
        local enabled = isPinned(window)
        if (enabled or window.wimMaxDemo) and addon.Option("showPin", window) then keepBright() else release() end
        drawHeaderToggle(pin, "pin", enabled)
    end
    pin.sync, pin.release = sync, release
    pin:SetScript("OnShow", sync)
    bindHeaderToggle(pin, function(win)
        setConversationPin(win, not isPinned(win))
    end)
    sync()
    return pin
end

-- WIM returns closed windows to a pool, including for the same whisper target.
hooksecurefunc(WIM, "CallModuleFunction", function(event, window)
    if event == "OnWindowCreated" and window and window.wimMaxPin and window.wimMaxPin:IsShown() then
        window.wimMaxPin.sync()
    end
    if event ~= "OnWindowDestroyed" or not window then return end
    addon.CloseQuickSettings(window)
    if window.wimMaxStoppedChat then addon.ReleaseStoppedChat(window) end
    -- WIM 3.20.2 draws the next portrait before it assigns the new whisper
    -- type. It also refreshes pooled frames still marked as Battle.net.
    -- Release the old account only after WIM finishes closing the whisper.
    if window.type == "whisper" and addon.SkinFamily() then
        window.isBN = nil
        if window.bn then wipe(window.bn) end
    end
    addon.ClearWindowLock(window)
    window.wimMaxReplyUser, window.wimMaxReplyStatus = nil, nil
    if window.wimMaxResetUnread then window.wimMaxResetUnread() end
    if window.wimMaxClearUnreadRim then window.wimMaxClearUnreadRim() end
    resetPin(window)
end)
local function watchHeaderClick(window, button)
    if not button or button.wimMaxReadHook then return end
    button.wimMaxReadHook = true
    button:HookScript("OnMouseDown", function()
        if button == window.widgets.close and (addon.Option("confirmCloseUnread") or addon.Option("confirmCloseDraft")) then return end
        if window.wimMaxClearUnreadRim then window.wimMaxClearUnreadRim() end
    end)
end

local function placeHeaderLock(window, edge)
    if addon.WindowKind(window) == "demo" then
        if window.wimMaxLock then window.wimMaxLock:Hide() end
        return edge
    end
    local button = window.wimMaxLock
    if not button then
        button = CreateFrame("Button", nil, window)
        window.wimMaxLock = button
        button.parentWindow = window
        button:SetSize(20, 20)
        button.redraw = function() drawHeaderToggle(button, "lock", window.wimMaxLocked) end
        bindHeaderToggle(button, addon.ToggleWindowLock)
        addon.WatchWindowMovement(window)
        watchHeaderClick(window, button)
    end
    button:ClearAllPoints()
    button:SetPoint("RIGHT", edge, "LEFT", -3, 0)
    button:SetFrameLevel(math.max(window:GetFrameLevel() + 2, edge:GetFrameLevel()))
    button.redraw()
    button:Show()
    return button
end

-- Compare texture handles as returned by this client (path or file ID).
local inviteSample = UIParent:CreateTexture(nil, "BACKGROUND")
inviteSample:Hide()
inviteSample:SetTexture(path .. "header_invite.png")
local friendSample = UIParent:CreateTexture(nil, "BACKGROUND")
friendSample:Hide()
friendSample:SetTexture(path .. "header_friend.png")

local function rosterKey(name, realm)
    if not name then return end
    local character, suffix = name:match("^([^-]+)%-(.+)$")
    realm = suffix or realm
    if not realm or realm == "" then realm = GetRealmName() end
    return (character or name):lower() .. "-" .. realm:lower():gsub("[%s%-']", "")
end

local function inWhisperGroup(window)
    if window.wimMaxDemo then return window.wimMaxDemo.group ~= nil end
    if addon.demoCreating and window.theUser == addon.demoCreating then return false end
    if not window.isBN then
        -- Use exactly the party/raid lookup that supplies the group glyph.
        return addon.GroupMembership and addon.GroupMembership(window.theUser) ~= nil
    end
    local bn = window.bn
    local target = bn and rosterKey(bn.toonName, bn.realmName)
    if not target then return false end
    local raid = IsInRaid()
    local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i
        if target == rosterKey(UnitFullName(unit)) then return true end
    end
    return false
end

-- Leave eligibility to WIM. Its Enable() can show a button again on every
-- roster update, so reapply our visibility filter before packing the bar.
local function hideShortcut(button, hidden)
    if hidden and button.isEnabled then
        button.wimMaxShortcutHidden = true
        button:Hide()
    elseif button.wimMaxShortcutHidden then
        button.wimMaxShortcutHidden = nil
        if button.isEnabled then button:Show() end
    end
end

local function updateContactShortcut(window, button)
    local texture = button.icon and button.icon:GetTexture()
    local hidden
    if addon.WindowKind(window) == "whisper" and texture then
        if texture == inviteSample:GetTexture() then
            hidden = inWhisperGroup(window)
        elseif texture == friendSample:GetTexture() then
            hidden = window.wimMaxFriendship ~= nil
        end
    end
    hideShortcut(button, hidden)
end

local function headerMenu(window, pin)
    if window.wimMaxMenu then return window.wimMaxMenu end
    local menu = CreateFrame("Button", nil, window)
    window.wimMaxMenu = menu
    menu:SetSize(20, 20)
    menu:SetPoint("RIGHT", pin, "LEFT", -3, 0)
    menu:SetHighlightTexture(path .. "header_hover.png", "ADD")
    sizeHeaderHighlight(menu)
    for i = -1, 1 do
        local dot = menu:CreateTexture(nil, "ARTWORK")
        dot:SetColorTexture(0.84, 0.76, 0.59, 1)
        dot:SetSize(3, 3)
        dot:SetPoint("CENTER", i * 5, 0)
    end
    menu.parentWindow = window
    local panel = CreateFrame("Frame", nil, menu)
    menu.panel = panel
    panel.parentWindow = window
    panel:EnableMouse(true)
    panel:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    panel:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    panel:SetScript("OnEvent", function(self)
        local target
        if GetMouseFoci then
            target = GetMouseFoci()[1]
        else
            target = GetMouseFocus()
        end
        while target do
            if target == menu then return end
            target = parentOf(target)
        end
        self:Hide()
    end)
    panel:SetFrameLevel(menu:GetFrameLevel() + 12)
    panel:SetHeight(26)
    panel:SetPoint("TOPRIGHT", menu, "BOTTOMRIGHT", 0, -2)
    local fill = panel:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0.14, 0.12, 0.10, 0.98)
    panel:Hide()
    menu:SetScript("OnClick", function() panel:SetShown(not panel:IsShown()) end)
    menu:HookScript("OnHide", function() panel:Hide() end)
    watchHeaderClick(window, menu)
    return menu
end

local function quickButton(window, edge)
    local button = window.wimMaxQuick
    local kind = addon.WindowKind(window)
    if (kind ~= "whisper" and kind ~= "chat") or not addon.Option("showQuickSettings", window) then
        if button then
            button:Hide()
            button.divider:Hide()
            if button.wimMaxHome then
                button:SetParent(button.wimMaxHome)
                button.wimMaxHome = nil
            end
        end
        return
    end
    if not button then
        button = CreateFrame("Button", nil, window)
        window.wimMaxQuick = button
        button.parentWindow = window
        button:SetSize(20, 20)
        button.divider = button:CreateTexture(nil, "ARTWORK")
        button.divider:SetSize(1, 17)
        button.divider:SetColorTexture(0.82, 0.69, 0.47, 0.42)
        button.divider:SetPoint("RIGHT", button, "LEFT", -3, 0)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText("Quick Settings")
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", hideHeaderToggleTip)
        button:SetScript("OnHide", hideHeaderToggleTip)
        button:SetScript("OnClick", function(self)
            hideHeaderToggleTip(self)
            if window.wimMaxMenu then window.wimMaxMenu.panel:Hide() end
            addon.ToggleQuickSettings(window)
        end)
        window:HookScript("OnHide", addon.CloseQuickSettings)
        watchHeaderClick(window, button)
    end
    local max = addon.SkinFamily() == "WIM Max"
    if button.maxStyle ~= max then
        button.maxStyle = max
        button:SetNormalTexture(path .. (max and "quick_settings.png" or "quick_settings_native.png"))
        -- Both gears have very little transparent padding. Keep the 20px hit box.
        local icon = button:GetNormalTexture()
        icon:ClearAllPoints()
        icon:SetSize(17, 17)
        icon:SetPoint("CENTER", button, "CENTER")
        button:SetHighlightTexture(path .. (max and "header_hover.png" or "quick_settings_native.png"), "ADD")
        if max then
            sizeHeaderHighlight(button)
        else
            local highlight = button:GetHighlightTexture()
            highlight:ClearAllPoints()
            highlight:SetAllPoints(icon)
        end
    end
    button.divider:Hide()
    button:ClearAllPoints()
    button:SetPoint("RIGHT", edge, "LEFT", -3, 0)
    button:SetFrameLevel(math.max(window:GetFrameLevel() + 2, edge:GetFrameLevel()))
    button:Show()
    return button
end

local nativeHeaderWindows = setmetatable({}, {__mode = "k"})
-- The slot spans the free title bar and never depends on the text or icons.
local function anchorModernSlot(window, edge, relative, x, y)
    local slot = window.wimMaxTitleSlot
    if not slot then
        slot = CreateFrame("Frame", nil, window)
        slot:EnableMouse(false)
        slot:SetHeight(1)
        window.wimMaxTitleSlot = slot
    end
    slot:ClearAllPoints()
    slot:SetPoint("LEFT", window, relative, x, y)
    slot:SetPoint("RIGHT", edge, "LEFT", -5, 0)
end

local function boundModernTitle(title, slot, inset)
    title:ClearAllPoints()
    title:SetPoint("LEFT", slot, "LEFT", inset, 0)
    title:SetPoint("RIGHT", slot, "RIGHT", 0, 0)
end

local function fitModernTitle(window)
    if addon.WindowKind(window) == "whisper" and nativeHeaderWindows[window] == "WIM Modern"
        and addon.SkinFamily() == "WIM Modern" and WIM.LayoutThemedHeader then
        local slot = window.wimMaxTitleSlot
        if slot then boundModernTitle(window.widgets.from, slot, window.wimMaxContactInset or 0) end
        WIM.LayoutThemedHeader(window)
    end
end

local function layoutNativeHeader(window)
    local widgets = window.widgets
    local edge = widgets.close
    if addon.WindowKind(window) == "whisper" or addon.WindowKind(window) == "chat" then
        local pin = headerPin(window)
        pin:ClearAllPoints()
        pin:SetPoint("RIGHT", edge, "LEFT", -3, 0)
        pin:SetFrameLevel(math.max(window:GetFrameLevel() + 2, edge:GetFrameLevel()))
        pin:SetShown(addon.Option("showPin", window))
        pin.sync()
        watchHeaderClick(window, pin)
        if pin:IsShown() then edge = pin end
    elseif window.wimMaxPin then
        window.wimMaxPin:Hide()
        resetPin(window)
    end
    edge = placeHeaderLock(window, edge)
    edge = quickButton(window, edge) or edge
    local history = widgets.history
    if history then
        -- WIM keeps History shown at zero alpha when there are no messages to browse.
        local visible = history:IsShown() and history:GetAlpha() > 0
        history:ClearAllPoints()
        history:SetPoint("RIGHT", edge, "LEFT", -3, 0)
        history:EnableMouse(visible)
        if visible then edge = history end
    end
    local title = widgets.from
    -- Always start from the selected skin. The live point already includes
    -- our previous inset and Modern Compact has a different left margin.
    local point, _, relative, x, y = unpack(WIM.GetSelectedSkin().message_window.widgets.from.points[1])
    local inset = addon.WindowKind(window) == "whisper" and window.wimMaxContactInset or 0
    if point == "LEFT" or point == "TOPLEFT" then
        title:ClearAllPoints()
        title:SetPoint(point, window, relative, x + inset, y)
        if point == "TOPLEFT" then
            title:SetPoint("TOPRIGHT", edge, "TOPLEFT", -5, 0)
            title:SetJustifyH("LEFT")
        else
            title:SetPoint("RIGHT", edge, "LEFT", -5, 0)
        end
        title:SetWordWrap(false)
        if nativeHeaderWindows[window] == "WIM Modern" and addon.WindowKind(window) == "whisper" then
            anchorModernSlot(window, edge, relative, x, y)
            if not window.wimMaxTitleFitHook then
                window.wimMaxTitleFitHook = true
                hooksecurefunc(title, "SetText", function() fitModernTitle(window) end)
            end
            fitModernTitle(window)
        end
    end
    if history and not window.wimMaxNativeTitleHook then
        window.wimMaxNativeTitleHook = true
        local function refresh()
            if nativeHeaderWindows[window] and nativeHeaderWindows[window] == addon.SkinFamily() then
                layoutNativeHeader(window)
            end
        end
        hooksecurefunc(history, "SetHistory", refresh)
        history:HookScript("OnShow", refresh)
        history:HookScript("OnHide", refresh)
    end
end

function addon.RefreshNativeHeaders()
    for window in pairs(nativeHeaderWindows) do layoutNativeHeader(window) end
end

local function layoutHeader(window)
    if addon.SkinFamily() ~= "WIM Max" then return end
    local w = window.widgets
    if not (w.close and w.from) then return end
    if window.wimMaxPacking then return end
    window.wimMaxPacking = true
    local edge = headerPin(window)
    edge:ClearAllPoints()
    edge:SetPoint("RIGHT", w.close, "LEFT", -3, 0)
    watchHeaderClick(window, edge)
    watchHeaderClick(window, w.close)
    watchHeaderClick(window, w.history)
    edge:SetShown(addon.Option("showPin", window))
    edge.sync()
    if not addon.Option("showPin", window) then edge = w.close end
    local fixedEdge = placeHeaderLock(window, edge)
    local quick = quickButton(window, fixedEdge)
    edge = quick or fixedEdge
    local hasHistory = w.history and w.history:IsShown() and w.history:GetAlpha() > 0
    if w.history then w.history:EnableMouse(hasHistory) end
    local bar = w.shortcuts
    if bar and bar:IsShown() and bar.buttons then
        bar:ClearAllPoints()
        bar:SetHeight(20)
        bar:SetWidth(20)
        bar:SetPoint("RIGHT", edge, "LEFT", -3, 0)
        for _, button in ipairs(bar.buttons) do
            updateContactShortcut(window, button)
            watchHeaderClick(window, button)
            if button.isEnabled and button:IsShown() then
                button:ClearAllPoints()
                button:SetSize(20, 20)
                sizeHeaderHighlight(button)
            end
        end
        local previous
        for i = #bar.buttons, 1, -1 do
            local button = bar.buttons[i]
            if button.isEnabled and button:IsShown() then
                if previous then
                    button:SetPoint("RIGHT", previous, "LEFT", -3, 0)
                else
                    button:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
                end
                previous = button
            end
        end

        edge = previous or edge
    end
    if hasHistory then
        sizeHeaderHighlight(w.history)
        w.history:ClearAllPoints()
        w.history:SetPoint("RIGHT", edge, "LEFT", -3, 0)
        edge = w.history
    end
    local menu = headerMenu(window, fixedEdge)
    menu:ClearAllPoints()
    menu:SetPoint("RIGHT", fixedEdge, "LEFT", -3, 0)
    local controls = {}
    if hasHistory then table.insert(controls, w.history) end
    if bar and bar:IsShown() and bar.buttons then
        for _, btn in ipairs(bar.buttons) do
            if btn.isEnabled and btn:IsShown() then table.insert(controls, btn) end
        end
    end
    if quick then table.insert(controls, quick) end
    local info = w.char_info
    -- Measure the complete WIM line before deciding how much room the buttons need.
    local full = info and window.wimMaxFullGuildLine
    if full then info:SetText(full) end
    local friendInset = window.wimMaxContactInset or 0
    local lookupInset = window.wimMaxLookupInset or 0
    local needed = math.max(w.from:GetUnboundedStringWidth() + friendInset, info and info:GetUnboundedStringWidth() + lookupInset or 0)
    local room = window:GetWidth() - 51 - 60 - 23 * #controls
    if addon.WindowKind(window) ~= "demo" then room = room - 23 end
    local compact = #controls > 0 and (addon.Option("alwaysGroupHeaderButtons", window) or needed > room)
    menu:SetShown(compact)
    local gap = quick and #controls > 1 and 4 or 0
    for index, btn in ipairs(controls) do
        if compact then
            if not btn.wimMaxHome then btn.wimMaxHome = btn:GetParent() end
            if btn:GetParent() ~= menu.panel then btn:SetParent(menu.panel) end
            btn:ClearAllPoints()
            local inset = btn == quick and gap or 0
            btn:SetPoint("LEFT", menu.panel, "LEFT", 3 + (index - 1) * 23 + inset, 0)
            if btn == quick then
                btn:SetFrameLevel(menu.panel:GetFrameLevel() + 1)
                btn.divider:SetShown(gap > 0)
            end
        elseif btn.wimMaxHome then
            btn:SetParent(btn.wimMaxHome)
            btn.wimMaxHome = nil
        end
    end
    if compact then
        menu.panel:SetWidth(3 + #controls * 23 + gap)
        edge = menu
    end
    if info then
        info:ClearAllPoints()
        info:SetPoint("TOPLEFT", window, "TOPLEFT", 51, -25)
        info:SetPoint("TOPRIGHT", edge, "LEFT", -8 - lookupInset, -3.5)
        info:SetJustifyH("LEFT")
        info:SetWordWrap(false)
        full = info:GetText() or ""
        local guild = window.guild
        local prefix = window.wimMaxNoGuildPrefix or (guild and "<" .. guild .. ">")
        local color = full:match("^(|c%x%x%x%x%x%x%x%x)") or ""
        local start = #color + 1
        if addon.Option("hideGuild", window) and prefix and full:sub(start, start + #prefix - 1) == prefix
            and (info:IsTruncated() or info:GetUnboundedStringWidth() > info:GetWidth()) then
            window.wimMaxFullGuildLine = full
            info:SetText(color .. full:sub(start + #prefix):gsub("^%s+", ""))
        else
            window.wimMaxFullGuildLine = nil
        end
    end
    if lookupInset > 0 then addon.PositionPlayerLookup(window) end
    w.from:ClearAllPoints()
    if addon.WindowKind(window) == "chat" then
        w.from:SetPoint("LEFT", w.class_icon, "RIGHT", 2, 0)
        w.from:SetPoint("RIGHT", edge, "LEFT", -8, 0)
    else
        w.from:SetPoint("TOPLEFT", window, "TOPLEFT", 51 + friendInset, -8)
        w.from:SetPoint("TOPRIGHT", edge, "LEFT", -8, 13.5)
    end
    w.from:SetJustifyH("LEFT")
    w.from:SetWordWrap(false)
    window.wimMaxPacking = nil
end

addon.RefreshHeaderLayout = layoutHeader

-- Max titles, inline logos and tooltip labels use the same icon metrics.
addon.headerIconSize = 14
addon.headerIconOffsetY = 1
local contactGlyphStep, contactNameGap = 6, 3
local function contactMetrics(family)
    if family == "WIM Classic" then return 16, 7 end
    return addon.headerIconSize, contactGlyphStep
end

local function placeContactPerson(window, key, shown, right, depth, size, red, green, blue)
    local glyph = window[key]
    if not shown then
        if glyph then glyph:Hide() end
        return
    end
    local title = window.widgets.from
    if not glyph then
        glyph = title:GetParent():CreateTexture(nil, "OVERLAY", nil, depth)
        window[key] = glyph
        -- Fading each layer separately lets the rear shoulders show through.
        -- Keep the silhouette opaque and preserve the texture's smooth edges.
        glyph:SetIgnoreParentAlpha(true)
        glyph:SetTexture(path .. "friend_character.tga")
        if red then glyph:SetDesaturated(true) end
    end
    -- Party and raid reuse the same texture when the leader converts the group.
    if red then glyph:SetVertexColor(red, green, blue) end
    glyph:SetSize(size, size)
    glyph:SetPoint("RIGHT", title, "LEFT", right, addon.headerIconOffsetY)
    glyph:Show()
end

local function centerModernTitle(title, slot, inset)
    -- Let the text size itself after WIM has fitted the font. Moving its
    -- center by half the stack width centers the stack and name together.
    title:SetJustifyH("LEFT")
    title:ClearAllPoints()
    title:SetPoint("CENTER", slot, "CENTER", inset / 2, 0)
    if title:GetWidth() + inset > slot:GetWidth() then
        boundModernTitle(title, slot, inset)
    end
end

local function layoutContactPeople(window)
    local title = window.widgets.from
    local family = window.wimMaxContactFamily
    local friend = window.wimMaxFriendship ~= nil
    local guildmate, group = window.wimMaxGuildmate, window.wimMaxGroupKind
    local inGroup = group ~= nil
    local size, step = contactMetrics(family)
    local inset = window.wimMaxContactInset
    if family == "WIM Modern" and inset > 0 and window.wimMaxTitleSlot then
        local _, height = title:GetFont()
        size = math.max(10, math.min(size, math.floor((height or size) + 0.5)))
        step = math.floor(size * contactGlyphStep / addon.headerIconSize + 0.5)
        local count = (friend and 1 or 0) + (guildmate and 1 or 0) + (inGroup and 1 or 0)
        inset = size + (count - 1) * step + contactNameGap
        centerModernTitle(title, window.wimMaxTitleSlot, inset)
    end
    -- One baseline, left to right and front to back: friend, guild, group.
    local groupRight = -contactNameGap
    local guildRight = groupRight - (inGroup and step or 0)
    local friendRight = guildRight - (guildmate and step or 0)
    placeContactPerson(window, "wimMaxFriendGlyph", friend, friendRight, 2, size)
    placeContactPerson(window, "wimMaxGuildGlyph", guildmate, guildRight, 1, size, 0.48, 1, 0.48)
    if group == "raid" then
        placeContactPerson(window, "wimMaxGroupGlyph", true, groupRight, 0, size, 1, 0.35, 0.35)
    else
        placeContactPerson(window, "wimMaxGroupGlyph", inGroup, groupRight, 0, size, 0.35, 0.7, 1)
    end
    local area = window.wimMaxTitleHover
    if area then
        area:ClearAllPoints()
        area:SetPoint("TOPLEFT", title, "TOPLEFT", -inset, 0)
        area:SetPoint("BOTTOMRIGHT", title, "BOTTOMRIGHT", 0, 0)
    end
end

if WIM.LayoutThemedHeader then
    hooksecurefunc(WIM, "LayoutThemedHeader", function(window)
        if window.wimMaxContactFamily == "WIM Modern" and window.wimMaxContactInset > 0
            and nativeHeaderWindows[window] == "WIM Modern" and addon.SkinFamily() == "WIM Modern" then
            -- A native resize can start with an auto-sized title. Fit it
            -- against the slot just once, with both edges constrained.
            if window.wimMaxTitleSlot and window.widgets.from:GetPoint(1) == "CENTER" then
                fitModernTitle(window)
                return
            end
            layoutContactPeople(window)
        end
    end)
end

function addon.SetHeaderFriendship(window, relation, guildmate, group)
    local family = addon.WindowKind(window) == "whisper" and addon.SkinFamily() or nil
    if window.wimMaxContactFamily == family and window.wimMaxFriendship == relation
        and window.wimMaxGuildmate == guildmate and window.wimMaxGroupKind == group then return end
    window.wimMaxContactFamily = family
    window.wimMaxFriendship = relation
    window.wimMaxGuildmate = guildmate
    window.wimMaxGroupKind = group
    local count = (relation and 1 or 0) + (guildmate and 1 or 0) + (group and 1 or 0)
    local size, step = contactMetrics(family)
    window.wimMaxContactInset = count > 0 and size + (count - 1) * step + contactNameGap or 0
    if nativeHeaderWindows[window] and nativeHeaderWindows[window] == family then
        layoutNativeHeader(window)
    else
        layoutHeader(window)
    end
    layoutContactPeople(window)
end

local shortcuts = WIM.modules.ShortcutBar
if shortcuts then
    local nativeInvite = UIParent:CreateTexture(nil, "BACKGROUND")
    nativeInvite:Hide()
    hooksecurefunc(shortcuts, "OnWindowShow", function(_, window)
        local family = addon.SkinFamily()
        if family ~= "WIM Classic" and family ~= "WIM Modern" then return end
        local bar = window.widgets.shortcuts
        if window.type ~= "whisper" or not bar or not inWhisperGroup(window) then return end
        local art = WIM.GetSelectedSkin().message_window.widgets.shortcuts.buttons.icons.invite
        if not art then return end
        nativeInvite:SetTexture(art)
        local handle = nativeInvite:GetTexture()
        if not handle then return end
        for _, button in ipairs(bar.buttons) do
            if button.icon and button.icon:GetTexture() == handle then
                if button.isEnabled then button:Disable() end
                break
            end
        end
    end)

    local function refreshInvites()
        if addon.InvalidateGroupRoster then addon.InvalidateGroupRoster() end
        if not shortcuts.enabled or not addon.SkinFamily() then return end
        for bar in WIM.Widgets("shortcuts") do
            local window = bar.parentWindow
            if window and window.type == "whisper" and window:IsVisible() then
                -- WIM first restores eligibility, including Battle.net restrictions.
                shortcuts:OnWindowShow(window)
                layoutHeader(window)
            end
        end
    end
    local rosterWatcher = CreateFrame("Frame")
    rosterWatcher:RegisterEvent("GROUP_ROSTER_UPDATE")
    rosterWatcher:SetScript("OnEvent", refreshInvites)
    hooksecurefunc(shortcuts, "OnSkinLoaded", function()
        C_Timer.After(0, refreshInvites)
    end)
end
-- WIM attaches one shared resize button only while the modifier is held.
-- This mouse-transparent marker stays with the window even before attachment.
local function styleResize(window, active)
    local mark = window.wimMaxResizeMark
    if not active or addon.WindowKind(window) == "demo" then
        if mark then mark:Hide() end
        return
    end
    if mark then mark:SetShown(not window.wimMaxLocked) return end
    mark = CreateFrame("Frame", nil, window)
    window.wimMaxResizeMark = mark
    mark:SetShown(not window.wimMaxLocked)
    mark:SetSize(resizeArea, resizeArea)
    mark:SetPoint("BOTTOMRIGHT")
    mark:SetFrameLevel(window.widgets.Backdrop:GetFrameLevel() + 3)
    mark:EnableMouse(false)
    local horizontal = mark:CreateTexture(nil, "OVERLAY")
    horizontal:SetSize(7, 2)
    horizontal:SetPoint("BOTTOMRIGHT", mark, "BOTTOMRIGHT", -4, 4)
    horizontal:SetColorTexture(1, 1, 1, 1)
    local vertical = mark:CreateTexture(nil, "OVERLAY")
    vertical:SetSize(2, 5)
    vertical:SetPoint("BOTTOMRIGHT", horizontal, "TOPRIGHT")
    vertical:SetColorTexture(1, 1, 1, 1)
    local strokes = {horizontal, vertical}
    local function hideTip()
        if GameTooltip:IsOwned(mark) then GameTooltip:Hide() end
    end
    mark:SetScript("OnHide", function()
        mark.hover = false
        hideTip()
    end)
    mark:SetScript("OnUpdate", function()
        local hover = false
        if mark:IsMouseOver() then
            local target
            if GetMouseFoci then target = GetMouseFoci()[1] else target = GetMouseFocus() end
            while target do
                if target == window then hover = true break end
                target = parentOf(target)
            end
        end
        if window.wimMaxDemo then hover = window.wimMaxDemo.scene == "resize" end
        local lit = ((window.wimMaxDemo and hover) or window.isBeingSized or (hover and IsShiftKeyDown())) and true or false
        if mark.lit ~= lit then
            mark.lit = lit
            for _, stroke in ipairs(strokes) do
                if lit then stroke:SetVertexColor(1, 0.79, 0.43, 1)
                else stroke:SetVertexColor(0.70, 0.55, 0.36, 0.78) end
            end
        end
        local visible = addon.Option("alwaysResize", window) or window.isBeingSized or (IsShiftKeyDown() and window:IsMouseOver())
        mark:SetAlpha(visible and 1 or 0)
        local tip = visible and hover and (not window.wimMaxDemo or window.wimMaxDemo.tip == "resize") and not window.isBeingSized
        if mark.hover ~= tip then
            mark.hover = tip
            if tip then
                GameTooltip:SetOwner(mark, "ANCHOR_TOPLEFT")
                GameTooltip:SetText("Shift + drag to resize")
                GameTooltip:Show()
            else hideTip() end
        end
    end)
end

-- Classic's portrait extends four units into the title. Both hover timers
-- must use the same hit test so only one of them can claim GameTooltip.
function addon.IsTitleTooltipTarget(window)
    local area = window.wimMaxTitleHover
    if not area or not area:IsVisible() or not area:IsMouseOver() then return false end
    local title = window.widgets.from
    local contact = (window.wimMaxContactInset or 0) > 0
    if not title or not title:IsVisible() or (not contact and not title:IsTruncated())
        or window.type ~= "whisper" or not addon.SkinFamily() or IsMouseButtonDown("LeftButton") then
        return false
    end
    local target
    if GetMouseFoci then target = GetMouseFoci()[1] else target = GetMouseFocus() end
    while target and target ~= window do
        local ok, button = pcall(target.IsObjectType, target, "Button")
        if not ok or button then return false end
        target = parentOf(target)
    end
    return target == window
end

local function attachTitleTooltip(window)
    local title = window.widgets.from
    if not title or window.wimMaxTitleHover then return end
    local area = CreateFrame("Frame", nil, window)
    window.wimMaxTitleHover = area
    area:SetPoint("TOPLEFT", title, "TOPLEFT", -(window.wimMaxContactInset or 0), 0)
    area:SetPoint("BOTTOMRIGHT", title, "BOTTOMRIGHT")
    area:EnableMouse(false)
    local owner = area
    local displayed, elapsed = nil, 0
    local function dismiss()
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        displayed = nil
    end
    area:SetScript("OnHide", dismiss)
    area:SetScript("OnShow", function()
        if window.wimMaxContactFamily == "WIM Modern" and addon.SkinFamily() == "WIM Modern" then
            fitModernTitle(window)
        end
    end)
    area:SetScript("OnUpdate", function(self, delta)
        elapsed = elapsed + delta
        if elapsed < 0.1 then return end
        elapsed = 0
        if not addon.IsTitleTooltipTarget(window) then
            if displayed then dismiss() end
            return
        end
        local name = title:GetText()
        owner = addon.GetStatusTooltipAnchor(window, "wimMaxTitleTipAnchor")
        if name and (displayed ~= name or not GameTooltip:IsOwned(owner)) then
            GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
            addon.ShowHeaderContactTooltip(window)
            displayed = name
        end
    end)
end

local function watchHeader(window)
    if window.type == "whisper" and addon.SkinFamily() then attachTitleTooltip(window) end
    local skinTitle = addon.SkinFamily()
    if window.wimMaxTitleHover then window.wimMaxTitleHover:SetShown(skinTitle ~= nil and window.type == "whisper") end
    nativeHeaderWindows[window] = window.type ~= "demo" and (skinTitle == "WIM Classic" or skinTitle == "WIM Modern") and skinTitle or nil
    styleResize(window, skinTitle == "WIM Max")
    if addon.SkinFamily() ~= "WIM Max" then
        local bar = window.widgets.shortcuts
        if bar and bar.buttons then
            for _, button in ipairs(bar.buttons) do hideShortcut(button, false) end
        end
        if window.wimMaxFullGuildLine then
            window.widgets.char_info:SetText(window.wimMaxFullGuildLine)
            window.wimMaxFullGuildLine = nil
        end
        local menu = window.wimMaxMenu
        if menu then
            window.wimMaxPacking = true
            for _, btn in ipairs({menu.panel:GetChildren()}) do
                if btn.wimMaxHome then
                    btn:SetParent(btn.wimMaxHome)
                    btn.wimMaxHome = nil
                end
            end
            menu:Hide()
            window.wimMaxPacking = nil
        end
        if nativeHeaderWindows[window] then
            layoutNativeHeader(window)
        else
            addon.ClearWindowLock(window)
            addon.CloseQuickSettings(window)
            if window.wimMaxQuick then window.wimMaxQuick:Hide() end
            if window.wimMaxLock then window.wimMaxLock:Hide() end
            if window.wimMaxPin then
                window.wimMaxPin:Hide()
                resetPin(window)
            end
            local history = window.widgets.history
            if history and (history.wimMaxWatched or window.wimMaxNativeTitleHook) then history:EnableMouse(true) end
        end
        return
    end
    local w = window.widgets
    local function refresh() layoutHeader(window) end
    if not window.wimMaxResizeHeader then
        window.wimMaxResizeHeader = true
        local queued = false
        local function queue()
            if queued then return end
            queued = true
            C_Timer.After(0, function()
                queued = false
                -- WIM may have returned this frame to the pool in the meantime.
                if window.initialized then refresh() end
            end)
        end
        window:HookScript("OnSizeChanged", queue)
        for _, field in ipairs({w.from, w.char_info}) do
            hooksecurefunc(field, "SetText", function(self)
                if window.wimMaxPacking then return end
                if self == w.char_info then window.wimMaxFullGuildLine = nil end
                queue()
            end)
        end
    end
    if w.history and not w.history.wimMaxWatched then
        w.history.wimMaxWatched = true
        hooksecurefunc(w.history, "SetHistory", refresh)
        w.history:HookScript("OnShow", refresh)
        w.history:HookScript("OnHide", refresh)
    end
    if w.shortcuts and not w.shortcuts.wimMaxWatched then
        w.shortcuts.wimMaxWatched = true
        hooksecurefunc(w.shortcuts, "UpdateButtons", refresh)
        w.shortcuts:HookScript("OnShow", refresh)
        w.shortcuts:HookScript("OnHide", refresh)
    end
    layoutHeader(window)
end
hooksecurefunc(WIM, "ApplySkinToWindow", watchHeader)
-- The WIM Max header fills the BORDER layer over WIM's default icon.
hooksecurefunc(WIM, "ApplySkinToWindow", function(window)
    local icon = window.widgets.class_icon
    local count = window.widgets.chat_info
    if count and icon and window.type == "chat" and addon.SkinFamily() == "WIM Max" then
        if not count.wimMaxRestoreCount then
            local color, layer, sublevel
            local function restore()
                if not color then return end
                count.text:SetDrawLayer(layer, sublevel or 0)
                count.text:SetTextColor(unpack(color))
                color = nil
            end
            count:HookScript("OnEnter", function()
                if color or addon.SkinFamily() ~= "WIM Max" or window.type ~= "chat" then return end
                color = {count.text:GetTextColor()}
                layer, sublevel = count.text:GetDrawLayer()
                count.text:SetDrawLayer("HIGHLIGHT", 7)
                count.text:SetTextColor(0.13, 0.11, 0.08)
            end)
            count:HookScript("OnLeave", restore)
            count:HookScript("OnHide", restore)
            count.wimMaxRestoreCount = restore
        end
        -- The portrait is on the backdrop frame and can cover the roster count.
        if not count.wimMaxOriginalLevel then
            count.wimMaxOriginalLevel = count:GetFrameLevel() - count:GetParent():GetFrameLevel()
        end
        count:SetFrameLevel(math.max(count:GetParent():GetFrameLevel() + count.wimMaxOriginalLevel,
            icon:GetParent():GetFrameLevel() + 1))
    elseif count and count.wimMaxOriginalLevel then
        count.wimMaxRestoreCount()
        count:SetFrameLevel(count:GetParent():GetFrameLevel() + count.wimMaxOriginalLevel)
        count.wimMaxOriginalLevel = nil
    end
    if not icon then return end
    if addon.SkinFamily() == "WIM Max" then
        if not icon.wimMaxOriginalLayer then
            local layer, level = icon:GetDrawLayer()
            icon.wimMaxOriginalLayer = {layer, level or 0}
        end
        icon:SetDrawLayer("ARTWORK", 0)
    elseif icon.wimMaxOriginalLayer then
        icon:SetDrawLayer(unpack(icon.wimMaxOriginalLayer))
        icon.wimMaxOriginalLayer = nil
    end
end)
