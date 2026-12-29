WIM Max 1.0.0-beta.6 (r444)
Author: Nicola Farina (Angor)
Supported client: WoW Forever only (Interface 16001)
Tested with WIM 3.20.3. Newer versions of WIM may also work.

WIM Max is an extension for WoW Instant Messenger (WIM) that lets you keep important whisper windows visible, see the status of characters and Battle.net contacts, and pick up conversations where you left off with unread message indicators and draft reminders. It also brings an emoticon picker and much more to WIM Classic, WIM Modern, and the included Max skin.

Installation
Install and enable WIM. With the game closed, extract this archive into
_forever_/Interface/AddOns. WIM_Max/WIM_Max.toc should sit alongside the
separate WIM addon folder.

Commands
Type /wimmax to open settings or /wimmax whatsnew to browse release notes.
Type /wimmax help or click View Guide on the WIM Max overview to open
the Commands page. Click a command to select it for copying. Press Escape
to leave the field. Commands are case-insensitive.

Choosing a skin
A fresh installation selects WIM Max the first time WIM is available.
Open Quick Settings > Window Skin to try Max, Classic, Modern, or their
supported variants. The dot marks the active skin. Each click updates all
open windows and tabs immediately. The submenu stays open so you can
compare skins. WIM remembers your choice.
You can also switch skins in /wimmax or WIM Settings.

Supported skins are WIM Max, WIM Classic (Default, Blue, Green, Red,
Yellow) and WIM Modern (Default and Compact). Selecting another skin
turns off the enhancements. The /wimmax information page remains available
and shows whether WIM and a supported skin are active.

Quick Settings
Type /wimmax qs or /wimmax quicksettings to open or close Quick Settings.
Both commands work even when the minimap button and the gear are hidden.
Right-click the WIM Max minimap button or click the gear in a whisper or
chat window. On the Max skin, open the three dots to see grouped buttons.
Above Close, WIM Settings opens WIM's options. Max Settings opens the
WIM Max overview, just like /wimmax or a left-click on the minimap button.
The gear is visible by default. Turn off Show "Quick Settings" button
under Max Settings > Appearance > Title bar to hide it in all skins.
Right-clicking the minimap button still opens Quick Settings.

Keep New Windows Visible pins new windows so they stay visible when idle.
Existing windows keep their pin state. To use this option, enable the
"Keep visible" pin under Appearance.

Entries marked (WIM) update WIM's own settings immediately.
Hide During Combat also applies to pinned windows. WIM still uses your
Wait While Typing and Only While in an Instance preferences under
Windows > Combat Auto-Hide.
Hover over a row with an arrow to open its submenu, or click to open it
immediately. It stays open while you change options. Click outside the
submenu to dismiss it.
Chat Windows lets you toggle Party Chat, Raid Chat, and Guild Chat
individually. Turning a chat off leaves existing windows and drafts open.
Tabbed Windows controls grouping for new whispers and chat windows.
Sound Notifications lets you toggle sounds for incoming whispers and
incoming chat messages separately. Use WIM Settings for outgoing sounds.
Streamer Mode hides personal account details.

Whisper windows
In all three skins, character and Battle.net whispers use the same icons
beside the name. From left to right, gold marks a WoW or Battle.net friend,
green a guildmate, and blue a party member or red a raid member. In an
account whisper, guild and group icons refer to the active WoW character
shown in the title.

The title always starts with the whisper recipient. In account whispers,
the WoW icon and active character follow the account name. In character
whispers, WIM Max adds the Battle.net logo and name in parentheses once
it matches the online character to a Battle.net friend. If your friend
logs out or switches characters, that whisper can still show their name
while Battle.net provides it. The portrait tracks the original character.
Reloading your UI or disconnecting from Battle.net clears the match.
These labels do not change where messages are sent.

When a character's level is missing, click the circular arrows below their
name to look up their level, guild, and location. The arrows spin during
the search. If there is no match, you can try again after a short wait.
The button stays hidden in Battle.net whispers and for offline characters.

When a player lookup confirms that a character has no guild, <No Guild>
appears before their level. If guild information is missing, the space
stays blank. To hide the label, open /wimmax > Appearance > Title bar
and turn off "Show <No Guild> for characters without a guild".

Hover over the name or icons to see who receives the whisper. The first
line starts with the WoW icon for a character or the Battle.net logo for
an account, even when the contact is offline. In a character whisper,
the linked account appears on the "Battle.net friend" line.
The relationship icons follow the same order as in the title. Guild and
group membership share one line. Account notes stay in account whispers.
Streamer Mode hides personal account names and notes.

Hover over the portrait for your contact's status and WoW edition.
If Battle.net reports Away or Busy while WoW reports Online, the tooltip
shows the account status first and the WoW edition on a second line.
In Battle.net whispers, friends playing a different edition of WoW
show that edition's icon in the portrait when Battle.net provides it.
Classic and Modern show a status dot. Max uses a ring.
With the status indicator enabled, all skins show a crossed-out
silhouette for offline contacts. Unknown status keeps the WIM portrait.

The pin keeps a window visible.
The padlock fixes the window's position and size. Grouped whispers share
their pin and lock. A whisper joining a group inherits both settings from
the receiving window. Minimizing keeps both settings. Closing a whisper
clears them for that conversation. Unlock the group to drag a tab out.
On inactive tabs, the background and title pulse together in gold for unread
messages. A draft icon on the left marks an unfinished reply. Hover over a tab and
click its close button to close that conversation. You can hide the button
under Appearance > Tabs.
Hover over the member count in Guild, Officer, Party, Raid, or Instance chat
to see member status. The Max skin also shows a status ring.
A jump-to-bottom button and unread count help you catch up. Session
separators make conversations easier to scan.

The input box shows message length and an estimated whisper count for long
drafts. The emoticon picker inserts WIM emoticons at the cursor. Small
arrows indicate text outside the visible area. The Max skin includes a send
button and a choice of single-line or expanding input (2 to 6 visible lines).
Appearance, Status Indicators, Notifications and Sessions in /wimmax control these features.

Feedback
Try a normal conversation using your usual font and UI scale. If something
looks wrong, include the skin name, WIM version, what you did and what you
expected. A screenshot or the first Lua error helps reproduce the issue.
