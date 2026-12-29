local _, addon = ...
if not addon.hasWIM then return end

local atlas = "Interface\\AddOns\\WIM_Max\\Textures\\roster_arcs.png"
local order = {"online", "afk", "dnd", "offline"}
local labels = {online = "Online", afk = "AFK", dnd = "DND", offline = "Offline"}
local guildOrder = {"online", "offline"}
local ringOption = {party = "partyRing", raid = "raidRing", guild = "guildRing", officer = "officerRing", battleground = "instanceRing"}
local visible = {}

local function addMember(list, unit, name, connected)
    local status = "online"
    if not connected then status = "offline"
    elseif UnitIsAFK(unit) then status = "afk"
    elseif UnitIsDND(unit) then status = "dnd" end
    list[#list + 1] = {name = name or UNKNOWN, status = status}
end

local function roster(kind)
    local list = {}
    local instance = kind == "battleground"
    if instance and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return list end
    if kind == "raid" or (instance and IsInRaid(LE_PARTY_CATEGORY_INSTANCE)) then
        if not IsInRaid() then return list end
        for i = 1, GetNumGroupMembers(instance and LE_PARTY_CATEGORY_INSTANCE or nil) do
            local name, _, _, _, _, _, _, connected = GetRaidRosterInfo(i)
            if name then addMember(list, "raid"..i, name, connected) end
        end
    else
        addMember(list, "player", UnitName("player"), true)
        for i = 1, 4 do
            local unit = "party"..i
            if UnitExists(unit) then
                addMember(list, unit, GetUnitName(unit, true), UnitIsConnected(unit))
            end
        end
    end
    if #list <= 5 then
        table.sort(list, function(a, b) return a.name < b.name end)
    end
    return list
end

-- Each cell contains a clockwise white arc beginning at twelve o'clock.
-- Rotate the sample coordinates inside its padded cell to place the arc.
local function setArc(tex, first, last, status)
    local cell = last - first - 1
    local cx = (cell % 16) * 64 + 32
    local cy = math.floor(cell / 16) * 64 + 32
    local angle = first * 2 * math.pi / 128
    local c, s = math.cos(angle), math.sin(angle)
    local function uv(x, y)
        return (cx + c*x + s*y)/1024, (cy - s*x + c*y)/512
    end
    local ulx, uly = uv(-22, -22)
    local llx, lly = uv(-22, 22)
    local urx, ury = uv(22, -22)
    local lrx, lry = uv(22, 22)
    tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
    tex:SetVertexColor(unpack(addon.presenceColors[status]))
    tex:Show()
end

local function hideTooltip(button)
    local anchor = button.wimMaxRosterTip
    if anchor and GameTooltip:IsOwned(anchor) then GameTooltip:Hide() end
    button.wimMaxRosterTip = nil
end

local function tooltip(window, list, totals, total)
    local button = window.widgets.chat_info
    local anchor = addon.GetStatusTooltipAnchor(window)
    if not GameTooltip:IsOwned(anchor) then GameTooltip:SetOwner(anchor, "ANCHOR_RIGHT") end
    GameTooltip:SetText(window.widgets.from:GetText() or "")
    if list and #list <= 5 then
        for _, member in ipairs(list) do
            if member.status ~= "online" then
                local color = addon.presenceColors[member.status]
                GameTooltip:AddDoubleLine(member.name, labels[member.status], 1, 1, 1, unpack(color))
            end
        end
        if totals.online == #list then
            GameTooltip:AddLine(#list == 1 and "1 member online" or ("All %d members online"):format(#list), 1, 1, 1)
        end
    else
        for _, status in ipairs(list and order or guildOrder) do
            local color = addon.presenceColors[status]
            local value = tostring(totals[status])
            if not list then
                local onlinePercent = math.floor(100 * totals.online / total + 0.5)
                value = ("%s (%d%%)"):format(value, status == "online" and onlinePercent or 100 - onlinePercent)
            end
            GameTooltip:AddDoubleLine(labels[status], value, color[1], color[2], color[3], 1, 1, 1)
        end
    end
    GameTooltip:Show()
    button.wimMaxRosterTip = anchor
end

local function rosterSummary(kind)
    local list, total
    local totals = {online = 0, afk = 0, dnd = 0, offline = 0}
    if kind == "officer" then
        total = 0
        local canListen = {}
        for i = 1, GetNumGuildMembers(true) do
            local name, _, rank, _, _, _, _, _, online = GetGuildRosterInfo(i)
            if name and rank then
                if canListen[rank] == nil then
                    canListen[rank] = not not select(3, C_GuildInfo.GuildControlGetRankFlags(rank))
                end
                if canListen[rank] then
                    total = total + 1
                    local status = online and "online" or "offline"
                    totals[status] = totals[status] + 1
                end
            end
        end
    elseif kind == "guild" then
        local members, online = GetNumGuildMembers(true)
        total = members or 0
        if online == nil then
            online = 0
            for i = 1, total do
                if select(9, GetGuildRosterInfo(i)) then online = online + 1 end
            end
        end
        totals.online = math.min(total, online)
        totals.offline = total - totals.online
    else
        list = roster(kind)
        total = #list
        for _, m in ipairs(list) do totals[m.status] = totals[m.status] + 1 end
    end
    return list, totals, total
end

local function drawRing(window, list, totals, total)
    local button = window.widgets.chat_info
    local ring = button.wimMaxRoster
    if not ring then
        ring = CreateFrame("Frame", nil, button)
        ring:SetSize(36, 36)
        ring:SetPoint("CENTER", window.widgets.class_icon)
        ring:EnableMouse(false)
        ring.arcs = {}
        button.wimMaxRoster = ring
    end
    local used, before, previous = 0, 0, 0
    local function segment(status, count)
        if count == 0 then return end
        before = before + count
        local boundary = math.floor(before * 128 / total + 0.5)
        if boundary == previous then return end
        used = used + 1
        local tex = ring.arcs[used]
        if not tex then
            tex = ring:CreateTexture(nil, "ARTWORK")
            tex:SetAllPoints()
            tex:SetTexture(atlas, "CLAMP", "CLAMP", "LINEAR")
            ring.arcs[used] = tex
        end
        setArc(tex, previous, boundary, status)
        previous = boundary
    end
    if list and #list <= 5 then
        for _, m in ipairs(list) do segment(m.status, 1) end
    else
        for _, status in ipairs(list and order or guildOrder) do segment(status, totals[status]) end
    end
    for i = used + 1, #ring.arcs do ring.arcs[i]:Hide() end
    if list and window.chatType ~= "battleground" then button:SetText(total) end
    ring:SetShown(used > 0)
end

local function refresh(window)
    local button = window.widgets.chat_info
    local family = addon.SkinFamily()
    local option = ringOption[window.chatType]
    local eligible = family and option and addon.WindowKind(window) == "chat" and button:IsVisible()
    local maxSkin = family == "WIM Max"
    local showRing = eligible and maxSkin and addon.Option(option, window)
    local showTip = eligible and button.wimMaxRosterHovered and (not maxSkin or showRing)
    -- Native skins only need roster updates while the counter is hovered.
    visible[window] = eligible and (maxSkin or showTip) or nil
    if not showRing and button.wimMaxRoster then button.wimMaxRoster:Hide() end
    if not showRing and not showTip then
        hideTooltip(button)
        return
    end
    local list, totals, total
    local sample = window.wimMaxDemo
    if sample then
        list, totals, total = sample.members, sample.totals, sample.total
    else
        list, totals, total = rosterSummary(window.chatType)
    end
    if showRing then drawRing(window, list, totals, total) end
    if showTip and total > 0 then
        tooltip(window, list, totals, total)
    else
        hideTooltip(button)
    end
end

function addon.RefreshDemoRoster(window)
    if window.wimMaxDemo then
        window.widgets.chat_info.wimMaxRosterHovered = window.wimMaxDemo.tip == "portrait"
        refresh(window)
    end
end

function addon.RefreshRosterRings()
    for window in pairs(visible) do refresh(window) end
end

local function updateCounter(window)
    local button = window.widgets.chat_info
    local insets = button.wimMaxRosterInsets
    if addon.SkinFamily() == "WIM Modern" and addon.WindowKind(window) == "chat" and ringOption[window.chatType] and button:IsVisible() then
        -- Modern Compact inherits a 14-unit inset on each side of a 35-unit
        -- portrait. Use the square inside the circle as the mouse target.
        local icon = window.widgets.class_icon
        local side = math.min(icon:GetWidth(), icon:GetHeight()) / math.sqrt(2)
        local x = (button:GetWidth() - side) / 2
        local y = (button:GetHeight() - side) / 2
        insets = insets or {button:GetHitRectInsets()}
        button.wimMaxRosterInsets = insets
        button:SetHitRectInsets(math.min(insets[1], x), math.min(insets[2], x),
            math.min(insets[3], y), math.min(insets[4], y))
    elseif insets then
        button:SetHitRectInsets(unpack(insets))
        button.wimMaxRosterInsets = nil
    end
    refresh(window)
end

hooksecurefunc(WIM, "ApplySkinToWindow", function(window)
    local button = window.widgets.chat_info
    if not button then return end
    if not button.wimMaxRosterHooks then
        button.wimMaxRosterHooks = true
        local function update() updateCounter(window) end
        button:HookScript("OnShow", update)
        button:HookScript("OnHide", function(self)
            self.wimMaxRosterHovered = nil
            update()
        end)
        -- Registering a widget resets every window, including inactive tabs.
        -- SetDefaults calls SetActive(false). Restore only counters that were
        -- active in a live chat, never a new or recycled frame.
        local active, wasActive = button.active
        hooksecurefunc(button, "SetActive", function(self)
            wasActive, active = active, self.active
            update()
        end)
        if button.SetDefaults then
            hooksecurefunc(button, "SetDefaults", function(self)
                if wasActive and not self.active and self.enabled ~= false
                    and window.type == "chat" and window.chatType
                    and WIM.windows.active.chat[window.theUser] == window then
                    self:SetActive(true)
                end
            end)
        end
        button:HookScript("OnEnter", function(self)
            self.wimMaxRosterHovered = true
            refresh(window)
        end)
        button:HookScript("OnLeave", function(self)
            self.wimMaxRosterHovered = nil
            hideTooltip(self)
            if addon.SkinFamily() ~= "WIM Max" then visible[window] = nil end
        end)
    end
    updateCounter(window)
end)

local events = CreateFrame("Frame")
events:RegisterEvent("GUILD_ROSTER_UPDATE")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_FLAGS_CHANGED")
events:RegisterEvent("UNIT_FLAGS")
events:RegisterEvent("UNIT_CONNECTION")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
local queued, guildChanged, groupChanged = false, false, false
events:SetScript("OnEvent", function(_, event, unit)
    if not next(visible) then return end
    if unit and (event == "UNIT_FLAGS" or event == "PLAYER_FLAGS_CHANGED" or event == "UNIT_CONNECTION")
        and unit ~= "player" and not unit:match("^party%d+$") and not unit:match("^raid%d+$") then return end
    guildChanged = guildChanged or event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD"
    groupChanged = groupChanged or event ~= "GUILD_ROSTER_UPDATE"
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        for window in pairs(visible) do
            local guildRoster = window.chatType == "guild" or window.chatType == "officer"
            if (guildRoster and guildChanged) or (not guildRoster and groupChanged) then
                refresh(window)
            end
        end
        guildChanged, groupChanged = false, false
    end)
end)
