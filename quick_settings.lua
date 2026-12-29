-- The launchers share a dialog. Each option uses its original WIM or Max setting.
local folder, addon = ...
if not addon.hasWIM then return end
local art = "Interface\\AddOns\\" .. folder .. "\\Textures\\"
local popup, activeRow
local rowInset = 18

-- Disabled modules don't receive WIM's destruction event. Release any open
-- chat we left in place before its frame can be reused for a different chat.
function addon.ReleaseStoppedChat(win)
    local module = win.wimMaxStoppedChat
    win.wimMaxStoppedChat = nil
    if not module or module.enabled or win.type ~= "chat" or not win.chatType then return end
    if WIM.windows.active.chat[win.theUser] ~= win then return end
    local field = win.chatType .. "Window"
    module:OnWindowDestroyed(win)
    if module[field] == win then module[field] = nil end
end

local function setSource(name, module, enabled)
    -- Widget owners normally wait for a reload. As in WIM's Sources panel,
    -- stop dispatch and remove the filters now, leaving open windows intact.
    if not enabled and module.hasWidget then
        module.enabled = false
        module:OnDisable()
    end
    WIM.EnableModule(name, enabled)
    local active = WIM.windows and WIM.windows.active
    local chatType = name:gsub("Chat$", ""):lower()
    for _, win in pairs(active and active.chat or {}) do
        if win.chatType == chatType then
            win.wimMaxStoppedChat = not module.enabled and module.OnWindowDestroyed and module or nil
        end
    end
end

local tabTip = "Applies to new windows. Existing groups stay as they are."
local pages = {
    main = {
        {label = "Chat Windows", page = "modules"},
        {label = "Tabbed Windows", page = "tabs"},
        {label = "Sound Notifications", page = "sounds"},
        {label = "Window Skin", page = "skin"},
        {label = "Streamer Mode", key = "streamMode",
            tip = "Hide real names, full BattleTags, and friend notes in WIM."},
        {label = "Hide During Combat", section = "expose", key = "combat",
            tip = "Hide WIM windows during combat and restore them afterward. This includes pinned windows."},
        {label = "Keep New Windows Visible", maxKey = "keepVisibleDefault",
            tip = "Pin new windows so they stay visible when idle. Existing windows keep their current pin."},
    },
    modules = {
        title = "Chat Windows",
        {label = "Party Chat", source = "PartyChat"},
        {label = "Raid Chat", source = "RaidChat"},
        {label = "Guild Chat", source = "GuildChat"},
    },
    tabs = {
        title = "Tabbed Windows",
        {label = "Group Whispers", section = "whispers", key = "enabled", tip = tabTip},
        {label = "Group Chat Windows", section = "chat", key = "enabled", tip = tabTip},
    },
    skin = {title = "Window Skin"},
    sounds = {
        title = "Sound Notifications",
        {label = "Incoming Whispers", section = "whispers", key = "msgin",
            tip = "Play a sound when you receive a whisper."},
        {label = "Incoming Chat", section = "chat", key = "msgin",
            tip = "Play a sound when a chat message arrives in WIM. Channels set to No Sound stay silent."},
    },
}

local function wimBinding(row)
    local item = row.item
    local db = WIM.db
    if not db or db.enabled == false then return end
    if item.source then
        local module = WIM.modules and WIM.modules[item.source]
        if module and module.canDisable ~= false and module.OnEnable and module.OnDisable
            and WIM.EnableModule and db.modules then return module, "enabled" end
    elseif item.skin then
        return WIM.GetSkinTable(item.skin)
    elseif item.page then
        return db[item.page]
    else
        local data = db
        if item.section then
            local page = row:GetParent().page
            local group = page == "main" and db or db[page]
            data = group and group[item.section]
        end
        if data and type(data[item.key]) == "boolean" then return data, item.key end
    end
end

local function refreshPanel(panel)
    for _, row in ipairs(panel.rows) do
        local enabled, checked
        if row.item.maxKey then
            enabled = addon.Option("showPin")
            checked = addon.Option(row.item.maxKey)
        elseif row.item.skin then
            enabled = wimBinding(row) ~= nil
            checked = addon.IsSkinSelected(row.item.skin)
        else
            local data, key = wimBinding(row)
            enabled = data ~= nil
            checked = key and data[key] == true or false
        end
        row:SetEnabled(enabled)
        row:SetAlpha(enabled and 1 or 0.45)
        if row.check then row.check:SetChecked(checked) end
    end
end

-- WIM's own settings can also change the selection while this menu is open.
hooksecurefunc(WIM, "LoadSkin", function()
    if activeRow and activeRow.item.page == "skin" then refreshPanel(activeRow.flyout) end
end)

local function hideTip(row)
    if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

-- Compare both frames in the popup's units. WIM windows can have their
-- own scale, and a clamped popup need not be centered on its window.
local function positionFlyout(row)
    local panel = row.flyout
    local screen = UIParent:GetWidth() * UIParent:GetEffectiveScale() / popup:GetEffectiveScale()
    local right = screen - (popup:GetRight() or 0)
    local left = popup:GetLeft() or 0
    local gap = 2
    local offset = rowInset + gap
    panel.opensLeft = right < panel:GetWidth() + gap and left > right
    panel:ClearAllPoints()
    if panel.opensLeft then
        panel:SetPoint("TOPRIGHT", row, "TOPLEFT", -offset, 0)
        row.arrow:SetTexCoord(1, 0, 0, 1)
    else
        panel:SetPoint("TOPLEFT", row, "TOPRIGHT", offset, 0)
        row.arrow:SetTexCoord(0, 1, 0, 1)
    end
end

local pendingRow, hoverTimer
local function cancelHover(row)
    if hoverTimer and (not row or row == pendingRow) then
        hoverTimer:Cancel()
        pendingRow, hoverTimer = nil, nil
    end
end

local function closeFlyout()
    cancelHover()
    local row = activeRow
    if not row then return end
    activeRow = nil
    row.flyout:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    row.flyout:Hide()
    row.selected:Hide()
    row.label:SetTextColor(1, 1, 1)
    row.arrow:SetTexCoord(0, 1, 0, 1)
end

local function toggleFlyout(row)
    local same = activeRow == row
    closeFlyout()
    if same then return end
    activeRow = row
    row.selected:Show()
    row.label:SetTextColor(1, 0.82, 0)
    positionFlyout(row)
    refreshPanel(row.flyout)
    row.flyout:Show()
    row.flyout:RegisterEvent("GLOBAL_MOUSE_DOWN")
end

-- Keep the current menu open across the gap. A little extra time on
-- switches lets the pointer cross the other row on the way to a checkbox.
local function hoverFlyout(row)
    cancelHover()
    if row == activeRow or not wimBinding(row) then return end
    pendingRow = row
    hoverTimer = C_Timer.NewTimer(activeRow and 0.24 or 0.16, function()
        pendingRow, hoverTimer = nil, nil
        if row:IsVisible() and row:IsMouseOver() and row ~= activeRow and wimBinding(row) then
            toggleFlyout(row)
        end
    end)
end

local function outsideClick(panel)
    -- Leave clicks on the opener to OnClick, or it would reopen on mouse-up.
    if activeRow and not panel:IsMouseOver() and not activeRow:IsMouseOver() then
        closeFlyout()
    end
end

local function clickRow(row)
    local item = row.item
    if item.maxKey then
        addon.SetKeepVisibleDefault(not addon.Option(item.maxKey))
        refreshPanel(row:GetParent())
        return
    end
    local data, key = wimBinding(row)
    if not data then return end
    if item.page then toggleFlyout(row); return end
    if item.skin then addon.ChooseSkin(item.skin); return end
    if item.source then
        setSource(item.source, data, not data.enabled)
    else
        data[key] = not data[key]
        if key == "streamMode" and WIM.RefreshBNetWindows then
            WIM.RefreshBNetWindows()
        elseif item.section == "expose" and key == "combat" then
            -- WIM's minimap calls this same setting Enable/Disable Expose.
            local expose = WIM.modules and WIM.modules.Expose
            if expose and expose.UpdateMenuText then expose:UpdateMenuText() end
        end
    end
    refreshPanel(row:GetParent())
    if WIM.options and WIM.options.NotifyModernSettings then WIM.options.NotifyModernSettings() end
end

local function showTip(row)
    local item = row.item
    local tip = item.tip
    if item.source then tip = "Turning this off leaves your current window open." end
    if item.maxKey and not addon.Option("showPin") then
        tip = 'Enable the "Keep visible" pin under Max Settings > Appearance first.'
    end
    if not tip then return end
    local parent = row:GetParent()
    local left = parent.opensLeft or (parent == popup and activeRow and not activeRow.flyout.opensLeft)
    GameTooltip:SetOwner(row, left and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    GameTooltip:SetText(item.label)
    GameTooltip:AddLine(tip, 1, 1, 1, true)
    GameTooltip:Show()
end

local function newRow(panel, item, y)
    local row = CreateFrame("Button", nil, panel)
    row.item = item
    row:SetHeight(18)
    row:SetPoint("LEFT", panel, "TOPLEFT", rowInset, -y)
    row:SetPoint("RIGHT", panel, "TOPRIGHT", -rowInset, -y)
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 0.76, 0.34, 0.14)
    if item.page then
        row.selected = row:CreateTexture(nil, "BACKGROUND")
        row.selected:SetAllPoints()
        row.selected:SetColorTexture(1, 0.69, 0.15, 0.17)
        row.selected:Hide()
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", 1, 0)
        icon:SetTexture(art .. "quick_" .. item.page .. ".png")
        row.arrow = row:CreateTexture(nil, "ARTWORK")
        row.arrow:SetTexture(art .. "quick_arrow.png")
        row.arrow:SetSize(12, 12)
        row.arrow:SetPoint("RIGHT", -1, 0)
    else
        local size = item.skin and 16 or 20
        row.check = CreateFrame("CheckButton", nil, row, item.skin and "UIRadioButtonTemplate" or "UICheckButtonTemplate")
        row.check:SetSize(size, size)
        row.check:SetPoint("LEFT", 9 - size / 2, 0)
        row.check:EnableMouse(false)
    end
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.label:SetPoint("LEFT", 23, 0)
    row.label:SetWordWrap(false)
    row.label:SetText(item.label)
    local width = row.label:GetStringWidth()
    if not item.maxKey and not item.skin then
        local source = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        source:SetPoint("LEFT", row.label, "RIGHT", 4, 0)
        source:SetTextColor(0.7, 0.68, 0.64)
        source:SetText("(WIM)")
        width = width + source:GetStringWidth() + 4
    elseif item.maxKey and row.SetMotionScriptsWhileDisabled then
        row:SetMotionScriptsWhileDisabled(true)
    end
    row:SetScript("OnClick", clickRow)
    if item.page then
        row:SetScript("OnEnter", hoverFlyout)
        row:SetScript("OnMouseDown", cancelHover)
        row:SetScript("OnLeave", cancelHover)
        row:SetScript("OnHide", cancelHover)
    else
        row:SetScript("OnEnter", showTip)
        row:SetScript("OnLeave", hideTip)
        row:SetScript("OnHide", hideTip)
    end
    return row, math.ceil(width) + (item.page and 76 or 62)
end

local function rule(panel, y)
    local line = panel:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(0.8, 0.6, 0.31, 0.32)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", rowInset, -y)
    line:SetPoint("TOPRIGHT", -rowInset, -y)
end

local function escape()
    if activeRow then closeFlyout() else popup:Hide() end
end

local function newPanel(parent, page, name)
    local panel = CreateFrame("Frame", name, parent, "BackdropTemplate")
    panel:Hide()
    panel.page = page
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", edgeSize = 26,
        insets = {left = 6, right = 6, top = 6, bottom = 6}})
    panel:SetBackdropColor(0.034, 0.022, 0.014, 0.94)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", 0, -13)
    title:SetText(pages[page].title or "Quick Settings")
    rule(panel, 31)
    local main = page == "main"
    local width, y = main and 224 or 192, 43
    panel.rows = {}
    for i, item in ipairs(pages[page]) do
        if main and i > 1 and pages[page][i - 1].page and not item.page then
            rule(panel, y - 6)
            y = y + 6
        end
        local row, needed = newRow(panel, item, y)
        panel.rows[i] = row
        width = math.max(width, needed)
        y = y + 18
    end
    if main then rule(panel, y - 4) end
    panel:SetSize(width, y + (main and 55 or 4))
    return panel
end

-- WIM checks parentWindow on the actual mouse target when fading a window.
local function setOwner(panel, win)
    panel.parentWindow = win
    for _, row in ipairs(panel.rows) do
        row.parentWindow = win
        if row.flyout then setOwner(row.flyout, win) end
    end
    if panel.close then
        panel.close.parentWindow = win
        panel.settings.parentWindow = win
        panel.wimSettings.parentWindow = win
    end
end

local function settingsLink(caption, open)
    local link = CreateFrame("Button", nil, popup)
    local text = link:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("CENTER")
    text:SetText(caption)
    link:SetSize(math.ceil(text:GetStringWidth()), 18)
    if not open then
        text:SetTextColor(0.55, 0.55, 0.55)
        link:Disable()
        return link
    end
    local underline = link:CreateTexture(nil, "HIGHLIGHT")
    underline:SetColorTexture(0.7, 0.9, 1, 0.9)
    underline:SetHeight(1)
    underline:SetPoint("BOTTOMLEFT", 0, 1)
    underline:SetPoint("BOTTOMRIGHT", 0, 1)
    local function normal() text:SetTextColor(0.35, 0.75, 1) end
    normal()
    link:SetScript("OnEnter", function() text:SetTextColor(0.7, 0.9, 1) end)
    link:SetScript("OnLeave", normal)
    link:SetScript("OnHide", normal)
    link:SetScript("OnClick", function()
        popup:Hide()
        open()
    end)
    return link
end

local function build()
    -- Registration is complete by the first click. Lead with Max in this picker.
    for _, choice in ipairs(addon.SkinChoices) do
        local name = choice.name
        if WIM.GetSkinTable(name) then
            local index = name == "WIM Max" and 1 or #pages.skin + 1
            table.insert(pages.skin, index, {label = name:gsub("^WIM ", ""), skin = name})
        end
    end
    popup = newPanel(UIParent, "main", "WIMMaxQuickSettings")
    for _, row in ipairs(popup.rows) do
        if row.item.page then
            row.flyout = newPanel(popup, row.item.page)
            row.flyout:SetScript("OnEvent", outsideClick)
        end
    end
    popup.wimSettings = settingsLink("WIM Settings", WIM.ShowOptions)
    popup.settings = settingsLink("Max Settings", addon.OpenSettings)
    local gap = 21
    local width = popup.wimSettings:GetWidth() + gap + popup.settings:GetWidth()
    popup:SetWidth(math.max(popup:GetWidth(), width + 2 * rowInset))
    popup.wimSettings:SetPoint("BOTTOMLEFT", popup, "BOTTOM", -math.floor(width / 2), 38)
    popup.settings:SetPoint("LEFT", popup.wimSettings, "RIGHT", gap, 0)
    local divider = popup:CreateTexture(nil, "ARTWORK")
    divider:SetSize(1, 12)
    divider:SetPoint("LEFT", popup.wimSettings, "RIGHT", math.floor(gap / 2), 0)
    divider:SetColorTexture(0.8, 0.6, 0.31, 0.52)
    popup.close = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    popup.close:SetSize(106, 22)
    popup.close:SetPoint("BOTTOM", 0, 12)
    popup.close:SetText("Close")
    popup.close:SetScript("OnClick", function() popup:Hide() end)
    table.insert(UISpecialFrames, "WIMMaxQuickSettings")
    popup:SetScript("OnHide", function(self)
        closeFlyout()
        local box = self.box
        if box and box:GetScript("OnEscapePressed") == escape then
            box:SetScript("OnEscapePressed", self.previousEscape)
        end
        self.box, self.previousEscape = nil, nil
        setOwner(self, nil)
        self:ClearAllPoints()
    end)
end

function addon.CloseQuickSettings(win)
    if popup and popup.parentWindow == win then popup:Hide() end
end

function addon.ToggleQuickSettings(win)
    if not WIM.db then return end
    if not popup then build() end
    if popup:IsShown() then
        local same = popup.parentWindow == win
        popup:Hide()
        if same then return end
    end
    setOwner(popup, win)
    popup:SetFrameStrata(win and win:GetFrameStrata() == "TOOLTIP" and "TOOLTIP" or "FULLSCREEN_DIALOG")
    popup:SetFrameLevel(win and win:GetFrameLevel() + 30 or 100)
    popup:SetScale(win and win:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1)
    popup:SetPoint("CENTER", win or UIParent, "CENTER", 0, win and -3 or 0)
    local box = win and win.widgets.msg_box
    if box and box:HasFocus() then
        popup.box, popup.previousEscape = box, box:GetScript("OnEscapePressed")
        box:SetScript("OnEscapePressed", escape)
    end
    refreshPanel(popup)
    popup:Show()
end
