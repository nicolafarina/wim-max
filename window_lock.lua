local _, addon = ...
if not addon.hasWIM then return end

-- A conversation keeps its lock while hidden. WIM recycles both windows and
-- strips, so the member windows, rather than the strip, own the lock state.
local function setLocked(window, locked)
    if window.wimMaxLocked == locked then return end
    window.wimMaxLocked = locked
    if window.wimMaxLock then window.wimMaxLock.redraw() end
    if window.wimMaxResizeMark then
        window.wimMaxResizeMark:SetShown(not locked and addon.SkinFamily() == "WIM Max" and addon.WindowKind(window) ~= "demo")
    end
    local grip = _G.WIM_WindowResizeFrame
    if locked and grip and grip.parentWindow == window and grip:IsShown() then grip:Reset() end
end

-- WIM shows a separate mouse-catching frame over each tab while Shift is
-- held. Park those frames under a hidden parent so the tabs still get clicks.
local hidden = CreateFrame("Frame")
hidden:Hide()
local function setTabDragLocked(strip, locked)
    if strip.wimMaxDragLocked == locked then return end
    strip.wimMaxDragLocked = locked
    for _, tab in ipairs(strip.tabs) do
        local drag = tab.dragFrame
        if drag then
            if locked then
                drag.wimMaxParent = drag:GetParent()
                drag:SetParent(hidden)
            else
                drag:Hide()
                drag:SetParent(drag.wimMaxParent)
                drag.wimMaxParent = nil
            end
        end
    end
end

local function setGroupLocked(strip, locked)
    for _, member in ipairs(strip.attached) do setLocked(member, locked) end
    setTabDragLocked(strip, locked)
end

function addon.ToggleWindowLock(window)
    local locked = not window.wimMaxLocked or nil
    if window.tabStrip then setGroupLocked(window.tabStrip, locked)
    else setLocked(window, locked) end
end

function addon.SyncTabLock(strip, receiver)
    setGroupLocked(strip, receiver and receiver.wimMaxLocked)
end

function addon.WatchWindowMovement(window)
    -- WIM 3.20.1 records cursor deltas on mouse-down and applies them on the
    -- next update and on release. Keep its click, link and focus handlers.
    local function stopLockedDrag()
        if window.wimMaxLocked then
            window.isMoving = false
            window.moveLastX, window.moveLastY = nil, nil
        end
    end
    window:HookScript("OnDragStart", stopLockedDrag)
    window.widgets.chat_display:HookScript("OnMouseDown", stopLockedDrag)
end

-- WIM's Shift grip is shared by every window. Decline attachment before it
-- becomes clickable, and release a grip left over from an unlocked window.
local grip = _G.WIM_WindowResizeFrame
if grip and grip.Attach then
    local attach = grip.Attach
    grip.Attach = function(self, window, ...)
        if window.wimMaxLocked then
            if self:IsShown() and not self.isSizing then self:Reset() end
            return
        end
        return attach(self, window, ...)
    end
end

function addon.ClearWindowLock(window)
    setLocked(window, nil)
    -- WIM detaches a closing window first. A live strip here is losing its skin.
    if window.tabStrip and not addon.SkinFamily() then setTabDragLocked(window.tabStrip, nil) end
end
