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

## Final closure of the originating native pass

The [full native report](../../shared-mcp-native-20261029.md) records the
successful client audit, native UI observations, normal save/quit and cleanup.

- `native-equipment-restored.png`: actual native equipment view after restoring
  the window dimensions; all eight summaries visible.
- `native-compact-scroll.png`: actual compact native inspector after scrolling.
- `native-tall-row-top.png` and `native-tall-row-bottom.png`: actual selected
  tall row before/after bounded keyboard reading.
- `restoration.json`: 947 shared source files, 15 protected files and 50 production
  payload files matched; helper removed and private options restored.
- `post-quit-service.json`: same persistent broker generation after game quit;
  no attached native game, as expected.
- `native-log-excerpt.txt`: selected loading, helper, resize and normal shutdown
  evidence; preserves the observed vanilla mannequin-zone warning.

The native pass tested source `a53304e`, excluding concurrent menu icons. It did
not sync Deck. Thumb dragging and broader gameplay acceptance are not established
by these artifacts.

`chat-connection.json` records the later actual Codex tool refresh: direct status
and shared-session resource succeeded in this chat with the same broker
generation. No game was attached, so live chat world reads remain unverified.
Earlier audit files retain their original `chatToolRefreshVerified=false` values
as historical results.
