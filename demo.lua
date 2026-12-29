-- Screenshot scenes. No frames, subscriptions or sample data until the first command.
local _, addon = ...
if not addon.hasWIM then return end

local function initialize(notice)
    local W = WIM
    local character, player, accountName = "Gillean Ghil", "Angor Romboston", "Gloria"
    local guild = "GenteDiUnCertoLivello"
    local start = time({year = 2026, month = 12, day = 7, hour = 19, min = 19, sec = 33})
    -- The reference screenshots use offsets from the session separator, in seconds.
    local lines = {
        { 0, false, "hey there"},
        { 4, true,  "hey!"},
        {14, false, "wanna join for stockade?"},
        {18, true,  "sure!"},
        {39, false, "good, we're ready"},
        {47, false, "and you?"},
        {51, true,  "yes, omw"},
        {59, false, "8)"},
        {81, true,  "omw"},
    }
    local scenes = {
        "whisper", "status", "details", "glow", "bnet", "offline", "retail", "lookup",
        "noguild", "classes", "discard", "length", "idle", "shortcuts", "accent", "narrow",
        "unread", "tabs", "draft", "sessions", "textbox", "emoticons", "pin", "resize",
        "menu", "party", "raid", "guild",
    }
    local indexes = {}
    for i, scene in ipairs(scenes) do indexes[scene] = i end
    local variants = {
        status = "online afk dnd offline unknown", details = "wow bnet party raid", bnet = "app alt",
        tip = "name portrait off lookup length jump badge resize",
    }
    local presets = {
        status = "portrait", details = "name", bnet = "name", offline = "portrait",
        retail = "portrait", lookup = "lookup", length = "length", narrow = "name",
        party = "portrait", raid = "portrait", guild = "portrait", resize = "resize", unread = "badge",
    }
    local function help()
        notice("Usage: /wimmax demo <scene> [variant]")
        for i = 1, #scenes, 8 do notice(table.concat(scenes, "  ", i, math.min(i + 7, #scenes))) end
        for _, name in ipairs({"status", "details", "bnet", "tip"}) do notice(name .. "  " .. variants[name]) end
        notice("next  prev  off   |   Right-click the preview to close.")
    end

    local function roster(d, scene)
        d.kind, d.chatType = "chat", scene
        d.title = ({party = "Party", raid = "Raid", guild = "Guild"})[scene]
        if scene == "guild" then
            d.totals, d.total = {online = 12, offline = 18}, 30
            return
        end
        local names = {player, character, "Tarin", "Mira", "Bran"}
        local states = {"online", "afk", "online", "dnd", "offline"}
        d.total = scene == "raid" and 10 or 5
        d.members, d.totals = {}, {online = 0, afk = 0, dnd = 0, offline = 0}
        for i = 1, d.total do
            local status = states[i] or "online"
            d.members[i] = {name = names[i] or "Raider " .. i, status = status}
            d.totals[status] = d.totals[status] + 1
        end
    end

    local function sample(scene, variant, secondary)
        local d = {scene = scene, kind = "whisper", tip = presets[scene] or "off"}
        if scene == "party" or scene == "raid" or scene == "guild" then
            roster(d, scene)
            return d
        end
        d.status = "online"
        d.character, d.class, d.level, d.guild = character, "MAGE", 23, guild
        d.title, d.tabName = character, character
        if secondary then
            d.title, d.tabName = "Tarin", "Tarin"
            d.character, d.class, d.guild = "Tarin", "WARRIOR", ""
            d.tabUnread = scene == "tabs"
            return d
        end
        d.tabHover = scene == "tabs"
        d.focus = scene == "whisper" or scene == "textbox" or scene == "length" or scene == "emoticons"
        if scene == "accent" then d.accent = {0.24, 0.60, 0.76} end
        if scene == "unread" then d.unread, d.firstUnread = 3, start + 51 end
        if scene == "lookup" or scene == "noguild" or scene == "menu" then
            d.guild = ""
            if scene == "lookup" then d.level = "" end
            return d
        end
        if scene == "status" and variant then
            d.status = variant
            if variant == "unknown" then
                d.status, d.guild, d.level, d.class = nil, "", "", nil
                return d
            end
        end
        if scene == "details" and (variant == "wow" or variant == "bnet") then
            d.guild = ""
            if variant == "wow" then d.friend = {notes = "Stockades group"} return d end
        else
            d.guildmate, d.group = true, variant == "raid" and "raid" or "party"
        end
        d.isBN = scene == "bnet" or scene == "offline" or scene == "retail"
        if scene == "offline" then d.status = "offline" end
        local app = scene == "bnet" and variant == "app"
        local alt = scene == "bnet" and variant == "alt"
        local retail = scene == "retail"
        if d.status == "offline" or app or retail or alt then
            d.guildmate, d.group, d.guild = nil, nil, ""
        end
        if app or d.status == "offline" then
            d.level, d.class = "", nil
        elseif alt then
            d.character, d.class, d.level = "Mira", "PRIEST", 21
        elseif retail then
            d.level = 80
        end
        local online = d.status ~= "offline"
        local game = {
            isOnline = online, clientProgram = app and "App" or "WoW",
            characterName = d.character, characterLevel = d.level, classFilename = d.class,
            wowProjectID = retail and WOW_PROJECT_MAINLINE or WOW_PROJECT_ID, richPresence = "",
        }
        if not retail and not app then game.subIcon = "WoWF" end
        if online and not app then d.game = game end
        d.account = {
            accountName = accountName, battleTag = accountName, bnetAccountID = -1,
            friendLevel = Enum.BattleNetFriendLevel.BattleTag, gameAccountInfo = game,
            isOnline = online, lastOnlineTime = GetServerTime() - 7200,
        }
        if d.isBN then
            d.title, d.tabName = accountName, accountName
            if d.game then d.title = d.title .. " (" .. d.character .. ")" end
            if app then d.source = "Battle.net" elseif retail then d.source = "WoW Retail"
            else d.source = "WoW Forever" end
            if scene == "bnet" then d.account.note = "Stockades group" end
        end
        return d
    end

    local function className(tag)
        return tag and W.constants.classes.GetClassByTag(tag) or ""
    end

    -- Measure the nine reference messages after the skin has laid out the
    -- title and input. Only grow a preview if its visible log is too short.
    local function fitHistory(win, messages, separators)
        local chat = win.widgets.chat_display
        local width, height = chat:GetWidth(), chat:GetHeight()
        if chat.GetTextInsets then
            local left, right, top, bottom = chat:GetTextInsets()
            width = width - (left or 0) - (right or 0)
            height = height - (top or 0) - (bottom or 0)
        end
        if width <= 0 or height <= 0 then return end
        local measure = chat.wimMaxDemoMeasure
        if not measure then
            measure = chat:CreateFontString(nil, "ARTWORK")
            measure:Hide()
            measure:SetWordWrap(true)
            chat.wimMaxDemoMeasure = measure
        end
        measure:SetFont(chat:GetFont())
        measure:SetWidth(width)
        local _, lineHeight = chat:GetFont()
        local rows = 0
        for _, text in ipairs(messages) do
            measure:SetText(text)
            rows = rows + math.max(1, measure:GetNumLines())
        end
        measure:SetText("")
        local needed = rows * (lineHeight or 14) + separators * addon.SessionRowHeight(chat) + 6
        local extra = math.ceil(needed - height)
        if extra > 0 then
            win.customSize = true
            win:SetHeight(win:GetHeight() + extra)
        end
    end

    -- Direct rendering uses the installed font, add-on formatting and timestamps.
    -- No addon message events, history callbacks, transport or session writes.
    local function populate(win, d)
        local chat = win.widgets.chat_display
        local db, classes = W.db, W.constants.classes
        local bracket = db.formatting.bracketing
        local pair = bracket.enabled and W.lists.bracketing[bracket.type] or nil
        local who = d.isBN and accountName or character
        local messages, separators = {}, 0
        local function line(row, stamp, separator)
            local incoming = row[2]
            local name = incoming and who or player
            local color = db.displayColors[incoming and "wispIn" or "wispOut"]
            if d.isBN then
                color = db.displayColors[incoming and "BNwispIn" or "BNwispOut"] or color
            elseif d.chatType then
                color = ChatTypeInfo[d.chatType:upper()] or color
            end
            local info = classes[className(incoming and "MAGE" or "WARRIOR")]
            if db.coloredNames and info and not (d.isBN and incoming) then
                name = "|cff" .. info.color .. name .. "|r"
            end
            local message = (pair and pair[1] or "") .. name .. (pair and pair[2] or "") .. ": " .. row[3]
            win.nextStamp = stamp
            local text = W.applyStringModifiers(message, chat)
            win.nextStamp = nil
            if separator and win.wimMaxSessionHook then chat.wimMaxPendingSeparator = stamp end
            chat:AddMessage(text, color.r, color.g, color.b)
            chat.wimMaxPendingSeparator = nil
            return text
        end
        chat:Clear()
        win.lastDate = date(W.L["_DateFormat"], start)
        if d.scene == "unread" then
            for i = 1, 3 do
                for j, row in ipairs(lines) do line(row, start - (4-i)*3600 + row[1], j == 1) end
            end
        end
        -- Earlier history in the unread scene must remain scrollable.
        for i, row in ipairs(lines) do
            local later = d.scene == "sessions" and i >= 5
            local separator = i == 1 or (later and i == 5)
            messages[i] = line(row, start + row[1] + (later and 7200 or 0), separator)
            if separator then separators = separators + 1 end
        end
        if win.wimMaxSessionHook then fitHistory(win, messages, separators) end
        chat:ScrollToBottom()
        if d.unread then
            chat:ScrollUp()
            chat:ScrollUp()
            chat:ScrollUp()
            if win.wimMaxRefreshAlert then win.wimMaxRefreshAlert() end
        end
    end

    local function draft(d)
        if d.tabUnread then return "See you there!" end
        if d.kind == "chat" or d.scene == "unread" or d.scene == "glow" then return "" end
        if d.scene == "length" or d.scene == "textbox" then
            local text = "We're meeting outside the Stockades in Stormwind. Let me know when you're ready and I'll send you an invite."
            if d.scene == "length" then return text end
            return text .. " We already have a tank and a healer. If you have any quests left, we can pick them up on the way. "
                .. "There is still room for one more, so feel free to bring a friend. I'll wait by the summoning stone while everyone gets here."
        end
        if d.scene == "idle" or d.scene == "draft" or d.scene == "discard" then return "Meet you at the entrance!" end
        return "fine " .. addon.InlineEmoticon("{yes}")
    end

    -- The synthetic addresses never contain a display name or a deliverable
    -- WoW recipient. Reserve at most two windows and return both to WIM.
    local active
    local shields = {}
    local iconSample = UIParent:CreateTexture(nil, "BACKGROUND")
    iconSample:Hide()

    -- Use only the skin's own buttons. Do not query the live friend list,
    -- guild permissions or Battle.net to decide which actions to show.
    local function shortcuts(win, d)
        local bar = win.widgets.shortcuts
        local style = W.GetSelectedSkin().message_window.widgets.shortcuts
        if not (bar and bar.buttons and style and style.buttons) then return end
        local icons = style.buttons.icons or {}
        local actions = {}
        for _, name in ipairs({"invite", "friend", "ignore"}) do
            local file = icons[name]
            if type(file) == "string" or type(file) == "number" then
                iconSample:SetTexture(file)
                local id = iconSample:GetTexture()
                if id then actions[id] = name end
            end
        end
        d.buttons = {}
        for _, button in ipairs(bar.buttons) do
            local action = button.icon and actions[button.icon:GetTexture()]
            if action then
                local hide = (action == "invite" and (d.group or d.isBN))
                    or (action == "friend" and (d.account or d.friend))
                    or (action == "ignore" and d.isBN)
                d.buttons[button] = {enabled = button.isEnabled, shown = button:IsShown()}
                button.isEnabled = not hide
                button:SetShown(not hide)
            end
        end
        bar:UpdateButtons()
    end

    local function poolEntry(key)
        for _, slot in ipairs(W.GetWindowSoupBowl().windows) do
            if slot.inUse and slot.user == key then return slot.obj end
        end
    end

    local function owns(d)
        return d.win and d.win.wimMaxDemo == d and d.win.theUser == d.key and poolEntry(d.key) == d.win
    end

    local function clearTip(s)
        local owner = s.owner
        s.owner = nil
        if not owner then return end
        if owner == s.main.win.wimMaxLookup and owner:GetScript("OnLeave") then
            owner:GetScript("OnLeave")(owner)
        end
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    end

    local function restore(d)
        local win = d.win
        if not win or win.wimMaxDemo ~= d then return end
        local box = win.widgets.msg_box
        if box:GetScript("OnEnterPressed") == d.block then box:SetScript("OnEnterPressed", d.enter) end
        if win.SendWho == d.block then win.SendWho = d.who end
        if d.buttons then
            for b, state in pairs(d.buttons) do
                b.isEnabled = state.enabled
                b:SetShown(state.shown)
            end
        end
        win.type, win.wimMaxDemo = d.kind, nil
        win.bn, win.isBN, win.online, win.chatType = d.oldBN, nil, nil, nil
        win.hasMoved, win.customSize, win.demoSave = false, false, nil
        win.nextStamp, win.lastDate, win.isHistory = nil, nil, nil
        win.wimMaxFriendFields, win.wimMaxAccountSuffix, win.wimMaxWoWIcon = nil, nil, nil
        win.widgets.chat_display.wimMaxPendingSeparator = nil
        if win.widgets.chat_info then win.widgets.chat_info.wimMaxRosterHovered = nil end
        if win.wimMaxMenu then win.wimMaxMenu.panel:Hide() end
        if win.wimMaxPicker and win.wimMaxPicker.panel then win.wimMaxPicker.panel:Hide() end
        box:ClearFocus()
        box:SetText("")
    end

    local function release(d)
        local win = d.win
        if not win then return end
        if owns(d) then
            win.type, win.demoSave, win.isBN, win.chatType = "demo", nil, nil, nil
            win.widgets.msg_box:ClearFocus()
            win.widgets.msg_box:SetText("")
            W.DestroyWindow(win)
        end
        restore(d)
    end

    local function stop()
        local s = active
        if not s then return end
        active, addon.demoCreating = nil, nil
        for _, shield in ipairs(shields) do
            shield:Hide()
            shield:ClearAllPoints()
            shield:UnregisterAllEvents()
        end
        clearTip(s)
        -- Detach the background tab first, so the real tab handler never
        -- has to select a different chat as a side effect of cleanup.
        for i = #s.windows, 1, -1 do
            local d = s.windows[i]
            local ok, err = pcall(release, d)
            if not ok then
                if owns(d) then d.win:Hide() end
                restore(d)
                notice("Error releasing preview: " .. tostring(err))
            end
        end
    end

    local function shieldFor(index, frame)
        if not frame then return end
        local shield = shields[index]
        if not shield then
            shield = CreateFrame("Frame", nil, UIParent)
            shields[index] = shield
            shield:EnableMouse(true)
            shield:EnableMouseWheel(true)
            shield:SetFrameStrata("TOOLTIP")
            shield:SetScript("OnMouseUp", function(_, key) if key == "RightButton" then stop() end end)
        end
        shield:SetFrameLevel(math.max(200, frame:GetFrameLevel() + 100))
        shield:ClearAllPoints()
        shield:SetPoint("TOPLEFT", frame, "TOPLEFT", -5, 5)
        shield:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 5, -5)
        shield:Show()
        if index == 1 then
            shield:SetScript("OnEvent", stop)
            shield:SetScript("OnUpdate", function()
                local d = active and active.main
                if d and (not d.win:IsVisible() or d.win.wimMaxDemo ~= d) then stop() end
            end)
            shield:RegisterEvent("PLAYER_REGEN_DISABLED")
            shield:RegisterEvent("PLAYER_LEAVING_WORLD")
            shield:RegisterEvent("PLAYER_LOGOUT")
        end
    end

    -- WIM can also recycle a window while closing all conversations.
    hooksecurefunc(W, "CallModuleFunction", function(event, win)
        if not active then return end
        if event == "OnWindowDestroyed" and win and win.wimMaxDemo then
            stop()
        elseif event == "OnSkinLoaded" then
            stop()
        end
    end)

    -- WIM paints these textures on the first close-button OnUpdate, which
    -- isn't dispatched for a demo. Keep the button and its native skin geometry.
    local function paintCloseButton(button)
        local style = W.GetSelectedSkin().message_window.widgets.close
        local art = addon.SkinFamily() == "WIM Classic" and style.state_close or style.state_hide
        local skin = W.utils.skin
        skin.applyNormalTexture(button, art.NormalTexture)
        skin.applyPushedTexture(button, art.PushedTexture)
        skin.applyHighlightTexture(button, art.HighlightTexture, art.HighlightAlphaMode)
        button.curTextureIndex = art == style.state_close and 2 or 1
    end

    local function newWindow(s, secondary)
        local d = sample(s.scene, s.variant, secondary)
        s.windows[#s.windows+1] = d
        d.key = "WIMMaxDemoPreview_" .. (secondary and "Second" or "First")
        assert(not poolEntry(d.key), "Preview is already in use.")
        local factory = d.kind == "chat" and W.CreateChatWindow or W.CreateWhisperWindow
        addon.demoCreating = d.key
        local win = factory(d.key, function(frame)
            -- This runs before WIM broadcasts OnWindowCreated. History, menu
            -- and automatic tab grouping must never see a normal conversation.
            d.win, d.oldBN = frame, frame.bn
            frame.wimMaxDemo, frame.type, frame.demoSave = d, "demo", nil
            frame.bn, frame.isBN, frame.isGM = nil, nil, false
            local box = frame.widgets.msg_box
            d.block = function() end
            d.enter, d.who = box:GetScript("OnEnterPressed"), frame.SendWho
            box:SetScript("OnEnterPressed", d.block)
            frame.SendWho = d.block
        end)
        addon.demoCreating = nil
        assert(win == d.win and owns(d) and not win.tabStrip, "Unsupported WIM window lifecycle.")
        win:ClearAllPoints()
        win:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        -- The factory and UpdateProps use the current WIM profile, including
        -- scale and skin minimums. Only the narrow example overrides width.
        win.hasMoved = true
        win.customSize = s.scene == "narrow"
        if win.customSize then win:SetWidth(math.min(280, win:GetWidth())) end
        win.wimMaxPinned = s.scene == "pin"
        if not secondary then
            s.main = d
            shieldFor(1, win)
            win:Show()
            win:Raise()
        end
        -- Use WIM's actual widget layout and class icon. Restore the demo
        -- type before returning to the event loop, including for group chat.
        win.type, win.chatType = d.kind, d.chatType
        win.online, win.isBN = d.status ~= "offline", d.isBN
        if d.isBN then
            win.bn = {id = d.account.bnetAccountID, client = d.account.gameAccountInfo.clientProgram,
                toonName = d.game and d.character or "", realmName = "", faction = ""}
        end
        win.class, win.level, win.guild, win.race = className(d.class), d.level or "", d.guild or "", ""
        win.wimMaxNoGuildUser = s.scene == "noguild" and d.key or nil
        local widgets = win.widgets
        widgets.from:SetText(d.title)
        if d.kind == "whisper" then
            if widgets.history then widgets.history:SetHistory(true) end
            shortcuts(win, d)
            win:UpdateCharDetails()
        else
            assert(widgets.chat_info, "Enable the WIM chat module for this scene.")
            widgets.chat_info:SetActive(true)
            widgets.chat_info:SetText(d.total)
            widgets.char_info:SetText("")
        end
        win:UpdateIcon()
        win:UpdateProps()
        paintCloseButton(widgets.close)
        if W.UpdateInputColor then W.UpdateInputColor(win) end
        widgets.msg_box:SetText(draft(d))
        if win.wimMaxPin then win.wimMaxPin.sync() end
        if s.scene == "pin" and not win.wimMaxLocked then addon.ToggleWindowLock(win) end
        addon.PaintDemo(win)
        addon.RefreshHeaderLayout(win)
        win.type = "demo"
        return d
    end

    local function openTip(s)
        local d = s.main
        local win, tip = d.win, d.tip
        clearTip(s)
        if d.kind == "chat" then
            addon.RefreshDemoRoster(win)
            s.owner = win.widgets.chat_info.wimMaxRosterTip
            return
        end
        if tip == "off" then return end
        if tip == "portrait" or tip == "name" then
            s.owner = addon.GetStatusTooltipAnchor(win, tip == "name" and "wimMaxTitleTipAnchor" or nil)
            GameTooltip:SetOwner(s.owner, "ANCHOR_RIGHT")
            if tip == "name" then addon.ShowHeaderContactTooltip(win)
            else addon.ShowPortraitTooltip(win) end
            return
        end
        if tip == "resize" then
            local mark = win.wimMaxResizeMark
            if mark and mark:IsVisible() then
                s.owner = mark
                mark:GetScript("OnUpdate")(mark, 0)
            end
            return
        end
        local strip = win.wimMaxStatusStrip
        local button = ({lookup = win.wimMaxLookup, length = strip and strip.meter,
                         jump = win.wimMaxJump, badge = strip and strip.badge})[tip]
        if not button or not button:IsVisible() then
            notice("The " .. tip .. " control is not visible in this scene.")
            return
        end
        s.owner = button
        button:GetScript("OnEnter")(button)
    end

    local function finish(s)
        local d, win = s.main, s.main.win
        local scene = s.scene
        if win.wimMaxFooter then win.wimMaxFooter() end
        populate(win, d)
        if scene == "glow" then
            win.wimMaxUnreadRim:Show()
        elseif scene == "draft" or scene == "discard" then
            local popup = addon.DemoPrompt(win, scene == "discard")
            if popup then shieldFor(3, popup) else notice("Close the existing confirmation first.") end
        elseif scene == "emoticons" then
            local picker = win.wimMaxPicker
            local panel = picker and picker:showPreview()
            if panel then shieldFor(3, panel) else notice("Check the WIM emoticon module and close other pickers.") end
        elseif scene == "shortcuts" or scene == "menu" then
            if win.wimMaxMenu and win.wimMaxMenu:IsVisible() then
                win.wimMaxMenu.panel:Show()
                shieldFor(3, win.wimMaxMenu.panel)
            end
        end
        s.ready = true
        openTip(s)
    end

    local function safely(s, fn)
        if active ~= s then return end
        local ok, err = pcall(fn, s)
        if not ok then
            stop()
            notice("Preview stopped: " .. tostring(err))
        end
    end

    local function show(s)
        local d = newWindow(s, false)
        if s.scene == "classes" or s.scene == "tabs" then
            local other = newWindow(s, true)
            local strip = W.GetAvailableTabGroup()
            assert(strip and #strip.attached == 0, "No free tab strip.")
            strip:Attach(d.win)
            strip:Attach(other.win)
            shieldFor(2, strip)
        end
        -- Allow the real skin's queued title, input and scrollbar layouts
        -- to finish first. Older callbacks never touch a subsequent scene.
        C_Timer.After(0.20, function()
            if active ~= s then return end
            if not owns(d) or not d.win:IsVisible() or W.GetSelectedSkin() ~= s.skin then stop() return end
            safely(s, finish)
        end)
    end

    local function command(args)
        if args == "" or args == "help" then help() return end
        if args == "off" then stop() return end
        local name, variant = args:match("^(%S+)%s*(.-)$")
        if variant == "" then variant = nil end
        if variant and not (variants[name] and (" " .. variants[name] .. " "):find(" " .. variant .. " ", 1, true)
            and not variant:find("%s")) then
            notice("Invalid variant. Use /wimmax demo for help.")
            return
        end
        if name == "tip" then
            if not active or not variant then notice("Open a scene and choose a tooltip first.") return end
            local d = active.main
            if d.kind == "chat" and variant ~= "portrait" and variant ~= "off" then
                notice("Group scenes support tip portrait and tip off.") return
            end
            d.tip = variant
            if active.ready then safely(active, openTip) end
            return
        end
        if name == "next" or name == "prev" then
            local index = active and indexes[active.scene] or (name == "next" and 0 or 1)
            name = scenes[(index - 1 + (name == "next" and 1 or -1)) % #scenes + 1]
        end
        if not indexes[name] then notice("Unknown scene. Use /wimmax demo for help.") return end
        if InCombatLockdown() then notice("Use the demo outside combat.") return end
        if not addon.SkinFamily() then notice("Select a supported WIM skin first.") return end
        if not (W.db and W.GetWindowSoupBowl and W.CreateWhisperWindow and W.DestroyWindow and W.applyStringModifiers) then
            notice("This version of WIM does not provide the preview APIs.") return
        end
        stop()
        local s = {scene = name, variant = variant, windows = {}, skin = W.GetSelectedSkin()}
        active = s
        safely(s, show)
    end
    return command, stop
end

function addon.RunDemo(args, notice)
    addon.RunDemo, addon.StopDemo = initialize(notice)
    addon.RunDemo(args)
end
