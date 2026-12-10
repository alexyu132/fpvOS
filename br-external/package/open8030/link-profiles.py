#!/usr/bin/env python3
"""Add the link profiles to the ground radio config the build made.

The profiles differ only in Open8030's own rules (Open8030
docs/configuration.md, dev.mcs.slot.open8030): the errored-frame rule, the
40 MHz MCS cap and LOW LATENCY's resend cap. All three go into the one
config, as open8030.profiles, in kestrel-gnd's RADIO > Link Profile order
(0 LOW LATENCY, 1 BALANCED, 2 QUALITY); the radio starts on BALANCED and
kestrel-gnd switches it live with request 0x0c5a0038, no restart. The air
unit's config carries the same three profiles with only the resend cap
differing (p1-air-radio-config/configure.py), so the cap bounds the video
downlink too: kestrel-gnd sends the selection to kestrel-air, which
switches its radio the same way.

  link-profiles.py <open8030.json> <out.json>
"""
import json
import sys

PROFILES = {
    # Errored frames kept rare, so resends and their latency too: the rule
    # as it was built in until 2026-11-16 (a row losing more than 2 of 256
    # frames is left, barred 10 s, doubling to 80 s). Indoors it can hold
    # the MCS at its lowest.
    # Loosened 2026-12-01 with the resend cap (retx, below): a dropped
    # block stays errored, so the old 2-of-256 rule would park the MCS on
    # the same errors the cap just paid for. 8 of 256, barred 2 s, doubling
    # to 15 s -- the rule still catches a genuinely broken row, it just
    # stops punishing the cap's one-frame drops.
    "lowlatency": {
        "error_rule": {"enable": True, "frames": 256, "errors": 8, "hold_ms": 2000, "hold_max_ms": 15000},
        "wide": {"max_mcs": 8},
        # Resend cap: drop a block stalled 2 TDD frames, keep retransmission
        # off for 4 frames after, instead of stalling a whole video frame
        # (stock: threshold 4, off 2). Only with strips on and DVR off.
        "retx": {"cap_frames": 2, "off_frames": 4},
    },
    # No errored-frame rule, MCS 8 at 40 MHz. Indoors (2026-11-16) a limit on
    # errored frames only parked the link where the room's errors reached it
    # (2.5%: 8.3 Mbit/s, 5%: 9.1), while resends repaired every errored
    # frame; most of QUALITY's errors and late pictures come from MCS 10.
    "balanced": {
        "error_rule": {"enable": False},
        "wide": {"max_mcs": 8},
    },
    # No errored-frame rule (as beta4): the MCS follows the SNR rows and
    # resends repair what is lost. MCS 10 at 40 MHz.
    "quality": {
        "error_rule": {"enable": False},
        "wide": {"max_mcs": 10},
    },
}
ORDER = ("lowlatency", "balanced", "quality")   # kestrel-gnd's ar8030_link_profile 0, 1, 2
DEFAULT = 1


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    with open(sys.argv[1]) as f:
        base = json.load(f)
    slot = base["baseband"]["basic"]["dev"]["mcs"]["slot"]
    slot["open8030"] = {"profile": DEFAULT,
                        "profiles": [dict(name=name, **PROFILES[name]) for name in ORDER]}
    with open(sys.argv[2], "w") as f:
        json.dump(base, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
