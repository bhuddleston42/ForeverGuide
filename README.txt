Guide Steward 0.5.1
===================

Guide Steward pairs RestedXP instructions with Shortest Path Forever (SPF)
or optional Zygor travel. RestedXP owns quest and step progression.

With Daylight SPF and the separate Zygor for Daylight addon installed,
choose Guide routing > Embedded guide to dock Zygor. The same setting is
available in Zygor for Daylight. Your travel arrow stays independent.

Keep ShortestPathForever enabled. For the standalone travel display,
enable RXPGuides too. The standalone display
uses Ellesmere UI, ForeverForge or standard WoW styling. Disable other RXP
replacement skins before using it. Classic RXP supports custom themes.
RXP v2 keeps its own renderer and supplies text to the compact display.

With DaylightUI_ShortestPathForever active, Daylight owns the display.
Install Guide Steward 0.5.0 or later with RestedXP Guides and Shortest Path Forever. Keep Daylight SPF enabled. Leave both guide addons enabled, log in on each character that used Daylight Guide Navigation, then log out normally to save. After each character has imported its settings, remove Daylight Guide Navigation. Keep Guide Steward for future updates.
It runs the same navigation code and takes precedence if both are enabled.
The two entry points retain separate settings and saved positions.

Commands (short aliases register only when available)
  /gv or /fguide       Open settings
  /gv guide            Show RestedXP
  /gv compact          Toggle instruction text (off by default in Daylight)
  /gv move             Unlock or lock displays (compact text in Daylight)
  /gv resume           Resume guide routing
  /fd mailbox          Find a mailbox
  /fd mage trainer     Find a service
  /fd routing status   Show the selected engine
  /fd routing zygor    Switch to Zygor, clearing the current route
  /fd routing spf      Switch back to SPF, clearing the current route

Use /duifind if /fd is taken. Zygor needs its viewer, pathfinding and
arrow enabled. It draws its own arrow. A manual route can pause following.
Standalone /gv off and /gv on restore or resume the replacement display.
The Guide Steward broker opens RestedXP on left click, resumes routing on
Shift-left click and opens options on right click.

Search arrival

Open /gv and adjust Search arrival distance. In Daylight, look under Guide routing.
/fd radius shows the arrival distance for this character. The default is 3 yards. Use /fd radius 5 to set a whole number from 1 to 50, or /fd radius reset to restore 3. This affects only search detours. Older SPF versions without held-route and journey-state support use their own arrival setting. Use /fd cancel if a map point is unreachable.
