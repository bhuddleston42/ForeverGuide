Forever Guide 0.3.7
===================

Independent navigation display for WoW Forever. Original code, not a fork of
EUI-RestedXP. No bundled fonts, textures, routing database or guide content.

INSTALL / FIRST SWITCH
1. Restart WoW so it discovers this new addon folder.
2. In the current character's addon list, enable Forever Guide and disable
   EUI-RestedXP (and other replacement RXP skins such as BeautifulRestedXP).
   Keep RXPGuides, ShortestPathForever and EllesmereUI enabled.
3. Log in. /fguide move unlocks the navigation, guide, and travel prompt.
   Run it again to lock. The guide follows the navigation display until
   moved separately. /fguide opens the options panel.

WHAT IT DOES
- SPF's public Journey/Guidance APIs supply the active destination, owner,
  turn-by-turn path, travel action and ETA. The arrow and distance always
  describe the same active SPF journey. Route distance includes remaining
  bends in the current walking leg; ETA includes the rest of the journey.
- /path way, map destinations and the existing SPF broker continue to work.
- The Forever Guide broker appears in Bazooka and other LibDataBroker bars.
  It shows the current RXP instruction, manual destination, or travel action.
  Hover for quest progress, distance, and ETA. Left-click opens RestedXP,
  right-click opens Forever Guide settings, and shift-left-click resumes
  guide navigation through SPF.
- SPF's built-in RXP integration supplies guide navigation. A manual SPF
  destination stays in control; /fguide resume explicitly hands back to RXP.
- Corpse navigation follows the same SPF API as other journeys.
- The arrow shows up to two single-line guide instructions, including RXP's
  NPC names, links, colours and objective progress. A manual waypoint shows
  its own destination under the arrow. More guide steps are in the native
  window and the broker tooltip. The guide text comes from RXP's classic
  step renderer. Route distances come from SPF.
- The distance line includes the routed RXP step when its waypoint matches
  the SPF goal. The text below the arrow follows that waypoint, even if
  another RXP objective is active. When the route cannot be matched, the
  arrow keeps its direction and distance. On arrival the travel status
  gives way to the matched instruction. A paused route still shows its status.
  The old V2 setting is backed up before enabling the classic renderer.
  If no guide text can be read, the native guide remains available.
- RXP's native window can stay open alongside the compact instructions.
  /fguide guide opens it. /fguide compact toggles the text below the arrow.
  The themed window shows the guide title, current objectives, scrollable
  upcoming steps, and footer in that order. The list and footer move down
  as objectives grow. Uncheck Theme in /fguide to restore the previous RXP
  theme and layout while keeping Forever Guide navigation active.
  Select WoW Forever Native to keep the classic RXP layout with gold borders.
  The current step has a highlighted row. Other active steps show their
  numbers and get a Route label when the arrow leads to them.
  Quest-item and targeting buttons remain RXP's. Future-step overlays and
  the WaypointUI bridge are not implemented.
- The appearance uses EUI's current accent and global font when available;
  it also works with the stock game font when EUI is disabled.
- Hearthstone and teleport instructions have a separate, saved anchor.
  They are instructions, not secure buttons that cast/use items.
- The addon never plans routes itself or continuously resubmits RXP stops.
  It never copies navigation rotation, labels or distances from another
  addon's frames. Guide instructions stay separate from navigation.

COMMANDS
/fguide                  options
/fguide move             unlock/lock the three displays
/fghearthmove            same positioning preview, including travel prompt
/fguide reset            reset all three positions
/fguide resume           return navigation to RXP's current step
/fguide guide            open the native RXP window
/fguide compact          toggle compact instructions below the arrow
/fguide status           version, display state, owner and destination
/fguide off              stop display and restore backed-up settings
/fguide on               enable the display again

SAFETY / RESTORE
Competing RXP display addons cause this addon to stay inactive and print a
message; they are never disabled automatically. It backs up its affected SPF
preferences and the RXP guide visibility/theme preferences before changing
them. Use /fguide off and then /reload BEFORE disabling Forever Guide to
restore the previous setup. Settings changed independently while active are
preserved where possible. No SavedVariables files are edited on disk.

UPDATES
All source and saved positions live in ForeverGuide, outside EUI, RXP and
SPF. Updating those addons will not overwrite this addon. Their API changes
may still require maintenance. Tested against installed SPF 1.43.10 API 2.4.
The older /spfhearthmove patch is not required or used by Forever Guide.
0.2.0 migrates the old box's navigation anchor to the frameless position.

VALIDATION
Lua 5.1 parsing/compilation and mocked UI/lifecycle tests cover manual vs
guide ownership, turn direction, route distance, area changes, restricted
coordinates, travel prompts, independent dragging, deferred API startup,
competing skins and restore behavior. Contract checks execute stock SPF
Arrow.lua and its installed public-guidance implementation. In-game visual
and travel validation is still required after first enabling the addon.
