# Shared read-only MCP native evidence — 2026-10-29

These saved artifacts concern the disposable `PZDevBridge_CamperVanUI` world
and the shared read-only broker. They are separate from the new menu-icon
artwork and do not verify those icons in game.

- `payload-before.json` records the tested payload at source commit `a53304e`,
  with fixture helper and unrelated working changes excluded.
- `protected-before.json` records hashes of protected local files. It contains
  file hashes and paths, not credentials or token contents.
- `startup-timeout.json` records the initial native readiness timeout. Its
  failed result is retained rather than represented as a successful startup.
- `native-clients.json` records the subsequent successful read-only native
  client continuity checks: clients share the native identity, client A can
  exit while B continues, replacement C sees the same session, and the shared
  endpoint remains after all owned clients close. The recorded calls report
  no tool errors. Chat-tool refresh is explicitly unverified.
- `neatui-absent-equipment.png` is the saved native equipment-screen capture
  supplied with this evidence set. It is not a new capture made by the icon
  delivery pass.

The world-state responses report fixture identity absent and fixture creation
disabled. These results therefore establish the recorded read-only connection
behavior, not a newly created vehicle fixture, icon appearance, broader gameplay
acceptance or multiplayer compatibility.

The icon delivery pass reviewed and parsed these pending artifacts for the
user's explicit “push all” request. It did not rerun their native game session.
