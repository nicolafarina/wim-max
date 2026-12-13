WIM Max 1.0.0-beta.5 (r419)
Author: Nicola Farina (Angor)
Supported client: WoW Forever only (Interface 16001)
Tested with WIM 3.20.2. Newer versions of WIM may also work.

WIM Max is an extension for WoW Instant Messenger (WIM) that lets you keep important whisper windows visible, see the status of characters and Battle.net contacts, and pick up conversations where you left off with unread message indicators and draft reminders. It also brings an emoticon picker and much more to WIM Classic, WIM Modern, and the included Max skin.

Installation
Install and enable WIM. With the game closed, extract this archive into
_forever_/Interface/AddOns. WIM_Max/WIM_Max.toc should sit alongside the
separate WIM addon folder. Type /wimmax to open settings or /wimmax whatsnew to browse the changelog.

Choosing a skin
A fresh installation selects WIM Max the first time WIM is available.
Use the WIM skin dropdown in /wimmax or the window skin selector in WIM to switch.
WIM remembers later choices. Open windows update immediately.

Supported skins are WIM Max, WIM Classic (Default, Blue, Green, Red,
Yellow) and WIM Modern (Default and Compact). Selecting another skin
turns off the enhancements. The /wimmax information page remains available
and shows whether WIM and a supported skin are active.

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
