# Changelog

<!-- For each new release, use New features, Changes and improvements, and Fixes in that order. Include only sections with entries. -->
<!-- Describe what players will notice. Mention a setting only when the setting itself is the change or players need it to use the feature. -->
<!-- Compare each release with the previous published version. Omit regressions introduced and fixed between releases. -->

## 1.0.0-beta.6

2026-12-29 (r444)

### New features

**Quick Settings**

Access your most frequently used WIM and WIM Max settings without leaving your conversations. Available in all supported skins.

Right-click the WIM Max minimap button, click the **gear icon** in a conversation window, or type `/wimmax qs` or `/wimmax quicksettings`.

Entries marked **(WIM)** directly update WIM's own settings. The **WIM Settings** and **Max Settings** links provide access to the full configuration panels.

The gear icon is **enabled by default**. You can show or hide it in whisper and chat windows under **Appearance → Title bar → Show "Quick Settings" button**. The minimap shortcut and slash commands remain available regardless of this setting.

**Commands**

Discover all available WIM Max commands in the new **Commands** settings page.

- Type `/wimmax help` or click **View Guide** on the WIM Max overview.
- Click any command to select it for copying.

### Changes and improvements

- Updated the tested WIM version to 3.20.3.

### Fixes

- The portrait tooltip now displays both the Battle.net status and the active WoW edition when Battle.net reports Away or Busy while WoW reports Online.
- Fixed a Lua error that could occur when clicking the gold field in the trade window while a whisper had an unread message. Thanks to Rambomst (#3).
- Fixed an issue where enabling a chat module could cause member counts and status rings to disappear from existing chat windows.

## 1.0.0-beta.5

2026-12-13 (r419)

### New features

- **Recognize Battle.net friends on their alts.** When WIM Max can confirm that your Battle.net friend Nightowl is playing Lyra, you see **Lyra (Nightowl)** in a character whisper and **Nightowl (Lyra)** in a Battle.net whisper. The first name tells you where your reply goes.
- **Friend, guildmate, or both?** Stacked icons beside the name show how you're connected. Gold marks a WoW or Battle.net friend, green a guildmate, blue a party member, and red a raid member. Available in all supported skins.
- **Class-colored borders.** In the WIM Max skin, whisper windows and their tabs can show a border in your contact's class color. This option is **off by default**. Enable it in `/wimmax` under **Appearance**.
- **Missing player details?** If a character's level is missing, click the circular arrows below their name to look up their level, guild, and location. Available in all supported skins.
- **Recruiting for your guild?** When a lookup confirms that a character has no guild, you'll see `<No Guild>` before their level. This option is **on by default**. You can turn it off under **Appearance**.

### Changes and improvements

- Hover over the name or relationship icons to see how you're connected and read your notes. The first icon in the tooltip identifies the whisper channel, even when your contact is offline.
- Once WIM Max matches a character to a Battle.net friend online, their account name can remain visible in that whisper for the rest of your session, even if they log out or switch characters.
- Battle.net account notes remain private to Battle.net whispers. Streamer Mode hides personal names and notes.
- WIM Max can automatically fill in missing character details from Battle.net, including level, class, race, and location.
- When a Battle.net friend is playing another edition of WoW, their portrait displays the corresponding game logo. Hover over the portrait to see their status and WoW edition.
- All supported skins now show a crossed-out silhouette for offline contacts. For offline Battle.net friends, the portrait tooltip also includes the last online time when available.
- The emoticon picker is now available in WIM chat windows, including guild, party, and raid chat, in the same position as in whispers.

### Fixes

- The Max skin hides **Add Friend** for recognized friends and **Invite to Party** for characters already in your party or raid, including in the compact menu.
- Fixed an issue where clicking the text box in a whisper window could leave you unable to type.
- Fixed “Status unknown” and missing character details when Battle.net omits a WoW Forever friend's realm.
- Fixed a Battle.net icon sometimes appearing on an unrelated character whisper after closing a Battle.net conversation.
- When a friend leaves WoW but stays on Battle.net, the character whisper correctly shows them offline and the Battle.net window drops the character's name.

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
