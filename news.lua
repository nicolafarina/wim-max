local folder, addon = ...
local release = C_AddOns.GetAddOnMetadata(folder, "Version")
local revision = C_AddOns.GetAddOnMetadata(folder, "X-Build")
addon.buildLabel = release .. " (" .. revision .. ")"
local popup, never, later, dismiss, showVersion, versionScroll
local history = addon.releaseHistory
local windowWidth, windowHeight = 720, 456
local versionStep = 31
local function chat(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100WIM Max:|r " .. text, 1, 1, 1)
end

function addon.InitReleaseNotes(settings, existing)
    if not settings.releaseNotes then
        settings.releaseNotes = {}
        if not existing then
            settings.releaseNotes.announcedBuild = addon.buildLabel
            settings.releaseNotes.read = release
        end
    end
end

function addon.RefreshReleaseNotesControls()
    if not later then return end
    local automatic = addon.Option("showWhatsNew")
    never:SetChecked(not automatic)
    later:SetEnabled(automatic)
end

local function scrollPane(parent, x, y, width, height)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", x, -y)
    scroll:SetSize(width, height)
    scroll.scrollBarHideable = true
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width, 1)
    scroll:SetScrollChild(content)
    if scroll.ScrollBar then
        scroll.ScrollBar:Hide()
        scroll:HookScript("OnScrollRangeChanged", function(self)
            self.ScrollBar:SetShown(self:GetVerticalScrollRange() > 0)
        end)
    end
    return scroll, content
end

local function divider(parent, x, y, width, height)
    local bar = parent:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", x, -y)
    bar:SetSize(width, height)
    bar:SetColorTexture(0.48, 0.39, 0.26, 0.65)
end

local function makeBrowser(parent)
    local versions = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    versions:SetPoint("TOPLEFT", 23, -69)
    versions:SetText("Versions")
    local list
    versionScroll, list = scrollPane(parent, 20, 92, 139, 300)
    local buttons = {}
    local name = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    name:SetPoint("TOPLEFT", 203, -65)
    local date = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    date:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -5)
    local scroll, body = scrollPane(parent, 203, 117, 470, 275)
    local rows = {}

    local function selectVersion(index)
        local entry = history[index]
        name:SetText(entry.version)
        local stamp = entry.date and ("Released " .. entry.date) or "Unreleased"
        date:SetText(entry.build and (stamp .. " (" .. entry.build .. ")") or stamp)
        for i, button in ipairs(buttons) do
            button.selection:SetShown(i == index)
            button.stripe:SetShown(i == index)
        end

        local offset, indent = 0, 0
        for i, block in ipairs(entry.blocks) do
            local row = rows[i]
            if not row then
                row = {text = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight"),
                    bullet = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")}
                row.text:SetJustifyH("LEFT")
                row.text:SetJustifyV("TOP")
                row.text:SetWordWrap(true)
                row.bullet:SetText("•")
                rows[i] = row
            end
            local kind, bullet = block[1], block[1] == "bullet"
            if kind == "heading" then
                indent = 0
                if i > 1 then offset = offset + 8 end
            elseif kind == "subheading" then
                if indent > 0 then offset = offset + 5 end
                indent = 8
            end
            local inset = indent + (bullet and 15 or 0)
            row.text:SetFontObject(kind == "heading" and GameFontNormal or GameFontHighlight)
            row.text:SetWidth(body:GetWidth() - inset - 2)
            row.text:SetPoint("TOPLEFT", body, "TOPLEFT", inset, -offset)
            row.text:SetText(kind == "subheading" and ("|cffffd98a" .. block[2] .. "|r") or block[2])
            row.text:Show()
            row.bullet:SetPoint("TOPLEFT", body, "TOPLEFT", indent, -offset)
            row.bullet:SetShown(bullet)
            offset = offset + math.ceil(row.text:GetStringHeight()) + 6
        end
        for i = #entry.blocks + 1, #rows do
            rows[i].text:Hide()
            rows[i].bullet:Hide()
        end
        body:SetHeight(math.max(1, offset))
        scroll:SetVerticalScroll(0)
    end

    for i, entry in ipairs(history) do
        local button = CreateFrame("Button", nil, list)
        button:SetPoint("TOPLEFT", 0, -(i - 1) * versionStep)
        button:SetSize(list:GetWidth(), versionStep - 2)
        button.selection = button:CreateTexture(nil, "BACKGROUND")
        button.selection:SetAllPoints()
        button.selection:SetColorTexture(0.41, 0.31, 0.15, 0.52)
        button.stripe = button:CreateTexture(nil, "ARTWORK")
        button.stripe:SetPoint("TOPLEFT")
        button.stripe:SetPoint("BOTTOMLEFT")
        button.stripe:SetWidth(2)
        button.stripe:SetColorTexture(0.89, 0.70, 0.34, 1)
        local hover = button:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(0.9, 0.75, 0.45, 0.12)
        local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", 10, 0)
        label:SetPoint("RIGHT", -4, 0)
        label:SetJustifyH("LEFT")
        label:SetText(entry.version)
        button:SetScript("OnClick", function() selectVersion(i) end)
        buttons[i] = button
    end
    list:SetHeight(math.max(1, #buttons * versionStep))
    return selectVersion
end

function addon.OpenReleaseNotes(version, fromUpdate)
    if not popup then
        popup = CreateFrame("Frame", "WIMMaxReleaseNotes", UIParent, "BackdropTemplate")
        popup:SetFrameStrata("FULLSCREEN_DIALOG")
        popup:SetSize(windowWidth, windowHeight)
        popup:SetPoint("CENTER")
        popup:EnableMouse(true)
        popup:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
            insets = {left = 5, right = 5, top = 5, bottom = 5}})
        popup:SetBackdropColor(0.075, 0.06, 0.045, 1)
        table.insert(UISpecialFrames, "WIMMaxReleaseNotes")
        local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        local logo = popup:CreateTexture(nil, "ARTWORK")
        logo:SetSize(30, 30)
        logo:SetPoint("TOPLEFT", 18, -13)
        logo:SetTexture("Interface\\AddOns\\" .. folder .. "\\Textures\\wim_max_logo.tga")
        local title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
        title:SetText("What's New in WIM Max")
        divider(popup, 18, 51, 684, 1)
        divider(popup, 184, 62, 1, 330)
        divider(popup, 18, 405, 684, 1)
        showVersion = makeBrowser(popup)
        never = CreateFrame("CheckButton", nil, popup, "UICheckButtonTemplate")
        never:SetSize(24, 24)
        never:SetPoint("BOTTOMLEFT", 17, 16)
        local label = never:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", never, "RIGHT", 3, 0)
        label:SetText("Never show automatically again")
        never:SetHitRectInsets(0, -label:GetStringWidth()-3, 0, 0)
        later = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
        later:SetSize(140, 24)
        later:SetPoint("BOTTOMRIGHT", -112, 16)
        later:SetText("Remind me later")
        later:SetScript("OnClick", function() popup:Hide() end)
        never:SetScript("OnClick", function(self)
            WIMMaxDB.showWhatsNew = not self:GetChecked()
            addon.RefreshReleaseNotesControls()
            addon.RefreshNewsOptions()
        end)
        dismiss = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
        dismiss:SetSize(84, 24)
        dismiss:SetPoint("BOTTOMRIGHT", -20, 16)
        dismiss:SetScript("OnClick", function()
            if popup.fromUpdate then WIMMaxDB.releaseNotes.read = release end
            popup:Hide()
        end)
    end
    popup.fromUpdate = fromUpdate == true
    never:SetShown(popup.fromUpdate)
    later:SetShown(popup.fromUpdate)
    dismiss:SetText(popup.fromUpdate and "Got it" or "Close")
    addon.RefreshReleaseNotesControls()
    popup:SetScale(math.min(1, (UIParent:GetWidth() - 12) / windowWidth,
        (UIParent:GetHeight() - 12) / windowHeight))
    popup:Show()
    local index = 1
    if version then
        for i, entry in ipairs(history) do
            if entry.version == version then
                index = i
                break
            end
        end
    end
    showVersion(index)
    versionScroll:SetVerticalScroll(math.min((index - 1) * versionStep, versionScroll:GetVerticalScrollRange()))
    popup:Raise()
end

function addon.CheckReleaseNotes()
    local state = WIMMaxDB.releaseNotes
    if state.announcedBuild ~= addon.buildLabel then
        state.announcedBuild = addon.buildLabel
        chat("Updated to " .. addon.buildLabel .. ". Type \"/wimmax whatsnew\" to view the release notes.")
    end
    -- Match the manual view, including the draft in development builds.
    if state.read ~= release and addon.Option("showWhatsNew") then addon.OpenReleaseNotes(nil, true) end
end

function addon.ResetReleaseNotes()
    WIMMaxDB.releaseNotes = {}
    WIMMaxDB.showWhatsNew = true
    if popup then popup:Hide() end
    addon.RefreshNewsOptions()
    chat("Update test ready. Type /reload to show the update notice and What's New.")
end
