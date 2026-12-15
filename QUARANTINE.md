# Quarantine manifest

What in this tree is delivered, and what is merely kept. Written
2026-12-15 from the round15 refactor audit (L12): the multi-board /
upstream surface is a quarantine problem, not a deletion candidate.
Nothing listed as quarantined is deleted by this manifest; amputation
waits on an explicit fork-private declaration (the tree stops tracking
upstream / other boards) plus a delivered-profile build proving
nothing below the line was load-bearing.

## Delivered profiles (the only deliverables)

| Profile | Command | Defconfig | Carries |
|---|---|---|---|
| P1 ground | `./build.sh p1-gnd all` | `br-external/configs/p1gnd_defconfig` | kestrel-native runtime (below), Open8030 `betafpv-p1-goggle.c` profile |
| P1 air | `./build.sh p1-air-source all` | `br-external/configs/p1air_source_defconfig` | kestrel-air at `KESTREL_AIR_PIN`, AR9311 backend, Open8030 `betafpv-p1-air.c` profile |

That is the whole delivery surface: **2 defconfigs, 1 runtime,
2 backends**.

- The 1 runtime is `p1goggle` in
  `br-external/package/kestrel-native/runtime.hash` (kestrel-gnd at
  `KESTREL_PIN` + ar_libre at `AR_LIBRE_VERSION`, built by
  `scripts/native-runtime.sh p1goggle`). The `ascent` runtime line in
  the same file serves only quarantined boards; it is kept because
  `build.sh pin-check` and `kestrel-native.mk` validate both lines
  against the pins, and a pin move rebuilds both.
- The 2 backends are kestrel-air's: `ar9311` (delivered, P1 air) and
  `hisilicon` (Ascent Lite, quarantined board, but the same
  kestrel-air source and wire protocol — the backend split in
  `kestrel-air.mk` is live code, not cruft).

### By-products of the ground build, not deliverables

`p1-gnd`'s post-image step emits three `.fwu` bundles from the one
image: `fpvos-vr04-hd-<version>.fwu` (VR04 HD goggles — the delivered
ground unit), `fpvos-vr04-hd-pro-<version>.fwu` (VR04 HD Pro) and
`fpvos-p1-hd-vrx-<version>.fwu` (P1 HD VRX, Standard and Nano). The
Pro and Nano/VRX bundles are **by-products**: they ride the delivered
image because the units share a board definition, but no delivery,
bench, or support claim attaches to them. Do not cite their presence
as a shipped Pro/Nano profile, and do not let a Pro/Nano-only change
block or ride a ground delivery unlabelled.

## Pins: single source, hard-fail on mismatch

Each version is stated exactly once:

| Pin | Single source | Restated as record in |
|---|---|---|
| kestrel-gnd | `KESTREL_PIN` in `br-external/package/kestrel/kestrel.mk` | `runtime.hash` kestrel-gnd column (both boards) |
| kestrel-air | `KESTREL_AIR_PIN` in `br-external/package/kestrel-air/kestrel-air.mk` | — (image version text derives from it) |
| ar_libre | `AR_LIBRE_VERSION` in `br-external/package/ar-libre/ar-libre.mk` | `runtime.hash` ar_libre column (both boards) |

Readers derive or hard-fail, never silently disagree:

- `./build.sh pin-check` (host-only, no build, no submodule fetch)
  verifies each pin is stated once, the air pin is a commit sha, and
  both `runtime.hash` lines match the pins. It also runs the delivery
  environment guard below, so a stray override in the shell fails it.
- `build.sh p1-gnd all` / `p1-air-source all` run `pin-check`'s tree
  validation plus the environment guard before fetching or building
  anything. `need_native_runtime` re-validates before using a runtime.
- `kestrel-native.mk` refuses a runtime file whose sha256 is not the
  pinned one, and a `runtime.hash` line naming other pins than the
  tree's.
- `kestrel-air.mk` hard-fails if `KESTREL_AIR_VERSION` (environment or
  command line) names anything but `KESTREL_AIR_PIN` — the image
  version text (`KA_VERSION`, `kestrel-air.version`) is pin-derived,
  so building another revision under it would mislabel the image. A
  command-line `KESTREL_AIR_PIN` / `KESTREL_PIN` likewise hard-fails:
  move pins in the tree. `KESTREL_AIR_OVERRIDE_SRCDIR` remains the one
  local path, guarded to HEAD == pin, clean tree.
- `kestrel.mk` (quarantined boards' ground package): an unpinned
  `KESTREL_VERSION` / `KESTREL_BRANCH` / `KESTREL_OVERRIDE_SRCDIR`
  build suffixes the menu version label with the actual revision
  (`<VERSION>+gnd.<short>`, `+dirty` for a dirty override tree), so it
  never wears the release `VERSION` alone.
- Delivery environment guard (`build.sh`): for `p1-gnd`,
  `KESTREL_VERSION` / `KESTREL_BRANCH` / `KESTREL_OVERRIDE_SRCDIR`
  are rejected — the delivered image carries the kestrel-native
  runtime, not the kestrel package, so they would silently change
  nothing. `KESTREL_NATIVE_IMAGE` / `KESTREL_NATIVE_SHA256` (an
  unpinned runtime whose kestrel-gnd revision the image does not
  record) require the explicit opt-in
  `FPVOS_ALLOW_UNPINNED_RUNTIME=1`, with a loud warning. Pin variables
  set in the environment to a different value are rejected for both
  delivered profiles: the makefiles ignore them, so they only look
  like a pin move.

Moving a pin: edit the single source, rebuild both runtimes
(`scripts/native-runtime.sh ascent` and `p1goggle`) and put their
sums in `runtime.hash` (gnd/ar_libre move), or update the kestrel-air
`.hash` beside `kestrel-air.mk` (air move). Never edit `runtime.hash`
pin columns alone to match a moved pin — that labels a runtime built
from the old revision with the new pin. `pin-check` catches the
mismatch; it cannot catch a forged record, which is why the sums and
the pin columns move together or not at all.

## Quarantined: kept, not delivered, not deleted

7 of the 9 defconfigs are undelivered. Their boards, assets and
packages stay in the tree — upstream surface and possible future
profiles — but no delivery claim attaches, and changes there must not
break the two delivered profiles (pin moves and shared-package edits
are gated by `pin-check` plus the delivered builds).

| Defconfig | Board | Note |
|---|---|---|
| `ascentvrxpro_defconfig` | Ascent VRX Pro | **The default `./build.sh` build** — an undelivered board is what a bare invocation builds. Treat bare-build success as no evidence about delivery. |
| `ascentlite_defconfig` | Ascent Lite / Lite+ air | hisilicon kestrel-air backend |
| `ascentvrx_defconfig` | Ascent VRX | `ascent` runtime |
| `p1goggle_defconfig` | P1 goggles RAM bring-up | superseded for delivery by `p1gnd`; its dts/radio assets are load-bearing (below) |
| `p1air_defconfig` | P1 air stock-runtime bundle | development bundle; delivery is `p1air_source` |
| `skyzonesteadydigital_defconfig` | Skyzone SteadyDigital RAM | `ascent` runtime |
| `skyzonesteadydigital_flash_defconfig` | Skyzone SteadyDigital flash | `ascent` runtime |

Quarantined assets include the corresponding `br-external/board/*`
trees (ascent-lite, ascent-vrx, ascent-vrx-pro, p1-goggle,
p1-nano-vrx, skyzone-steadydigital), the `ascent` runtime, vendor
blob extraction for the VRX Pro, and packages only those boards
select. Quarantine means: do not delete, do not deliver, do not let
their needs silently steer delivered-profile changes.

### Delivered profiles depend on quarantined assets — do not amputate

- `p1gnd_defconfig` compiles device trees from `board/p1-goggle/dts`
  and `board/p1-nano-vrx/dts` beside its own, and takes its Open8030
  radio config from `board/p1-goggle/radio.json` (Nano's from
  `board/p1-nano-vrx/radio.json`).
- `scripts/native-runtime.sh` bakes the idle-screen font/background
  from `board/ascent-vrx-pro/rootfs-overlay` into both runtimes,
  including the delivered `p1goggle` one.
- The `ascent` line in `runtime.hash` is validated alongside
  `p1goggle` on every delivered build (above).

Deleting any of these as "undelivered" breaks delivery. They move or
die only with the fork-private declaration and a delivered build
proving the replacement.

## Known quarantined-in-place items

- **540p geometry** (capture patches 0012/0015–0020 and neighbours,
  `scaler540` in `ar9311-camera-load`, sensor row-bin mode): dropped
  as a mode, **delete-after-bench** as a patch-series rebase project
  (round15 L6) — the series interdepends and 0017 carries the binning
  gate. `tools/check_pruned.sh` allowlists each 540 site with that
  reason; the kernel/capture patches are not deleted piecemeal.
- **ar9311-media-test in the air image**: `p1air_source_defconfig` no
  longer selects it, but `ar9311-camera-control`'s `Config.in` still
  `select`s it and `ar9311-camera-record` runs its
  `ar9311-camera-test`. Removing the tools from the delivered image
  needs that select dropped and the record script dealt with; until
  then the defconfig absence is intent, not an image change.
