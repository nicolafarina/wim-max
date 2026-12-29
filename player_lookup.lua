local _, addon = ...
if not addon.hasWIM then return end

local WIM = WIM
local friends = C_FriendList
local iconFile = "Interface\\AddOns\\WIM_Max\\Textures\\player_lookup.tga"
local noGuildTag = "|TInterface\\AddOns\\WIM_Max\\Textures\\no_guild.tga:%d:%d:0:%d:128:32:0:128:0:24|t "
local diameter, gap = 16, 4
local pending, retryAt = nil, 0
local nativeQuery
local whoEvent = "WHO_LIST_UPDATE"
local listener = CreateFrame("Frame")

local function restricted(value)
    return WIM.IsSecretValue and WIM.IsSecretValue(value)
end

-- A player can legitimately be guildless. Use the level as the signal that
-- WIM already has details, whether from the group, guild, Battle.net or /who.
local function needsLookup(win, status)
    if addon.WindowKind(win) ~= "whisper" or win.isBN or win.isGM or status == "offline" then return false end
    local name, level = win.theUser, win.level
    if restricted(name) or restricted(level) then return false end
    if type(name) ~= "string" or not name:match("^[^-]+") or name:find('[%c|"]') then return false end
    return (tonumber(level) or 0) <= 0
end

-- WIM can return a color wrapper and a nonzero width for an empty line.
local function emptyDetails(info)
    local text = info:GetText()
    if restricted(text) then return false end
    return not text or not text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("%S")
end

-- A standalone button follows the name. Once details arrive, keep it
-- beside the text, inside the space reserved even on a narrow window.
function addon.PositionPlayerLookup(win)
    local button = win.wimMaxLookup
    if not button or not button:IsShown() then return end
    local info = win.widgets.char_info
    local family = addon.SkinFamily()
    if not family then return end
    button:ClearAllPoints()
    if family ~= "WIM Classic" and emptyDetails(info) then
        if family == "WIM Modern" then
            -- The title follows the available header space as controls change.
            -- Take only the vertical distance from the active skin's geometry.
            local widgets = WIM.GetSelectedSkin().message_window.widgets
            local row = widgets.char_info.points
            local dy = (row[1][5] + row[2][5]) / 2 - widgets.from.points[1][5]
            button:SetPoint("CENTER", win.widgets.from, "CENTER", 0, dy)
        else
            -- Keep the hit area fixed when adjusting the artwork in Max.
            button:SetPoint("LEFT", info, "TOPLEFT", -1.5, -6)
        end
        return
    end
    local room = math.max(0, info:GetWidth() or 0)
    local width = math.min(room, info:GetUnboundedStringWidth() or 0)
    local x = width > 0 and width + gap or 0
    if family ~= "WIM Max" then
        x = (room + width) / 2 + (width > 0 and gap or gap / 2)
    end
    if family == "WIM Modern" then
        button:SetPoint("LEFT", info, "LEFT", x, 0)
    else
        local _, h = info:GetFont()
        button:SetPoint("LEFT", info, "TOPLEFT", x, -math.floor((h or 10) / 2 + 1))
    end
end

local function fitDetails(win, button, family, show)
    local inset = show and diameter + gap or 0
    win.wimMaxLookupInset = inset
    if family == "WIM Max" then
        addon.RefreshHeaderLayout(win)
        return
    end
    if not family then return end

    local info = win.widgets.char_info
    local points = WIM.GetSelectedSkin().message_window.widgets.char_info.points
    info:ClearAllPoints()
    if family == "WIM Classic" and show then
        -- Classic normally uses one unbounded TOP anchor. Limit both sides
        -- while the button is present, leaving the portrait clear.
        button.wrap = info:CanWordWrap()
        button.justify = info:GetJustifyH()
        info:SetPoint("TOPLEFT", win, "TOPLEFT", 54, points[1][5])
        info:SetPoint("TOPRIGHT", win, "TOPRIGHT", -54 - inset, points[1][5])
        info:SetWordWrap(false)
        info:SetJustifyH("CENTER")
    else
        for _, p in ipairs(points) do
            local x = p[4] or 0
            if p[1]:find("RIGHT") then x = x - inset end
            info:SetPoint(p[1], win, p[3], x, p[5] or 0)
        end
        if family == "WIM Classic" and button.justify then
            info:SetWordWrap(button.wrap)
            info:SetJustifyH(button.justify)
        end
        if family == "WIM Modern" and WIM.LayoutThemedHeader then WIM.LayoutThemedHeader(win) end
    end
    if show then addon.PositionPlayerLookup(win) end
end

local function tint(button)
    if button.hover then button.icon:SetVertexColor(1, 0.82, 0.24)
    elseif button.busy then button.icon:SetVertexColor(1, 0.90, 0.65)
    else button.icon:SetVertexColor(0.82, 0.78, 0.68) end
end

local function tooltip(button)
    local tip = GameTooltip
    local text = "Click to look up level, guild and location."
    if button.busy then
        text = "Looking up player details..."
    elseif not button.window.wimMaxDemo and (pending or GetTime() < retryAt) then
        text = "Please wait a moment before trying again."
    end
    if not tip:IsOwned(button) then
        local lift = addon.SkinFamily() == "WIM Max" and 14 or 0
        tip:SetOwner(button, "ANCHOR_RIGHT", 0, lift)
    elseif button.tipText == text then
        return
    end
    button.tipText = text
    tip:SetText("Player details incomplete", 1, 0.82, 0)
    tip:AddLine(text, 1, 1, 1)
    tip:Show()
end

local function leave(button)
    button.hover = nil
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    tint(button)
end

local function setBusy(button, busy)
    button.busy = busy
    if busy then button.spin:Play() else button.spin:Stop() end
    tint(button)
    if GameTooltip:IsOwned(button) then tooltip(button) end
end

-- Only a unique exact name may update a window. Forever may append a realm
-- to the result even when the whisper itself has none.
local function findResult(name)
    local wanted, realm = name:match("^([^-]+)%-?(.*)$")
    if not wanted then return end
    local found
    local count = friends.GetNumWhoResults()
    if restricted(count) or not count then return end
    for i = 1, count do
        local row = friends.GetWhoInfo(i)
        local full = row and row.fullName
        if not restricted(full) and type(full) == "string" then
            local player, suffix = full:match("^([^-]+)%-?(.*)$")
            if player and player:lower() == wanted:lower()
                and (realm == "" or realm:lower() == suffix:lower()) then
                if found then return end
                found = row
            end
        end
    end
    return found
end

-- WIM also uses "" for unknown guilds (for example, data from the party).
-- Only an explicit empty string in a matched /who row confirms no guild.
local function validResult(row)
    if not row or restricted(row.level) or (tonumber(row.level) or 0) <= 0 then return false end
    if restricted(row.fullGuildName) then return false end
    return not (WIM.HasAnySecretValues and WIM.HasAnySecretValues(row.classStr, row.raceStr, row.area))
end

-- Decorate only the skin's normal details, never a custom RP line or the
-- underlying guild field. Max keeps the entire line when space is limited.
local function syncNoGuild(win, status)
    local old = win.wimMaxNoGuildPrefix
    if not old and not win.wimMaxNoGuildUser then return end
    if addon.WindowKind(win) ~= "whisper" or win.isBN or win.isGM or status == "offline" or win.online == false
        or restricted(win.theUser) or win.theUser ~= win.wimMaxNoGuildUser or win.wimMaxGuildmate
        or restricted(win.guild) or win.guild ~= "" or restricted(win.level) or (tonumber(win.level) or 0) <= 0 then
        win.wimMaxNoGuildUser = nil
    end
    local info = win.widgets.char_info
    if not info or win.wimMaxPacking then return end
    local full = win.wimMaxFullGuildLine or info:GetText()
    if restricted(full) or not full then return end
    local line = full
    if old and full:sub(1, #old) == old then line = full:sub(#old + 1) end
    local prefix
    local family = addon.SkinFamily()
    if win.wimMaxNoGuildUser and family and addon.Option("showNoGuild", win)
        and not restricted(win.race) and not restricted(win.class) then
        local skin = WIM.GetSelectedSkin()
        local style = skin.message_window.widgets.char_info
        if style.format and line == style.format(win, "", win.level, win.race or "", win.class or "") then
            local _, size = info:GetFont()
            -- Compact uses Max's smaller font but Modern's vertical alignment.
            local scale = (family == "WIM Max" or skin.title == "WIM Modern - Compact") and 1.2 or 1.08
            local height = math.floor((size or 10) * scale + 0.5)
            local dy = family == "WIM Modern" and -3 or (family == "WIM Max" and 2 or 1)
            prefix = noGuildTag:format(height, math.floor(height * 128 / 24 + 0.5), dy)
            line = prefix .. line
        end
    end
    win.wimMaxNoGuildPrefix = prefix
    if full ~= line then
        win.wimMaxFullGuildLine = nil
        info:SetText(line)
    end
end

local function recordGuild(win, row)
    win.wimMaxNoGuildUser = row.fullGuildName == "" and win.theUser or nil
    syncNoGuild(win)
end

local function applyResult(win, row)
    if not validResult(row) then return end
    if win.wimMaxReplyUser ~= win.theUser or not win.wimMaxReplyStatus then
        win.wimMaxReplyUser, win.wimMaxReplyStatus = win.theUser, "online"
    end
    win.WhoCallback({
        Name = win.theUser, Online = true, Level = row.level,
        Class = row.classStr or win.class or "", Race = row.raceStr or win.race or "",
        Guild = row.fullGuildName or "", Zone = row.area or win.location or "",
    })
    recordGuild(win, row)
end

-- WIM's own Player Location shortcut can also issue a real /who. Observe
-- its reply without sending a second request or changing Blizzard routing.
local function stopNative(query)
    if nativeQuery ~= query then return end
    nativeQuery = nil
    if not pending then listener:UnregisterEvent(whoEvent) end
end

local function observeNative(win, _, lookup)
    if not lookup or win.type ~= "whisper" or win.isBN or win.isGM or not addon.SkinFamily()
        or restricted(win.theUser) or type(win.theUser) ~= "string" then return end
    local query = { window = win, name = win.theUser }
    nativeQuery = query
    listener:RegisterEvent(whoEvent)
    C_Timer.After(6, function() stopNative(query) end)
end

local function nativeResult(query)
    local row = findResult(query.name)
    if not validResult(row) or row.fullName ~= query.name then
        stopNative(query)
        return
    end
    -- Let WIM finish its own callback regardless of event handler order.
    C_Timer.After(0, function()
        if nativeQuery ~= query then return end
        stopNative(query)
        local win = query.window
        if not restricted(win.theUser) and win.theUser == query.name and not restricted(win.level)
            and win.level == row.level then recordGuild(win, row) end
    end)
end

-- Forever's Who tab belongs to Group Finder and can load after the click.
-- Leave visible panels and other addons alone. Only pause Blizzard's hidden
-- listeners while our own lookup is waiting for its answer.
local watchedPanels = {}
local function pausePanel(request, panel)
    if not panel or panel:IsVisible() or not panel:IsEventRegistered(whoEvent) then return end
    if not watchedPanels[panel] then
        hooksecurefunc(panel, "RegisterEvent", function(self, event)
            -- The UI can register again between SendWho and WHO_LIST_UPDATE.
            if pending and event == whoEvent and pending.paused[self] and not self:IsVisible() then
                self:UnregisterEvent(whoEvent)
            end
        end)
        watchedPanels[panel] = true
    end
    request.paused[panel] = true
    panel:UnregisterEvent(whoEvent)
end

local function pauseWhoPanels(request)
    pausePanel(request, FriendsFrame)
    pausePanel(request, LFGWhoListFrame)
end

-- Blizzard shares one result list across all /who users. Never queue another
-- search or retry it without a click. Release the event even on timeout.
local function finish(request, received)
    if pending ~= request then return end
    pending = nil
    listener:UnregisterEvent("ADDON_LOADED")
    if not nativeQuery then listener:UnregisterEvent(whoEvent) end
    local function restore()
        for panel in pairs(request.paused) do
            if not panel:IsEventRegistered(whoEvent) then panel:RegisterEvent(whoEvent) end
        end
    end
    -- Do not let the restored handlers see the event being dispatched.
    if received then C_Timer.After(0, restore) else restore() end
    if request.routed then
        local open = (LFGWhoListFrame and LFGWhoListFrame:IsVisible()) or (WhoFrame and WhoFrame:IsVisible())
        friends.SetWhoToUi(open or false)
    end
    local button = request.button
    if not button then return end
    setBusy(button, false)
    local win = button.window
    if not received or not button:IsShown() or not addon.SkinFamily() or win.online == false
        or not needsLookup(win, button.status) or win.theUser ~= request.name then return end
    applyResult(win, findResult(request.name))
end

listener:SetScript("OnEvent", function(_, event)
    if event == "ADDON_LOADED" then
        if pending then pauseWhoPanels(pending) end
        return
    end
    if nativeQuery then nativeResult(nativeQuery) end
    if pending then finish(pending, true) end
end)

-- A manual /who or another addon's request takes precedence. Give back
-- the listeners immediately and leave the new caller's routing intact.
if friends and friends.SendWho then
    hooksecurefunc(friends, "SendWho", function()
        if pending and not pending.sending then
            pending.routed = nil
            finish(pending, false)
        end
    end)
end

local function send(request)
    listener:RegisterEvent("ADDON_LOADED")
    pauseWhoPanels(request)
    listener:RegisterEvent(whoEvent)
    friends.SetWhoToUi(true)
    request.routed = true
    local character = request.name:match("^[^-]+")
    request.sending = true
    local result = friends.SendWho('n-"' .. character .. '"')
    request.sending = nil
    return result
end

local function search(button)
    local win = button.window
    if win.wimMaxDemo then return end
    if not needsLookup(win, button.status) or not addon.SkinFamily() then return end
    if pending or GetTime() < retryAt then
        if button.hover then tooltip(button) end
        return
    end
    local request = { button = button, name = win.theUser, paused = {} }
    pending = request
    retryAt = GetTime() + 5
    setBusy(button, true)
    C_Timer.After(6, function() finish(request, false) end)
    local ok, result = pcall(send, request)
    if not ok or result == false then finish(request, false) end
end

local function createButton(win)
    local b = CreateFrame("Button", nil, win)
    b:Hide()
    win.wimMaxLookup = b
    b.window = win
    b:SetSize(diameter, diameter)
    b:RegisterForClicks("LeftButtonUp")
    local texture = b:CreateTexture(nil, "ARTWORK")
    b.icon = texture
    texture:SetTexture(iconFile, "CLAMP", "CLAMP", "LINEAR")
    b.spin = texture:CreateAnimationGroup()
    b.spin:SetLooping("REPEAT")
    local rotation = b.spin:CreateAnimation("Rotation")
    rotation:SetDegrees(-360)
    rotation:SetDuration(1)
    b:SetScript("OnClick", search)
    b:SetScript("OnEnter", function(self)
        self.hover = true
        tint(self)
        tooltip(self)
    end)
    b:SetScript("OnLeave", leave)
    b:SetScript("OnHide", leave)
    local function layout()
        if not b:IsShown() or b.queued then return end
        b.queued = true
        C_Timer.After(0, function()
            b.queued = nil
            addon.PositionPlayerLookup(win)
        end)
    end
    win:HookScript("OnSizeChanged", layout)
    hooksecurefunc(win.widgets.char_info, "SetText", layout)
    return b
end

local function detach(button)
    if pending and pending.button == button then pending.button = nil end
    if button.busy then setBusy(button, false) end
    button:Hide()
    button.window.wimMaxLookupInset = nil
end

function addon.SyncPlayerLookup(win, status)
    local b = win.wimMaxLookup
    local family = addon.SkinFamily()
    if family and win.type == "whisper" and win.SendWho and not win.wimMaxWhoObserved then
        win.wimMaxWhoObserved = true
        hooksecurefunc(win, "SendWho", observeNative)
    end
    syncNoGuild(win, status)
    local show = family and friends and friends.SendWho and friends.SetWhoToUi and win.WhoCallback
        and win.widgets.char_info and needsLookup(win, status)
    if not show then
        if b and b:IsShown() then
            detach(b)
            if b.skin == WIM.GetSelectedSkin() then fitDetails(win, b, family, false) end
        end
        return
    end
    if not b then b = createButton(win) end
    b.status = status
    local skin = WIM.GetSelectedSkin()
    if not b:IsShown() or b.skin ~= skin then
        b.skin = skin
        -- Adjust only the arrows, keeping the button and tooltip anchors intact.
        local maxSkin = family == "WIM Max"
        local size = maxSkin and diameter - 2 or diameter
        b.icon:ClearAllPoints()
        b.icon:SetSize(size, size)
        b.icon:SetPoint("CENTER", b, "CENTER", maxSkin and 1 or 0, 0)
        b:SetFrameLevel(math.max(win:GetFrameLevel(), win.widgets.char_info:GetParent():GetFrameLevel()) + 3)
        b:Show()
        tint(b)
        fitDetails(win, b, family, true)
    end
    if b.hover and GameTooltip:IsOwned(b) then tooltip(b) end
end

-- The same skin can be reapplied to an existing frame. Let the following
-- presence refresh reserve space again after WIM has restored its anchors.
hooksecurefunc(WIM, "ApplySkinToWindow", function(win)
    if win.wimMaxLookup then win.wimMaxLookup.skin = nil end
end)
hooksecurefunc(WIM, "CallModuleFunction", function(event, win)
    if event == "OnWindowDestroyed" and win then
        if win.wimMaxLookup then detach(win.wimMaxLookup) end
        if nativeQuery and nativeQuery.window == win then stopNative(nativeQuery) end
        win.wimMaxNoGuildUser = nil
        win.wimMaxNoGuildPrefix = nil
        win.wimMaxFullGuildLine = nil
    end
end)
