HUD Hush 1.9.0 by Warlock
Built for WoW Forever interface 16001.

HUD Hush keeps your world clear between fights. Choose which frames hide, reveal
on hover, or hold a key to peek. Combat restores the selected UI immediately.

QUICK START
Fully exit and restart WoW after upgrading from Quiet: the main addon folder is
now HUDHush. A reload alone cannot reliably discover a newly renamed folder.
Open settings with /hudhush or the H minimap icon. /qc, /quiet and /quietcombat
remain working aliases. Left-click the icon for quick actions; right-click for
settings. FlareUI's drawer can collect the launcher under HUD Hush.

SETTINGS
General: enable/disable and hold-to-peek keybindings, post-combat delay (0-180s),
hover linger, fade presets/speeds, and the optional compact HP/MP display.
Elements: choose frames or use Pick on screen. Hover highlights a candidate;
click toggles it, wheel cycles candidates, right-click undoes, Esc finishes.
Named custom picks persist. Recoup and Fel Covenant controls are supported.
Chat: independent Rules, Timing and Windows pages, message-category triggers,
channel filtering, hover/typing behavior, combat reveal, pin/unpin and opacity.

Health and mana do not force the full player frame visible. The optional vitals
strip only displays percentages. Settings, Edit Mode, picker and peek reveal UI.
All settings save automatically. No hotkeys are assigned without your choice.

COMMANDS
/hudhush                 Settings
/hudhush pick | done     Start / finish picking
/hudhush show | resume   Pause / resume automatic hiding
/hudhush on | off        Enable / disable
/hudhush why | status    Visibility diagnostics
/hudhush add FrameName   Add a named frame
/hudhush remove Name     Remove a custom frame
/hudhush chat settings   Chat settings
/hudhush chat            Toggle a session pin

UPGRADING FROM QUIET
HUDHushDB is the new saved profile. On first load, HUD Hush imports QuietCombatDB
through the included load-on-demand QuietCombat compatibility addon. That addon
contains no hiding, menus or event drivers; it only lets WoW read the old saved
file. It must remain enabled for the initial import. An existing HUDHushDB always
wins and is never overwritten by an older profile. The installer leaves saved
files alone while WoW is running, so its final session save is imported after
restart. The original addon files are preserved in the installation backup.

Binding action IDs and the minimap button's internal ID remain compatible, so
existing hotkeys and FlareUI drawer placement survive. The old QuietCombat global
is an alias for HUDHush for existing macros. All visible labels use HUD Hush.
The package contains the main HUDHush folder plus the small QuietCombat settings
loader. New users simply receive a fresh HUDHushDB profile.

BRANDING
Textures/HUDHushIcon.tga: 64x64 uncompressed RGBA runtime icon, used by the minimap
and addon list. The symbol is a mint-teal H on a midnight-blue medallion.
branding/HUDHush-CurseForge.png: 400x400 project avatar.
branding/HUDHush-master.png: high-resolution original.
branding/Design-notes.txt: full built-in image generation prompt.
Earlier Q artwork and old release archives are preserved separately as history.

FLAREUI AND LIMITS
Use one chat fader: either let FlareUI control chat, or set its visibility to
Always and let HUD Hush apply chat rules. No FlareUI profile is rewritten.
HUD Hush uses alpha rather than hiding protected gameplay frames. A secure
post-hook reapplies fades when other addons update alpha. Frames are rescanned
for delayed creation/replacement. Forbidden frames and some custom hierarchies
may need individual testing or picks; anonymous frames cannot be saved by name.
No chat message text is inspected, filtered, deleted, transmitted or logged.
