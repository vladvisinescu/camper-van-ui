# Review fixes — 2026-10-31

Tracking: [COD-209](https://piurel.atlassian.net/browse/COD-209), In Review.
Project-wide work coverage: [Jira audit](jira-coverage-20261031.md).

## Changes

- Shared exterior access now requires the player and vehicle to be on the same
  floor, in addition to the existing access-area and lock checks. Native
  `BaseVehicle.isInArea(String, IsoGameCharacter)` uses X/Y only. This closes
  cross-floor equipment actions and microwave access at authoritative completion
  as well as in client presentation. Fractional heights on one floor remain valid.
- Installation item selection skips filled or damaged water tanks and continues
  looking for an empty usable tank. The inspector and action dispatch share this
  selector; the filled tank and its contents remain untouched.

## Validation

All 20 host Lua suites, Lua syntax checks and whitespace checks pass. Regression
coverage checks floors above/below, same-floor fractional height, microwave access,
installation/removal rejection without inventory/cargo mutation, and selection of
an empty tank behind filled/damaged tanks. Each original implementation fails its
corresponding regression in a disposable source copy.

The pending T2 assets were also checked before the push: all 20 FBXs passed the
installed B42 importer, actual VehicleScript loader and seven corruption controls.
Appearance checks preserve model hashes, alpha, protected optical/wheel/cloth/decal
pixels and the blackout-shell texel; all runtime texture hashes match the manifest.
Python authoring tools parse and shell scripts pass syntax checks.

These are host/file checks. No game was launched and native acceptance of the
two fixes remains pending. The first Deck deployment attempt was deferred because
its preflight found Project Zomboid active. The user requested a retry, which
passed the game-running check and synchronized the main mod with checksum parity
for both `common/` and `42/`. CamperVanUI was already globally enabled. No game
was launched and no mod/save lists changed.
