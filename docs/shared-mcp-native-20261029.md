# Shared MCP and NeatUI-absent native acceptance — 2026-10-29

## Result and scope

The installed shared read-only MCP broker passed a fresh disposable native-game
test with independent production SDK clients. Client A exited while B continued;
replacement C joined the same native boot and broker generation. This validates
the native connection and client lifetime behavior. A subsequent tool refresh
exposed `mcp__pz_dev_bridge` directly in this chat: its actual status call and
shared-session resource succeeded with the same broker generation. Chat discovery
and status are now verified. Live world reads through this chat remain unverified
because the test game has already closed.

The same boot supplied bounded COD-196 evidence with NeatUI absent: the dashboard
loaded, eight equipment summaries fit, wheel and track scrolling worked, scrolled
selection hit the intended row, and keyboard navigation exposed a tall row's
footer before advancing. This is not full gameplay, physical-controller or Deck
acceptance. No gameplay source was changed during this pass.

## Tested fixture

- Isolated Build 42.21.0; session directory
  `/Users/visinescu/Applications/PZ Testing/Sessions/CamperVanUI_SharedMCP_20261029_Run1_absent`.
- World `PZDevBridge_CamperVanUI`; player 0 alive in the covered K20
  `Base.76chevyK20brickingIt`, session vehicle 248.
- Prepared with `prepare-room.py --session SharedMCP_20261029_Run1 --neatui absent --pz-mcp`.
  NeatUI was absent from the private mod directory and both private enabled lists.
- Production `common/` and `42/` were frozen to committed `a53304e` before
  launch. Concurrent menu-icon changes were excluded; this pass does not accept
  those icons. Fifty production files matched the frozen source after cleanup.
- The existing room helper prepared native bed/microwave items and placed the
  player in the rear seat. This is fixture setup, **not normal entry-path
  acceptance** and not an MCP mutation. Its fixed overview command was used to
  reopen the dashboard. The helper was not expanded and was removed afterward.

## MCP continuity

Two independent stdio SDK clients used the installed global configuration and
production `pz_dev_mcp.shared_client` entry point. Both initialized before launch.
Discovery returned exactly eight read-only tools. No capture, hunger/stat write,
start, spawn, teleport, reload or evaluation tool was used.

The first audit reached its ten-minute readiness timeout while native launch/UI
startup took unusually long (the app-selection call alone took about 496 seconds).
The agent transport had connected but the world was not ready. That failed result
is retained as `startup-timeout.json`; it is not counted as successful startup.
After the native start gate, a second audit attached to the same game and broker,
without restarting either or changing profiles.

| Identity | Accepted value |
| --- | --- |
| Broker generation | `40f8ae7e-5cbd-4745-9f04-c225fc5c17d3` |
| Agent boot | `85f25ecf-f59d-41aa-88b2-cd334c99f6ff` |
| World epoch | `874709c5-fc07-433f-a77b-b3a5e47894fe` |

Every live world/player read carried the current boot and epoch guards. A and B
read the native world/player; A closed; B completed three further world/player
pairs. C initialized with the same generation, read the same world/player and
closed. B then completed another status/world read and closed. The successful
audit records **seven world reads, six player reads and five status calls**, with
no tool errors. Credential/profile hash comparisons remained unchanged.

Fixture preview/history have no registered target in this profile; missing
fixture identity is expected and was not treated as a gate for read-only access.
The SDK result does not certify this chat's cached tool registration.

## Native UI observations

These screenshots are actual game-window captures through computer use, not MCP
capture output or offline renders.

| Check | Observation |
| --- | --- |
| Fresh boot without NeatUI | Dashboard cold-loaded without missing framework requires/globals. |
| 1280x800 | All eight equipment summaries fit; semibold headings and mono details rendered. |
| 802x500 after closing/reopening dashboard | Compact inspector layout; wheel and scrollbar track click moved content; dock stayed separate and unclipped. A scrolled microwave-row click opened the correct inspector. |
| 641x400 boundary case | Keyboard navigation exposed the selected tall row's condition/power footer before advancing to Action requirements; selection survived periodic refresh. This is below the normal display target. |
| Restored 1279x799 | Reopened dashboard again displayed all eight summaries. |
| Scrollbar thumb dragging | Computer-use drag attempts did not conclusively move the pointer/thumb. Remains unverified; no product defect or successful drag is claimed. |

Window resizing used the OS corner and required reopening the dashboard. This
does not establish automatic live dashboard relayout. Some intermediate frames
showed partial glyphs in status/disabled-button text; later identical labels were
complete. The cause was not established. Full renderer/physical-input acceptance
therefore remains narrower than the host checks.

![Native equipment view](evidence/shared-mcp-native-20261029/native-equipment-restored.png)

![Native tall-row footer after keyboard scrolling](evidence/shared-mcp-native-20261029/native-tall-row-bottom.png)

## Shutdown and restoration

The game saved and quit through its normal menu; the console records
`GameThread exited.` The fixture helper was moved outside the delivered payload
into the private session's `NativeAcceptanceBackup`, along with console/options
backups. Private options were restored to their prepared 1280x800 values; the
private latest-save selection remained unchanged.

Post-test checks matched **947 shared source save/settings files**, **15 protected
runtime/configuration/credential files**, and **50 production payload files**.
Only hashes, never credential contents, are saved in the evidence. Protected
checks cover the active bridge build, old fixture, sealed hunger artifacts,
global/project Codex settings and shared service endpoint/credential files.

After game exit, fresh SDK client D found the same broker generation reporting
`ready=false` and `transportConnected=false`, as expected with no game running.
The persistent service remained running (PID 2216); no broker ownership was
stolen or restarted. No Deck, normal Mac game or Blender control occurred in this
pass. Concurrent T2/icon deliveries are separate workstreams.

The selected console excerpt retains a vanilla mannequin-zone error. Full logs
also contain game font/model and copied-save item warnings; this pass does not
claim a globally clean vanilla log. No CamperVanUI runtime Lua exception was
identified in the observed UI path.

## Remaining work

- Chat discovery/status passed after the normal tool refresh, with the same
  shared broker generation and expected no-game status. See `chat-connection.json`.
  Live chat world reads remain a future native gate. Automated Codex-app control
  was denied earlier; no UI bypass or broker restart was attempted.
- The newer authorized preference is remembered-save startup for future cold
  boots. Its separate start-capable host and this eight-tool shared broker are
  not yet integrated. That handoff arrived after this game's manual start gates.
  Do not silently repeat Continue/Load clicks, replace a live owner or change its
  profile. Resolve the integration gap before the next cold boot.
- Separate fresh NeatUI-enabled coexistence, reliable thumb/outside-release
  input, normal entry/exit, gameplay save/reload, physical controller, Deck and
  multiplayer acceptance remain pending. No second fixture was launched.
- Native reconnect after broker crash/restart remains outside this result.

See the [evidence inventory](evidence/shared-mcp-native-20261029/README.md) and
[implementation notes](neatui-removal-20261029.md). No other chat was notified.

Jira: COD-72 moved to In Review with native result comment 10914; epic COD-63
received comment 10915. COD-196 remains In Review with bounded UI result and
remaining gates in comment 10916.

The completion-audit session subsequently requested ownership coordination under
the user's explicit authorization. This chat reported no running game, pending
native run or frozen active runtime, identified the evidence/fixture to preserve,
and reserved no runtime. That authorized status reply is separate from the
earlier prohibition on unsolicited cross-chat completion notifications.
