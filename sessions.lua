-- Graphical separators for whisper sessions.
local path = "Interface\\AddOns\\WIM_Max\\Textures\\session_"
local _, addon = ...
if not addon.hasWIM then return end
local lastWhisper = {}
local whispers = {
    CHAT_MSG_WHISPER = true, CHAT_MSG_WHISPER_INFORM = true,
    CHAT_MSG_BN_WHISPER = true, CHAT_MSG_BN_WHISPER_INFORM = true,
}

local function contact(window)
    if window.isBN then
        local bn = window.bn
        local tag = bn and bn.id and select(3, WIM.utils.bnet.GetBNGetFriendInfoByID(bn.id))
        return "bn:" .. tostring(tag or window.theUser)
    end
    return GetRealmName() .. ":" .. tostring(window.theUser):lower()
end

function addon.SessionRowHeight(chat)
    local _, fontHeight = chat:GetFont()
    return math.ceil(math.max(13, fontHeight or 13)) + 6
end

local function separatorText(chat, stamp)

    local label = date("%d/%m/%y %H:%M:%S", stamp)
    -- An inline glyph strip can use a smaller size than the surrounding chat.
    local glyphs = "0123456789/: "
    local parts = {}
    for i = 1, #label do
        local cell = glyphs:find(label:sub(i, i), 1, true) - 1
        local x = cell * 16
        parts[i] = ("|T%sglyphs.png:13:7:0:0:256:32:%d:%d:0:32|t"):format(path, x, x + 16)
    end
    local rowHeight = addon.SessionRowHeight(chat)
    -- The unused last atlas cell is transparent. Each gutter reserves 2 units
    -- horizontally and makes room for 3 extra units above and below the row.
    local gap = ("|T%sglyphs.png:%d:2:0:0:256:32:240:256:0:32|t"):format(path, rowHeight)
    local middle = gap .. table.concat(parts) .. gap
    local function rule(side, width)
        return "|T" .. path .. side .. ".png:1:" .. width .. "|t"
    end
    -- Measure complete inline textures using the chat font: tag sizes need
    -- not equal the final rendered widths at the current font and UI scale.
    local function fittedWidth()
        local measure = chat.wimMaxSessionMeasure
        if not measure then
            measure = chat:CreateFontString(nil, "ARTWORK")
            measure:Hide()
            chat.wimMaxSessionMeasure = measure
        end
        measure:SetFont(chat:GetFont())
        local available = chat:GetWidth() - 4
        if chat.GetTextInsets then
            local left, right = chat:GetTextInsets()
            available = available - (left or 0) - (right or 0)
        end
        local low, high = 1, math.max(1, math.floor(available))
        while low < high do
            local trial = math.ceil((low + high) / 2)
            measure:SetText(rule("left", trial) .. middle .. rule("right", trial))
            if measure:GetUnboundedStringWidth() <= available then
                low = trial
            else
                high = trial - 1
            end
        end
        return low
    end
    local width = fittedWidth()
    return rule("left", width) .. middle .. rule("right", width)
end

-- Empty color spans carry a marker without occupying a chat row.
-- Both spans close before the original message or any of its hyperlinks.
local tag = "|c001ac092|r|c"
local pattern = "^|c001ac092|r|c(%x%x%x%x%x%x%x%x)|r"
local displays = setmetatable({}, {__mode = "k"})
local function render(chat, stamp, original)
    local prefix = tag .. ("%08x"):format(stamp) .. "|r"
    if addon.SkinFamily() and addon.Option("separators", chat.parentWindow) then
        return prefix .. separatorText(chat, stamp) .. "\n" .. original
    end
    return prefix .. original
end

local function refresh(chat)
    chat:TransformMessages(function(text)
        return type(text) == "string" and text:sub(1, #tag) == tag
    end, function(text, ...)
        local encoded, start = text:match(pattern .. "()")
        if not encoded then return text, ... end
        local original = text:sub(start)
        local left = "|T" .. path .. "left.png:"
        if original:sub(1, #left) == left then
            local newline = original:find("\n", 1, true)
            if newline then original = original:sub(newline + 1) end
        end
        return render(chat, tonumber(encoded, 16), original), ...
    end)
end

function addon.RefreshSeparators()
    if addon.SkinFamily() then
        for chat in pairs(displays) do refresh(chat) end
    end
end

local function attach(chat)
    if displays[chat] ~= nil then return end
    displays[chat] = true
    local append = chat.AddMessage
    chat.AddMessage = function(frame, text, ...)
        if not addon.SkinFamily() then return append(frame, text, ...) end
        local stamp = frame.wimMaxPendingSeparator
        if stamp and type(text) == "string" and text:find("%S") then
            frame.wimMaxPendingSeparator = nil
            text = render(frame, stamp, text)
        end
        return append(frame, text, ...)
    end
    local queued, width = false, math.floor(chat:GetWidth())
    chat:HookScript("OnSizeChanged", function()
        if queued or not addon.SkinFamily() then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            local current = math.floor(chat:GetWidth())
            if addon.SkinFamily() and current > 0 and current ~= width then
                width = current
                refresh(chat)
            end
        end)
    end)
end

-- WIM supplies each saved record's original timestamp while replaying history.
-- Keep the decorator outside the history database and the WIM message pipeline.
local history = WIM.modules.History
if history then
    local replay = history.OnWindowCreated
    history.OnWindowCreated = function(self, window, ...)
        if not addon.SkinFamily() or window.type ~= "whisper" then
            return replay(self, window, ...)
        end
        local markers = WIMMaxSessions and WIMMaxSessions[contact(window)]
        local chat = window.widgets.chat_display
        attach(chat)
        local append = chat.AddMessage
        if addon.Option("separators") and not lastWhisper[contact(window)] then
            -- History appends a standalone space before the first live message.
            -- The session marker already provides the separation on that row.
            chat.AddMessage = function(frame, text, ...)
                if text == " " and select("#", ...) == 0 then return end
                return append(frame, text, ...)
            end
        end
        local add = window.AddMessage
        local last
        window.AddMessage = function(win, ...)
            local stamp = win.nextStamp
            if stamp and markers and markers[stamp] and stamp ~= last then
                chat.wimMaxPendingSeparator = stamp
                last = stamp
            end
            return add(win, ...)
        end
        local ok, err = pcall(replay, self, window, ...)
        chat.wimMaxPendingSeparator = nil
        chat.AddMessage = append
        window.AddMessage = add
        if not ok then error(err) end
    end
end

hooksecurefunc(WIM, "ApplySkinToWindow", function(window)
    if window.type ~= "whisper" then return end
    local chat = window.widgets.chat_display
    local enabled = addon.SkinFamily() ~= nil
    if displays[chat] ~= nil and displays[chat] ~= enabled then
        displays[chat] = enabled
        refresh(chat)
    end
    if not enabled or window.wimMaxSessionHook then return end
    attach(chat)
    local deliver = window.AddEventMessage
    window.wimMaxSessionHook = true
    window.AddEventMessage = function(win, r, g, b, event, ...)
        if not addon.SkinFamily() then return deliver(win, r, g, b, event, ...) end
        if whispers[event] then
            local key = contact(win)
            local stamp = tonumber(select(29, ...) or false) or time()
            local previous = lastWhisper[key]
            local minutes = addon.Option("sessionInactivityMinutes")
            lastWhisper[key] = math.max(previous or stamp, stamp)
            if not previous or (minutes > 0 and stamp - previous >= minutes * 60) then
                WIMMaxSessions = WIMMaxSessions or {}
                local markers = WIMMaxSessions[key] or {}
                WIMMaxSessions[key] = markers
                markers[stamp] = true
                chat.wimMaxPendingSeparator = stamp
            end
        end
        local result = deliver(win, r, g, b, event, ...)
        chat.wimMaxPendingSeparator = nil
        return result
    end
end)
