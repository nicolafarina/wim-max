local folder, addon = ...
if not addon.hasWIM then return end
local art = "Interface\\AddOns\\" .. folder .. "\\Textures\\"
local openPanel
local inlineTokens = {}

local pickerRank = {}
for rank, token in ipairs({
    -- First row: smile, grin, wink, tongue, frown, tears.
    ":)", ":D", "{wink}", ":p", ":(", ":'(",
    -- Other expressions.
    ":]", ":*", "8)", "8|", "O.O", "':.", "O.o", "o_o", ":$", "{zipper}",
    "{wasntme}", "{nervous}", "{mmm}", "{dull}", "{tired}", "{ouch}", ">:(",
    "{angry}", "{evil}", "{devil}", "{angel}", "{ninja}", "{drunk}", "{puke}",
    -- Hearts and affection, then gestures.
    "{heart}", "(u)", "{rose}", "{hi}", "{yes}", "{no}", "{wait}", "{callme}",
    "{flex}", "{rock}", "{flip}", "{butt}",
    -- Food, drinks, objects and symbols.
    "{eat}", "{coffee}", "{beer}", "{martini}", "{smoke}", "{phone}", "{money}", "{rain}", "{boom}",
}) do
    pickerRank[token] = rank
end

local function pickerOrder(left, right)
    local leftRank = pickerRank[left] or math.huge
    local rightRank = pickerRank[right] or math.huge
    if leftRank == rightRank then return left < right end
    return leftRank < rightRank
end

function addon.EmoticonMessageText(text)
    if not text:find("|T", 1, true) then return text end
    return (text:gsub("|T[^|]+|t", inlineTokens))
end

local function inlineEmoticon(token)
    local file = WIM.GetEmoteTexture(token)
    if not file or file == "" then return token end
    local image = "|T" .. file .. ":0:0|t"
    inlineTokens[image] = token
    return image
end
addon.InlineEmoticon = inlineEmoticon

local function insertEmoticon(box, token)
    box:Insert(inlineEmoticon(token))
end

local function createPanel(button, box)
    local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    panel:Hide()
    panel.parentWindow = button.parentWindow
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetPoint("BOTTOMRIGHT", button.icon, "TOPRIGHT", 3, 5)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
        insets = {left = 1, right = 1, top = 1, bottom = 1}
    })
    local tip = panel:CreateTexture(nil, "OVERLAY")
    tip:SetSize(10, 5)
    tip:SetPoint("TOP", panel, "BOTTOMRIGHT", -11, 0)
    tip:SetTexture(art .. "picker_tip.tga")
    local cells = {}
    local previousEscape
    local function closeOnEscape() panel:Hide() end
    panel:SetScript("OnHide", function()
        if box:GetScript("OnEscapePressed") == closeOnEscape then
            box:SetScript("OnEscapePressed", previousEscape)
        end
        panel:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        if openPanel == panel then openPanel = nil end
    end)
    panel:SetScript("OnEvent", function()
        if not panel:IsMouseOver() and not button:IsMouseOver() then panel:Hide() end
    end)
    local function createCell()
        local cell = CreateFrame("Button", nil, panel)
        cell.parentWindow = button.parentWindow
        cell:SetSize(24, 24)
        local icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon = icon
        icon:SetPoint("CENTER")
        icon:SetSize(16, 16)
        local hover = cell:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 0.81, 0.5, 0.19)
        cell:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Sent as " .. self.token)
            local aliases = {WIM.GetEmoteAlias(self.token)}
            table.sort(aliases)
            if #aliases > 0 then GameTooltip:AddLine(WIM.L["Also"] .. ": " .. table.concat(aliases, ", "), 0.8, 0.8, 0.8, true) end
            GameTooltip:Show()
        end)
        local function hideTip(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        cell:SetScript("OnLeave", hideTip)
        cell:SetScript("OnHide", hideTip)
        cell:SetScript("OnClick", function(self)
            panel:Hide()
            box:SetFocus()
            insertEmoticon(box, self.token)
        end)
        return cell
    end
    function panel:refreshAccent()
        local family = button.family
        local c = family == "WIM Max" and self.parentWindow.wimMaxAccent
        local r, g, b = 0.54, 0.47, 0.35
        if c then r, g, b = unpack(c)
        elseif family == "WIM Classic" then r, g, b = 0.42, 0.43, 0.40
        elseif family == "WIM Modern" then r, g, b = 0.55, 0.37, 0.19 end
        self:SetBackdropBorderColor(r, g, b, 1)
        tip:SetVertexColor(r, g, b)
    end
    function panel:open()
        if openPanel then openPanel:Hide() end
        self:SetScale(button:GetEffectiveScale() / UIParent:GetEffectiveScale())
        local strata = button:GetFrameStrata()
        self:SetFrameStrata(strata == "TOOLTIP" and "TOOLTIP" or "FULLSCREEN_DIALOG")
        self:SetFrameLevel(button:GetFrameLevel() + 32)
        local list = {WIM.GetEmotes()}
        table.sort(list, pickerOrder)
        if #list == 0 then return end
        self:refreshAccent()
        self:SetBackdropColor(0.10, 0.085, 0.075, 1)
        self:SetSize(12 + 24 * math.min(6, #list), 12 + 24 * math.ceil(#list / 6))
        for i, token in ipairs(list) do
            local cell = cells[i]
            if not cell then
                cell = createCell()
                cells[i] = cell
                cell:SetPoint("TOPLEFT", 6 + (i-1)%6 * 24, -6 - math.floor((i-1)/6) * 24)
            end
            cell.token = token
            cell.icon:SetTexture(WIM.GetEmoteTexture(token))
            cell:Show()
        end
        for i = #list + 1, #cells do cells[i]:Hide() end
        previousEscape = box:GetScript("OnEscapePressed")
        box:SetScript("OnEscapePressed", closeOnEscape)
        self:RegisterEvent("GLOBAL_MOUSE_DOWN")
        openPanel = self
        self:Show()
    end
    return panel
end

function addon.RefreshEmoticonAccent(window)
    if openPanel and openPanel.parentWindow == window then openPanel:refreshAccent() end
end

function addon.CreateEmoticonButton(window, box, send, separator)
    local enter = box:GetScript("OnEnterPressed")
    if enter then
        box:SetScript("OnEnterPressed", function(self, ...)
            if not addon.SkinFamily() then return enter(self, ...) end
            local draft = self:GetText()
            local message = addon.EmoticonMessageText(draft)
            if draft ~= message then self:SetText(message) end
            return enter(self, ...)
        end)
    end
    local button = CreateFrame("Button", nil, window)
    button.parentWindow = window
    button:SetSize(20, 18)
    button:SetFrameLevel(send:GetFrameLevel())
    local icon = button:CreateTexture(nil, "ARTWORK")
    button.icon = icon
    icon:SetSize(16, 16)
    icon:SetPoint("CENTER")
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(icon)
    highlight:SetBlendMode("ADD")
    highlight:SetAlpha(0.38)
    local function brightness()
        icon:SetAlpha(((window.wimMaxDemo and window.wimMaxDemo.focus) or box:HasFocus() or button:IsMouseOver()) and 1 or 0.6)
    end
    local function hideButtonTip()
        if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    end
    button:SetScript("OnEnter", function()
        brightness()
        if button.panel and button.panel:IsShown() then return end
        GameTooltip:SetOwner(button, "ANCHOR_TOP")
        GameTooltip:SetText("Insert emoticon")
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        brightness()
        hideButtonTip()
    end)
    box:HookScript("OnEditFocusGained", brightness)
    box:HookScript("OnEditFocusLost", brightness)
    window.wimMaxPicker = button
    function button:showPreview()
        if not window.wimMaxDemo or (openPanel and openPanel ~= self.panel) then return end
        self.panel = self.panel or createPanel(self, box)
        self.panel:open()
        return self.panel
    end
    button:SetScript("OnClick", function()
        hideButtonTip()
        box:SetFocus()
        if not button.panel then button.panel = createPanel(button, box) end
        if button.panel:IsShown() then button.panel:Hide() else button.panel:open() end
    end)
    button:SetScript("OnHide", function()
        hideButtonTip()
        if button.panel then button.panel:Hide() end
    end)
    function button:update(family, enabled)
        local input = family == "WIM Modern" and window.wimChrome and window.wimChrome.input
        if input then self:SetFrameLevel(math.max(input:GetFrameLevel(), box:GetFrameLevel()) + 6) end
        if self.family ~= family or self.inputAnchor ~= input or self.enabled ~= enabled then
            self.inputAnchor, self.enabled = input, enabled
            if self.panel then self.panel:Hide() end
            self.family = family
            self:ClearAllPoints()
            if family == "WIM Max" then
                self:SetPoint("RIGHT", separator, "LEFT", -2, 0)
                icon:SetSize(16, 16)
                icon:SetTexture(art .. "picker_smile.tga")
                icon:SetVertexColor(1, 0.83, 0.55)
            elseif enabled then
                if family == "WIM Modern" then
                    self:SetPoint("RIGHT", input or box, "RIGHT", -1, 0)
                else
                    self:SetPoint("LEFT", box, "RIGHT", 14, 0)
                end
                icon:SetSize(15, 15)
                icon:SetTexture(WIM.GetEmoteTexture(":)"))
                icon:SetVertexColor(1, 1, 1)
            else
                self.family = nil
            end
        end
        if enabled and highlight:GetTexture() ~= icon:GetTexture() then
            highlight:SetTexture(icon:GetTexture())
        end
        self:SetShown(enabled and box:IsVisible())
        if enabled then brightness() end
    end
    return button
end
