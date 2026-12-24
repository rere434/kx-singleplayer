# Battle command details: read first, select explicitly

The battle spell menu, recent successful-spell shortcut, and accessibility
command list now use the same cached display facts. This is a local UI
simplification, **not** a rule change or a new auto-target/cast route.

- Left-clicking a spell still only selects it; the actual target/explicit
  command-list submission remains required. The old basic defence and position
  commands keep their existing explicit behavior. Right-click introduces no
  new spell selection or cast.
- The title and actual grade come from this actor's existing action row. Unknown
  grades, costs, target kinds or version metadata are marked unlisted, not
  replaced by grade I. The indicated target limit is the spell's configured
  limit, not a promise of that many currently legal recipients.
- The display uses actual MP/GP balances and stated costs, and the actual
  600008 HP cost computed with the existing life-cost function. Other spells
  do not acquire an invented HP/GP cost. Real disabled reasons accompany an
  insufficient-MP or otherwise blocked row. Existing descriptions and source
  modes remain as their own original-table/local interpretation, not generalized
  claims of equivalent original-server adjudication.
- On each battle refresh, the HUD and list share a single action enumeration.
  Optional notes are a separate dictionary; the battle row and route proofs
  are unchanged. They are copied into the hover card. This prevents a UI
  property from accidentally becoming an input to a strict skill-proof check.
- Hover itself creates only a Control from the cached payload. It never
  invokes the simulator, target resolver, RNG, resource loader, or write
  path. Original skill icons use the exact existing Magic.Ani section and its
  normal/disabled frame (no borrowed icon). The list's selected item uses the
  shared original-style card; native popup items also expose identical
  accessible plain text.

The brown translucent hover styling follows already-reviewed screenshots of
original ordinary shop/item details (official equipment binding guide
https://kx.99.com/guide/feature/equipbond.shtml, image
https://img8.99.com/kx/images/guide/modify/equipmentbind02.jpg). No original
battle spell hover screenshot was established by this change; do not claim
pixel-identical battle tooltip geometry. Original images and extracted assets
are strictly local, not included in this repository.

## Reproducible lightweight test

Use an isolated HOME with prefix `kx-hover-` and the actual local resource root:

```sh
Godot_v4.6-stable_linux.x86_64 --headless --audio-driver Dummy --path . \
  --script tests/battle_skill_hover_guard.gd -- --asset-root=/your/unpacked/root
```

The current sample verifies the actual 5670 grade-XII 600008 row, both
its exact normal and disabled original ANI/DDS icons, a controlled battle body,
actual injected mouse motion/buttons into the real Viewport, preserved row
identity/state/RNG/MP/HP, identical selection/popup semantics, explicit disabled
reasons, generic future-version metadata, and safe path redaction. It does not
claim a real player's learned spell or a full-game Win11 rendering test.

On a machine with a rendering-capable local display, the same tiny HUD-only
test supports `--screenshot=/private/output.png`; this renders the actual
Control and original icon over a deliberately neutral test background, not a
fake gameplay scene. Cloud Xorg local sockets were unavailable in the current
sandbox, so no rendered screenshot was claimed.
