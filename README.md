# Guide Steward

**Your RestedXP arrow points straight through a mountain. Which way do you go?**

Guide Steward automatically sends your current RestedXP waypoint to Shortest Path Forever (SPF). If the route starts with a flight, your arrow points you to the flight master first. When your guide moves on, Guide Steward updates the route for the next step.

**Bags full halfway there?** Type `/fd mailbox`. Your arrow takes you to a mailbox, then points you back to your current guide step when you arrive. You can also end the detour early with `/fd cancel`.

**It fits right into your UI, too.** In **Daylight**, your current step docks above your quests and moves and fades with the tracker. In **Ellesmere UI** and **ForeverForge**, Guide Steward uses your UI’s fonts and colors for directions and travel prompts. It also works with the standard **Blizzard UI**.

![Guide step and direction arrow beside the minimap](https://media.forgecdn.net/attachments/2316/5/guide-steward-context-png.png)

## Getting started

For WoW Forever, install Guide Steward and [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever). Pick your usual guide in [RestedXP Guides](https://www.curseforge.com/wow/addons/restedxp-guide) and start questing. RestedXP supplies the steps and tracks your progress. Guide Steward keeps the route in sync.

## And so much more!

### Make a quick stop

Mailbox search works out of the box. Enable [QuestieDB](https://www.curseforge.com/wow/addons/questiedb) to find NPCs, services and items sold by vendors.

- **Gear turning red?** Type `/fd repair` to find someone who can fix it.
- **Just dinged?** Find your trainer with `/fd mage trainer`. Swap in your own class.
- **Where’s that quest giver again?** Horde players can try `/fd Sergra Darkthorn` to find her at the Crossroads.

Thanks to Logonz and the [Questie data contributors](https://github.com/Questie/QuestieDB) for the database and NPC locations.

### Make it yours

- **Heading off on your own?** Shift-right-click the Guide Steward icon on your bar to route to a map pin, a tracked quest or your current RestedXP step.
- **Want a little more room on screen?** Use `/gv compact` to toggle the step text.
- **Got your layout just right?** Save it under **Profiles**. Share it with your alts or give each one a copy. Each character keeps its own guide progress, current trip and choice of travel addon.

## Choose your guide and your arrow

**Like RestedXP’s steps and Zygor’s directions?** You can use them together. Open Guide Steward settings with `/gv` to choose who handles travel. SPF plans your route by default. RestedXP points straight to the step. Zygor can plan the trip if you have its arrow and pathfinding enabled.

**Using Daylight?** Open **Guide routing → Guide arrow** to choose who gives directions. If you also use [Zygor for Daylight](https://www.curseforge.com/wow/addons/zygor-for-daylight), **Embedded guide** lets you switch between RestedXP and Zygor above your quests.

When Zygor is docked, Guide Steward pauses directions to hidden RestedXP steps. You can still take a detour. When you’re done, Zygor takes over again.

![Zygor between the Daylight minimap and quest list in Stormwind](https://raw.githubusercontent.com/bhuddleston42/ForeverGuide/main/assets/zygor-daylight.png)

[View the guide and quest list up close](https://raw.githubusercontent.com/bhuddleston42/ForeverGuide/main/assets/zygor-daylight-detail.png)

## What's a broker?

A broker puts a small icon or readout on your bar. Choose **Guide Steward** to open your guide with a left-click or settings with a right-click. Alt-left-click shows your destination on the map. The separate SPF broker is optional.

- **Ellesmere UI** — Data Bars → Broker Plugin
- **Daylight** — Info Panel → Data Texts
- **Standalone bars** — [Broker Steward](https://github.com/bhuddleston42/BrokerWarden), Titan Panel or Bazooka

## UI support

**Daylight** support is built in. Enable Daylight’s Quest Tracker to dock RestedXP Classic or v2. Already using [Daylight SPF](https://www.curseforge.com/wow/addons/daylight-spf)? Keep it enabled. Guide Steward works with its tracker and travel display.

**RestedXP Classic** supports custom guide themes. **RestedXP v2** keeps its own look inside the guide window. If you use Guide Steward’s standalone display, disable other RestedXP skins and reload your UI.

### Moving from Daylight Guide Navigation

Leave Guide Steward and Daylight Guide Navigation enabled together while you log in and out on each character that used the old addon. Keep your existing Daylight SPF plugin enabled during the import. Once all those characters have imported their settings, you can remove Daylight Guide Navigation.

[Source code](https://github.com/bhuddleston42/ForeverGuide) · [Report an issue](https://github.com/bhuddleston42/ForeverGuide/issues)

## Quick reference

- **Guide controls** — `/gv guide` opens the guide. Use `/gv compact` to toggle step text. On the broker, Ctrl-left-click routes to the current RestedXP step and Shift-left-click returns the arrow to RestedXP. If another addon uses a shortcut, try `/fguide` for `/gv` or `/duifind` for `/fd`.
- **Travel** — Check `/fd routing status`. Use `/fd routing zygor` or `/fd routing spf` to switch travel addons. Switching clears the current route. Use `/gv resume` to return to the RestedXP arrow.
- **Detours** — When there is no local match, Guide Steward compares known overseas services using SPF travel estimates. Use **Search arrival distance** in settings or under **Guide routing** in Daylight. Check `/fd radius`, set a distance of 1–50 yards with a command like `/fd radius 5`, or restore the 3-yard default with `/fd radius reset`. Older SPF versions without held stops use their own arrival setting.
- **Profiles** — Choose **Current profile** to share future changes. **Copy from** replaces the active settings once. Use **Save as** first to keep a separate copy.
- **Broker position** — Broker Steward carries your existing position over automatically. If another display has an empty slot after updating, select **Guide Steward** again.

## Testing and feedback

Automated checks cover packaging, Lua syntax and simulated game APIs. When [reporting a problem](https://github.com/bhuddleston42/ForeverGuide/issues), include the addon version, your UI, the expected behavior and any Lua error.

## Publishing

Push an annotated stable version tag matching the TOC. GitHub Actions validates the source and packages a GitHub release. The connected CurseForge packager handles the CurseForge release through its push webhook. Keep CurseForge publishing tokens out of this repository and its Actions secrets.
