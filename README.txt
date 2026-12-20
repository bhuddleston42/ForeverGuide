Guide Steward
=============

Keep Shortest Path Forever (SPF) enabled. Pick a guide in RestedXP and
Guide Steward sends each new waypoint to SPF. Use /fd mailbox for a
temporary stop. When you arrive, the arrow returns to your guide.

Daylight
--------
Enable Daylight's Quest Tracker to dock the live RestedXP Classic or v2
guide above your quests. The guide moves and fades with the tracker.
Daylight SPF is optional. If enabled, it supplies its own travel display
and v2 dock. Guide Steward provides the Classic dock in either setup.

Open Guide routing to choose the arrow. With Zygor for Daylight installed,
choose Embedded guide to switch viewers. Docking Zygor pauses routing
to hidden RestedXP steps. A manual SPF trip takes priority until it ends.
Closing the dock restores your selected RestedXP routing provider.

Other interfaces
----------------
The standalone display supports Ellesmere UI, ForeverForge and the
standard Blizzard UI. Disable competing RestedXP skins. Classic supports
custom themes. RestedXP v2 keeps its own renderer.

Moving from Daylight Guide Navigation
-------------------------------------
Leave Guide Steward and Daylight Guide Navigation enabled together.
Keep your existing Daylight SPF plugin enabled during import. Log in
and out on each affected character before removing the old guide addon.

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
