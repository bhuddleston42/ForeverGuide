# Guide Steward

Follow a RestedXP step, find a mailbox or trainer along the way, then return to your guide. RestedXP handles quest progress. Shortest Path Forever (SPF) handles travel by default.

![Guide step and direction arrow beside the minimap](https://media.forgecdn.net/attachments/2316/5/guide-steward-context-png.png)

## Embed Zygor in Daylight

![Zygor between the Daylight minimap and quest list in Stormwind](https://raw.githubusercontent.com/bhuddleston42/ForeverGuide/main/assets/zygor-daylight.png)

[View the guide and quest list up close](https://raw.githubusercontent.com/bhuddleston42/ForeverGuide/main/assets/zygor-daylight-detail.png)

[**Zygor for Daylight**](https://github.com/bhuddleston42/ZygorForDaylight) is a separate addon that docks Zygor's interactive viewer in the Daylight quest tracker. It works on its own. With Daylight SPF and both addons installed, open **Guide Steward → Guide routing → Embedded guide** to switch the display without changing your travel arrow. Both controls share the Zygor for Daylight profile.

## Named settings profiles

Open **Profiles** to save appearance, window positions and search distance. Each character starts with a separate profile. Choose a profile under **Current profile** to share future edits. **Copy from** replaces the active settings once. Use **Save as** first if you want a separate copy. Switching profiles takes effect in game.

Appearance, positions and search distance transfer. Guide progress, active routes and the travel engine stay here.

## Choose your setup

- **Guide Steward** requires [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever). Install [RestedXP Guides](https://www.curseforge.com/wow/addons/restedxp-guide) for RestedXP instructions and the standalone travel display. No guides are bundled.
- **Ellesmere UI, ForeverForge and standard WoW** use the standalone display. Disable competing RestedXP skins. Classic supports custom themes. RestedXP v2 keeps its own renderer.
- **Daylight** uses the [Daylight SPF](https://www.curseforge.com/wow/addons/daylight-spf) plugin when enabled.

## Moving from Daylight Guide Navigation

Install [Guide Steward](https://www.curseforge.com/wow/addons/guide-steward) 0.5.0 or later with RestedXP Guides and Shortest Path Forever. Keep Daylight SPF enabled. Leave both guide addons enabled, log in on each character that used Daylight Guide Navigation, then log out normally to save. After each character has imported its settings, remove Daylight Guide Navigation. Keep Guide Steward for future updates.

## Quest NPC locations from QuestieDB

When you type `/fd Sergra Darkthorn`, Guide Steward looks up her location in QuestieDB and sends it to your selected routing addon. Enable QuestieDB to search for quest givers and turn-in NPCs by name.

Thank you to Logonz for the database code and to the Questie data contributors who record and correct where quests start and end. [Get QuestieDB on CurseForge](https://www.curseforge.com/wow/addons/questiedb) · [QuestieDB project](https://github.com/Questie/QuestieDB)

## While playing

- Use `/gv` for settings, `/gv guide` for RestedXP and `/gv compact` to toggle step text. Left-click the Guide Steward broker to open RestedXP, Shift-click to return the arrow to RestedXP, Ctrl-click to route to the current step, or right-click for settings.
- Alt-left-click opens the destination map. Shift-right-click opens journey controls for map pins, tracked quests, the current guide step, stops and SPF settings. With an active journey you can also clear it. Keep Shortest Path Forever enabled. The separate SPF broker is optional.
- Find a friendly quest giver or turn-in NPC by name with `/fd Sergra Darkthorn`.
- Try `/fd mailbox` or `/fd mage trainer`. When there is no local match, Guide Steward compares known overseas services using SPF travel estimates. Use `/fd cancel` to cancel the detour.
- Check `/fd routing status` or choose `/fd routing zygor` with Zygor's arrow and pathfinding enabled. Zygor supplies its own arrow and transport controls. Switch back with `/fd routing spf`. Switching clears the current route. Use `/gv resume` after manual navigation.
- If another addon owns a shortcut, use `/fguide` or `/duifind`.

## What's a broker?

A broker is a small icon or live readout from an addon. Choose **Guide Steward** to open RestedXP with a left-click or Guide Steward settings with a right-click.

Broker Steward brings your existing position over automatically. If a slot in another display is empty after updating, select the new name above.

- **Ellesmere UI** — In Data Bars, add a **Broker Plugin** block and choose the source.
- **Daylight** — Pick the broker for a **Data Texts** slot in the Info Panel.
- **Standalone bars** — Try [Broker Steward](https://github.com/bhuddleston42/BrokerWarden), Titan Panel or Bazooka.

## UI support

In **Daylight**, **Daylight SPF** lets your guide sit in the quest tracker. The standalone display follows **Ellesmere UI** fonts and accents or **ForeverForge** fonts and colors. It also works with the standard **Blizzard UI**. RestedXP Classic supports custom themes. RestedXP v2 keeps its own look.

[Source code](https://github.com/bhuddleston42/ForeverGuide) · [Report an issue](https://github.com/bhuddleston42/ForeverGuide/issues)

## Publishing

Push a stable annotated version tag matching the TOC, such as `v0.4.0`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/ForeverGuide/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.

Search arrival

Open /gv and adjust Search arrival distance. In Daylight, look under Guide routing.
/fd radius shows the arrival distance for this character. The default is 3 yards. Use /fd radius 5 to set a whole number from 1 to 50, or /fd radius reset to restore 3. This affects only search detours. Older SPF versions without held-route and journey-state support use their own arrival setting. Use /fd cancel if a map point is unreachable.
