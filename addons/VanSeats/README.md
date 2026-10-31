# Vanilla passenger van facilities

User-selected on 31 October 2026. Install this folder as a separate mod and enable
`CamperVanUI_VanSeats` alongside `CamperVanUI`. It registers only `Base.VanSeats`;
liveries and other van variants are not implicitly supported. Server and clients
need the same addon.

The companion vehicle script supplies eight empty native equipment mounts with
CamperVanUI create/init callbacks, the generator update callback, and a real
five-unit microwave container. Registration uses the original TruckBed cargo,
TruckBed access area and DoorRear lock. The existing six seats, model, animations,
physics and storage capacity are preserved. The two middle passengers are camper
positions; cab occupants remain ordinary driver/passenger positions. Native
pathfinding chooses the actual passenger door when entering.

Equipment reserves existing cargo; no furniture is granted at spawn. The small
passenger-van trunk limits practical loadouts: not every module can fit together.
Solar uses the existing optional compatible-item contract; the placeholder is
not usable equipment. No T2 facility support is introduced.

Native B42.21 script inspection preserves six seat indices. Disposable SP and
two-client loopback MP tests passed compatible-item installation/removal, cargo,
condition/charge/tainted-fluid replication and persistent native item IDs. These
are targeted regressions; the user's accepted Deck controls/gameplay/save results
apply to their earlier setup. See `docs/closeout-20261031.md` in the core repository.
