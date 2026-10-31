# Private loopback native regression

These helpers are **not runtime mod payloads**. Copy them only into a task-owned
PZ Testing server and two task-owned clients with disposable caches/worlds. Do
not enable them in a gameplay profile. They supply native vehicles/items and
move only the two test characters (`closeoutA`, `closeoutB`). Use a fresh world
with zombies disabled so world combat cannot invalidate the regression.

Install identical core, VanSeats, T2, fixture item definitions and registration
on server/A/B. Copy Client and Bootstrap to each core's client Lua directory,
and Server to each core's server directory. All three Lua/script trees must
match; native checksums remain enabled. Each client's private cache file
`Lua/CVUI-mp-login.txt` holds username and test-only password on separate lines
(mode 0600); never commit that file. The bootstrap connects only to loopback
127.0.0.1:17461. Keep a live server console for normal `quit`.

The primary queues real CamperVanUI timed actions for battery/tank installation
and battery removal/reinstallation. Server checks identity/condition/charge,
real tainted fluid, registered dry mass, cross-floor rejection and capacity.
The peer observes actual loaded telemetry and tests rejection of another mounted
item as an install candidate. The persisted path verifies saved native IDs after
server restart. No cached telemetry or fake service state is injected.

The final T2 sequence sends the production `CVUIT2/awning` client command, waits
for native door/movement state on both clients and checks driving eligibility,
server cross-floor rejection and exterior-only facility policy. A waits for B to
observe extension before requesting stow. Results are appended to each private
`Lua/CVUI-mp-client.txt` and server `Lua/CVUI-mp-server.txt`. Setup failures,
checksum rejection and character death are failures, never passing evidence.

These are bounded regression observations, not exhaustive release acceptance,
WAN latency/load tests or a substitute for the user's accepted Deck results.
