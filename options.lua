local folder, addon = ...
local defaults = {
    showWhatsNew = true, confirmCloseDraft = true, confirmCloseUnread = true, closePopupPosition = "window",
    showMinimap = true, minimapAngle = 220,
    showPin = true, keepVisibleDefault = false, showQuickSettings = true, alwaysGroupHeaderButtons = true,
    showNoGuild = true, hideGuild = true, alwaysResize = true, whisperClassAccent = false, presenceBorder = true, showJump = true,
    showTabClose = true, showTabDraft = true, showTabUnread = true,
    partyRing = true, raidRing = true, guildRing = true, officerRing = true, instanceRing = true,
    showCount = true, pulseJump = true, highlightTextbox = true,
    maxMultiline = true, maxInputLines = 4, showEmoticons = true, draftDelay = 2, draftBorder = true, flashIdle = true, flashOpened = true,
    separators = true, sessionInactivityMinutes = 60,
}
local function db()
    WIMMaxDB = WIMMaxDB or {}
    if WIMMaxDB.confirmClose ~= nil then
        if WIMMaxDB.confirmCloseDraft == nil then WIMMaxDB.confirmCloseDraft = WIMMaxDB.confirmClose end
        if WIMMaxDB.confirmCloseUnread == nil then WIMMaxDB.confirmCloseUnread = WIMMaxDB.confirmClose end
        WIMMaxDB.confirmClose = nil
    end
    if WIMMaxDB.draftReminder ~= nil then
        if WIMMaxDB.draftReminder == false then WIMMaxDB.draftBorder = false end
        WIMMaxDB.draftReminder = nil
    end
    if WIMMaxDB.showChatTabUnread ~= nil then
        if WIMMaxDB.showTabUnread == nil then WIMMaxDB.showTabUnread = WIMMaxDB.showChatTabUnread end
        WIMMaxDB.showChatTabUnread = nil
    end
    return WIMMaxDB
end
-- Keep the engine's demo type outside layout, with normal artwork in Max.
function addon.WindowKind(win)
    return win.wimMaxDemo and win.wimMaxDemo.kind or win.type
end

function addon.Option(key, win)
    if win and win.wimMaxDemo then return defaults[key] end
    local value = db()[key]
    if value == nil and (key == "flashIdle" or key == "flashOpened") then value = db().flashWindowBorder end
    if value == nil then return defaults[key] end
    return value
end

local function sectionRule(parent, heading)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", heading, "RIGHT", 8, 0)
    local function fit()
        line:SetWidth(math.max(1, parent:GetWidth() - heading:GetStringWidth() - 16))
    end
    fit()
    parent:HookScript("OnSizeChanged", fit)
    parent:HookScript("OnShow", fit)
    line:SetColorTexture(0.49, 0.41, 0.29, 0.55)
end

local root
local function page(title, customHeader)
    local panel = CreateFrame("Frame")
    panel:Hide()
    local category
    if root then
        category = Settings.RegisterCanvasLayoutSubcategory(root, panel, title)
    else
        root = Settings.RegisterCanvasLayoutCategory(panel, title)
        Settings.RegisterAddOnCategory(root)
    end
    local body
    if customHeader then
        local viewport = CreateFrame("Frame", nil, panel)
        viewport:SetPoint("TOPLEFT", 12, -66)
        viewport:SetPoint("BOTTOMRIGHT", -30, 8)
        -- Clip only when the page actually overflows.
        body = CreateFrame("Frame", nil, viewport)
        body:SetPoint("TOPLEFT")
        body:SetPoint("TOPRIGHT")
        body:SetHeight(1)
        local bar = CreateFrame("Slider", nil, panel, "UIPanelScrollBarTemplate")
        bar:SetPoint("TOPLEFT", viewport, "TOPRIGHT", 4, -16)
        bar:SetPoint("BOTTOMLEFT", viewport, "BOTTOMRIGHT", 4, 16)
        bar:SetWidth(16)
        -- Replace the template's OnValueChanged before the first SetValue: it scrolls the
        -- bar's parent as a ScrollFrame, and this parent is a plain Frame.
        bar:SetScript("OnValueChanged", function(_, offset)
            body:SetPoint("TOPLEFT", viewport, "TOPLEFT", 0, offset)
            body:SetPoint("TOPRIGHT", viewport, "TOPRIGHT", 0, offset)
        end)
        bar:SetValueStep(1)
        bar:SetMinMaxValues(0, 0)
        bar:SetValue(0)
        local function updateRange()
            local maximum = math.max(0, math.ceil(body:GetHeight() - viewport:GetHeight()))
            viewport:SetClipsChildren(maximum > 0)
            bar:SetMinMaxValues(0, maximum)
            bar:SetValue(math.min(bar:GetValue(), maximum))
            bar:SetShown(maximum > 0)
        end
        viewport:EnableMouseWheel(true)
        viewport:SetScript("OnMouseWheel", function(_, delta)
            bar:SetValue(bar:GetValue() - delta * 32)
        end)
        viewport:HookScript("OnSizeChanged", updateRange)
        body:HookScript("OnSizeChanged", updateRange)
        viewport:HookScript("OnShow", function()
            updateRange()
            bar:SetValue(0)
        end)
    else
        local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 12, -8)
        scroll:SetPoint("BOTTOMRIGHT", -30, 8)
        body = CreateFrame("Frame", nil, scroll)
        body:SetSize(480, 1)
        scroll:SetScrollChild(body)
        scroll:HookScript("OnSizeChanged", function(_, width) body:SetWidth(math.max(1, width)) end)
    end
    local p = {panel = panel, category = category or root, frame = body, y = 0, refreshers = {}}
    function p:refresh()
        for _, refresh in ipairs(self.refreshers) do refresh() end
    end
    function p:watch(fn)
        table.insert(self.refreshers, fn)
    end
    local placed = {}
    function p:place(widget, x, height)
        placed[#placed + 1] = {widget = widget, x = x, y = -self.y}
        widget:SetPoint("TOPLEFT", body, "TOPLEFT", x, -self.y)
        self.y = self.y + height
        body:SetHeight(self.y + 8)
    end
    function p:label(text, font, height)
        local label = body:CreateFontString(nil, "ARTWORK", font)
        label:SetText(text)
        self:place(label, 4, height)
        return label
    end
    function p:section(text)
        self.y = self.y + 8
        local heading = self:label(text, "GameFontNormal", 20)
        sectionRule(body, heading)
    end
    function p:set(key, value)
        db()[key] = value
        self:refresh()
        if key == "separators" and addon.RefreshSeparators then addon.RefreshSeparators() end
        if addon.ApplyOptions then addon.ApplyOptions() end
    end
    panel.OnDefault = function()
        local applied = db().initialLayoutApplied
        local news = db().releaseNotes
        wipe(db())
        db().releaseNotes = news
        if addon.RefreshMinimap then addon.RefreshMinimap() end
        db().initialLayoutApplied = applied
        if addon.RefreshSeparators then addon.RefreshSeparators() end
        if addon.ApplyOptions then addon.ApplyOptions() end
        p:refresh()
    end
    local function resolveRowAnchors()
        if not body:IsVisible() or not body:GetTop() then return end
        for _, row in ipairs(placed) do
            local widget = row.widget
            if not widget:GetLeft() or not widget:GetTop() then
                -- Preserve any additional anchors (e.g. the About text's right edge).
                local extra = {}
                for index = 1, widget:GetNumPoints() do
                    local point, relative, relativePoint, x, y = widget:GetPoint(index)
                    if point ~= "TOPLEFT" then
                        extra[#extra + 1] = {point, relative, relativePoint, x, y}
                    end
                end
                widget:ClearAllPoints()
                widget:SetPoint("TOPLEFT", body, "TOPLEFT", row.x, row.y)
                for _, point in ipairs(extra) do
                    widget:SetPoint(unpack(point, 1, 5))
                end
            end
        end
    end
    panel:SetScript("OnShow", function()
        p:refresh()
        C_Timer.After(0, resolveRowAnchors)
    end)
    if not customHeader then p:label(title, "GameFontNormalLarge", 32) end
    return p
end

-- Align nested controls with the parent checkbox label.
local optionLeft = 4
local childIndent = 26

local function check(p, key, label, indent, enabled, anchor)
    local b = CreateFrame("CheckButton", nil, p.frame, "UICheckButtonTemplate")
    b:SetSize(24, 24)
    if anchor then
        b:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -2, -4)
    else
        p:place(b, optionLeft - 2 + (indent or 0), 25)
    end
    local text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetText(label)
    text:SetPoint("LEFT", b, "RIGHT", 4, 0)
    b:SetHitRectInsets(0, -text:GetStringWidth()-5, 0, 0)
    b:SetScript("OnClick", function() p:set(key, b:GetChecked() and true or false) end)
    p:watch(function()
        local on = not enabled or enabled()
        b:SetEnabled(on)
        text:SetAlpha(on and 1 or 0.5)
        b:SetChecked(addon.Option(key))
    end)
    return b, text
end

local function menu(p, key, label, choices, indent, enabled)
    local text = p.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetText(label)
    -- Reserve the full dropdown height and equal padding on both sides.
    local row = CreateFrame("Frame", nil, p.frame)
    row:SetSize(1, 28)
    p.y = p.y + 4
    p:place(row, optionLeft + (indent or 0), 32)
    text:SetPoint("LEFT", row, "LEFT")
    local b = CreateFrame("DropdownButton", nil, p.frame, "WowStyle1DropdownTemplate")
    b:SetSize(160, 28)
    b:SetPoint("LEFT", text, "RIGHT", 12, 0)
    b:SetupMenu(function(_, description)
        for _, choice in ipairs(choices) do
            description:CreateRadio(choice[2], function(v) return addon.Option(key) == v end,
                function(v) p:set(key, v) end, choice[1])
        end
    end)
    p:watch(function()
        local on = not enabled or enabled()
        b:SetEnabled(on)
        text:SetAlpha(on and 1 or 0.5)
        b:GenerateMenu()
    end)
end

addon.hasWIM = C_AddOns.IsAddOnLoaded("WIM") and WIM and type(WIM.RegisterSkin) == "function" and type(WIM.LoadSkin) == "function"

local testedWIM = C_AddOns.GetAddOnMetadata(folder, "X-Tested-With-WIM")
local compatibilityNote = "Newer versions of WIM may also work."
local function startupNotice()
    local inactive = "|cffff6666Inactive.|r "
    if not C_AddOns.IsAddOnLoaded("WIM") then
        return inactive .. "WIM is not loaded. Install or enable WIM, then reload the UI."
    end
    if not addon.hasWIM or not WIM.GetSelectedSkin then
        return inactive .. "The required WIM skin functions are unavailable."
    end
    local selected = WIM.GetSelectedSkin()
    if not selected or not selected.title then
        return inactive .. "No WIM skin is selected. Type /wimmax to choose a supported skin."
    end
    if not addon.SkinFamily() then
        return inactive .. "The current skin (" .. selected.title .. ") is unsupported. Type /wimmax to choose a supported skin."
    end
    local installed = C_AddOns.GetAddOnMetadata("WIM", "Version")
    if installed ~= testedWIM then
        local detected = "The installed WIM version is unknown."
        if installed and installed ~= "" then detected = "Detected WIM |cffffaa44" .. installed .. "|r." end
        return detected .. " Tested with WIM " .. testedWIM .. ". " .. compatibilityNote
    end
end

-- Saved variables are available when our ADDON_LOADED event fires.
local startup = CreateFrame("Frame")
startup:RegisterEvent("ADDON_LOADED")
startup:RegisterEvent("PLAYER_ENTERING_WORLD")
startup:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= folder then return end
        self:UnregisterEvent(event)
        local existing = type(WIMMaxDB) == "table" or type(WIMMaxSessions) == "table"
        local settings = db()
        addon.InitReleaseNotes(settings, existing)
        if settings.initialLayoutApplied == nil then settings.initialLayoutApplied = existing end
        if addon.hasWIM and not settings.initialLayoutApplied then self:RegisterEvent("PLAYER_LOGIN") end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        if WIM.GetSkinTable("WIM Max") then
            WIM.LoadSkin("WIM Max")
            db().initialLayoutApplied = true
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent(event)
        -- Show the dialog after the client finishes dispatching world-entry handlers.
        C_Timer.After(0, addon.CheckReleaseNotes)
        local message = startupNotice()
        if message then DEFAULT_CHAT_FRAME:AddMessage("|cffffd100WIM Max:|r " .. message, 1, 1, 1) end
    end
end)

local info = page("WIM Max", true)
local icon = info.panel:CreateTexture(nil, "OVERLAY")
icon:SetSize(44, 44)
icon:SetTexture("Interface\\AddOns\\WIM_Max\\Textures\\wim_max_logo.tga")
icon:SetPoint("TOPLEFT", info.panel, "TOPLEFT", 11, -8)
local title = info.panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 0)
title:SetHeight(24)
title:SetJustifyV("MIDDLE")
title:SetText("WIM Max")
local subtitle = info.panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -1)
subtitle:SetText("Enhancements for WoW Instant Messenger (WIM)")
local author = info.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
author:SetPoint("TOPLEFT", info.frame, "TOPLEFT", 4, 0)
author:SetText("Author   |cffffffff" .. (C_AddOns.GetAddOnMetadata(folder, "Author") or "-") .. "|r")
local version = info.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
version:SetPoint("TOPLEFT", info.frame, "TOPLEFT", 4, -25)
version:SetText("Version   |cffffffff" .. addon.buildLabel .. "|r")
local newsButton = CreateFrame("Button", nil, info.frame, "UIPanelButtonTemplate")
newsButton:SetSize(105, 22)
newsButton:SetPoint("LEFT", version, "RIGHT", 12, 0)
newsButton:SetText("What's New")
newsButton:SetScript("OnClick", function() addon.OpenReleaseNotes() end)
info.y = 49
info:label("Supported client   |cffffffffWoW Forever only|r", "GameFontNormal", 20)
local testedVersion = info:label("Tested with WIM   |cffffffff" .. testedWIM .. "|r", "GameFontNormal", 18)
local note = info.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
note:SetPoint("LEFT", testedVersion, "RIGHT", 12, 0)
note:SetText("|cffaaaaaa" .. compatibilityNote .. "|r")
local commands
local function openCommands()
    Settings.OpenToCategory(commands.category:GetID())
end
local command = info:label("Commands   |cffffffff/wimmax help|r", "GameFontNormal", 20)
local guideButton = CreateFrame("Button", nil, info.frame, "UIPanelButtonTemplate")
guideButton:SetSize(105, 22)
guideButton:SetPoint("LEFT", command, "RIGHT", 12, 0)
guideButton:SetText("View Guide")
guideButton:SetScript("OnClick", openCommands)
local beta = CreateFrame("Frame", nil, info.frame, "BackdropTemplate")
beta:SetWidth(180)
beta:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
beta:SetBackdropColor(0.08, 0.06, 0.04, 0.85)
beta:SetBackdropBorderColor(0.49, 0.41, 0.29, 0.8)
local betaTitle = beta:CreateFontString(nil, "ARTWORK", "GameFontNormal")
betaTitle:SetPoint("TOPLEFT", 9, -7)
betaTitle:SetText("Beta channel")
local betaText = beta:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
betaText:SetPoint("TOPLEFT", betaTitle, "BOTTOMLEFT", 0, -4)
betaText:SetPoint("RIGHT", beta, "RIGHT", -9, 0)
betaText:SetJustifyH("LEFT")
betaText:SetText("WIM Max is in its beta testing phase. Thanks for your patience and feedback!\n\nIf you spot a bug, please open an issue on GitHub.")

local about = info.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
about:SetText("About")
sectionRule(info.frame, about)
local function layoutBeta()
    local width = info.frame:GetWidth()
    local metadataWidth = math.max(4 + testedVersion:GetStringWidth() + 12 + note:GetStringWidth(),
        4 + version:GetStringWidth() + 12 + newsButton:GetWidth(), 4 + author:GetStringWidth(),
        4 + command:GetStringWidth() + 12 + guideButton:GetWidth())
    local stacked = width < metadataWidth + 18 + beta:GetWidth() + 8
    local height = 14 + betaTitle:GetStringHeight() + 4 + betaText:GetStringHeight()
    beta:SetHeight(height)
    local blockTop = select(5, version:GetPoint(1))
    local blockBottom = select(5, command:GetPoint(1)) - command:GetStringHeight()
    local offset = stacked and info.y + 4 or -(blockTop + blockBottom + height) / 2
    beta:ClearAllPoints()
    if stacked then
        beta:SetPoint("TOPLEFT", info.frame, "TOPLEFT", 4, -offset)
    else
        beta:SetPoint("TOPRIGHT", info.frame, "TOPRIGHT", -8, -offset)
    end
    about:SetPoint("TOPLEFT", info.frame, "TOPLEFT", 4, -math.max(info.y + 14, offset + beta:GetHeight() + 12))
end
local description = info.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
description:SetText([[WIM Max adds new features to WoW Instant Messenger (WIM). A few highlights:

• See unread messages and unfinished replies at a glance, even on inactive tabs.
• Pin whisper windows to keep them visible.
• See the status of characters and Battle.net contacts at a glance.
• Get a reminder when you leave a draft unsent.
• Insert emoticons with the built-in picker.
• Choose the optional WIM Max skin or use WIM Classic or WIM Modern.
• ... AND MUCH MORE!

WIM Max works alongside WIM. WIM continues to handle your conversations, and you can use its features and configure it as usual. WIM Max saves its own settings separately. Both addons use the same active skin.]])
description:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -6)
description:SetPoint("RIGHT", info.frame, "RIGHT", -8, 0)
description:SetJustifyH("LEFT")
local repoLabel = info.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
repoLabel:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -16)
repoLabel:SetText("GitHub repository (releases and issues)")
local function copyLink(parent, caption, value, isCommand)
    local link = CreateFrame("Button", nil, parent)
    local linkText = link:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    linkText:SetPoint("LEFT")
    linkText:SetText(caption)
    local function normal()
        if isCommand then linkText:SetTextColor(1, 0.82, 0) else linkText:SetTextColor(0.35, 0.75, 1) end
    end
    normal()
    link:SetSize(math.ceil(linkText:GetStringWidth()) + (isCommand and 12 or 0), 18)
    link:SetScript("OnEnter", function(self)
        if isCommand then linkText:SetTextColor(1, 1, 1) else linkText:SetTextColor(0.7, 0.9, 1) end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(isCommand and "Click to select the command for copying" or "Click to select the URL for copying")
        GameTooltip:Show()
    end)
    local function leave(self)
        normal()
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    link:SetScript("OnLeave", leave)
    link:SetScript("OnHide", leave)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetAutoFocus(false)
    box:SetAllPoints(link)
    box:Hide()
    link:SetScript("OnClick", function()
        link:Hide()
        box:SetText(value)
        box:Show()
        box:SetFocus()
        box:HighlightText()
    end)
    local function clear(self) self:ClearFocus() end
    box:SetScript("OnEscapePressed", clear)
    box:SetScript("OnEnterPressed", clear)
    box:SetScript("OnEditFocusLost", function(self) self:Hide() link:Show() end)
    parent:HookScript("OnHide", function() box:Hide() link:Show() end)
    return link
end
local address = C_AddOns.GetAddOnMetadata(folder, "X-Repository")
local link = copyLink(info.frame, address, address)
local credits = info.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
credits:SetText("Credits")
sectionRule(info.frame, credits)
local thanks = info.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
thanks:SetPoint("TOPLEFT", credits, "BOTTOMLEFT", 0, -6)
thanks:SetPoint("RIGHT", info.frame, "RIGHT", -8, 0)
thanks:SetJustifyH("LEFT")
thanks:SetText("WIM Max is an independent project with no official affiliation with the WIM team.\n\nSpecial thanks to the WIM team for creating and maintaining such an amazing addon.")
local wimLink = copyLink(info.frame, "WoW Instant Messenger on CurseForge", "https://www.curseforge.com/wow/addons/wim-3")
wimLink:SetPoint("TOPLEFT", thanks, "BOTTOMLEFT", 0, -6)
local general = page("General")
check(general, "showMinimap", "Show minimap button")
check(general, "showWhatsNew", "Show What's New after updates")
general:section("Confirmations")
check(general, "confirmCloseDraft", "Confirm before discarding an unsent draft")
check(general, "confirmCloseUnread", "Confirm before closing a conversation with unread messages")
menu(general, "closePopupPosition", "Popup position", {{"screen","Top of screen"},{"window","Chat window center"}}, 0,
    function() return addon.Option("confirmCloseDraft") or addon.Option("confirmCloseUnread") end)
general:watch(addon.RefreshReleaseNotesControls)
addon.RefreshNewsOptions = function() if general.panel:IsShown() then general:refresh() end end

StaticPopupDialogs["WIMMAX_RESET_SETTINGS"] = {
    text = "Restore all WIM Max settings to their defaults?",
    button1 = "Reset",
    button2 = CANCEL,
    OnAccept = general.panel.OnDefault,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}
local resetSettings = CreateFrame("Button", nil, general.frame, "UIPanelButtonTemplate")
resetSettings:SetText("Reset all settings")
resetSettings:SetSize(math.ceil(resetSettings:GetFontString():GetStringWidth()) + 24, 22)
general:section("Restore defaults")
general:place(resetSettings, optionLeft, 28)
resetSettings:SetScript("OnClick", function() StaticPopup_Show("WIMMAX_RESET_SETTINGS") end)

local requirements = CreateFrame("Frame", nil, info.frame)
requirements:SetWidth(1)
local heading = requirements:CreateFontString(nil, "ARTWORK", "GameFontNormal")
heading:SetPoint("TOPLEFT", 4, 0)
heading:SetText("Activation requirements")
sectionRule(info.frame, heading)
local function row(below, text, gap)
    local line = requirements:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    line:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -gap)
    line:SetJustifyH("LEFT")
    line:SetText(text)
    return line
end
local hint = row(heading, "Both requirements must be met for WIM Max to be active.", 6)
local dependency = row(hint, " ", 10)
local versionHover = CreateFrame("Frame", nil, requirements)
versionHover:SetPoint("LEFT", dependency, "RIGHT", 8, 0)
versionHover:EnableMouse(true)
local versionText = versionHover:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
versionText:SetPoint("LEFT")
local comparison = requirements:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
comparison:SetPoint("LEFT", versionHover, "RIGHT", 6, 0)
versionHover:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tip)
    GameTooltip:Show()
end)
local function hideVersionTip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
versionHover:SetScript("OnLeave", hideVersionTip)
versionHover:SetScript("OnHide", hideVersionTip)
local skin = row(dependency, "WIM skin", 12)
local picker = CreateFrame("DropdownButton", nil, requirements, "WowStyle1DropdownTemplate")
picker:SetSize(200, 26)
picker:SetPoint("LEFT", skin, "RIGHT", 8, 0)
local otherSkin = requirements:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
otherSkin:SetPoint("LEFT", picker, "RIGHT", 8, 0)
otherSkin:SetTextColor(0.7, 0.7, 0.7)
-- WIM registers each variant as a separate skin, with localized Classic colors.
-- Both pickers and the window hooks use the same set of supported names.
addon.SkinChoices = {}
if addon.hasWIM then
    local function add(family, variant)
        local name = variant and family .. " - " .. variant or family
        table.insert(addon.SkinChoices, {name = name, family = family, variant = variant})
    end
    add("WIM Classic")
    for _, color in ipairs({"Blue", "Green", "Red", "Yellow"}) do
        add("WIM Classic", WIM.L[color])
    end
    add("WIM Modern")
    add("WIM Modern", "Compact")
    add("WIM Max")
end

function addon.IsSkinSelected(name)
    local current = WIM.GetSelectedSkin()
    return current and current.title == name
end

function addon.ChooseSkin(name)
    if addon.IsSkinSelected(name) or not WIM.GetSkinTable(name) then return end
    WIM.LoadSkin(name)
    if WIM.options and WIM.options.NotifyModernSettings then WIM.options.NotifyModernSettings() end
end

picker:SetupMenu(function(_, menu)
    local group
    for _, choice in ipairs(addon.SkinChoices) do
        local name = choice.name
        if WIM.GetSkinTable(name) then
            if group ~= choice.family then
                group = choice.family
                menu:CreateTitle(group)
            end
            local label = choice.variant or (name == "WIM Max" and "Max" or "Default")
            menu:CreateRadio(label, addon.IsSkinSelected, function() addon.ChooseSkin(name) end, name)
        end
    end
end)
requirements:SetHeight(100)
local function resizeInfo()
    layoutBeta()
    local separateLine = repoLabel:GetStringWidth() + link:GetWidth() + 20 > info.frame:GetWidth()
    link:ClearAllPoints()
    if separateLine then
        link:SetPoint("TOPLEFT", repoLabel, "BOTTOMLEFT", 0, -3)
    else
        link:SetPoint("LEFT", repoLabel, "RIGHT", 8, 0)
    end
    credits:ClearAllPoints()
    credits:SetPoint("TOPLEFT", repoLabel, "BOTTOMLEFT", 0, separateLine and -38 or -18)
    requirements:ClearAllPoints()
    requirements:SetPoint("TOPLEFT", wimLink, "BOTTOMLEFT", -4, -18)
    local top, bottom = info.frame:GetTop(), picker:GetBottom()
    if top and bottom then info.frame:SetHeight(math.max(1, top - bottom + 4)) end
end
info.frame:HookScript("OnSizeChanged", function(self, width)
    if self.lastInfoWidth ~= width then
        self.lastInfoWidth = width
        resizeInfo()
    end
end)
local yes = "|TInterface\\RaidFrame\\ReadyCheck-Ready:16|t "
local no = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:16|t "
info:watch(function()
    dependency:SetText(addon.hasWIM and yes .. "WIM detected" or no .. "WIM not detected")
    versionHover:SetShown(addon.hasWIM or false)
    comparison:SetText("")
    if addon.hasWIM then
        local installed = C_AddOns.GetAddOnMetadata("WIM", "Version")
        local tested = installed == testedWIM
        versionText:SetText((tested and "|cff66dd66" or "|cffffaa44") .. (installed and installed ~= "" and installed or "Version unknown") .. "|r")
        versionHover:SetSize(math.ceil(versionText:GetStringWidth()), math.ceil(versionText:GetStringHeight()) + 4)
        versionHover.tip = tested and "Tested with this release of WIM Max." or "Untested with this release of WIM Max."
        if not tested then comparison:SetText("(tested with " .. testedWIM .. ")") end
    end
    local selected = addon.hasWIM and WIM.GetSelectedSkin and WIM.GetSelectedSkin()
    local name = selected and selected.title
    local supported = name and addon.SkinFamily and addon.SkinFamily()
    local display = "Unavailable"
    if supported then
        display = name
        if name == "WIM Modern" or name == "WIM Classic" then display = name .. " - Default" end
    elseif name then
        display = "Unsupported"
    end
    skin:SetText((not addon.hasWIM and "|cffaaaaaa-  |r" or supported and yes or no) .. "WIM skin")
    picker:SetEnabled(addon.hasWIM or false)
    picker:GenerateMenu()
    picker:OverrideText(display)
    otherSkin:SetText(name and not supported and name or "")
    resizeInfo()
end)
if addon.hasWIM then
    hooksecurefunc(WIM, "LoadSkin", function()
        if info.frame:IsVisible() then info:refresh() end
    end)
end

function addon.OpenSettings()
    Settings.OpenToCategory(root:GetID())
end

local debugEnabled = false
local function debugMessage(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100WIM Max:|r " .. text)
end
SLASH_WIMMAX1 = "/wimmax"
SlashCmdList.WIMMAX = function(input)
    local command = (input or ""):lower():match("^%s*(.-)%s*$")
    if command == "help" then
        openCommands()
    elseif addon.ToggleQuickSettings and (command == "quicksettings" or command == "qs") then
        addon.ToggleQuickSettings()
    elseif command == "whatsnew" then
        addon.OpenReleaseNotes()
    elseif command == "debug whatsnew reset" then
        addon.ResetReleaseNotes()
    elseif command == "debug on" or command == "debug off" then
        debugEnabled = command == "debug on"
        if not debugEnabled and addon.StopDemo then addon.StopDemo() end
        debugMessage(debugEnabled and "Debug on for this session. Type /wimmax demo for help." or "Debug off.")
    elseif command == "debug" or command:match("^debug%s") then
        debugMessage("Debug " .. (debugEnabled and "on" or "off") .. ". /wimmax debug on | off | whatsnew reset")
    elseif command == "demo" or command:match("^demo%s") then
        if not debugEnabled then
            debugMessage("Debug is off. Use /wimmax debug on first.")
        elseif not addon.RunDemo then
            debugMessage("Demo unavailable. Check that WIM is loaded.")
        else
            addon.RunDemo(command:sub(5):match("^%s*(.-)%s*$"), debugMessage)
        end
    else
        addon.OpenSettings()
    end
end

local mapButton = CreateFrame("Button", "WIMMaxMinimapButton", Minimap)
mapButton:Hide()
mapButton:SetSize(28, 28)
mapButton:SetFrameStrata("MEDIUM")
mapButton:SetFrameLevel(Minimap:GetFrameLevel() + 8)
mapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mapButton:RegisterForDrag("LeftButton")
local function bar(layer, width, height, r, g, b)
    local texture = mapButton:CreateTexture(nil, layer)
    texture:SetPoint("CENTER")
    texture:SetSize(width, height)
    texture:SetColorTexture(r, g, b, 1)
end
bar("BACKGROUND", 19, 8, 0.19, 0.11, 0.04)
bar("BACKGROUND", 8, 19, 0.19, 0.11, 0.04)
bar("ARTWORK", 17, 6, 1, 0.73, 0.21)
bar("ARTWORK", 6, 17, 1, 0.73, 0.21)

local function positionButton(angle)
    local radians = math.rad(angle)
    mapButton:ClearAllPoints()
    mapButton:SetPoint("CENTER", Minimap, "CENTER",
        math.cos(radians) * Minimap:GetWidth() / 2,
        math.sin(radians) * Minimap:GetHeight() / 2)
end
local libIcon
local launcherName = "WIM Max"
local function launcherClick(owner, button)
    if button ~= "LeftButton" and not (button == "RightButton" and addon.hasWIM) then return end
    if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    local tip = libIcon and libIcon.tooltip
    if tip and tip.IsOwned and tip:IsOwned(owner) then tip:Hide() end
    if button == "LeftButton" then addon.OpenSettings() else addon.ToggleQuickSettings() end
end
local function tooltipLines(tip)
    tip:SetText(launcherName)
    tip:AddDoubleLine("Left-click", "WIM Max Settings", 1, 0.82, 0, 1, 1, 1)
    if addon.hasWIM then
        tip:AddDoubleLine("Right-click", "Quick Settings", 1, 0.82, 0, 1, 1, 1)
    end
    tip:AddLine("Drag to move", 0.8, 0.8, 0.8)
end
function addon.RefreshMinimap()
    local visible = addon.Option("showMinimap")
    if libIcon then
        local settings = db()
        local state = settings.minimapIcon
        if not state then
            state = {minimapPos = addon.Option("minimapAngle"), hide = not visible}
            settings.minimapIcon = state
            libIcon:Refresh(launcherName, state)
        elseif state.hide ~= (not visible) then
            state.hide = not visible
            if visible then libIcon:Show(launcherName) else libIcon:Hide(launcherName) end
        end
    else
        positionButton(addon.Option("minimapAngle"))
        mapButton:SetShown(visible)
    end
end
general:watch(addon.RefreshMinimap)
mapButton:RegisterEvent("PLAYER_LOGIN")
mapButton:SetScript("OnEvent", function(self)
    local broker = LibStub and LibStub("LibDataBroker-1.1", true)
    libIcon = broker and LibStub("LibDBIcon-1.0", true)
    if libIcon then
        self:Hide()
        local settings = db()
        settings.minimapIcon = settings.minimapIcon or {minimapPos = addon.Option("minimapAngle")}
        settings.minimapIcon.hide = not addon.Option("showMinimap")
        local launcher = broker:NewDataObject(launcherName, {
            type = "launcher", label = launcherName,
            icon = "Interface\\AddOns\\WIM_Max\\Textures\\minimap_plus.tga",
            OnClick = launcherClick,
            OnTooltipShow = tooltipLines,
        })
        libIcon:Register(launcherName, launcher, settings.minimapIcon)
    else
        addon.RefreshMinimap()
    end
end)
Minimap:HookScript("OnSizeChanged", function()
    if mapButton:IsShown() then positionButton(addon.Option("minimapAngle")) end
end)
mapButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    tooltipLines(GameTooltip)
    GameTooltip:Show()
end)
mapButton:SetScript("OnLeave", function(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end)
mapButton:SetScript("OnMouseDown", function(self) self.dragged = false end)
mapButton:SetScript("OnDragStart", function(self)
    self.dragged = true
    GameTooltip:Hide()
    self:SetScript("OnUpdate", function()
        local x, y = GetCursorPosition()
        local cx, cy = Minimap:GetCenter()
        if not cx then return end
        local scale = Minimap:GetEffectiveScale()
        local angle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
        db().minimapAngle = angle
        positionButton(angle)
    end)
end)
local function stopDrag(self) self:SetScript("OnUpdate", nil) end
mapButton:SetScript("OnDragStop", stopDrag)
mapButton:SetScript("OnHide", stopDrag)
mapButton:SetScript("OnClick", function(self, button)
    if not self.dragged then launcherClick(self, button) end
end)

-- Register this page last, even if WIM is missing and only General is available.
local function registerCommands()
    commands = page("Commands")
    local body = commands.frame
    commands:label("Click a command to select it for copying.", "GameFontHighlight", 24)
    local rows = {}
    local column, longest = 0, 0
    local function entry(text, description)
        local link = copyLink(body, text, text, true)
        commands:place(link, optionLeft, 38)
        local action = body:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        action:SetText(description)
        column = math.max(column, link:GetWidth() + 16)
        longest = math.max(longest, action:GetStringWidth())
        rows[#rows + 1] = {link = link, action = action}
    end
    commands:section("Settings and help")
    entry("/wimmax", "Open WIM Max settings.")
    entry("/wimmax whatsnew", "Browse release notes.")
    entry("/wimmax help", "Open this command guide.")
    commands:section("Quick Settings")
    entry("/wimmax quicksettings", "Open or close Quick Settings.")
    entry("/wimmax qs", "Shortcut for /wimmax quicksettings.")
    if not addon.hasWIM then
        commands:label("Quick Settings requires WIM.", "GameFontHighlightSmall", 22)
    end
    commands:label("Commands are case-insensitive.", "GameFontHighlightSmall", 20)
    local function layout()
        local stacked = body:GetWidth() < optionLeft + column + longest + 8
        for _, row in ipairs(rows) do
            row.action:ClearAllPoints()
            if stacked then
                row.action:SetPoint("TOPLEFT", row.link, "BOTTOMLEFT", 0, -1)
            else
                row.action:SetPoint("LEFT", row.link, "LEFT", column, 0)
            end
        end
    end
    body:HookScript("OnSizeChanged", layout)
    layout()
end

if not addon.hasWIM then
    registerCommands()
    return
end

local appearance = page("Appearance")
function addon.SetKeepVisibleDefault(enabled)
    if addon.Option("showPin") then appearance:set("keepVisibleDefault", enabled) end
end

appearance:section("Window")
local function colorSetting(key, title, fallback)
    local label = appearance.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetText(title .. ":")
    appearance:place(label, optionLeft, 29)
    local swatch = CreateFrame("Button", nil, appearance.frame, "ColorSwatchTemplate")
    swatch:SetPoint("LEFT", label, "RIGHT", 6, 0)
    appearance:watch(function() swatch:SetColorRGB(unpack(db()[key] or fallback)) end)
    swatch:SetScript("OnClick", function()
        local original = db()[key]
        local c = original or fallback
        ColorPickerFrame:SetupColorPickerAndShow({
            r=c[1], g=c[2], b=c[3], hasOpacity=false,
            swatchFunc=function() appearance:set(key, {ColorPickerFrame:GetColorRGB()}) end,
            cancelFunc=function() appearance:set(key, original) end,
        })
    end)
    local reset = CreateFrame("Button", nil, appearance.frame)
    reset:SetNormalFontObject("GameFontNormalSmall")
    reset:SetHighlightFontObject("GameFontHighlightSmall")
    reset:SetText("Reset to default")
    reset:SetSize(reset:GetFontString():GetStringWidth() + 6, 20)
    reset:SetPoint("LEFT", swatch, "RIGHT", 8, 0)
    reset:SetScript("OnClick", function()
        appearance:set(key, nil)
    end)

end
colorSetting("accent", "Accent color", {138/255, 121/255, 88/255})
check(appearance, "whisperClassAccent", "Class-colored whisper and tab borders (WIM Max skin only)")
check(appearance, "alwaysResize", "Always show resize handle (WIM Max skin only)")
appearance:section("Title bar")
check(appearance, "showPin", 'Show "Keep visible" pin')
check(appearance, "keepVisibleDefault", "Keep all new windows visible (pinned)", childIndent, function() return addon.Option("showPin") end)
check(appearance, "showQuickSettings", 'Show "Quick Settings" button')
menu(appearance, "alwaysGroupHeaderButtons", "Group title bar buttons (WIM Max skin only)", {{true,"Always"},{false,"When space is limited"}})
check(appearance, "showNoGuild", "Show <No Guild> for characters without a guild")
check(appearance, "hideGuild", "Hide guild name when space is limited (WIM Max skin only)")
appearance:section("Tabs")
check(appearance, "showTabClose", "Show close button when hovering over a tab")
appearance:section("Scrolling")
check(appearance, "showJump", "Show jump-to-bottom button")
local function jumpEnabled() return addon.Option("showJump") end
check(appearance, "showCount", "Show unread count", childIndent, jumpEnabled)
appearance:section("Text box")
check(appearance, "maxMultiline", "Multi-Line Input (WIM Max skin only)")
menu(appearance, "maxInputLines", "Maximum Lines", {{2,"2"},{3,"3"},{4,"4"},{5,"5"},{6,"6"}}, childIndent, function() return addon.Option("maxMultiline") end)
check(appearance, "showEmoticons", "Show emoticon picker")
check(appearance, "highlightTextbox", "Highlight text box when focused (WIM Max skin only)")

local status = page("Status Indicators")
status:section("Contact status")
check(status, "presenceBorder", "Show contact status indicator")
status:section("Group status rings (WIM Max skin only)")
check(status, "guildRing", "Show online/offline ring in Guild windows")
check(status, "officerRing", "Show online/offline ring in Officer windows")
check(status, "partyRing", "Show member status ring in Party windows")
check(status, "raidRing", "Show member status ring in Raid windows")
check(status, "instanceRing", "Show member status ring in Instance windows")

local alerts = page("Notifications")
alerts:section("Flash window border on new whispers")
check(alerts, "flashIdle", "When the window is already open and inactive")
check(alerts, "flashOpened", "When a whisper opens the window")
alerts:section("Jump to bottom")
check(alerts, "pulseJump", "Pulse for new messages", 0, jumpEnabled)

alerts:section("Draft reminders")
check(alerts, "draftBorder", "Pulse reminder for unsent text")
menu(alerts, "draftDelay", "Delay after typing", {{1,"1 sec"},{2,"2 sec"},{3,"3 sec"},{5,"5 sec"}}, childIndent, function() return addon.Option("draftBorder") end)

alerts:section("Inactive tabs")
check(alerts, "showTabDraft", "Show draft icon on inactive whisper tabs")
check(alerts, "showTabUnread", "Pulse inactive tabs with unread messages")

local sessions = page("Sessions")
check(sessions, "separators", "Show session separators")
menu(sessions, "sessionInactivityMinutes", "New session after inactivity",
    {{0,"Off"},{15,"15 min"},{30,"30 min"},{60,"1 h"},{90,"90 min"},{120,"2 h"},{240,"4 h"}},
    childIndent, function() return addon.Option("separators") end)

registerCommands()
