# Forever Guide

Independent navigation combining RestedXP and Shortest Path Forever.

For **World of Warcraft: Forever** (interface 16001).

- Guide and travel information outside the Daylight interface.
- RestedXP and SPF integration with optional Ellesmere styling.
- Saved per-character navigation state and broker access.

## Requirements

RXPGuides, ShortestPathForever

Optional integrations: EllesmereUI, EUI-RestedXP, BeautifulRestedXP_Skin.

A LibDataBroker display such as Bazooka is needed to show broker controls.

## Controls

Use the Forever Guide broker and addon controls.

## Installation

Install through CurseForge or extract the ZIP into your Forever Interface/AddOns folder. Keep the packaged folder name `ForeverGuide` unchanged; this also preserves existing saved settings. Enable the listed dependencies.

## Publishing

Push a stable annotated version tag matching the TOC, such as `v0.3.8`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/ForeverGuide/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.
