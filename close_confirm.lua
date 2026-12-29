local _, addon = ...
if not addon.hasWIM then return end

local dialog = "WIMMAX_CONFIRM_CLOSE"
local pending

local function shouldConfirmDraft(window)
    return addon.Option("confirmCloseDraft", window) and (window.widgets.msg_box:GetText() or ""):find("%S") ~= nil
end

local function focusDraft(window)
    local box = window.widgets.msg_box
    if window.wimMaxDemo then return end
    if box:IsVisible() and not box:HasFocus() then box:SetFocus() end
end

local definition = {
    text = "%s",
    button1 = "Close conversation",
    button2 = "Keep open",
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnCancel = function(popup, request)
        request = request or popup.data
        if request and pending == request then
            pending = nil
            if request.draftText then focusDraft(request.window) end
        end
    end,
    OnAccept = function(popup, request)
        request = request or popup.data
        if not request or pending ~= request then return end
        local window = request.window
        if request.draftText then
            pending = nil
            local box = window.widgets.msg_box
            if box:IsVisible() and box:GetText() == request.draftText then box:SetText("") end
            focusDraft(window)
            return
        end
        -- A draft added while an unread-only prompt was open needs its own consent.
        if not request.draft and shouldConfirmDraft(window) then
            C_Timer.After(0, function()
                if pending == request then
                    pending = nil
                    addon.ConfirmWindowClose(window, request.accept)
                end
            end)
            return
        end
        pending = nil
        if request.accept then request.accept(window) else window:close() end
    end,
}
StaticPopupDialogs[dialog] = definition

local function visibleChat(window)
    -- WIM draws the group's chat window using its selected member.
    local strip = window.tabStrip
    local selected = strip and strip.selected and strip.selected.obj
    if selected and selected:IsVisible() then return selected end
    if window:IsVisible() then return window end
end

local function keepDraftFocusOnPress(button)
    if pending and pending.draftText and pending.owners and pending.owners[button] ~= nil then
        focusDraft(pending.window)
    end
end

local function trackPopupParts(frame, owners)
    -- WIM checks parentWindow on the exact mouse target, even on a pressed button.
    owners[frame] = frame.parentWindow or false
    if frame:IsObjectType("Button") and not frame.wimMaxClosePressHook then
        frame:HookScript("OnMouseDown", keepDraftFocusOnPress)
        frame.wimMaxClosePressHook = true
    end
    for _, child in ipairs({frame:GetChildren()}) do
        if child:IsShown() and child ~= frame.CoverFrame then trackPopupParts(child, owners) end
    end
end

local function updatePopup(popup)
    local request = popup.wimMaxCloseRequest
    if not request then return end
    local anchor = visibleChat(request.window)
    if request.anchor == anchor then return end
    request.anchor = anchor
    for part, previous in pairs(request.owners) do part.parentWindow = anchor or previous or nil end
    if not request.screenPoint then return end
    popup:ClearAllPoints()
    if anchor then
        popup:SetFrameStrata(anchor:GetFrameStrata() == "TOOLTIP" and "TOOLTIP" or "FULLSCREEN_DIALOG")
        popup:SetFrameLevel(math.max(request.level, anchor:GetFrameLevel() + 1))
        popup:SetPoint("CENTER", anchor, "CENTER")
    else
        popup:SetPoint(unpack(request.screenPoint))
    end
end

local function restorePopup(popup)
    local request = popup.wimMaxCloseRequest
    if not request then return end
    popup.wimMaxCloseRequest = nil
    -- Both popup pools reuse these controls for unrelated dialogs.
    for part, previous in pairs(request.owners) do
        if part.parentWindow == request.anchor then part.parentWindow = previous or nil end
    end
    request.owners = nil
    if not request.screenPoint then return end
    popup:ClearAllPoints()
    popup:SetPoint(unpack(request.screenPoint))
    popup:SetFrameStrata(request.strata)
    popup:SetFrameLevel(request.level)
    popup:SetClampedToScreen(request.clamped)
end

local function showPopup(request, message)
    local dialogs = WIM.utils.dialog
    local popup
    if addon.Option("closePopupPosition", request.window) == "window" and visibleChat(request.window)
        and WIM.isForever and dialogs and dialogs.create then
        -- Only WIM's private dialog can be repositioned independently of the Blizzard stack.
        popup = dialogs.create(dialog, message, nil, request)
        if popup then
            request.screenPoint = {popup:GetPoint(1)}
            request.strata, request.level = popup:GetFrameStrata(), popup:GetFrameLevel()
            request.clamped = popup:IsClampedToScreen()
            popup:SetClampedToScreen(true)
        end
    else
        popup = StaticPopup_Show(dialog, message, nil, request)
    end
    if not popup then return end
    request.owners = {}
    trackPopupParts(popup, request.owners)
    popup.wimMaxCloseRequest = request
    if not popup.wimMaxCloseHooks then
        popup:HookScript("OnUpdate", updatePopup)
        popup:HookScript("OnHide", restorePopup)
        popup.wimMaxCloseHooks = true
    end
    updatePopup(popup)
    return popup
end

local function popupOpen()
    return pending and pending.popup and pending.popup:IsShown() and pending.popup.data == pending
end

local function dismissPending()
    local request = pending
    pending = nil
    local popup = request and request.popup
    if popup and popup:IsShown() and popup.data == request then
        if request.screenPoint then popup:Hide() else StaticPopup_Hide(dialog) end
    end
end

local function prompt(request, message, acceptText, cancelText)
    definition.button1, definition.button2 = acceptText, cancelText
    pending = request
    request.popup = showPopup(request, message)
    if not request.popup then pending = nil end
end

-- Return true when the user's click is consumed, including when a prompt is already open.
function addon.ConfirmWindowClose(window, accept)
    if not window or (addon.WindowKind(window) ~= "whisper" and addon.WindowKind(window) ~= "chat")
        or not addon.SkinFamily() then return false end
    local draft = shouldConfirmDraft(window)
    local unread = addon.Option("confirmCloseUnread", window) and ((window.unreadCount or 0) > 0 or window.wimMaxUnreadForClose
        or (window.wimMaxHasScrollUnread and window.wimMaxHasScrollUnread()))
    if not draft and not unread then return false end
    if popupOpen() then return true end

    local name = addon.PlainWindowTitle(window) or window.theUser
    local reason
    if draft and unread then reason = "There are unread messages and your unsent draft will be discarded."
    elseif draft then reason = "Your unsent draft will be discarded."
    else reason = "There are unread messages." end
    local request = {window = window, draft = draft, accept = accept}
    prompt(request, "Close " .. name .. "?\n\n" .. reason, draft and "Discard and close" or "Close conversation", "Keep open")
    return true
end

hooksecurefunc(WIM, "CallModuleFunction", function(event, window)
    if event == "OnWindowDestroyed" and pending and pending.window == window then
        dismissPending()
    end
end)

local function discardPrompt(window)
    local name = addon.PlainWindowTitle(window) or window.theUser
    local request = {window = window, draftText = window.widgets.msg_box:GetText()}
    prompt(request, "Discard your unsent draft for " .. name .. "?", "Discard draft", "Keep editing")
    return request.popup
end

-- Never replace an actual confirmation or give a simulated draft input focus.
function addon.DemoPrompt(window, discard)
    if not window.wimMaxDemo or popupOpen() then return end
    if discard then return discardPrompt(window) end
    addon.ConfirmWindowClose(window, function() end)
    if pending and pending.window == window then return pending.popup end
end

local function watchDraftEscape(window)
    if window.type ~= "chat" and window.type ~= "whisper" then return end
    local box = window.widgets.msg_box
    if not box or box.wimMaxDraftEscape then return end
    local escape = box:GetScript("OnEscapePressed")
    if not escape then return end
    box.wimMaxDraftEscape = true
    box:SetScript("OnEscapePressed", function(self, ...)
        if not self:HasFocus() or not addon.SkinFamily() then return escape(self, ...) end
        local showing = popupOpen()
        if showing and pending.window == window and (pending.draftText or shouldConfirmDraft(window)) then
            dismissPending()
            focusDraft(window)
            return
        end
        if not shouldConfirmDraft(window) then return escape(self, ...) end
        if showing then return end
        if discardPrompt(window) then focusDraft(window) end
    end)
    box:HookScript("OnTextChanged", function(self)
        if pending and pending.window == window and pending.draftText and self:GetText() ~= pending.draftText then
            dismissPending()
        end
    end)
    box:HookScript("OnHide", function()
        if pending and pending.window == window and pending.draftText then dismissPending() end
    end)
end

hooksecurefunc(WIM, "ApplySkinToWindow", function(window)
    watchDraftEscape(window)
    local button = window.widgets.close
    if not button or button.wimMaxCloseHook then return end
    local click = button:GetScript("OnClick")
    if not click then return end
    button.wimMaxCloseHook = true
    button:SetScript("OnClick", function(self, ...)
        -- WIM sets forceShift for forwarded clicks and for automatic cleanup of filtered messages.
        if not self.forceShift and IsShiftKeyDown() and addon.ConfirmWindowClose(window) then return end
        return click(self, ...)
    end)
end)

-- The launcher also removes the recent entry on close. Ask before it changes the list.
local function watchLauncher(menu)
    for _, group in ipairs(menu.groups) do
        for _, row in ipairs(group.buttons) do
            local button = row.close
            if button and not button.wimMaxCloseHook then
                local click = button:GetScript("OnClick")
                button.wimMaxCloseHook = true
                button:SetScript("OnClick", function(self, ...)
                    local entry = self:GetParent()
                    if entry.win and addon.ConfirmWindowClose(entry.win, function(window)
                        if entry.win == window then click(self) else window:close() end
                    end) then return end
                    return click(self, ...)
                end)
            end
        end
    end
end
if WIM.Menu and WIM.Menu.groups then
    WIM.Menu:HookScript("OnShow", watchLauncher)
    watchLauncher(WIM.Menu)
end
