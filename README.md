# Guide Steward

A standalone guide and travel panel for WoW Forever, combining RestedXP quest steps with Shortest Path Forever navigation. Includes optional Ellesmere styling.

- Connects active guide information with Shortest Path Forever travel.
- Keeps navigation state per character.
- Includes broker access: left-click opens RestedXP and right-click opens the guide settings.

## Setup

Requires [RestedXP Guides](https://www.curseforge.com/wow/addons/restedxp-guide) and [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever). EllesmereUI, EUI-RestedXP and BeautifulRestedXP_Skin integrations are optional. Use a LibDataBroker display such as Bazooka for the broker controls.

Enable the addon and select your normal RestedXP guide. No guide content is included.

[Source code](https://github.com/bhuddleston42/ForeverGuide) · [Report an issue](https://github.com/bhuddleston42/ForeverGuide/issues)

## Publishing

Push a stable annotated version tag matching the TOC, such as `v0.3.8`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/ForeverGuide/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.
