local _, addon = ...
if not addon.hasWIM then return end
local path = "Interface\\AddOns\\WIM_Max\\Textures\\"
local bronze = {138/255, 121/255, 88/255}
local classAccents = {}
local pieces = {"tl", "tr", "bl", "br", "t", "b", "l", "r", "bg"}
local windowSkins = setmetatable({}, {__mode = "k"})

-- Forbidden frames, such as the trade window's money boxes, raise on any call
-- from addon code. None of them is inside a WIM window.
local function parentOf(frame)
    local ok, parent = pcall(frame.GetParent, frame)
    if ok then return parent end
end

local function database()
    if type(WIMMaxDB) ~= "table" then WIMMaxDB = {} end
    return WIMMaxDB
end

local function whisperBorderColor(win, info)
    local settings = database()
    local enabled = settings.whisperClassAccent
    if win.wimMaxDemo then enabled = win.wimMaxDemo.scene == "classes" end
    if addon.WindowKind(win) ~= "whisper" or not enabled then return nil end
    if win.isBN and (not win.bn or win.bn.client ~= BNET_CLIENT_WOW) then return settings.accent end
    if not info or info.tag == "GM" then return settings.accent end
    local hex = info.color
    if not classAccents[hex] then
        local r, g, b = WIM.utils.color.RGBHexToPercent(hex)
        -- Blend a quarter neutral gray into WIM's class color for the window trim.
        classAccents[hex] = {0.75*r + 0.125, 0.75*g + 0.125, 0.75*b + 0.125}
    end
    return classAccents[hex]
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
    if win.wimMaxDemo then focused = win.wimMaxDemo.focus end
    if focused and addon.SkinFamily() == "WIM Max" and (win.wimMaxDemo or database().highlightTextbox ~= false) then
        return win.wimMaxExpandedInput and "expanded" or "single"
    end
end

local function updateFocus(win, focused)
    local widgets = win.widgets
    local box = widgets.msg_box
    if focused == nil then focused = box and box:HasFocus() end
    local mode = focusMode(win, focused)
    win.wimMaxFocusMode = mode
    local c = win.wimMaxAccent or bronze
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
    local custom = win.wimMaxAccent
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
local characterAccounts = {}
local rosterAccounts = {}
local playingCharacters = {}
local conversationAccounts = setmetatable({}, {__mode = "k"})
local indexedAt
local function characterKey(name, realm)
    if not name or name == "" then return end
    local base, suffix = name:match("^([^-]+)%-(.+)$")
    realm = suffix or realm
    if not realm or realm == "" then return end
    return (base or name):lower() .. "@" .. realm:lower():gsub("[%s%-']", "")
end

-- Forever can give the same unqualified whisper target in the window and roster
-- even when GetRealmName() is empty.
local function whisperKey(name)
    if WIM.IsSecretValue and WIM.IsSecretValue(name) then return end
    if type(name) ~= "string" or name == "" then return end
    return characterKey(name, GetRealmName()) or name:lower()
end

local function foreverNameKey(name)
    if not localForever or (WIM.IsSecretValue and WIM.IsSecretValue(name)) or type(name) ~= "string" then return end
    local fullName = name:match("^[^-]+")
    if fullName and fullName:match("^%S+ %S+$") then return "forever:" .. fullName:lower() end
end

local function accountOffline(account)
    if not account then return false end
    local game = account.gameAccountInfo
    return account.isOnline == false or (account.isOnline == nil and game and game.isOnline == false)
end

local function indexAccount(key, account)
    local id = account.bnetAccountID
    if not key or not id then return end
    local previous = characterAccounts[key]
    -- Ambiguous identities must not expose another account's private note.
    characterAccounts[key] = (previous == nil or previous == id) and id or false
end

-- Some game rows omit the project ID. Only accept a positive edition
-- match, and never let a sub-icon override a different project ID.
local function currentProject(game)
    if game.wowProjectID and game.wowProjectID ~= 0 then return game.wowProjectID == WOW_PROJECT_ID end
    if not localForever or (WIM.IsSecretValue and WIM.IsSecretValue(game.subIcon)) then return false end
    return game.subIcon == "WoWF"
end

local function indexGame(key, account, game)
    if key then
        -- An unidentified session must not inherit a previous account match.
        if not account.bnetAccountID then
            characterAccounts[key] = false
            return
        end
        -- The primary session may also appear in the game list with fewer
        -- fields. Keep its verified edition, but still detect conflicting IDs.
        local previous = characterGames[key]
        if not previous or not currentProject(previous) or currentProject(game) then
            characterGames[key] = game
        end
        indexAccount(key, account)
    end
end

local function friendType(account, friend)
    -- Forever's Battle.net roster also contains in-game character friends.
    local levels = Enum and Enum.BattleNetFriendLevel
    local level = account and account.friendLevel
    if levels and not (WIM.IsSecretValue and WIM.IsSecretValue(level)) and level ~= nil then
        if level == levels.Title then return "WoW friend" end
        if level == levels.BattleTag or level == levels.RealID then return "Battle.net friend" end
    end
    if friend then return "WoW friend" end
end

local function characterFriend(win)
    local now = math.floor(GetTime())
    if indexedAt ~= now then
        indexedAt = now
        wipe(characterGames)
        wipe(characterAccounts)
        wipe(rosterAccounts)
        wipe(playingCharacters)
        local currentRegion = localForever and GetCurrentRegion and GetCurrentRegion()
        for index = 1, BNGetNumFriends() do
            local account = C_BattleNet.GetFriendAccountInfo(index)
            if account and account.bnetAccountID then rosterAccounts[account.bnetAccountID] = account end
            local bnet = WIM.utils.bnet
            local titleTarget
            local names = {}
            local complete = true
            local function record(game)
                if not game or (WIM.HasAnySecretValues and WIM.HasAnySecretValues(game.isOnline, game.clientProgram)) then
                    complete = false
                    return
                end
                if game.isOnline == false then return end
                if not game.isOnline or not game.clientProgram or game.clientProgram == "" then
                    complete = false
                    return
                end
                if game.clientProgram ~= "WoW" then return end
                if WIM.HasAnySecretValues and WIM.HasAnySecretValues(game.characterName, game.realmName, game.wowProjectID, game.isInCurrentRegion, game.regionID) then
                    complete = false
                    return
                end
                if game.wowProjectID and game.wowProjectID ~= 0 and game.wowProjectID ~= WOW_PROJECT_ID then return end
                local forever = localForever and currentProject(game)
                if forever then
                    local sameRegion = game.isInCurrentRegion
                    if sameRegion == nil and currentRegion and currentRegion > 0 and game.regionID and game.regionID > 0 then
                        sameRegion = currentRegion == game.regionID
                    end
                    if sameRegion == false then return end
                    -- Forever names are unique within a region, including across rulesets.
                    if sameRegion then indexGame(foreverNameKey(game.characterName), account, game) end
                end
                local name = game.characterName and game.characterName:match("^[^-]+")
                if not name then
                    complete = false
                    return
                end
                names[name:lower()] = true
                local key = characterKey(game.characterName, game.realmName)
                if not key and forever and game.characterName then
                    -- Forever can omit the realm even for an online title friend.
                    -- Use the client's whisper address only for the character actually playing.
                    if titleTarget == nil then
                        titleTarget = bnet.GetBNTitleFriendTarget and bnet.GetBNTitleFriendTarget(account.bnetAccountID) or false
                    end
                    local targetName = titleTarget and titleTarget:match("^[^-]+")
                    if targetName and targetName:lower() == game.characterName:lower() then
                        key = whisperKey(titleTarget)
                    end
                end
                indexGame(key, account, game)
            end
            local primary = account and account.gameAccountInfo
            if accountOffline(account) then
                -- Forever can open a title friend as a character whisper.
                -- A BattleTag or a custom display name is not a character identity.
                local id = account.bnetAccountID
                local target = bnet.GetBNTitleFriendTarget and bnet.GetBNTitleFriendTarget(id)
                local key = whisperKey(target)
                if not key and bnet.IsBNCharacterNamedFriend and bnet.IsBNCharacterNamedFriend(id) then
                    local name = account.accountName
                    if not (WIM.IsSecretValue and WIM.IsSecretValue(name)) and type(name) == "string" then
                        key = characterKey(name, GetRealmName())
                    end
                end
                indexAccount(key, account)
            end
            if account and account.isOnline ~= false then
                record(primary)
                local count = C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendNumGameAccounts(index)
                if type(count) == "number" and count >= 0 and C_BattleNet.GetFriendGameAccountInfo then
                    for slot = 1, count do
                        record(C_BattleNet.GetFriendGameAccountInfo(index, slot))
                    end
                    -- An absent character is meaningful only after reading every session.
                    if complete and account.bnetAccountID then playingCharacters[account.bnetAccountID] = names end
                end
            end
        end
    end
    local key = whisperKey(win.theUser)
    local id = characterAccounts[key]
    local regionKey = foreverNameKey(win.theUser)
    local regionalAccountID = characterAccounts[regionKey]
    if regionalAccountID ~= nil then
        -- Both lookups must agree if they resolve the same whisper.
        if id ~= nil and id ~= regionalAccountID then
            id = false
        else
            id = regionalAccountID
        end
    end
    local match = conversationAccounts[win]
    -- An ambiguous lookup (false) must never fall back to a previous ID.
    if key and id == nil and match and match.key == key then id = match.id end
    local account = rosterAccounts[id]
    local game = characterGames[regionKey] or characterGames[key]
    if not account then
        conversationAccounts[win] = nil
    else
        if not match or match.key ~= key or match.id ~= id then
            match = {key = key, id = id}
            conversationAccounts[win] = match
        end
        -- An offline whisper target can establish friendship alone. Only an
        -- online character in this edition can confirm the account label.
        if friendType(account) ~= "Battle.net friend" then
            match.verified = nil
        elseif game then
            match.verified = currentProject(game) and not accountOffline(account)
        end
    end
    if id == false then return nil, nil, nil end
    local names = playingCharacters[id]
    local name = key and win.theUser:match("^[^-]+")
    local absent = names and name and not names[name:lower()]
    return game, account, absent
end

local function guildPresence(name)
    if (WIM.IsSecretValue and WIM.IsSecretValue(name)) or not name or not IsInGuild() then return end
    local guild = WIM.lists and WIM.lists.guild
    local index = guild and guild[Ambiguate(name, "none")]
    if not index then return end

    -- WIM caches the row number. A roster update can put another member there.
    local member, _, _, _, _, _, _, _, online, flags, _, _, _, mobile = GetGuildRosterInfo(index)
    if (WIM.IsSecretValue and WIM.IsSecretValue(member)) or not member then return end
    local key = whisperKey(name)
    if not key or key ~= whisperKey(member) then return end
    if (WIM.HasAnySecretValues and WIM.HasAnySecretValues(online, flags, mobile)) or mobile then return nil, true end
    if online == false then return "offline", true end
    if online then
        if flags == 1 then return "afk", true end
        if flags == 2 then return "dnd", true end
        return "online", true
    end
    return nil, true
end

local groupContacts, groupIndexedAt = {}, nil
function addon.InvalidateGroupRoster()
    groupIndexedAt = nil
end

function addon.GroupMembership(name)
    if not IsInGroup() then return end
    local key = whisperKey(name)
    if not key then return end
    local now = math.floor(GetTime())
    if groupIndexedAt ~= now then
        groupIndexedAt = now
        wipe(groupContacts)
        local raid = IsInRaid()
        local prefix = raid and "raid" or "party"
        local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
        for i = 1, count do
            local unit = prefix .. i
            local member = whisperKey(GetUnitName(unit, true))
            if member and not UnitIsUnit(unit, "player") then groupContacts[member] = prefix end
        end
    end
    return groupContacts[key]
end

local function getPresence(win, info, friend, game, characterAbsent, guildStatus)
    if win.isBN then
        if info then
            local game = info.gameAccountInfo
            if accountOffline(info) then return "offline" end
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
        if friend and friend.connected == false then
            win.wimMaxReplyStatus = nil
            return "offline"
        end
        if friend and friend.connected then
            if friend.dnd then return "dnd" end
            if friend.afk then return "afk" end
            return "online"
        end
        if game then
            if game.isGameBusy then return "dnd" end
            if game.isGameAFK then return "afk" end
            return "online"
        end
        local status = guildStatus
        if not status and (accountOffline(info) or characterAbsent or win.online == false) then status = "offline" end
        if status then
            if status == "offline" then win.wimMaxReplyStatus = nil end
            return status
        end
        if win.wimMaxReplyUser == win.theUser and win.wimMaxReplyStatus then return win.wimMaxReplyStatus end
    end
    -- WIM initializes a newly opened whisper to online, even before a reply.
end

-- The WoW icon and the social badges must refer to the same character
-- that WIM currently shows in the account title, including during alt switches.
local function displayedWoWCharacter(game, title, allowBareName)
    if not game or (WIM.HasAnySecretValues and WIM.HasAnySecretValues(title, game.clientProgram, game.isOnline, game.characterName)) then return end
    if not title or not game.isOnline or game.clientProgram ~= "WoW" then return end
    local name = game.characterName
    if not name or name == "" then return end
    -- WIM omits the suffix when the character name is already the title.
    if allowBareName and title == name then return name end
    local suffix = " (" .. name .. ")"
    if title:sub(-#suffix) == suffix then return name end
end

local function accountRosterName(win, account)
    if not account or account.bnetAccountID ~= win.bn.id or accountOffline(account) then return end
    local game = account.gameAccountInfo
    local name = displayedWoWCharacter(game, addon.PlainWindowTitle(win), true)
    if not name then return end
    if WIM.HasAnySecretValues and WIM.HasAnySecretValues(game.wowProjectID, game.realmName, game.isInCurrentRegion, game.regionID) then return end
    if not currentProject(game) or game.isInCurrentRegion == false then return end
    if game.isInCurrentRegion == nil and game.regionID and game.regionID > 0 then
        local region = GetCurrentRegion and GetCurrentRegion()
        if region and region > 0 and region ~= game.regionID then return end
    end
    if game.realmName and game.realmName ~= "" and not name:find("-", 1, true) then
        return name .. "-" .. game.realmName
    end
    return name
end

local function contactState(win)
    local demo = win.wimMaxDemo
    if demo then
        return demo.status, demo.source, demo.account, demo.friend, demo.game, demo.guildmate, demo.group
    end
    -- The factory paints once before its onBeforeReturn callback.
    if addon.demoCreating and win.theUser == addon.demoCreating then return end
    local account, friend, game, characterAbsent
    local guildStatus, guildmate, group
    if win.isBN then
        local id = win.bn and win.bn.id
        account = id and C_BattleNet.GetAccountInfoByID(id)
        conversationAccounts[win] = nil
        -- Only resolve memberships. Keep account presence and portrait data separate.
        local target = accountRosterName(win, account)
        if target then
            guildStatus, guildmate = guildPresence(target)
            group = addon.GroupMembership(target)
        end
    else
        game, account, characterAbsent = characterFriend(win)
        friend = win.theUser and C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(win.theUser)
        guildStatus, guildmate = guildPresence(win.theUser)
        group = addon.GroupMembership(win.theUser)
    end
    local status, source = getPresence(win, account, friend, game, characterAbsent, guildStatus)
    -- Keep the relationship of a confirmed character match. The whisper
    -- itself still targets the character, including after an alt switch.
    return status, source, account, friend, game, guildmate, group
end

-- The Social panel identifies a WoW icon by client and optional sub-icon.
-- Only cache artwork. A late callback must never update a recycled window.
local clientIcons = {}
local function clientIcon(client, subIcon)
    if not C_Texture or not C_Texture.GetTitleIconTexture or not BNet_GetClientEmbeddedTexture then return end
    if WIM.IsSecretValue and WIM.IsSecretValue(subIcon) then return end
    local key = client .. ":" .. (subIcon or "")
    if clientIcons[key] == nil then
        clientIcons[key] = false
        C_Texture.GetTitleIconTexture(client, Enum.TitleIconVersion.Small, function(success, texture)
            if success and texture and texture ~= 0 then
                local size = addon.headerIconSize
                clientIcons[key] = BNet_GetClientEmbeddedTexture(texture, 32, 32, size, size, 0, addon.headerIconOffsetY) .. " "
            else
                clientIcons[key] = nil
            end
        end, subIcon)
    end
    return clientIcons[key] or nil
end

-- Warm both whisper icons before the first hover, even for offline contacts.
local whisperSubIcon = localForever and "WoWF" or nil
clientIcon("App")
clientIcon("WoW", whisperSubIcon)

local gameLabels = {online = "Online", afk = "AFK", dnd = "DND"}
local bnLabels = {online = "Online (Battle.net)", afk = "Away (Battle.net)", dnd = "Busy (Battle.net)"}
local function presenceLabel(status, source, account)
    if status == "offline" then return "Offline" end
    if not status then return "Status unknown" end
    if source == "Battle.net" then return bnLabels[status] end
    -- Character whispers use the local edition, even without a Battle.net session.
    local edition = source or (localForever and "WoW Forever" or "WoW")
    local game = source and account and account.gameAccountInfo
    local subIcon = game and game.subIcon
    if not source and localForever then subIcon = "WoWF" end
    local icon = clientIcon("WoW", subIcon) or ""
    return gameLabels[status] .. " (" .. icon .. edition .. ")"
end

local function lastOnlineLabel(stamp)
    if (WIM.IsSecretValue and WIM.IsSecretValue(stamp)) or type(stamp) ~= "number" or stamp <= 0 then return end
    local age = GetServerTime() - stamp
    if age < 0 then return end
    if age < 60 then return "Last online just now" end
    local seconds, unit = 60, "minute"
    if age >= 86400 then seconds, unit = 86400, "day"
    elseif age >= 3600 then seconds, unit = 3600, "hour" end
    local count = math.floor(age / seconds)
    return ("Last online %d %s%s ago"):format(count, unit, count == 1 and "" or "s")
end

local function friendNote(value)
    if (WIM.IsSecretValue and WIM.IsSecretValue(value)) or type(value) ~= "string" then return end
    if value:find("%S") then return (value:gsub("|", "||")) end
end

-- Limit the reading width with the actual tooltip font. Blizzard handles
-- wrapping of individual long words, including names and non-Latin text.
local noteMeasure
local noteWidth = 320
local function addNoteLine(text)
    noteMeasure:SetText(text)
    -- Prewrapped lines set the tooltip's width. Let Blizzard wrap oversized single words.
    GameTooltip:AddLine(text ~= "" and text or " ", 1, 1, 1, noteMeasure:GetUnboundedStringWidth() > noteWidth)
end
local function addContactNote(label, note)
    if not noteMeasure then
        noteMeasure = UIParent:CreateFontString(nil, "ARTWORK", "GameTooltipText")
        noteMeasure:Hide()
    end
    for line in (label .. note .. "\n"):gmatch("(.-)\n") do
        local current = line
        noteMeasure:SetText(line)
        if noteMeasure:GetUnboundedStringWidth() > noteWidth then
            current = ""
            for gap, word in line:gmatch("(%s*)(%S+)") do
                local candidate = current .. gap .. word
                noteMeasure:SetText(candidate)
                if current ~= "" and noteMeasure:GetUnboundedStringWidth() > noteWidth then
                    addNoteLine(current)
                    current = word
                else
                    current = candidate
                end
            end
        end
        addNoteLine(current)
    end
end

local function privateAccountName(account)
    local tag = account and account.battleTag
    return not (WIM.IsSecretValue and WIM.IsSecretValue(tag)) and type(tag) == "string" and tag:match("^[^#]+") or "Battle.net"
end

local function accountLabel(name, allowToken)
    if WIM.IsSecretValue and WIM.IsSecretValue(name) then return end
    if type(name) ~= "string" or name:find("%c") then return end
    if name:find("|", 1, true) then
        if not allowToken then return end
        -- Validate only the framing of WIM's long and short K-strings.
        -- Give WoW the original account label, including all name parts.
        local rest = name:gsub("|K[^|]+|k[^|]+|k", ""):gsub("|K[^|]+|k", "")
        if not rest:find("%S") then return name end
        return
    end
    if name:find("@", 1, true) then return end
    name = name:match("^[^#]+")
    if name and name:find("%S") then return name end
end

-- WIM can retain the original sender when the account name is missing.
-- Recheck the live ID before using that label, even for an open window.
local function accountWhisperLabel(id)
    local active = WIM.windows and WIM.windows.active
    if not id or not active or not active.whisper or not BNet_GetBNetIDAccount then return end
    for _, win in pairs(active.whisper) do
        if win.isBN and win.bn and win.bn.id == id then
            local label = accountLabel(win.theUser, true)
            local currentID = label and BNet_GetBNetIDAccount(win.theUser)
            if not (WIM.IsSecretValue and WIM.IsSecretValue(currentID)) and currentID == id then return label end
        end
    end
end

-- Re-read the label even after logout. Never cache an account name or
-- derive the character's identity from the account's new active character.
local function linkedAccountName(account, game)
    if WIM.IsSecretValue and WIM.IsSecretValue(account.accountName) then return end
    -- Use the same account name as WIM's direct Battle.net whisper, even
    -- when the friends list already has a shorter display label.
    local id = account.bnetAccountID
    local details = id and C_BattleNet.GetAccountInfoByID(id)
    if details then
        if details.bnetAccountID ~= id then return end
        if WIM.IsSecretValue and WIM.IsSecretValue(details.friendLevel) then return end
        if details.friendLevel ~= nil and friendType(details) ~= "Battle.net friend" then return end
        if WIM.IsSecretValue and WIM.IsSecretValue(details.accountName) then return end
        local name = accountLabel(details.accountName, true)
        if name then return name end
    end
    local name = accountLabel(account.accountName, true) or (game and accountWhisperLabel(id))
    if name then return name end
    return accountLabel(details and details.battleTag, false) or accountLabel(account.battleTag, false)
end

-- Inline textures use a white silhouette so each label and its icon share a tint.
local function membershipLabel(label, red, green, blue)
    local size = addon.headerIconSize
    local icon = ("|T%scontact_person.tga:%d:%d:0:%d:32:32:0:32:0:32:%d:%d:%d|t"):format(
        path, size, size, addon.headerIconOffsetY, red, green, blue)
    return icon .. (" |cff%02x%02x%02x%s|r"):format(red, green, blue, label)
end

local friendLabels = {
    ["WoW friend"] = membershipLabel("WoW friend", 225, 179, 73),
    ["Battle.net friend"] = membershipLabel("Battle.net friend", 225, 179, 73),
}
local guildLabel = membershipLabel("Guildmate", 115, 217, 115)
local membershipGap = "   "
local groupLabels = {
    party = membershipLabel("Party member", 115, 184, 255),
    raid = membershipLabel("Raid member", 255, 115, 115),
}

-- The account is a display hint for the active character, never a whisper address.
local function linkedAccountSuffix(win, account, game)
    if win.wimMaxDemo and not win.isBN and account then
        return " (" .. (clientIcon("App") or "") .. account.accountName .. ")"
    end
    if win.isBN or not account or (WIM.db and WIM.db.streamMode) then return end
    local match = conversationAccounts[win]
    if not match or not match.verified or match.id ~= account.bnetAccountID or match.key ~= whisperKey(win.theUser) then return end
    local name = linkedAccountName(account, game)
    if name then return " (" .. (clientIcon("App") or "") .. name .. ")" end
end

local function addContactDetails(win, account, friend, guildmate, group, activeGame)
    local relation = friendType(account, friend)
    local private = not win.wimMaxDemo and WIM.db and WIM.db.streamMode
    -- Keep the gold friendship marker in the same column as guild and group.
    -- An account whisper already shows the account name on its title line.
    local line = friendLabels[relation]
    if relation == "Battle.net friend" then
        local suffix = linkedAccountSuffix(win, account, activeGame)
        if suffix then line = line .. suffix end
    end
    if line then GameTooltip:AddLine(line, 0.8, 0.8, 0.8) end
    local groupLabel = groupLabels[group]
    local membership = guildmate and guildLabel or groupLabel
    if guildmate and groupLabel then membership = guildLabel .. membershipGap .. groupLabel end
    if membership then GameTooltip:AddLine(membership, 0.8, 0.8, 0.8) end
    if private then return end
    local characterNote = friend and friendNote(friend.notes)
    -- Only a Title row carries a character note. Never expose a BattleTag
    -- or Real ID account note in a character whisper.
    local accountNote = account and (win.isBN or relation == "WoW friend") and friendNote(account.note)
    if relation == "WoW friend" then
        -- Forever also delivers the character friend's note in the account row.
        characterNote = characterNote or accountNote
        accountNote = nil
    end
    if characterNote then addContactNote("Note: ", characterNote) end
    if accountNote and accountNote ~= characterNote then addContactNote("Note (Battle.net): ", accountNote) end
end

-- The character tooltip keeps the account on the friendship line. Only strip
-- our exact suffix, since WIM can rename or reuse the window at any time.
local function titleWithoutAccount(win)
    local title = win.widgets.from:GetText()
    local suffix = win.wimMaxAccountSuffix
    if not suffix or (WIM.IsSecretValue and WIM.IsSecretValue(title)) or not title then return title end
    if title:sub(-#suffix) == suffix then return title:sub(1, -#suffix - 1) end
    return title
end

-- Strip the inline icon for close confirmations and when rebuilding the header.
function addon.PlainWindowTitle(win)
    local title = titleWithoutAccount(win)
    local icon = win.wimMaxWoWIcon
    if not icon or (WIM.IsSecretValue and WIM.IsSecretValue(title)) or not title then return title end
    local first, last = title:find(icon, 1, true)
    if not first then return title end
    return title:sub(1, first - 1) .. title:sub(last + 1)
end

local function showNameTooltip(win, status, _, account, friend, game, guildmate, group)
    -- Keep the whole WIM title and the WoW icon even when the label is truncated.
    local name = titleWithoutAccount(win)
    if (WIM.IsSecretValue and WIM.IsSecretValue(name)) or not name or name == "" then
        name = win.isBN and "Battle.net" or "WoW"
    end
    -- The leading icon identifies the whisper destination, regardless of presence.
    local icon
    if win.isBN then
        icon = clientIcon("App")
        if WIM.db and WIM.db.streamMode then
            -- WIM may still show the Real ID for a moment after Streamer Mode is enabled.
            local alias = privateAccountName(account)
            local prefix = alias .. " ("
            if name:sub(1, #prefix) ~= prefix then name = alias end
        end
    else
        icon = clientIcon("WoW", whisperSubIcon)
        if not icon and whisperSubIcon then icon = clientIcon("WoW") end
    end
    GameTooltip:SetText((icon or "") .. name)
    addContactDetails(win, account, friend, guildmate, group, status ~= "offline" and game or nil)
    GameTooltip:Show()
end

function addon.ShowHeaderContactTooltip(win)
    showNameTooltip(win, contactState(win))
end

local function showContactTooltip(win, status, source, account)
    GameTooltip:SetText(presenceLabel(status, source, account))
    if win.isBN and status == "offline" and accountOffline(account) then
        local last = lastOnlineLabel(account.lastOnlineTime)
        if last then GameTooltip:AddLine(last, 0.8, 0.8, 0.8) end
    elseif win.isBN and source == "Battle.net" and (status == "afk" or status == "dnd") then
        -- A game AFK or DND would already be the primary label. Keep the
        -- active WoW edition visible when only the account is Away or Busy.
        local game = account and account.gameAccountInfo
        if game and game.isOnline and game.clientProgram == "WoW" then
            local online = presenceLabel("online", wowEdition(game.wowProjectID), account)
            GameTooltip:AddLine(online, 0.8, 0.8, 0.8)
        end
    end
    GameTooltip:Show()
end
function addon.ShowPortraitTooltip(win)
    showContactTooltip(win, contactState(win))
end

local presenceWindows = setmetatable({}, {__mode = "k"})
local statusTooltipOffsets = {
    ["WIM Classic"] = -4, -- Four transparent rows above the title bar.
    ["WIM Modern"] = 4,
    ["WIM Max"] = 1,
}

-- Position the title, presence and roster tooltips alike. A separate owner lets
-- the title and portrait refresh or dismiss only the tooltip under the cursor.
function addon.GetStatusTooltipAnchor(win, ownerKey)
    ownerKey = ownerKey or "wimMaxStatusTooltipAnchor"
    local anchor = win[ownerKey]
    if not anchor then
        anchor = CreateFrame("Frame", nil, win)
        anchor:EnableMouse(false)
        anchor:SetPoint("BOTTOMRIGHT", win.widgets.class_icon, "BOTTOMRIGHT")
        win[ownerKey] = anchor
    end
    local top = addon.maxPortraitTopOffset + (statusTooltipOffsets[addon.SkinFamily()] or 0)
    if anchor.topOffset ~= top then
        anchor:SetPoint("TOPLEFT", win, "TOPLEFT", 0, top)
        anchor.topOffset = top
    end
    return anchor
end

local function classInfo(name)
    if (WIM.IsSecretValue and WIM.IsSecretValue(name)) or type(name) ~= "string" then return end
    local info = WIM.constants.classes[name]
    if type(info) == "table" then return info end
end

local function friendClassName(game)
    if WIM.HasAnySecretValues and WIM.HasAnySecretValues(game.className, game.classFilename, game.classID) then return end
    if classInfo(game.className) then return game.className end
    local names = LOCALIZED_CLASS_NAMES_MALE
    local name = names and names[game.classFilename or game.className]
    if not name and game.classID and game.classID > 0 and C_CreatureInfo and C_CreatureInfo.GetClassInfo then
        local class = C_CreatureInfo.GetClassInfo(game.classID)
        name = class and class.className
    end
    if classInfo(name) then return name end
end

-- WIM's portrait, title, subtitle and player-info tooltip read the same window fields.
-- Fill gaps on the window and let WIM and the selected skin format the result.
local function syncFriendField(win, supplied, key, value)
    local current = win[key]
    if WIM.HasAnySecretValues and WIM.HasAnySecretValues(current, value) then return false end
    if value == "" or value == 0 then value = nil end
    if supplied[key] ~= current then supplied[key] = nil end
    if not supplied[key] then
        if not value or (current ~= nil and current ~= "" and current ~= 0) then return false end
    elseif supplied[key] == value then
        return false
    end
    supplied[key] = value
    win[key] = value or ""
    return true
end

local function syncFriendDetails(win, game)
    local supplied = win.wimMaxFriendFields
    if not game and not supplied then return end
    supplied = supplied or {}
    local level = game and game.characterLevel
    if (WIM.IsSecretValue and WIM.IsSecretValue(level)) or type(level) ~= "number" or level <= 0 then level = nil end
    local classChanged = syncFriendField(win, supplied, "class", game and friendClassName(game))
    local levelChanged = syncFriendField(win, supplied, "level", level)
    local raceChanged = syncFriendField(win, supplied, "race", game and game.raceName)
    syncFriendField(win, supplied, "location", game and game.areaName)
    win.wimMaxFriendFields = next(supplied) and supplied or nil
    if addon.WindowKind(win) ~= "whisper" then return end
    if classChanged then
        if not classInfo(win.class) then
            -- WIM sets these when a class is known, but leaves them alone for a blank class.
            win.classColor = "ffffff"
            local style = WIM.GetSelectedSkin().message_window.widgets.from
            if style.use_class_color then win.widgets.from:SetTextColor(WIM.utils.color.RGBHexToPercent(style.font_color)) end
        end
        win:UpdateIcon()
    end
    if classChanged or levelChanged or raceChanged then win:UpdateCharDetails() end
end

local function wowCharacterIcon(game, title)
    if displayedWoWCharacter(game, title) then return clientIcon("WoW", game.subIcon) end
end

local function syncWhisperTitle(win, relation, status, account, activeGame)
    -- WIM already writes the character in account whispers. In the other
    -- direction, supply the verified account without touching win.theUser.
    local game, suffix
    if relation == "Battle.net friend" then
        if win.isBN then
            if status ~= "offline" then game = account.gameAccountInfo end
        else
            suffix = linkedAccountSuffix(win, account, status ~= "offline" and activeGame or nil)
        end
    end
    if not game and not suffix and not win.wimMaxWoWIcon and not win.wimMaxAccountSuffix then return end
    local title = addon.PlainWindowTitle(win)
    if (WIM.IsSecretValue and WIM.IsSecretValue(title)) or not title or title == "" then return end
    local icon = wowCharacterIcon(game, title)
    if icon then
        local name = game.characterName
        title = title:sub(1, -#name - 2) .. icon .. name .. ")"
    elseif suffix then
        title = title .. suffix
    end
    win.wimMaxWoWIcon = icon
    win.wimMaxAccountSuffix = suffix
    local from = win.widgets.from
    if from:GetText() ~= title then from:SetText(title) end
end

local function syncAccountHeader(win, account)
    if not win.isBN or not win.bn or not account then return end
    local game = account.gameAccountInfo
    local client = game and game.clientProgram
    if WIM.HasAnySecretValues and WIM.HasAnySecretValues(client, win.theUser) then return end
    local offline = accountOffline(account)
    local inApp = client == "App" or client == "BSAp" or client == "CLNT"
    if not offline and not (game and game.isOnline and inApp) then return end

    -- WIM appends the active character in SendWho, but can keep that suffix
    -- when the friend returns to the launcher. Keep the whisper address intact.
    local title
    if win.wimMaxDemo then
        title = account.accountName
    elseif WIM.db and WIM.db.streamMode then
        title = privateAccountName(account)
    elseif win.theUser then
        title = WIM.utils.GetReadableName(win.theUser)
    end
    local from = win.widgets.from
    if title and from:GetText() ~= title then from:SetText(title) end
    if offline then client = nil end
    local redraw = win.bn.client ~= client or (win.class and win.class ~= "")
    win.bn.client, win.bn.toonName = client, ""
    win.bn.realmName, win.bn.faction = "", ""
    win.bn.class, win.bn.race, win.bn.level, win.bn.guild = "", "", "", ""
    win.class, win.race, win.level, win.guild = "", "", "", ""
    win.location = not offline and game.richPresence or ""
    win.bn.location, win.bn.gameText = win.location, win.location
    local details = win.widgets.char_info
    if details:GetText() and details:GetText() ~= "" then details:SetText("") end
    if win.classColor ~= "ffffff" then
        win.classColor = "ffffff"
        local style = WIM.GetSelectedSkin().message_window.widgets.from
        if style.use_class_color then from:SetTextColor(WIM.utils.color.RGBHexToPercent(style.font_color)) end
    end
    -- UpdateIcon is hooked; set all fields before refreshing the portrait.
    if redraw then win:UpdateIcon() end
end

-- Only a direct account whisper can represent a different WoW edition.
-- Cache file IDs, never a window. An asynchronous response can arrive after
-- a logout, a character change, or reuse of the frame for another whisper.
local editionFiles = {}
local function editionArtwork(win, status, account)
    if not win.isBN or not win.bn or not win.bn.id or not status or status == "offline"
        or not account or not C_Texture or not C_Texture.GetTitleIconTexture then return end
    local game = account.gameAccountInfo
    if not game or (WIM.HasAnySecretValues and WIM.HasAnySecretValues(account.bnetAccountID,
        game.clientProgram, game.isOnline, game.wowProjectID, game.subIcon)) then return end
    if account.bnetAccountID ~= win.bn.id or not game.isOnline or game.clientProgram ~= "WoW" then return end
    local project, subIcon = game.wowProjectID, game.subIcon
    if type(project) ~= "number" or project <= 0 or project == WOW_PROJECT_ID or subIcon == "WoWF" then return end
    -- The unqualified WoW logo belongs to Retail. Other editions need
    -- their own sub-icon so an unknown client never looks like Retail.
    if subIcon == "" then subIcon = nil end
    if not subIcon and project ~= WOW_PROJECT_MAINLINE then return end
    local key = subIcon or ""
    if editionFiles[key] == nil then
        editionFiles[key] = false
        local function request(version)
            C_Texture.GetTitleIconTexture("WoW", version, function(success, file)
                if success and file and file ~= 0 then
                    editionFiles[key] = file
                elseif version ~= Enum.TitleIconVersion.Small then
                    request(Enum.TitleIconVersion.Small)
                end
            end, subIcon)
        end
        request(Enum.TitleIconVersion.Medium or Enum.TitleIconVersion.Small)
    end
    return editionFiles[key] or nil, project == WOW_PROJECT_MAINLINE
end

-- Classic's 64-unit artwork has a 38-unit portrait. Max uses the same
-- proportions at 48 units. Both Modern variants use the whole icon.
local classicPortraitInset = 13
local function setPortraitBackground(win, skin, edition)
    local fill = win.wimMaxPortraitFill
    if not skin or (skin == "WIM Max" and not edition) then
        if fill then fill:Hide() end
        return
    end
    local icon = win.widgets.class_icon
    if not fill then
        local parent = icon:GetParent()
        fill = parent:CreateTexture(nil, "BACKGROUND", nil, -1)
        fill:SetColorTexture(0.04, 0.04, 0.04, 1)
        local mask = parent:CreateMaskTexture()
        mask:SetAtlas("CircleMaskScalable")
        mask:SetAllPoints(fill)
        fill:AddMaskTexture(mask)
        fill.circle = mask
        win.wimMaxPortraitFill = fill
    end
    local inset = skin == "WIM Classic" and classicPortraitInset or (skin == "WIM Max" and 10 or 0)
    if fill.inset ~= inset then
        -- Max draws its header on BORDER. Keep both portrait textures above
        -- it like the class icon, and restore the native layer on a skin change.
        local layer = skin == "WIM Max" and "ARTWORK" or "BACKGROUND"
        fill:SetDrawLayer(layer, -1)
        if win.wimMaxEditionLogo then win.wimMaxEditionLogo:SetDrawLayer(layer, 1) end
        fill:SetIgnoreParentAlpha(skin ~= "WIM Max")
        fill:ClearAllPoints()
        fill:SetPoint("TOPLEFT", icon, "TOPLEFT", inset, -inset)
        fill:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -inset, inset)
        fill.inset = inset
    end
    local faded = skin ~= "WIM Max" and win.wimMaxPresence and win.wimMaxPresence.dotBrightness == 0
    fill:SetAlpha(not faded and 1 or 0)
    fill:SetShown(icon:IsShown())
    return fill
end

local function setContactPortrait(win, offline, edition, trimRetailRim)
    local skin = (offline or edition) and addon.SkinFamily() or nil
    local fill = setPortraitBackground(win, skin, edition)
    local icon = win.widgets.class_icon
    local logo = win.wimMaxEditionLogo
    if logo and not edition then logo:Hide() end
    if edition and fill then
        if not logo then
            logo = icon:GetParent():CreateTexture(nil, fill:GetDrawLayer(), nil, 1)
            logo:SetAllPoints(fill)
            win.wimMaxEditionLogo = logo
        end
        -- Retail's gold rim merges with Max's status ring, especially when AFK.
        -- Clip only the logo. Keep the W at its original scale over the full backing.
        local circle = fill.circle
        if trimRetailRim and skin == "WIM Max" then
            if not logo.innerCircle then
                local mask = icon:GetParent():CreateMaskTexture()
                mask:SetAtlas("CircleMaskScalable")
                mask:SetSize(23, 23)
                mask:SetPoint("CENTER", fill, "CENTER")
                logo.innerCircle = mask
            end
            circle = logo.innerCircle
        end
        if logo.activeCircle ~= circle then
            if logo.activeCircle then logo:RemoveMaskTexture(logo.activeCircle) end
            logo:AddMaskTexture(circle)
            logo.activeCircle = circle
        end
        if logo.file ~= edition then
            logo:SetTexture(edition, "CLAMP", "CLAMP", "LINEAR")
            logo.file = edition
        end
        -- WIM may repaint the underlying class even while this account is
        -- playing Retail. Keep the original bounds, mask and mouse target.
        win.wimMaxCustomPortrait = true
        icon:SetTexture(nil)
        logo:SetShown(icon:IsShown())
    elseif offline then
        local crop = skin == "WIM Modern" and classicPortraitInset / 64 or 0
        win.wimMaxCustomPortrait = true
        icon:SetTexture(path .. "presence_offline.png", "CLAMP", "CLAMP", "LINEAR")
        icon:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
    elseif win.wimMaxCustomPortrait then
        win.wimMaxCustomPortrait = nil
        win:UpdateIcon()
    end
end

local function updatePresence(win)
    local border = win.wimMaxPresence
    local icon = win.widgets.class_icon
    if not presenceWindows[win] or addon.WindowKind(win) ~= "whisper" or not icon then
        syncWhisperTitle(win)
        addon.SetHeaderFriendship(win, nil)
        syncFriendDetails(win, nil)
        addon.SyncPlayerLookup(win, "offline")
        setContactPortrait(win, false)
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
                    if win.wimMaxPortraitFill then win.wimMaxPortraitFill:SetAlpha(brightness > 0 and 1 or 0) end
                end
            end
            elapsedHover = elapsedHover + elapsed
            if elapsedHover < 0.06 then return end
            elapsedHover = 0
            if self:IsMouseOver() and not addon.IsTitleTooltipTarget(win) then
                local focus = GetMouseFoci and GetMouseFoci()[1] or (GetMouseFocus and GetMouseFocus())
                while focus and focus ~= win and focus.parentWindow ~= win do
                    focus = parentOf(focus)
                end
                if focus then
                    if not GameTooltip:IsOwned(tipAnchor) then
                        GameTooltip:SetOwner(tipAnchor, "ANCHOR_RIGHT")
                        showContactTooltip(win, contactState(win))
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
    local status, source, account, friend, game, guildmate, group = contactState(win)
    local relation = friendType(account, friend)
    addon.SetHeaderFriendship(win, relation, guildmate, group)
    syncAccountHeader(win, account)
    syncWhisperTitle(win, relation, status, account, game)
    syncFriendDetails(win, status ~= "offline" and game or nil)
    addon.SyncPlayerLookup(win, status)
    -- All supported skins share the offline portrait. Unknown keeps WIM's icon.
    local showStatus = win.wimMaxDemo or database().presenceBorder ~= false
    local edition, isRetail = editionArtwork(win, status, account)
    setContactPortrait(win, showStatus and status == "offline", edition, showStatus and isRetail)
    border:SetShown(icon:IsShown())
    if GameTooltip:IsOwned(tipAnchor) then showContactTooltip(win, status, source, account) end
    if win.wimMaxTitleTipAnchor and GameTooltip:IsOwned(win.wimMaxTitleTipAnchor) then
        addon.GetStatusTooltipAnchor(win, "wimMaxTitleTipAnchor")
        showNameTooltip(win, status, source, account, friend, game, guildmate, group)
    end
    if status and showStatus then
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
    return classInfo(win.class)
end

local function isConversation(win)
    return addon.WindowKind(win) == "whisper" or addon.WindowKind(win) == "chat"
end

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
            local enabled = isConversation(win) and family ~= nil and addon.Option("showEmoticons", win)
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
            local phase = win.wimMaxDemo and 0 or (GetTime() - changedAt - addon.Option("draftDelay")) * math.pi
            appliedAlpha = baseAlpha * (0.80 + 0.20 * math.cos(phase))
            box:SetTextColor(r, g, b, appliedAlpha)
        end
        -- Tint opaque strokes so the static skin border cannot shine through at the trough.
        local pulseStarted
        local function pulseMax()
            local elapsed = win.wimMaxDemo and 1.7 or GetTime() - pulseStarted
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
            local native = addon.WindowKind(win) == "whisper" and (family == "WIM Classic" or family == "WIM Modern")
            local text = (max or native) and (box:IsVisible() or addon.IsBackgroundTab(win)) and box:GetText() or ""
            local ready = text:find("%S") ~= nil
            local now = GetTime()
            if text ~= lastText then
                lastText = text
                changedAt = ready and now or nil
            end
            local deadline = not win.wimMaxDemo and changedAt and addon.Option("draftBorder") and changedAt + addon.Option("draftDelay")
            local blink = deadline and now >= deadline
            if win.wimMaxDemo then blink = ready and win.wimMaxDemo.scene == "idle" end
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

local function paintAccent(win, active, color)
    win.wimMaxAccent = color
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
    addon.RefreshEmoticonAccent(win)
end

local function paintWindowBorder(win, color)
    win.wimMaxBorderAccent = color
    -- The regular artwork already supplies the border for the fallback accent.
    local override = color and color ~= win.wimMaxAccent
    for _, key in ipairs(pieces) do
        local tile = win.widgets.Backdrop[key]
        if tile and key ~= "bg" then
            local edge = tile.wimMaxClassBorder
            if override then
                if not edge then
                    local layer, level = tile:GetDrawLayer()
                    edge = tile:GetParent():CreateTexture(nil, layer, nil, math.min(7, (level or 0) + 2))
                    edge:SetAllPoints(tile)
                    edge:SetTexture(path .. "class_window_border.png")
                    tile.wimMaxClassBorder = edge
                end
                edge:SetTexCoord(tile:GetTexCoord())
                edge:SetVertexColor(unpack(color))
                edge:Show()
            elseif edge then
                edge:Hide()
            end
        end
    end
end

local function refreshWhisper(win)
    local info = updatePresence(win)
    if windowSkins[win] == "WIM Max" and addon.SkinFamily() == "WIM Max" then
        local color = whisperBorderColor(win, info)
        if color ~= win.wimMaxBorderAccent then paintWindowBorder(win, color) end
    end
end

local ticker = CreateFrame("Frame")
ticker:RegisterEvent("BN_DISCONNECTED")
ticker:SetScript("OnEvent", function()
    -- Battle.net account IDs are only valid for the current connection.
    wipe(conversationAccounts)
    indexedAt = nil
end)
local elapsedTime = 0
local lastStreamMode
ticker:SetScript("OnUpdate", function(_, elapsed)
    elapsedTime = elapsedTime + elapsed
    -- WIM refreshes account windows on this setting change. Character titles
    -- also need to drop the linked name before the next frame is drawn.
    local streamMode = WIM.db and WIM.db.streamMode
    local privacyChanged = streamMode ~= lastStreamMode
    if not privacyChanged and elapsedTime < 1 then return end
    lastStreamMode = streamMode
    elapsedTime = 0
    for win in pairs(presenceWindows) do
        if (privacyChanged and win.wimMaxAccountSuffix) or win:IsVisible() or (win.tabStrip and win.tabStrip:IsVisible() and addon.IsBackgroundTab(win)) then
            refreshWhisper(win)
        end
    end
end)

local function paint(win)
    local family = addon.SkinFamily()
    local active = family == "WIM Max"
    presenceWindows[win] = addon.WindowKind(win) == "whisper" and (active or family == "WIM Classic" or family == "WIM Modern") or nil
    if presenceWindows[win] and not win.wimMaxPresenceHooked then
        win.wimMaxPresenceHooked = true
        win:HookScript("OnShow", refreshWhisper)
        if win.UpdateIcon then hooksecurefunc(win, "UpdateIcon", refreshWhisper) end
    end
    local info = updatePresence(win)
    local previousSkin = windowSkins[win]
    windowSkins[win] = (active or isConversation(win)) and family or nil
    setupDraft(win, windowSkins[win] ~= nil)
    if not active and previousSkin ~= "WIM Max" then return end
    local accent = database().accent
    if win.wimMaxDemo then accent = win.wimMaxDemo.accent end
    paintAccent(win, active, active and accent or nil)
    paintWindowBorder(win, active and whisperBorderColor(win, info) or nil)
end

addon.PaintDemo = function(win)
    if win.wimMaxDemo then paint(win) end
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
    for win in pairs(windowSkins) do
        paint(win)
        if windowSkins[win] == "WIM Max" then
            addon.RefreshHeaderLayout(win)
            if win.wimMaxRefreshAlert then win.wimMaxRefreshAlert() end
        end
    end
end
