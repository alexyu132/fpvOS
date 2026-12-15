#!/bin/bash
# Pruned-term gate for the fpvOS tree (round15 L7): dropped modes and
# knobs must not reappear in br-external/ or build.sh, comments
# included. This is the fpvOS equivalent of kestrel-gnd's
# tools/check_pruned.cmake; the app trees gate their own sources.
#
#   tools/check_pruned.sh            # scan this tree
#   tools/check_pruned.sh --selftest # planted-symbol proof, host-only
#   tools/check_pruned.sh ROOT       # scan another tree (selftest uses it)
#
# A hit fails unless the exact term+file pair is allowlisted below with
# a reason. Allowlisting is per file, never per directory: a new file
# carrying a dropped term fails until someone writes down why it may.
# 540p is delete-after-bench (round15 L6: capture patch-series rebase
# project, series interdepends, 0017 carries the binning gate), so its
# sites are allowlisted explicitly rather than deleted piecemeal here.
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
[ "${1:-}" = --selftest ] || ROOT=${1:-$ROOT}

# term|regex  (case-insensitive, extended)
TERMS=(
  '540-geometry|\b540\b|1920x540|960x540|960x544|scaler540|debug540|rowbin540|540p60'
  'camlock|camlock|camera[ _.-]?lock'
  'span-target|span[ _-]?target'
  'vdwt|vdwt'
  'slice-mode|slice[ _-]?mode'
  'tx-diversity|tx[ _-]?diversity'
  'fast-encode|fast[ _-]?encode'
  'strip-profile|strip[ _-]?profile'
  'chroma-qp|chroma[ _-]?qp'
  'loop-filter|loop[ _-]?filter'
  'front2|front2'
  'strips5|\b5 strips\b|strips[ _-]?5\b'
)

# term|path|reason
ALLOWLIST=(
  # 540p: delete-after-bench patch-series rebase (round15 L6). Do not
  # delete these piecemeal; the series interdepends.
  '540-geometry|br-external/package/ar9311-capture/0011-frame-from-the-sensor.patch|540 series base patch; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0012-binned-960x540-frame.patch|binned 540 frame; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0013-p1-air-nt99235.patch|540 series neighbour; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0014-geometry-stats-logging.patch|540 series neighbour; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0015-padded-1920x540-frame.patch|padded 540 frame; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0016-native-1920x540-frame.patch|native 540 frame; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0017-cvisp-scaler-540-binning-gate.patch|scaler540 + binning gate other modes rely on; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0018-binned-960x544-bench-frame.patch|544 bench variant of the 540 series; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0019-debug540-register-pokes.patch|debug540 pokes; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/ar9311-capture/0020-rowbin-scaler-width-only.patch|rowbin 540 width scaler; delete-after-bench rebase (L6)'
  '540-geometry|br-external/package/kestrel-air/ar9311-camera-load|540p60/rowbin mode selection + scaler540 param; goes with the L6 rebase'
  '540-geometry|br-external/package/ar9311-camera/src/sc231ai-mode.h|rowbin 540 sensor mode table + rejection history; goes with the L6 rebase'
  '540-geometry|br-external/package/ar9311-camera/src/sc231ai.c|540-row sensor mode entry; goes with the L6 rebase'
  '540-geometry|br-external/board/p1-air/README.md|doc mention of 960x540 binning history; update with the L6 rebase'
  # Camera lock here is an flock/genlock, not the pruned Camera Lock mode.
  'camlock|br-external/package/ar9311-camera-control/ar9311-camera-record|/run/ar9311-camera.lock flock file, not the pruned mode'
  'camlock|br-external/package/kestrel-air/ar9311-run|/run/ar9311-camera.lock flock file, not the pruned mode'
  'camlock|br-external/package/kestrel-air/tests/test_supervise.py|camera.lock flock test fixture, not the pruned mode'
  'camlock|br-external/board/p1-air/README.md|recorder flock described in prose, not the pruned mode'
  'camlock|br-external/package/ar9311-camera/src/sc231ai.c|sensor genlock/frame-length comments, not the pruned mode'
  # Upstream V4L2 control names, not the dropped slice mode.
  'slice-mode|br-external/board/common/ar9311/linux-patches/0013-media-wave5-artosyn-encoder.patch|V4L2_CID_MPEG_VIDEO_MULTI_SLICE_MODE upstream ctrl name'
  # Ring-buffer sizing arithmetic in a patch comment, not a strips=5 mode.
  'strips5|br-external/board/common/ar9311/linux-patches/0046-media-wave5-ring-buffer-x2.patch|MiB-at-5-strips sizing comment, not a supported mode'
)

allowed() { # term path
    local entry
    for entry in "${ALLOWLIST[@]}"; do
        [ "${entry%%|*}" = "$1" ] || continue
        entry=${entry#*|}
        [ "${entry%%|*}" = "$2" ] && return 0
    done
    return 1
}

scan() {
    local fail=0 term regex hits hit path
    for entry in "${TERMS[@]}"; do
        term=${entry%%|*}; regex=${entry#*|}
        hits=$(grep -rnI -iE "$regex" "$ROOT/br-external" "$ROOT/build.sh" 2>/dev/null)
        [ -n "$hits" ] || continue
        while IFS= read -r hit; do
            path=${hit%%:*}; path=${path#"$ROOT"/}
            if allowed "$term" "$path"; then continue; fi
            echo "check_pruned: forbidden term '$term' at $hit" >&2
            fail=1
        done <<< "$hits"
    done
    if [ "$fail" = 0 ]; then
        echo "check_pruned: OK (br-external + build.sh, ${#ALLOWLIST[@]} allowlisted term+file pairs)"
    fi
    return $fail
}

if [ "${1:-}" = --selftest ]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    mkdir -p "$tmp/br-external/package/kestrel-air"
    : > "$tmp/build.sh"
    # Allowlisted site alone must pass.
    echo 'scaler540=1' > "$tmp/br-external/package/kestrel-air/ar9311-camera-load"
    "$0" "$tmp" > /dev/null || { echo "check_pruned selftest: allowlisted 540 site failed the gate" >&2; exit 1; }
    # Planted dropped terms in a new file must fail, both of them named.
    printf 'vdwt revival\nmode 540p60\n' > "$tmp/br-external/planted.txt"
    out=$("$0" "$tmp" 2>&1) && { echo "check_pruned selftest: planted symbols passed the gate" >&2; exit 1; }
    echo "$out" | grep -q "forbidden term 'vdwt'.*planted.txt" ||
        { echo "check_pruned selftest: planted vdwt not named:" >&2; echo "$out" >&2; exit 1; }
    echo "$out" | grep -q "forbidden term '540-geometry'.*planted.txt" ||
        { echo "check_pruned selftest: planted 540 not named:" >&2; echo "$out" >&2; exit 1; }
    echo "check_pruned selftest: OK (allowlisted site passes; planted vdwt + 540 fail loud)"
    exit 0
fi

scan
