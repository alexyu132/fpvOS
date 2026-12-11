/* SPDX-License-Identifier: GPL-2.0-only */
/* P1_SKY 1.0.44 SC231AI 1080p60 RAW10 mode, 24 MHz input.
 * Every mode starts from this table; see the deltas below.
 * Register data recovered in order from libsns_sc231ai.so, SHA256
 * a51a9a67ff5343c1c8bc5868094d5850b5c7d4ddac58749833e4dc83d4a5dc63.
 * The final 0x0100=1 belongs to stream-on, after control setup.
 */
#ifndef SC231AI_MODE_H
#define SC231AI_MODE_H

struct sc231ai_reg {
	unsigned short address;
	unsigned char value;
};

static const struct sc231ai_reg sc231ai_1080p60[] = {
	{ 0x0103, 0x01 },
	{ 0x36e9, 0x80 },
	{ 0x37f9, 0x80 },
	{ 0x301f, 0x43 },
	{ 0x3058, 0x21 },
	{ 0x3059, 0x53 },
	{ 0x305a, 0x40 },
	{ 0x3200, 0x00 },
	{ 0x3201, 0x00 },
	{ 0x3202, 0x00 },
	{ 0x3203, 0x00 },
	{ 0x3204, 0x07 },
	{ 0x3205, 0x87 },
	{ 0x3206, 0x04 },
	{ 0x3207, 0x3f },
	{ 0x3208, 0x07 },
	{ 0x3209, 0x80 },
	{ 0x320a, 0x04 },
	{ 0x320b, 0x38 },
	{ 0x320c, 0x08 },
	{ 0x320d, 0xc0 },
	{ 0x320e, 0x04 },
	{ 0x320f, 0x65 },
	{ 0x3210, 0x00 },
	{ 0x3211, 0x04 },
	{ 0x3212, 0x00 },
	{ 0x3213, 0x04 },
	{ 0x3250, 0x00 },
	{ 0x3301, 0x0a },
	{ 0x3302, 0x20 },
	{ 0x3304, 0x90 },
	{ 0x3305, 0x00 },
	{ 0x3306, 0x78 },
	{ 0x3309, 0xd0 },
	{ 0x330b, 0xe8 },
	{ 0x330d, 0x08 },
	{ 0x331c, 0x04 },
	{ 0x331e, 0x81 },
	{ 0x331f, 0xc1 },
	{ 0x3323, 0x06 },
	{ 0x3333, 0x10 },
	{ 0x3334, 0x40 },
	{ 0x3364, 0x5e },
	{ 0x336c, 0x8c },
	{ 0x337f, 0x13 },
	{ 0x338f, 0x80 },
	{ 0x3390, 0x08 },
	{ 0x3391, 0x18 },
	{ 0x3392, 0xb8 },
	{ 0x3393, 0x10 },
	{ 0x3394, 0x14 },
	{ 0x3395, 0x10 },
	{ 0x3396, 0x88 },
	{ 0x3397, 0x98 },
	{ 0x3398, 0xf8 },
	{ 0x3399, 0x0a },
	{ 0x339a, 0x0e },
	{ 0x339b, 0x10 },
	{ 0x339c, 0x14 },
	{ 0x33ae, 0x80 },
	{ 0x33af, 0xc0 },
	{ 0x33b2, 0x50 },
	{ 0x33b3, 0x08 },
	{ 0x33f8, 0x00 },
	{ 0x33f9, 0x78 },
	{ 0x33fa, 0x00 },
	{ 0x33fb, 0x78 },
	{ 0x33fc, 0x48 },
	{ 0x33fd, 0x78 },
	{ 0x349f, 0x03 },
	{ 0x34a6, 0x40 },
	{ 0x34a7, 0x58 },
	{ 0x34a8, 0x08 },
	{ 0x34a9, 0x0c },
	{ 0x34f8, 0x78 },
	{ 0x34f9, 0x18 },
	{ 0x3619, 0x20 },
	{ 0x361a, 0x90 },
	{ 0x3633, 0x44 },
	{ 0x3637, 0x5c },
	{ 0x363c, 0xc0 },
	{ 0x363d, 0x02 },
	{ 0x3660, 0x80 },
	{ 0x3661, 0x81 },
	{ 0x3662, 0x8f },
	{ 0x3663, 0x81 },
	{ 0x3664, 0x81 },
	{ 0x3665, 0x82 },
	{ 0x3666, 0x8f },
	{ 0x3667, 0x08 },
	{ 0x3668, 0x80 },
	{ 0x3669, 0x88 },
	{ 0x366a, 0x98 },
	{ 0x366b, 0xb8 },
	{ 0x366c, 0xf8 },
	{ 0x3670, 0xc2 },
	{ 0x3671, 0xc2 },
	{ 0x3672, 0x98 },
	{ 0x3680, 0x43 },
	{ 0x3681, 0x54 },
	{ 0x3682, 0x54 },
	{ 0x36c0, 0x80 },
	{ 0x36c1, 0x88 },
	{ 0x36c8, 0x88 },
	{ 0x36c9, 0xb8 },
	{ 0x36ea, 0xc7 },
	{ 0x36eb, 0x04 },
	{ 0x36ec, 0x4c },
	{ 0x36ed, 0x04 },
	{ 0x3718, 0x04 },
	{ 0x3722, 0x8b },
	{ 0x3724, 0xd1 },
	{ 0x3741, 0x08 },
	{ 0x3770, 0x17 },
	{ 0x3771, 0x9b },
	{ 0x3772, 0x9b },
	{ 0x37c0, 0x88 },
	{ 0x37c1, 0xb8 },
	{ 0x37fa, 0xc7 },
	{ 0x37fc, 0x00 },
	{ 0x37fd, 0x04 },
	{ 0x3902, 0xc0 },
	{ 0x3903, 0x40 },
	{ 0x3909, 0x00 },
	{ 0x391f, 0x41 },
	{ 0x3926, 0xe0 },
	{ 0x3933, 0x80 },
	{ 0x3934, 0x02 },
	{ 0x3937, 0x6f },
	{ 0x3e00, 0x00 },
	{ 0x3e01, 0x8b },
	{ 0x3e02, 0xf0 },
	{ 0x3e05, 0x40 },
	{ 0x3e08, 0x00 },
	{ 0x4509, 0x20 },
	{ 0x450d, 0x07 },
	{ 0x4837, 0x1a },
	{ 0x5780, 0x76 },
	{ 0x5784, 0x10 },
	{ 0x5787, 0x0a },
	{ 0x5788, 0x0a },
	{ 0x5789, 0x08 },
	{ 0x578a, 0x0a },
	{ 0x578b, 0x0a },
	{ 0x578c, 0x08 },
	{ 0x578d, 0x40 },
	{ 0x5792, 0x04 },
	{ 0x5795, 0x04 },
	{ 0x57ac, 0x00 },
	{ 0x57ad, 0x00 },
	{ 0x36e9, 0x23 },
	{ 0x37f9, 0x23 },
};

/* fpvOS's 720p rows. Stock has no other mode, so this is not a vendor table:
 * it keeps the whole 1080p60 table (PLL, 2 lanes at 756 Mbit/s, RAW10,
 * analogue timing, line length) and reads only rows 180-907 of the array
 * (0x3202/0x3203, 0x3206/0x3207), output 720 rows at the same 4-row offset
 * (0x320a/0x320b, 0x3212/0x3213). This is the SmartSens register layout the
 * 1080p table itself uses. The driver writes the frame length, 0x320e/0x320f,
 * for the rate: 750 lines is 90 fps at the stock line.
 *
 * The lines stay 1920 wide. On the P1 (bench, 2026-11-17) the column window
 * (0x3200/0x3201, 0x3204/0x3205, 0x3208/0x3209) does shorten the lines, but
 * the VIF front end never recognises a frame from it, whatever the width (1280,
 * 1296) or padding. A 1920-pixel line takes 12.7 us on the two lanes, so at
 * 720 rows the frame tops out near 90 fps. Lines of 2016 and 1960 cycles sent
 * nothing. The consumer crops the 1280 centre columns: kestrel-air's encoder
 * reads from an offset into each line.
 */
static const struct sc231ai_reg sc231ai_720p[] = {
	{ 0x3202, 0x00 },
	{ 0x3203, 0xb4 },
	{ 0x3206, 0x03 },
	{ 0x3207, 0x8b },
	{ 0x320a, 0x02 },
	{ 0x320b, 0xd0 },
};

/* 960x540 at 60 fps, reported as 1920x540: the whole array 2x2-binned,
 * padded to the ISP's one proven width. Not a vendor table for this
 * sensor, and not vendor-validated on it: the binning registers (0x3215,
 * 0x3220, copied as-is; their bits are not documented here) come from
 * Rockchip's sc235hai driver, whose 640x480 mode bins the same way and whose
 * chip ID is also 0xcb6a, the ID this driver checks at probe. Everything
 * else is the 1080p60 table above, PLL, lanes, RAW10 and analogue timing
 * included, with only the output geometry halved to match.
 *
 * The arithmetic is the 1080p geometry divided by two. The array window
 * stays (0,0)-(1927,1087), 1928x1088, so binning gives 964x544; offsets of
 * 2 (0x3210/0x3211, 0x3212/0x3213, where 1080p has 4) centre a 960x540
 * picture with a 2-pixel margin each side, as 1080p's 4 centres it in
 * the same window. The output height is 540 (0x320a/0x320b) but the
 * output WIDTH is written 1920 (0x3208/0x3209), not 960: bench
 * 2026-12-10, the bare 960-wide line delivers sensor/VIF frames at
 * 60/s and CVISP configures 960x540, yet ISP irq and CVISP completions
 * stay 0 - the ISP never starts on a 960-pixel active line, and 1920
 * is its only proven width (1080p; 720p is native 1920x720). Blanking
 * is not the refused quantity: the binned line already carries 1280
 * blanking cycles. So the sensor is told to emit 1920-wide lines from
 * its 964-wide binned array - it may pad/repeat/garbage-fill the right
 * half (the picture is the left 960, cropped at the encoder, so the
 * fill is never coded), clip to 960 (no change, counters say so), or
 * wedge until the driver reloads (stream restart rewrites the table).
 * Bayer phase is preserved if active data starts at the same offset 2;
 * verify colour on the bench. The line length is untouched: 2240
 * cycles at the 151.2 MHz pixel rate is 14.81 us (1920 active + 320
 * blanking as the sensor now reckons it), so the 540 output lines read
 * out in 8.0 ms and the frame length the driver writes for 60 fps is
 * the stock 1125 lines, 585 of them blanking. Exposure and gain
 * registers are untouched too; whether the exposure half-line count
 * counts binned or unbinned rows is unmeasured. AE/AWB statistics in
 * the ISP describe the 1920-wide frame and may meter the fill half;
 * check exposure behaviour on the bench.
 *
 * Geometry first, binning bits last. The delta is written while the sensor
 * is stopped, before stream-on (0x0100), so no frame sees an intermediate
 * state either way; the order is for the reader, and so that binning is
 * never switched on against the 1920x1080 output size if this table is
 * ever applied to a running sensor. The flip control writes 0x3221, not
 * 0x3220, so it cannot clobber the binning bit.
 *
 * Unlike 720p's shortened column window, which the VIF never recognised,
 * a binned line really is 960 pixels of picture; whether the sensor pads
 * it to 1920 on the wire and the ISP starts on it is the bench question
 * this mode now exists to answer (counters in the checklist).
 */
static const struct sc231ai_reg sc231ai_540p_bin[] = {
	{ 0x3208, 0x07 },	/* output width 1920: the pad (above) */
	{ 0x3209, 0x80 },
	{ 0x320a, 0x02 },
	{ 0x320b, 0x1c },
	{ 0x3210, 0x00 },
	{ 0x3211, 0x02 },
	{ 0x3212, 0x00 },
	{ 0x3213, 0x02 },
	{ 0x3215, 0x31 },
	{ 0x3220, 0x01 },
};

#endif
