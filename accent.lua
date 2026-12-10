local _, addon = ...
if not addon.hasWIM then return end
local path = "Interface\\AddOns\\WIM_Max\\Textures\\"
local bronze = {138/255, 121/255, 88/255}
local pieces = {"tl", "tr", "bl", "br", "t", "b", "l", "r", "bg"}
local windows = setmetatable({}, {__mode = "k"})

local function database()
    if type(WIMMaxDB) ~= "table" then WIMMaxDB = {} end
    return WIMMaxDB
end

local function tint(texture, color)
    if not texture then return end
    texture:SetDesaturated(color ~= nil)
    if color then
        texture:SetVertexColor(unpack(color))
    else
        texture:SetVertexColor(1, 1, 1)
    end
end

local function addInputSlices(layer, file, drawLayer, borderOnly, crop)
    local art = addon.maxTextboxArt
    local x1, x2, y1, y2 = 0, art.size, art.top - 1, art.bottom + 1
    if crop then x1, x2, y1, y2 = unpack(crop) end
    -- Match the full native corner tiles, including their transparent pixels,
    -- so the right stroke samples at the same screen position after wrapping.
    local cols = {
        {"LEFT", x1 * art.scaleX, x1}, {"LEFT", 64 * art.scaleX, 64},
        {"RIGHT", -64 * art.scaleX, art.size - 64}, {"RIGHT", (x2 - art.size) * art.scaleX, x2},
    }
    local cap = 7 * art.scaleY
    local rows = {
        {"TOP", (art.top - y1) * art.scaleY, y1}, {"TOP", -cap, art.top + 7},
        {"BOTTOM", cap, art.bottom - 7}, {"BOTTOM", (art.bottom - y2) * art.scaleY, y2},
    }
    local slices = {}
    for y = 1, 3 do
        local top, bottom = rows[y], rows[y + 1]
        for x = 1, 3 do
            if not borderOnly or x ~= 2 or y ~= 2 then
                local left, right = cols[x], cols[x + 1]
                local tex = layer:CreateTexture(nil, drawLayer)
                tex:SetTexture(path .. file)
                tex:SetTexCoord(left[3]/art.size, right[3]/art.size, top[3]/art.size, bottom[3]/art.size)
                tex:SetPoint("TOPLEFT", layer, top[1] .. left[1], left[2], top[2])
                tex:SetPoint("BOTTOMRIGHT", layer, bottom[1] .. right[1], right[2], bottom[2])
                slices[#slices + 1] = tex
            end
        end
    end
    return slices
end

local function tintEdges(edges, r, g, b, alpha)
    for _, edge in ipairs(edges) do edge:SetVertexColor(r, g, b, alpha) end
end

local function focusMode(win, focused)
    if focused and addon.SkinFamily() == "WIM Max" and database().highlightTextbox ~= false then
        return win.wimMaxExpandedInput and "expanded" or "single"
    end
end

local function updateFocus(win, focused)
    local widgets = win.widgets
    local box = widgets.msg_box
    if focused == nil then focused = box and box:HasFocus() end
    local mode = focusMode(win, focused)
    win.wimMaxFocusMode = mode
    local c = database().accent or bronze
    local r, g, b = 0.22 + 0.78*c[1], 0.22 + 0.78*c[2], 0.22 + 0.78*c[3]
    local expanded = win.wimMaxExpandedFocusLayer
    if mode == "expanded" then
        if not expanded then
            local background = win.wimMaxExpandedBackground
            expanded = CreateFrame("Frame", nil, background)
            expanded:EnableMouse(false)
            expanded:SetAllPoints(background)
            addInputSlices(expanded, "textbox_focus_fill.png", "BACKGROUND")
            expanded.edges = addInputSlices(expanded, "textbox_focus.png", "OVERLAY", true)
            win.wimMaxExpandedFocusLayer = expanded
        end
        tintEdges(expanded.edges, r, g, b, 0.90)
        expanded:Show()
    elseif expanded then
        expanded:Hide()
    end
    local layer = win.wimMaxFocusLayer
    if mode ~= "single" then
        if layer then layer:Hide() end
        if win.wimMaxFocusFills then
            for _, fill in pairs(win.wimMaxFocusFills) do fill:Hide() end
        end
        return
    end
    if not layer then
        layer = CreateFrame("Frame", nil, win)
        layer:SetAllPoints(win)
        layer:EnableMouse(false)
        win.wimMaxFocusFills = {}
        win.wimMaxFocusLayer = layer
    end
    layer:SetFrameLevel(math.max(box:GetFrameLevel(), widgets.Backdrop:GetFrameLevel()) + 1)
    layer:Show()
    -- In multiline mode only the text scrolls. Shade the whole input row.
    local fillParent = win.wimMaxInputView or box
    for _, key in ipairs({"bl", "b", "br"}) do
        local tile = widgets.Backdrop[key]
        if tile then
            local fill = win.wimMaxFocusFills[key]
            if not fill then
                fill = fillParent:CreateTexture(nil, "BACKGROUND")
                fill:SetAllPoints(tile)
                fill:SetTexture(path .. "textbox_focus_fill.png")
                win.wimMaxFocusFills[key] = fill
            elseif fill:GetParent() ~= fillParent then
                fill:SetParent(fillParent)
                fill:SetAllPoints(tile)
            end
            fill:SetTexCoord(tile:GetTexCoord())
            fill:Show()
            local edge = tile.wimMaxFocus
            if not edge then
                edge = layer:CreateTexture(nil, "OVERLAY")
                edge:SetBlendMode("BLEND")
                edge:SetAllPoints(tile)
                edge:SetTexture(path .. "textbox_focus.png")
                tile.wimMaxFocus = edge
            end
            edge:SetTexCoord(tile:GetTexCoord())
            edge:SetVertexColor(r, g, b, 0.90)
            edge:Show()
        end
    end
end

function addon.SyncExpandedArtwork(win)
    local suffix = win.wimMaxExpandedInput and "_expanded.png" or ".png"
    local custom = database().accent
    if win.wimMaxExpandedInput then
        local background = win.wimMaxExpandedBackground
        local draft = win.wimMaxExpandedDraftBorder
        if not background.edges then
            -- The interior of accent_base is transparent at its rounded corners.
            local art = addon.maxTextboxArt
            local interior = {art.left + 4, art.right - 4, art.top + 2, art.bottom - 1}
            addInputSlices(background, "accent_base.png", "BACKGROUND", false, interior)
            background.edges = addInputSlices(background, "accent_mask.png", "BORDER", true)
            draft.edges = addInputSlices(draft, "textbox_focus.png", "OVERLAY", true)
        end
        -- The resting bronze stroke is (131,117,93) over a 242-gray tint mask.
        local r, g, b = 131/242, 117/242, 93/242
        if custom then r, g, b = unpack(custom) end
        tintEdges(background.edges, r, g, b, 1)
    end
    for _, key in ipairs({"bl", "b", "br"}) do
        local tile = win.widgets.Backdrop[key]
        if tile then
            tile:SetTexture(path .. (custom and "accent_base" or "aragorn_r8") .. suffix)
            if custom and tile.wimMaxMask then tile.wimMaxMask:SetTexture(path .. "accent_mask" .. suffix) end
        end
    end
end

function addon.SyncTextboxFocus(win)
    local box = win.widgets.msg_box
    if box and win.wimMaxFocusMode ~= focusMode(win, box:HasFocus()) then updateFocus(win) end
end

local presenceColors = {
    online = {0.20, 0.84, 0.28}, afk = {1, 0.79, 0.12},
    dnd = {0.94, 0.19, 0.16}, offline = {0.52, 0.52, 0.52},
}

addon.presenceColors = presenceColors

local interfaceVersion = select(4, GetBuildInfo())
local localForever = interfaceVersion >= 16000 and interfaceVersion < 20000
local function wowEdition(project)
    if project and project ~= 0 then
        if project == WOW_PROJECT_MAINLINE then return "WoW Retail" end
        if localForever and project == WOW_PROJECT_ID then return "WoW Forever" end
    end
    return "WoW"
end
-- A character whisper and a Battle.net whisper are separate WIM windows.
-- Match the active game character before using Battle.net as a presence source.
local characterGames = {}
local offlineTitleFriends = {}
local indexedAt
local function characterKey(name, realm)
    if not name or name == "" then return end
    local base, suffix = name:match("^([^-]+)%-(.+)$")
    realm = suffix or realm
    if not realm or realm == "" then return end
    return (base or name):lower() .. "@" .. realm:lower():gsub("[%s%-']", "")
end

-- Forever can give the same unqualified whisper target in the window and roster
-- even when GetRealmName() is empty. Battle.net game sessions still need a realm.
local function whisperKey(name)
    if WIM.IsSecretValue and WIM.IsSecretValue(name) then return end
    if type(name) ~= "string" or name == "" then return end
    return characterKey(name, GetRealmName()) or name:lower()
end

local function friendGame(name)
    local now = math.floor(GetTime())
    if indexedAt ~= now then
        indexedAt = now
        wipe(characterGames)
        wipe(offlineTitleFriends)
        for index = 1, BNGetNumFriends() do
            local account = C_BattleNet.GetFriendAccountInfo(index)
            local function record(game)
                if not game or not game.isOnline or game.clientProgram ~= "WoW" then return end
                if game.wowProjectID and game.wowProjectID ~= 0 and game.wowProjectID ~= WOW_PROJECT_ID then return end
                local key = characterKey(game.characterName, game.realmName)
                if key then characterGames[key] = game end
            end
            local primary = account and account.gameAccountInfo
            if account and (account.isOnline == false or
                (account.isOnline == nil and primary and primary.isOnline == false)) then
                -- Forever can open a title friend as a character whisper.
                -- A BattleTag or a custom display name is not a character identity.
                local bnet = WIM.utils.bnet
                local id = account.bnetAccountID
                local target = bnet.GetBNTitleFriendTarget and bnet.GetBNTitleFriendTarget(id)
                local key = whisperKey(target)
                if not key and bnet.IsBNCharacterNamedFriend and bnet.IsBNCharacterNamedFriend(id) then
                    local name = account.accountName
                    if not (WIM.IsSecretValue and WIM.IsSecretValue(name)) and type(name) == "string" then
                        key = characterKey(name, GetRealmName())
                    end
                end
                if key then offlineTitleFriends[key] = true end
            end
            if account and account.isOnline ~= false then
                record(primary)
                if C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendGameAccountInfo then
                    for slot = 1, C_BattleNet.GetFriendNumGameAccounts(index) or 0 do
                        record(C_BattleNet.GetFriendGameAccountInfo(index, slot))
                    end
                end
            end
        end
    end
    local key = whisperKey(name)
    return characterGames[key], offlineTitleFriends[key]
end

local function guildPresence(name)
    if not name or not IsInGuild() then return end
    local guild = WIM.lists and WIM.lists.guild
    local index = guild and guild[Ambiguate(name, "none")]
    if not index then return end

    -- WIM caches the row number. A roster update can put another member there.
    local member, _, _, _, _, _, _, _, online, flags, _, _, _, mobile = GetGuildRosterInfo(index)
    if WIM.HasAnySecretValues and WIM.HasAnySecretValues(member, online, flags, mobile) then return end
    if not member or mobile then return end
    local key = whisperKey(name)
    if not key or key ~= whisperKey(member) then return end
    if online == false then return "offline" end
    if online then
        if flags == 1 then return "afk" end
        if flags == 2 then return "dnd" end
        return "online"
    end
end

local function getPresence(win)
    if win.isBN then
        local id = win.bn and win.bn.id
        local info = id and C_BattleNet.GetAccountInfoByID(id)
        if info then
            local game = info.gameAccountInfo
            if info.isOnline == false or (info.isOnline == nil and game and game.isOnline == false) then return "offline" end
            local inWoW = game and game.isOnline and game.clientProgram == "WoW"
            if inWoW then
                if game.isGameBusy then return "dnd", wowEdition(game.wowProjectID) end
                if game.isGameAFK then return "afk", wowEdition(game.wowProjectID) end
            end
            if info.isDND then return "dnd", "Battle.net" end
            if info.isAFK then return "afk", "Battle.net" end
            if inWoW then return "online", wowEdition(game.wowProjectID) end
            if info.isOnline or (game and game.isOnline) then return "online", "Battle.net" end
        end
        if win.online == false then return "offline" end
        return nil
    else
        local friend = win.theUser and C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(win.theUser)
        if friend and friend.connected == false then
            win.wimMaxReplyStatus = nil
            return "offline"
        end
        if friend and friend.connected then
            if friend.dnd then return "dnd" end
            if friend.afk then return "afk" end
            return "online"
        end
        local game, offline = friendGame(win.theUser)
        if game then
            if game.isGameBusy then return "dnd" end
            if game.isGameAFK then return "afk" end
            return "online"
        end
        local status = guildPresence(win.theUser)
        if not status and (offline or win.online == false) then status = "offline" end
        if status then
            if status == "offline" then win.wimMaxReplyStatus = nil end
            return status
        end
        if win.wimMaxReplyUser == win.theUser and win.wimMaxReplyStatus then return win.wimMaxReplyStatus end
    end
    -- WIM initializes a newly opened whisper to online, even before a reply.
end

local gameLabels = {online = "Online", afk = "AFK", dnd = "DND"}
local bnLabels = {online = "Online (Battle.net)", afk = "Away (Battle.net)", dnd = "Busy (Battle.net)"}
local function presenceLabel(status, source)
    if status == "offline" then return "Offline" end
    if not status then return "Status unknown" end
    if source == "Battle.net" then return bnLabels[status] end
    return gameLabels[status] .. " (" .. (source or (localForever and "WoW Forever" or "WoW")) .. ")"
end

local presenceWindows = setmetatable({}, {__mode = "k"})
local statusTooltipOffsets = {
    ["WIM Classic"] = -4, -- Four transparent rows above the title bar.
    ["WIM Modern"] = 4,
    ["WIM Max"] = 1,
}

-- Use the portrait's right edge and the window's top edge for both tooltips.
function addon.GetStatusTooltipAnchor(win)
    local anchor = win.wimMaxStatusTooltipAnchor
    if not anchor then
        anchor = CreateFrame("Frame", nil, win)
        anchor:EnableMouse(false)
        anchor:SetPoint("BOTTOMRIGHT", win.widgets.class_icon, "BOTTOMRIGHT")
        win.wimMaxStatusTooltipAnchor = anchor
    end
    local top = addon.maxPortraitTopOffset + (statusTooltipOffsets[addon.SkinFamily()] or 0)
    if anchor.topOffset ~= top then
        anchor:SetPoint("TOPLEFT", win, "TOPLEFT", 0, top)
        anchor.topOffset = top
    end
    return anchor
end

local function applyOfflinePortrait(win)
    if not win.wimMaxOfflinePortrait then return end
    local icon = win.widgets.class_icon
    icon:SetTexture(path .. "presence_offline.png", "CLAMP", "CLAMP", "LINEAR")
    icon:SetTexCoord(0, 1, 0, 1)
end

local function setOfflinePortrait(win, show)
    if show then
        if not win.wimMaxPortraitHook then
            hooksecurefunc(win, "UpdateIcon", applyOfflinePortrait)
            win.wimMaxPortraitHook = true
        end
        win.wimMaxOfflinePortrait = true
        applyOfflinePortrait(win)
    elseif win.wimMaxOfflinePortrait then
        win.wimMaxOfflinePortrait = nil
        win:UpdateIcon()
    end
end

local function updatePresence(win)
    local border = win.wimMaxPresence
    local icon = win.widgets.class_icon
    if not presenceWindows[win] or win.type ~= "whisper" or not icon then
        setOfflinePortrait(win, false)
        if border then border:Hide() end
        return
    end
    local tipAnchor = addon.GetStatusTooltipAnchor(win)
    if not border then
        border = CreateFrame("Frame", nil, icon:GetParent())
        win.wimMaxPresence = border
        border.ring = border:CreateTexture(nil, "OVERLAY")
        border.ring:SetAllPoints()
        border.ring:SetTexture(path .. "contact_ring.png", "CLAMP", "CLAMP", "LINEAR")
        border.dot = border:CreateTexture(nil, "OVERLAY")
        border.dot:Hide()
        border.parentWindow = win
        border:EnableMouse(false)
        border:SetAllPoints(icon)
        border.ring:ClearAllPoints()
        border.ring:SetPoint("TOPLEFT", border, "TOPLEFT", 8, -8)
        border.ring:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -8, 8)
        local function dismiss(self)
            if GameTooltip:IsOwned(tipAnchor) then GameTooltip:Hide() end
            self.hovered = false
        end
        border:SetScript("OnHide", dismiss)
        local elapsedHover = 0
        border:SetScript("OnUpdate", function(self, elapsed)
            if self.dot:IsShown() then
                local brightness = win:GetAlpha()
                local fade = win.animators and win.animators.fade
                if fade and fade:IsPlaying() then
                    local animation = fade.animation
                    local start = animation:GetFromAlpha()
                    brightness = start + (animation:GetToAlpha() - start) * fade:GetProgress()
                end
                if self.dotBrightness ~= brightness then
                    self.dotBrightness = brightness
                    self.dot:SetVertexColor(brightness, brightness, brightness, brightness > 0 and 1 or 0)
                end
            end
            elapsedHover = elapsedHover + elapsed
            if elapsedHover < 0.06 then return end
            elapsedHover = 0
            if self:IsMouseOver() then
                local focus = GetMouseFoci and GetMouseFoci()[1] or (GetMouseFocus and GetMouseFocus())
                while focus and focus ~= win and focus.parentWindow ~= win do
                    focus = focus.GetParent and focus:GetParent()
                end
                if focus then
                    if not GameTooltip:IsOwned(tipAnchor) then
                        GameTooltip:SetOwner(tipAnchor, "ANCHOR_RIGHT")
                        GameTooltip:SetText(presenceLabel(getPresence(win)))
                        GameTooltip:Show()
                    end
                    self.hovered = true
                    return
                end
            end
            if self.hovered then dismiss(self) end
        end)
        if win.AddEventMessage then
            hooksecurefunc(win, "AddEventMessage", function(self, _, _, _, event, _, _, _, _, _, flags)
                if self.isBN then return end
                if event == "CHAT_MSG_WHISPER_INFORM" then
                    if self.wimMaxReplyUser ~= self.theUser or not self.wimMaxReplyStatus then
                        self.wimMaxReplyUser, self.wimMaxReplyStatus = self.theUser, "online"
                    end
                elseif event == "CHAT_MSG_AFK" or event == "CHAT_MSG_DND" or event == "CHAT_MSG_WHISPER" then
                    self.wimMaxReplyUser = self.theUser
                    self.wimMaxReplyStatus = (event == "CHAT_MSG_DND" or flags == "DND") and "dnd"
                        or (event == "CHAT_MSG_AFK" or flags == "AFK") and "afk" or "online"
                end
            end)
        end
    end
    local skin = addon.SkinFamily()
    local status, source = getPresence(win)
    setOfflinePortrait(win, status == "offline" and skin == "WIM Max" and database().presenceBorder ~= false)
    border:SetShown(icon:IsShown())
    local label = presenceLabel(status, source)
    if GameTooltip:IsOwned(tipAnchor) and border.label ~= label then GameTooltip:SetText(label) end
    border.label = label
    if status and database().presenceBorder ~= false then
        if border.status ~= status then
            border.ring:SetVertexColor(unpack(presenceColors[status]))
            border.status = status
        end
        local native = skin ~= "WIM Max"
        -- Keep the dot solid over the portrait and express the window fade through its tint.
        if border.ignoreFade ~= native then
            border:SetIgnoreParentAlpha(native)
            border.ignoreFade = native
        end
        local parent = native and win or icon:GetParent()
        if border:GetParent() ~= parent then
            border:SetParent(parent)
            border:SetAllPoints(icon)
        end
        if native then
            local level = icon:GetParent():GetFrameLevel() + 1
            if border:GetFrameLevel() ~= level then border:SetFrameLevel(level) end
        end
        border.ring:SetShown(not native)
        border.dot:SetShown(native)
        if native then
            local modern = skin == "WIM Modern"
            local compact = WIM.GetSelectedSkin().title == "WIM Modern - Compact"
            local size = modern and not compact and 16 or 12
            local offset = modern and 0.33 or 0.25
            border.dot:SetSize(size, size)
            local nudge = compact and 1 or 0
            border.dot:SetPoint("CENTER", icon, "CENTER", icon:GetWidth() * offset + nudge, -icon:GetHeight() * offset - nudge)
            border.dot:SetTexture(path .. "dot_" .. status .. ".png")
        end
    else
        border.dot:Hide()
        border.ring:Hide()
    end
end

local ticker = CreateFrame("Frame")
local elapsedTime = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
    elapsedTime = elapsedTime + elapsed
    if elapsedTime < 1 then return end
    elapsedTime = 0
    for win in pairs(presenceWindows) do
        if win:IsVisible() then updatePresence(win) end
    end
end)

local function setupDraft(win, supported)
    local box = win.widgets.msg_box
    if not box then return end
    local button = win.wimMaxDraftButton
    if not button and supported then
        local overlay = CreateFrame("Frame", nil, box)
        overlay:SetAllPoints(box)
        overlay:SetFrameLevel(math.max(box:GetFrameLevel(), win.widgets.Backdrop:GetFrameLevel()) + 4)
        overlay:EnableMouse(false)
        button = CreateFrame("Button", nil, overlay)
        win.wimMaxDraftButton = button
        button.parentWindow = win
        button:SetSize(22, 18)
        button:SetPoint("RIGHT", box, "RIGHT", 4, 1)
        button:SetNormalTexture(path .. "send.tga")
        local icon = button:GetNormalTexture()
        icon:ClearAllPoints()
        icon:SetPoint("CENTER")
        icon:SetSize(15, 15)
        local separator = button:CreateTexture(nil, "OVERLAY")
        separator:SetSize(1, 13)
        separator:SetPoint("RIGHT", button, "LEFT", -1, 0)
        separator:SetColorTexture(0.65, 0.53, 0.34, 0.32)

        local maxEdges = {}
        for _, key in ipairs({"bl", "b", "br"}) do
            local tile = win.widgets.Backdrop[key]
            if tile then
                local edge = overlay:CreateTexture(nil, "OVERLAY")
                maxEdges[#maxEdges + 1] = edge
                edge:SetAllPoints(tile)
                edge:SetTexture(path .. "textbox_focus.png")
                edge:SetTexCoord(tile:GetTexCoord())
                edge:SetVertexColor(1, 0.79, 0.43, 0.9)
            end
        end
        local picker = addon.CreateEmoticonButton(win, box, button, separator)
        local _, baseRight = box:GetTextInsets()
        local lastText, changedAt
        -- Reserve button space only when the skin or picker setting changes.
        -- Typing, cursor movement and the scroll ticker must never lay out the EditBox.
        local layoutFamily, layoutEnabled, layoutView, appliedRight
        local inputLayout, layoutClassic = addon.AttachInputLayout(win, box, button, separator, picker)
        local appliedTop, baseTop
        local layoutWrapped
        local function layout()
            local family = addon.SkinFamily()
            if not family and layoutFamily then
                local draft = box:GetText() or ""
                local plain = addon.EmoticonMessageText(draft)
                if plain ~= draft then box:SetText(plain) end
            end
            local max = family == "WIM Max"
            local enabled = win.type == "whisper" and family ~= nil and addon.Option("showEmoticons")
                and WIM.GetEmotes ~= nil and WIM.GetEmoteTexture ~= nil
            -- Classic scrolls a single-line EditBox. Reserve a real column
            -- outside its right edge so its native caret scrolls with the text.
            local leavingMaxForClassic = layoutFamily == "WIM Max" and family == "WIM Classic"
            inputLayout(enabled)
            local input = win.wimChrome and win.wimChrome.input
            local wrapped = family == "WIM Modern" and win.wimBoxInScroll and input and input.scroll
            if wrapped then
                local gap = enabled and 37 or 15
                wrapped:SetPoint("BOTTOMRIGHT", input, "BOTTOMRIGHT", -gap, 6)
                local width = wrapped:GetWidth()
                if width > 0 and math.abs(box:GetWidth() - width) > 0.1 then box:SetWidth(width) end
            end
            picker:update(family, enabled)
            if family == "WIM Classic" then layoutClassic(enabled) end
            if family == layoutFamily and enabled == layoutEnabled and layoutView == win.wimMaxInputView and layoutWrapped == wrapped then return end
            layoutWrapped = wrapped
            layoutFamily, layoutEnabled, layoutView = family, enabled, win.wimMaxInputView
            local l, r, t, b = box:GetTextInsets()
            if appliedRight == nil or math.abs(r - appliedRight) > 1 / box:GetEffectiveScale() then
                baseRight = r
            end
            local right = baseRight + (max and 21 or 0) + (enabled and family ~= "WIM Classic" and 22 or 0)
            if layoutView or wrapped then right = baseRight end
            if appliedTop == nil or math.abs(t - appliedTop) > 0.01 then baseTop = t end
            local top = baseTop + (max and not layoutView and 4 or 0)
            if math.abs(right - r) > 0.01 or math.abs(top - t) > 0.01 then
                box:SetTextInsets(l, right, top, b)
            end
            appliedTop = select(3, box:GetTextInsets())
            appliedRight = select(2, box:GetTextInsets())
            if leavingMaxForClassic then
                -- Reflow the existing draft after restoring the native single-line width.
                local text, cursor = box:GetText(), box:GetCursorPosition()
                if text and text ~= "" then
                    box:SetText("")
                    box:SetText(text)
                    box:SetCursorPosition(cursor)
                end
                if win.wimMaxFooter then win.wimMaxFooter() end
            end
        end
        button.layout = layout
        box:HookScript("OnShow", layout)
        box:HookScript("OnHide", function() picker:Hide() end)
        local baseAlpha, appliedAlpha
        local function pulseText()
            local r, g, b, a = box:GetTextColor()
            if appliedAlpha == nil or math.abs(a - appliedAlpha) > 0.006 then baseAlpha = a end
            local phase = (GetTime() - changedAt - addon.Option("draftDelay")) * math.pi
            appliedAlpha = baseAlpha * (0.80 + 0.20 * math.cos(phase))
            box:SetTextColor(r, g, b, appliedAlpha)
        end
        -- Tint opaque strokes so the static skin border cannot shine through at the trough.
        local pulseStarted
        local function pulseMax()
            local elapsed = GetTime() - pulseStarted
            -- Crossfade from the resting artwork before the first rise.
            local mix = math.min(1, elapsed / 0.3)
            mix = mix * mix * (3 - 2 * mix)
            local phase = math.max(0, elapsed - 0.3) * math.pi / 1.4
            local brightness = 0.69 - 0.31 * math.cos(phase)
            local iconBrightness = 1 + (brightness - 1) * mix
            icon:SetVertexColor(iconBrightness, 0.83 * iconBrightness, 0.55 * iconBrightness, 1)
            separator:SetAlpha(iconBrightness)
            local r, g, b = brightness, 0.83 * brightness, 0.55 * brightness
            local edges = win.wimMaxExpandedInput and win.wimMaxExpandedDraftBorder.edges or maxEdges
            tintEdges(edges, r, g, b, mix)
        end
        local function stopTextPulse()
            overlay:SetScript("OnUpdate", nil)
            if appliedAlpha then
                local r, g, b, a = box:GetTextColor()
                if math.abs(a - appliedAlpha) <= 0.006 then box:SetTextColor(r, g, b, baseAlpha) end
                appliedAlpha = nil
            end
        end
        local reminderTimer, scheduledAt
        local function refresh()
            local family = addon.SkinFamily()
            local max = family == "WIM Max"
            local native = win.type == "whisper" and (family == "WIM Classic" or family == "WIM Modern")
            local text = (max or native) and (box:IsVisible() or addon.IsBackgroundTab(win)) and box:GetText() or ""
            local ready = text:find("%S") ~= nil
            local now = GetTime()
            if text ~= lastText then
                lastText = text
                changedAt = ready and now or nil
            end
            local deadline = changedAt and addon.Option("draftBorder") and changedAt + addon.Option("draftDelay")
            local blink = deadline and now >= deadline
            -- One pending check per window. If typing postpones the deadline,
            -- the existing timer wakes up and schedules the remaining delay.
            if reminderTimer and (not deadline or blink or deadline < scheduledAt) then
                reminderTimer:Cancel()
                reminderTimer, scheduledAt = nil, nil
            end
            if deadline and not blink and not reminderTimer then
                scheduledAt = deadline
                reminderTimer = C_Timer.NewTimer(deadline - now, function()
                    reminderTimer, scheduledAt = nil, nil
                    refresh()
                end)
            end
            button:SetShown(max)
            separator:SetShown(max)
            button:SetEnabled(ready)
            icon:SetVertexColor(1, 0.83, 0.55, ready and 1 or 0.35)
            if win.wimMaxExpandedDraftBorder then
                win.wimMaxExpandedDraftBorder:SetShown(max and win.wimMaxExpandedInput and blink or false)
            end
            for _, edge in ipairs(maxEdges) do edge:SetShown(max and not win.wimMaxExpandedInput and blink or false) end
            if appliedAlpha and not (native and blink) then stopTextPulse() end
            local tick = blink and (max and pulseMax or native and pulseText) or nil
            if overlay:GetScript("OnUpdate") ~= tick then overlay:SetScript("OnUpdate", tick) end
            if tick == pulseMax then
                pulseStarted = pulseStarted or GetTime()
                pulseMax()
            else
                pulseStarted = nil
                separator:SetAlpha(1)
            end
        end
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Send message")
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:SetScript("OnClick", function()
            local enter = box:GetScript("OnEnterPressed")
            if enter and box:GetText():find("%S") then
                box:SetFocus()
                enter(box)
            end
        end)
        box:HookScript("OnTextChanged", refresh)
        box:HookScript("OnShow", refresh)
        box:HookScript("OnHide", refresh)
        button.refresh = refresh
    end
    if button then
        button.layout()
        button.refresh()
    end
end

local function paint(win)
    local active = addon.SkinFamily() == "WIM Max"
    local title = addon.SkinFamily()
    presenceWindows[win] = win.type == "whisper" and (active or title == "WIM Classic" or title == "WIM Modern") or nil
    if presenceWindows[win] and not win.wimMaxPresenceHooked then
        win.wimMaxPresenceHooked = true
        win:HookScript("OnShow", updatePresence)
        if win.UpdateIcon then hooksecurefunc(win, "UpdateIcon", updatePresence) end
    end
    updatePresence(win)
    setupDraft(win, active or presenceWindows[win])
    if not active and not windows[win] then return end
    windows[win] = active or nil
    local color = active and database().accent or nil
    local widgets = win.widgets
    local box = widgets.msg_box
    if active and box and not box.wimMaxFocusHooked then
        box.wimMaxFocusHooked = true
        box:HookScript("OnEditFocusGained", function() updateFocus(win, true) end)
        box:HookScript("OnEditFocusLost", function() updateFocus(win, false) end)
    end
    updateFocus(win)
    for _, key in ipairs(pieces) do
        local tile = widgets.Backdrop[key]
        if tile then
            local mask = tile.wimMaxMask
            if color then
                if not mask then
                    local layer, level = tile:GetDrawLayer()
                    mask = tile:GetParent():CreateTexture(nil, layer, nil, math.min(7, (level or 0) + 1))
                    tile.wimMaxMask = mask
                    mask:SetAllPoints(tile)
                    mask:SetTexture(path .. "accent_mask.png")
                end
                tile:SetTexture(path .. "accent_base.png")
                mask:SetTexCoord(tile:GetTexCoord())
                mask:SetVertexColor(unpack(color))
                mask:Show()
            elseif mask then
                mask:Hide()
                if active then tile:SetTexture(path .. "aragorn_r8.png") end
            end
        end
    end
    if active then addon.SyncExpandedArtwork(win) end
    for _, key in ipairs({"close", "scroll_up", "scroll_down"}) do
        local btn = widgets[key]
        if btn then
            tint(btn:GetNormalTexture(), color)
            tint(btn:GetPushedTexture(), color)
            tint(btn:GetHighlightTexture(), color)
            tint(btn:GetDisabledTexture(), color)
        end
    end
    local bar = win.wimMaxScrollSlider
    if bar then
        tint(bar:GetThumbTexture(), color)
        if color then
            bar.wimMaxTrack:SetColorTexture(color[1], color[2], color[3], 0.95)
            bar.wimMaxLowerTrack:SetColorTexture(color[1], color[2], color[3], 0.95)
        else
            bar.wimMaxTrack:SetColorTexture(0.48, 0.40, 0.28, 0.95)
            bar.wimMaxLowerTrack:SetColorTexture(0.48, 0.40, 0.28, 0.95)
        end
    end
end

hooksecurefunc(WIM, "ApplySkinToWindow", paint)
if WIM.LayoutThemedInput then
    hooksecurefunc(WIM, "LayoutThemedInput", function(win)
        if addon.SkinFamily() == "WIM Modern" and win.wimMaxDraftButton then
            win.wimMaxDraftButton.layout()
        end
    end)
end


function addon.ApplyOptions()
    if addon.RefreshRosterRings then addon.RefreshRosterRings() end
    addon.RefreshWindowAlerts()
    addon.RefreshNativeHeaders()
    for win in pairs(presenceWindows) do
        if not windows[win] then
            updatePresence(win)
            if win.wimMaxDraftButton then
                win.wimMaxDraftButton.layout()
                win.wimMaxDraftButton.refresh()
            end
        end
    end
    for win in pairs(windows) do
        paint(win)
        addon.RefreshHeaderLayout(win)
        if win.wimMaxRefreshAlert then win.wimMaxRefreshAlert() end
    end
end
