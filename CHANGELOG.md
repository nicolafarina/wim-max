# Changelog

<!-- For each new release, use New features, Changes and improvements, and Fixes in that order. Include only sections with entries. -->
<!-- Describe what players will notice. Mention a setting only when the setting itself is the change or players need it to use the feature. -->
<!-- Compare each release with the previous published version. Omit regressions introduced and fixed between releases. -->

## 1.0.0-beta.4

2026-12-10 (r362)

### New features

- **Draft and close confirmations.** WIM Max asks before discarding an unsent draft when you press Esc in the text box or close the conversation. You can also get a reminder when closing a conversation with unread messages.

### Changes and improvements

- The contact status ring in the Max skin now has smoother edges.
- Updated the tested WIM version to 3.20.2.

### Fixes

- Fixed text box resizing and unwanted window fading in the Max skin.
- Contact, guild, and group status tooltips now line up above the chat window in all supported skins.
- Fixed a Lua error that could occur when logging in or reloading the UI. Thanks to Rambomst (#1).
- Adjusted when What’s New opens after an update.

## 1.0.0-beta.3

2026-12-07 (r334)

### New features

- **Window lock.** Click the padlock to lock a chat window’s position and size. Whisper tabs in the same window share the lock and the Keep visible pin.
- **Tab close button.** Hover over a tab and click the X to close the conversation. You can turn this button off in settings.

### Changes and improvements

- **Group chats.** In the WIM Classic and WIM Modern skins, you can now hover over the member count in group or guild chat to see member status.
- **Drafts.** The draft icon has moved to the left side of the tab.
- **Unread messages.** Inactive tabs now pulse in gold when they have unread messages.

### Fixes

- Various fixes for unread highlights in the WIM Classic and WIM Modern skins.

## 1.0.0-beta.2

2026-12-06 (r312)

### Highlights

- Fixed an issue where opening a whisper could show an offline contact as online. WIM Max now checks available friend, Battle.net, and guild status. If it cannot confirm the contact's status, it shows Unknown.

### Settings and emoticons

- Browse past releases and their publication dates in **What's New**. Select a version to read its full changelog.
- Added **Reset all settings** under **General**. After confirmation, it restores all WIM Max settings to their defaults.
- Reordered the emoticon picker so familiar expressions come first, starting with `:)`. Hovering over an emoticon now shows the exact text sent in chat, such as `{wasntme}`.

### WIM Max skin

- Centered the tab bar above the conversation window and widened it to give conversation names more room.
- Fixed the chat window fading while the pointer was between icons in the title bar menu.
- Fixed minor visual issues with tabs and the text box.

## 1.0.0-beta.1

2026-12-05 (r289)

### Highlights

Initial public beta release.

### Included in the first beta

- Unread and draft indicators on conversation tabs, a jump-to-bottom unread counter, and draft reminders.
- Pinned whisper windows, contact status indicators, session separators, and an emoticon picker.
- An optional WIM Max skin with an expanding text box, group status rings, and a compact title bar.
