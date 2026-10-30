# Jira work coverage — 2026-10-31

## Subsequent user acceptance

- [x] General Steam Deck visual review.
- [x] Normal Steam Deck controller use.
- [x] General gameplay.
- [x] Save, quit and reload with expected state retained.

Confirmed directly by the user; recorded on COD-33/183/193/194/196/209/210/212.
These gates are passed for the user's tested setup. Remaining multiplayer,
other-profile/edge-case and measured-performance criteria are tracked separately.

## Coverage audit

Compared the repository's implemented work, current pending changes and recorded
acceptance gaps with existing Jira issues. Missing implementation/acceptance
coverage was added rather than treating delivery as completed gameplay testing.

| Workstream | Owning issue | Current status |
| --- | --- | --- |
| Overall project and scope map | [COD-33](https://piurel.atlassian.net/browse/COD-33) | In Progress |
| Existing core facilities, nine profiles, authority, persistence and gameplay acceptance | [COD-212](https://piurel.atlassian.net/browse/COD-212) | In Review |
| Modular visual room | [COD-183](https://piurel.atlassian.net/browse/COD-183) | In Progress |
| Initial modular prototype | [COD-192](https://piurel.atlassian.net/browse/COD-192) | In Review |
| Passive sleep view and native input acceptance | [COD-193](https://piurel.atlassian.net/browse/COD-193) | In Review |
| Approved diorama, microwave follow-ups and original menu icons | [COD-194](https://piurel.atlassian.net/browse/COD-194) | In Review |
| NeatUI removal and compact/native scrolling | [COD-196](https://piurel.atlassian.net/browse/COD-196) | In Review |
| Cross-floor access and empty-water-tank selection fixes | [COD-209](https://piurel.atlassian.net/browse/COD-209) | In Review |
| Standalone T2 preview, native rendering fixes, exterior/appearance and remaining acceptance | [COD-210](https://piurel.atlassian.net/browse/COD-210) | In Review |
| Local T2 authoring, regeneration and deployment cleanup | [COD-211](https://piurel.atlassian.net/browse/COD-211) | In Review |
| Shared read-only MCP tooling/continuity evidence | [COD-72](https://piurel.atlassian.net/browse/COD-72) | Owned by the MCP project |
| Consumer-side Knox Deck dashboard integration | [COD-207](https://piurel.atlassian.net/browse/COD-207) | Owned by the consumer project |
| Public telemetry and compatibility extensions | [COD-41](https://piurel.atlassian.net/browse/COD-41), [COD-46](https://piurel.atlassian.net/browse/COD-46), [COD-47](https://piurel.atlassian.net/browse/COD-47) | Remain parked |

COD-209 through COD-212 were created under COD-33 and their parent/status was
verified by a Jira query. COD-33's obsolete blanket parking description was
replaced with current scoped status; unrelated public-API parking was retained.
COD-183/192/193/194/196 now distinguish their earlier restrictions/evidence from
current implementation, delivery and remaining acceptance.

All identified current repository workstreams now have an owning issue. This is
a coverage audit, not proof that every acceptance criterion is complete. Native
gameplay/controller/Deck/MP gates and full fresh Blender regeneration remain
explicitly open in the corresponding issues.

## Push and delivery

- `9f63340`: reviewed T2 exterior/appearance, evidence and local authoring tools.
- `10e8336`: stop making remote backups during T2 preview deployment.
- `e0c943f`: both review fixes and regressions.

All three were pushed to `origin/main`. All 20 host Lua suites and Lua/Python/
shell syntax checks passed. Fresh T2 importer, VehicleScript, seven corruption
controls, appearance invariants and runtime texture hash checks passed.

The main-mod Deck retry synchronized `common/` and `42/` with checksum parity.
It was already enabled; no game was launched or mod/save lists edited. T2's prior
appearance delivery is documented separately. No native test was run in this
closeout.
