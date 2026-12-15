#!/bin/bash
# fpvOS end-to-end build: Buildroot rootfs (with kestrel) -> SD image.
#
#   ./build.sh              # full build (the VRX Pro goggle; any of these VRX Pro
#                           # commands may also be spelled ./build.sh ascent-vrx-pro ...)
#   ./build.sh config       # configure the VRX Pro build in ./output/ascent-vrx-pro
#   ./build.sh kestrel      # rebuild only kestrel into the buildroot sysroot
#   ./build.sh image        # just assemble the SD image (rootfs already built)
#   ./build.sh air [config|kernel]   # the Ascent Lite and Lite+ air units, into ./output/ascent-lite
#   ./build.sh ascent-vrx [config|kernel|all] # Ascent VRX, into ./output/ascent-vrx
#   ./build.sh p1-goggle [config|kernel|all] # P1 goggles RAM bring-up
#   ./build.sh p1-gnd [config|kernel|all|recovery]  # BETAFPV P1 goggles, goggles Pro + VRX, one image (.fwu each, experimental); recovery = slim HID-upload kernel
#   ./build.sh skyzone-steadydigital [config|kernel|all] # Skyzone SteadyDigital (RAM)
#   ./build.sh skyzone-steadydigital-flash [config|kernel|all|recovery] # Skyzone SteadyDigital flashable NAND image (.fwu); recovery = slim HID-upload kernel
#   ./build.sh p1-air [config|all] # P1 stock-runtime development bundle
#
#   ./build.sh p1-air-source [config|all|recovery] # experimental source kernel, RAM rootfs; recovery = slim HID-upload kernel
#   ./build.sh pin-check    # host-only: verify the kestrel-gnd / kestrel-air /
#                           # ar_libre pins are single-sourced and consistent
#                           # (no build, no submodule fetch)
#
# Delivered profiles are p1-gnd (ground) and p1-air-source (air); every
# other board here is quarantined, not deleted - see QUARANTINE.md. The
# default (no argument) build is the quarantined VRX Pro, not a delivery.
#
# Prerequisites:
#   - the Buildroot submodule is checked out (git clone --recurse-submodules,
#     or: git submodule update --init)
#   - vendor blobs extracted: scripts/extract-ascent-vrx-pro-firmware.py
set -e

ROOT=$(cd "$(dirname "$0")" && pwd)
BR="$ROOT/buildroot"
EXT="$ROOT/br-external"

# --- Pin single-source + env-mislabel guard (round15 L12) -------------------
# Each version is stated once, in its package .mk: KESTREL_PIN
# (package/kestrel/kestrel.mk), KESTREL_AIR_PIN
# (package/kestrel-air/kestrel-air.mk), AR_LIBRE_VERSION
# (package/ar-libre/ar-libre.mk). runtime.hash restates the gnd/ar_libre
# pins per runtime board as a record of what each runtime was built
# from. Everything that reads a pin either derives it from that one
# statement (the scrapes below, scripts/native-runtime.sh,
# scripts/release.sh) or hard-fails on mismatch (check_pins here,
# kestrel-native.mk, kestrel-air.mk). An environment override that would
# change what a delivered image contains - or silently change nothing
# while looking like it did - fails loud before any build starts.
# This block runs before the Buildroot submodule fetch so the guard and
# `pin-check` are host-only and cheap.
pin_die() { echo "build.sh: pin guard: $*" >&2; exit 1; }

# mk_pin FILE VAR: the value of the file's single `VAR = value` (or
# `VAR ?= value`) statement. Zero or multiple statements, or a value
# that is not one token, is a hard failure - a scrape must never guess.
mk_pin() {
    local file=$1 var=$2 out
    out=$(awk -v v="$var" '
        $1 == v && ($2 == "=" || $2 == "?=") { n++; val = $3; extra = NF }
        END { printf "%d %d %s", n + 0, extra + 0, val }' "$file") ||
        pin_die "cannot read $file"
    set -- $out
    [ "$1" = 1 ] || pin_die "$var stated $1 times in $file, want exactly once (single source)"
    [ "$2" = 3 ] || pin_die "$var in $file is not a single-token value"
    [ -n "${3:-}" ] || pin_die "$var in $file is empty"
    echo "$3"
}

# check_pins: tree-internal consistency. Prints the pins on success.
check_pins() {
    local gnd air ar board line sha col_gnd col_ar n
    gnd=$(mk_pin "$EXT/package/kestrel/kestrel.mk" KESTREL_PIN)
    air=$(mk_pin "$EXT/package/kestrel-air/kestrel-air.mk" KESTREL_AIR_PIN)
    ar=$(mk_pin "$EXT/package/ar-libre/ar-libre.mk" AR_LIBRE_VERSION)
    case "$air" in *[!0-9a-f]*|'')
        pin_die "KESTREL_AIR_PIN '$air' is not a commit sha" ;; esac
    [ ${#air} = 40 ] || pin_die "KESTREL_AIR_PIN '$air' is not a 40-char commit sha"
    for board in ascent p1goggle; do
        n=$(awk -v b="$board" '$1 == b { n++ } END { print n + 0 }' \
            "$EXT/package/kestrel-native/runtime.hash")
        [ "$n" = 1 ] || pin_die "runtime.hash has $n '$board' lines, want exactly one"
        line=$(awk -v b="$board" '$1 == b' "$EXT/package/kestrel-native/runtime.hash")
        set -- $line
        [ $# = 4 ] || pin_die "runtime.hash '$board' line has $# fields, want 4 (board sha256 kestrel-gnd ar_libre)"
        sha=$2 col_gnd=$3 col_ar=$4
        case "$sha" in *[!0-9a-f]*|'')
            pin_die "runtime.hash '$board' sha256 '$sha' is not hex" ;; esac
        [ ${#sha} = 64 ] || pin_die "runtime.hash '$board' sha256 is not 64 chars"
        [ "$col_gnd" = "$gnd" ] || pin_die \
            "runtime.hash '$board' was built from kestrel-gnd $col_gnd, KESTREL_PIN is $gnd: rebuild the runtimes (scripts/native-runtime.sh) and update runtime.hash - do not edit the pin column alone"
        [ "$col_ar" = "$ar" ] || pin_die \
            "runtime.hash '$board' was built from ar_libre $col_ar, AR_LIBRE_VERSION is $ar: rebuild the runtimes and update runtime.hash"
    done
    echo "kestrel-gnd  $gnd (KESTREL_PIN, br-external/package/kestrel/kestrel.mk)"
    echo "kestrel-air  $air (KESTREL_AIR_PIN, br-external/package/kestrel-air/kestrel-air.mk)"
    echo "ar_libre     $ar (AR_LIBRE_VERSION, br-external/package/ar-libre/ar-libre.mk)"
    echo "runtime.hash ascent+p1goggle records match the pins"
}

# delivery_env_guard PROFILE: reject environment overrides that would
# mislabel a delivered image (p1-gnd ground, p1-air-source air).
delivery_env_guard() {
    local gnd air ar v
    gnd=$(mk_pin "$EXT/package/kestrel/kestrel.mk" KESTREL_PIN)
    air=$(mk_pin "$EXT/package/kestrel-air/kestrel-air.mk" KESTREL_AIR_PIN)
    ar=$(mk_pin "$EXT/package/ar-libre/ar-libre.mk" AR_LIBRE_VERSION)
    # Pin variables in the environment are silently ignored by the
    # makefiles' `=` assignments; naming a different value there means
    # the builder believes they moved a pin they did not move.
    [ -z "${KESTREL_PIN:-}" ] || [ "$KESTREL_PIN" = "$gnd" ] || pin_die \
        "KESTREL_PIN=$KESTREL_PIN in the environment is ignored by kestrel.mk (pin is $gnd); edit KESTREL_PIN in the tree and rebuild the runtimes"
    [ -z "${KESTREL_AIR_PIN:-}" ] || [ "$KESTREL_AIR_PIN" = "$air" ] || pin_die \
        "KESTREL_AIR_PIN=$KESTREL_AIR_PIN in the environment is ignored by kestrel-air.mk (pin is $air); edit KESTREL_AIR_PIN in the tree"
    case "$1" in
      p1-gnd)
        # The delivered ground image carries the kestrel-native runtime,
        # not the kestrel package: these overrides change nothing in it
        # while looking like they select a kestrel-gnd revision.
        for v in KESTREL_VERSION KESTREL_BRANCH KESTREL_OVERRIDE_SRCDIR; do
            eval "[ -z \"\${$v:-}\" ]" || pin_die \
                "$v is set, but p1-gnd carries the pinned kestrel-native runtime (kestrel-gnd $gnd), not the kestrel package: $v would silently change nothing. Move KESTREL_PIN and rebuild the runtimes, or unset $v"
        done
        [ -z "${AR_LIBRE_VERSION:-}" ] || [ "$AR_LIBRE_VERSION" = "$ar" ] || pin_die \
            "AR_LIBRE_VERSION=$AR_LIBRE_VERSION != pinned $ar: the p1goggle runtime was built from the pin and kestrel-native would refuse it; move the pin and rebuild the runtimes"
        if [ -n "${KESTREL_NATIVE_IMAGE:-}" ] || [ -n "${KESTREL_NATIVE_SHA256+x}" ]; then
            [ "${FPVOS_ALLOW_UNPINNED_RUNTIME:-}" = 1 ] || pin_die \
                "KESTREL_NATIVE_IMAGE/KESTREL_NATIVE_SHA256 would put an unpinned kestrel-gnd runtime in the delivered p1-gnd image (its revision is not recorded in the image version): set FPVOS_ALLOW_UNPINNED_RUNTIME=1 to do this deliberately, or unset them for the pinned runtime"
            echo "build.sh: WARNING: unpinned kestrel-native runtime in p1-gnd image (FPVOS_ALLOW_UNPINNED_RUNTIME=1); image does not record its kestrel-gnd revision" >&2
        fi
        ;;
      p1-air-source)
        # kestrel-air.mk hard-fails on this too; fail here first, before
        # the submodule fetch and any build work.
        [ -z "${KESTREL_AIR_VERSION:-}" ] || [ "$KESTREL_AIR_VERSION" = "$air" ] || pin_die \
            "KESTREL_AIR_VERSION=$KESTREL_AIR_VERSION != KESTREL_AIR_PIN $air: the image version text is pin-derived, so this would mislabel the image; move KESTREL_AIR_PIN in the tree instead"
        ;;
    esac
}

if [ "${1:-}" = pin-check ]; then
    check_pins
    delivery_env_guard p1-gnd
    delivery_env_guard p1-air-source
    echo "pin-check: OK"
    exit 0
fi
case "${1:-}:${2:-all}" in
  p1-gnd:all)        check_pins > /dev/null; delivery_env_guard p1-gnd ;;
  p1-air-source:all) check_pins > /dev/null; delivery_env_guard p1-air-source ;;
esac

# The Buildroot submodule is pinned to the version in br-external/BUILDROOT_VERSION.
if [ ! -f "$BR/Makefile" ]; then
    echo "Buildroot submodule not checked out - fetching it now..." >&2
    git -C "$ROOT" submodule update --init --depth 1 buildroot
fi

need_vendor() {
    [ -f "$ROOT/vendor/rootfs/ar8030soc/daemon" ] &&
    [ -f "$ROOT/vendor/stock/uboot.img" ] && [ -f "$ROOT/vendor/stock/boot.img" ] || {
        echo "vendor blobs missing - run:" >&2
        echo "  scripts/extract-ascent-vrx-pro-firmware.py        (downloads the stock firmware)" >&2
        exit 1; }
}

# The SteadyDigital defconfigs name no radio config of their own, so Open8030's
# gnd-config.py makes it from the stock VRX Pro one - only that file, not the
# VRX Pro boot images need_vendor wants. Say so now, not deep into the build.
# OPEN8030_PRIVATE_DIR/OPEN8030_CONFIG_DIR (a config of your own) skip it.
need_stock_gnd_config() {
    [ -z "${OPEN8030_PRIVATE_DIR:-}${OPEN8030_CONFIG_DIR:-}" ] || return 0
    local config=${OPEN8030_STOCK_GND_CONFIG:-$ROOT/vendor/rootfs/lib/firmware/bb_config_gnd_pro.json}
    [ -f "$config" ] || {
        echo "missing $config" >&2
        echo "(the stock VRX Pro radio config this board's Open8030 config is made from) - run:" >&2
        echo "  scripts/extract-ascent-vrx-pro-firmware.py        (downloads the stock firmware)" >&2
        exit 1; }
}

# The AR9311 receivers' kestrel-gnd runtime (kestrel-native): the pinned one
# (br-external/package/kestrel-native/runtime.hash) in output/kestrel-runtime/,
# built with scripts/native-runtime.sh when it is not there yet - which needs
# Docker. A KESTREL_NATIVE_IMAGE of your own is used as it is (for the
# delivered p1-gnd profile, delivery_env_guard above requires
# FPVOS_ALLOW_UNPINNED_RUNTIME=1 first; quarantined boards keep the
# documented own-runtime path).
need_native_runtime() {
    check_pins > /dev/null
    [ -z "${KESTREL_NATIVE_IMAGE:-}" ] || return 0
    local board=$1 image=$ROOT/output/kestrel-runtime/runtime-$1.squashfs pin
    pin=$(awk -v b="$board" '$1 == b { print $2 }' "$EXT/package/kestrel-native/runtime.hash")
    [ -f "$image" ] && [ "$(sha256sum "$image" | cut -d' ' -f1)" = "$pin" ] && return 0
    command -v docker > /dev/null || {
        echo "$image is not the pinned $board runtime ($pin), and building it needs Docker:" >&2
        echo "  scripts/native-runtime.sh $board        (on a host with Docker, in this tree)" >&2
        exit 1; }
    "$ROOT/scripts/native-runtime.sh" "$board"
}

# Each board has an independent Buildroot configuration, toolchain and images.
ASCENT_VRX_PRO_OUT="$ROOT/output/ascent-vrx-pro"
AIR_OUT="$ROOT/output/ascent-lite"
ASCENT_VRX_OUT="$ROOT/output/ascent-vrx"
P1_GOGGLE_OUT="$ROOT/output/p1-goggle"
P1_GND_OUT="$ROOT/output/p1-gnd"
STEADYDIGITAL_OUT="$ROOT/output/skyzone-steadydigital"
STEADYDIGITAL_FLASH_OUT="$ROOT/output/skyzone-steadydigital-flash"
P1_AIR_OUT="$ROOT/output/p1-air"
P1_AIR_SOURCE_OUT="$ROOT/output/p1-air-source"

# The VRX Pro is the default board; ascent-vrx-pro names it like the others.
[ "${1:-}" = ascent-vrx-pro ] && shift

case "${1:-all}" in
  p1-goggle)
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_GOGGLE_OUT" p1goggle_defconfig ;;
      kernel) make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_GOGGLE_OUT" p1goggle_defconfig
              make -C "$P1_GOGGLE_OUT" linux-reconfigure ;;
      all)    need_native_runtime p1goggle
              make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_GOGGLE_OUT" p1goggle_defconfig
              make -C "$P1_GOGGLE_OUT" ;;
      *) echo "usage: $0 p1-goggle [config|kernel|all]" >&2; exit 1 ;;
    esac ;;
  p1-gnd)
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_GND_OUT" p1gnd_defconfig ;;
      kernel) make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_GND_OUT" p1gnd_defconfig
              make -C "$P1_GND_OUT" linux-reconfigure ;;
      all)    need_native_runtime p1goggle
              make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_GND_OUT" p1gnd_defconfig
              make -C "$P1_GND_OUT" ;;
      # The slim upload recovery kernel the HID loader boots
      # (images/kernel-recovery.img), from a copy of the build's kernel.
      recovery) "$EXT/board/p1-gnd/recovery-kernel.sh" "$P1_GND_OUT" ;;
      *) echo "usage: $0 p1-gnd [config|kernel|all|recovery]" >&2; exit 1 ;;
    esac ;;
  p1-air-source)
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_AIR_SOURCE_OUT" p1air_source_defconfig ;;
      all)    make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_AIR_SOURCE_OUT" p1air_source_defconfig
              # Run99 air image truth: override stamps key on
              # "custom", so a stale build dir ships the previous
              # commit under a new pin (run97: b9b82d6 under
              # 703731e). If the synced pin is not the current
              # pin, dirclean before building, and verify the
              # installed version file after.
              air_pin=$(mk_pin "$EXT/package/kestrel-air/kestrel-air.mk" KESTREL_AIR_PIN)
              air_synced=$(cat "$P1_AIR_SOURCE_OUT/build/kestrel-air-custom/.kestrel-air-synced-pin" 2>/dev/null || echo none)
              if [ "$air_synced" != "$air_pin" ]; then
                  echo "kestrel-air synced pin $air_synced != pin $air_pin: dirclean" >&2
                  make -C "$P1_AIR_SOURCE_OUT" kestrel-air-dirclean
              fi
              make -C "$P1_AIR_SOURCE_OUT"
              air_version=$(cat "$P1_AIR_SOURCE_OUT/target/usrdata/fpv/air/kestrel-air.version" 2>/dev/null || echo missing)
              air_pin8=$(echo "$air_pin" | cut -c1-8)
              [ "$air_version" = "$air_pin8" ] || {
                  echo "kestrel-air version file $air_version != pin $air_pin8: image does not contain the pinned commit" >&2
                  exit 1; }
              echo "kestrel-air image contains pinned commit $air_pin" ;;
      # The slim upload recovery kernel the HID loader boots
      # (images/kernel-recovery.img), from a copy of the source build's kernel.
      recovery) "$EXT/board/p1-air/recovery-kernel.sh" "$P1_AIR_SOURCE_OUT" ;;
      *) echo "usage: $0 p1-air-source [config|all|recovery]" >&2; exit 1 ;;
    esac ;;
  p1-air)
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_AIR_OUT" p1air_defconfig ;;
      all)    make -C "$BR" BR2_EXTERNAL="$EXT" O="$P1_AIR_OUT" p1air_defconfig
              make -C "$P1_AIR_OUT" ;;
      *) echo "usage: $0 p1-air [config|all]" >&2; exit 1 ;;
    esac ;;
  skyzone-steadydigital)
    # Kernel, board DTB and initramfs for RAM boot through the existing U-Boot.
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$STEADYDIGITAL_OUT" skyzonesteadydigital_defconfig ;;
      kernel) make -C "$BR" BR2_EXTERNAL="$EXT" O="$STEADYDIGITAL_OUT" skyzonesteadydigital_defconfig
              make -C "$STEADYDIGITAL_OUT" linux-reconfigure ;;
      all)    need_native_runtime ascent
              need_stock_gnd_config
              make -C "$BR" BR2_EXTERNAL="$EXT" O="$STEADYDIGITAL_OUT" skyzonesteadydigital_defconfig
              make -C "$STEADYDIGITAL_OUT" ;;
      *) echo "usage: $0 skyzone-steadydigital [config|kernel|all]" >&2; exit 1 ;;
    esac ;;
  skyzone-steadydigital-flash)
    # Flashable NAND image: the installed kernel.img (for either bank) + packaged .fwu.
    # `recovery` then builds the slim upload recovery kernel the flasher boots
    # through the HID loader (images/kernel-recovery.img) from a copy of it.
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$STEADYDIGITAL_FLASH_OUT" skyzonesteadydigital_flash_defconfig ;;
      # A reconfigured kernel needs its out-of-tree modules rebuilt too, or they
      # are rejected at load (struct module layout differs): no GPIO, no display.
      kernel) make -C "$BR" BR2_EXTERNAL="$EXT" O="$STEADYDIGITAL_FLASH_OUT" skyzonesteadydigital_flash_defconfig
              make -C "$STEADYDIGITAL_FLASH_OUT" linux-reconfigure
              for p in $(make -s -C "$STEADYDIGITAL_FLASH_OUT" linux-show-rdepends); do
                  make -C "$STEADYDIGITAL_FLASH_OUT" "$p-rebuild"; done ;;
      all)    need_native_runtime ascent
              need_stock_gnd_config
              make -C "$BR" BR2_EXTERNAL="$EXT" O="$STEADYDIGITAL_FLASH_OUT" skyzonesteadydigital_flash_defconfig
              make -C "$STEADYDIGITAL_FLASH_OUT" ;;
      recovery) "$EXT/board/skyzone-steadydigital/recovery-kernel.sh" "$STEADYDIGITAL_FLASH_OUT" ;;
      *) echo "usage: $0 skyzone-steadydigital-flash [config|kernel|all|recovery]" >&2; exit 1 ;;
    esac ;;
  ascent-vrx)
    # Kernel, board DTB and initramfs for RAM boot through the existing U-Boot.
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_OUT" ascentvrx_defconfig ;;
      kernel) make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_OUT" ascentvrx_defconfig
              make -C "$ASCENT_VRX_OUT" linux-reconfigure ;;
      all)    need_native_runtime ascent
              make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_OUT" ascentvrx_defconfig
              make -C "$ASCENT_VRX_OUT" ;;
      *) echo "usage: $0 ascent-vrx [config|kernel|all]" >&2; exit 1 ;;
    esac ;;
  air)
    case "${2:-all}" in
      config) make -C "$BR" BR2_EXTERNAL="$EXT" O="$AIR_OUT" ascentlite_defconfig ;;
      # reconfigure, so a change to the config fragment is picked up
      kernel) make -C "$BR" BR2_EXTERNAL="$EXT" O="$AIR_OUT" ascentlite_defconfig
              make -C "$AIR_OUT" linux-reconfigure ;;
      all)    make -C "$BR" BR2_EXTERNAL="$EXT" O="$AIR_OUT" ascentlite_defconfig
              make -C "$AIR_OUT" ;;
      *) echo "usage: $0 air [config|kernel|all]" >&2; exit 1 ;;
    esac ;;
  config)
    make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_PRO_OUT" ascentvrxpro_defconfig ;;
  kestrel)
    make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_PRO_OUT" kestrel-rebuild ;;
  # The boot chain is rebuilt right before every card: Buildroot rebuilds a
  # changed kernel without it, and the card would boot the old kernel with the
  # new modules (mk-sd-image.sh refuses such a pair).
  image)
    need_vendor
    make -C "$ASCENT_VRX_PRO_OUT" fpvos-bootchain-rebuild
    "$ROOT/boot/mk-sd-image.sh" ;;
  all)
    need_vendor
    make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_PRO_OUT" ascentvrxpro_defconfig
    make -C "$BR" BR2_EXTERNAL="$EXT" O="$ASCENT_VRX_PRO_OUT"
    make -C "$ASCENT_VRX_PRO_OUT" fpvos-bootchain-rebuild
    "$ROOT/boot/mk-sd-image.sh" ;;
  *) echo "usage: $0 {[ascent-vrx-pro] {all|config|kestrel|image}|air [config|kernel|all]|ascent-vrx [config|kernel|all]|p1-goggle [config|kernel|all]|p1-gnd [config|kernel|all|recovery]|p1-air [config|all]|p1-air-source [config|all|recovery]|pin-check}" >&2; exit 1 ;;
esac
