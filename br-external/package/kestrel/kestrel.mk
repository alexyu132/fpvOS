################################################################################
# kestrel  (fpvOS ground application)
################################################################################

# kestrel lives in its own repository. fpvOS pins it to an immutable name:
# a release TAG once there is a release, and a commit until then. Both
# repositories carry the same version number from the first release on.
#
# Model:
#   day to day   KESTREL_OVERRIDE_SRCDIR=/path/to/kestrel builds your working
#                tree and skips the download entirely
#   release      scripts/release.sh builds, and only once that succeeded tags
#                kestrel-gnd and writes the tag into KESTREL_PIN below, so an
#                fpvOS tag builds to the same thing forever, offline included
#
# Why never a branch name in KESTREL_PIN. Buildroot stores every download as
# a tarball named after <PKG>_VERSION and reuses it if present, so a branch
# would be fetched once and served from cache forever. That is the real
# reason Buildroot treats versions as immutable. The same goes for a moved
# tag - never move a release tag.
#
# Overrides, all from the environment:
#   KESTREL_VERSION=<tag|sha>  build one exact revision, ignoring the pin
#   KESTREL_BRANCH=<name>      build a branch's CURRENT head without a local
#                              checkout, e.g. main (bleeding edge). Resolved
#                              to a commit before Buildroot sees it, so the
#                              cache stays honest; needs network, hence
#                              opt-in only. Releases are tags, not a branch
#   KESTREL_SITE=<url>         a fork or a mirror
#   KESTREL_OVERRIDE_SRCDIR=   a local checkout; the download is skipped
# Any of these building a revision other than KESTREL_PIN suffixes the
# menu version label with the actual revision (see KESTREL_VERSION_LABEL
# below), so an unpinned build never wears the release version alone.
# None of them affects the delivered p1-gnd image, which carries the
# kestrel-native runtime; build.sh rejects them for that profile.
KESTREL_SITE ?= https://github.com/alexyu132/kestrel-gnd.git
KESTREL_SITE_METHOD = git
KESTREL_LICENSE = GPL-3.0
KESTREL_LICENSE_FILES = LICENSE

# The pin. Written by scripts/release.sh at release time - a tag from then on.
# Single source (round15 L12): this is the only statement of the
# kestrel-gnd version. runtime.hash restates it per runtime board as a
# record of what each runtime was built from, and both build.sh
# (pin-check / need_native_runtime) and kestrel-native.mk hard-fail when
# that record disagrees with this pin; scripts/native-runtime.sh and
# scripts/release.sh scrape this line. A command-line KESTREL_PIN would
# silently diverge from all of those, so it is a hard error: move the
# pin in the tree (and rebuild the runtimes) instead.
KESTREL_PIN = 51306e8452fbafc48854a1b063f5a14fc2ad5c95
ifeq ($(origin KESTREL_PIN),command line)
$(error kestrel: KESTREL_PIN on the make command line would diverge from the pin stated in kestrel.mk; edit the pin in the tree instead)
endif

# Precedence: an explicit KESTREL_VERSION, then a requested branch, then the pin.
ifeq ($(origin KESTREL_VERSION),undefined)
  ifdef KESTREL_BRANCH
    KESTREL_VERSION := $(shell git ls-remote -q "$(KESTREL_SITE)" "refs/heads/$(KESTREL_BRANCH)" 2>/dev/null | cut -f1)
    ifeq ($(strip $(KESTREL_VERSION)),)
      $(error kestrel: could not resolve branch '$(KESTREL_BRANCH)' at $(KESTREL_SITE) - offline, or no such branch)
    endif
  else
    KESTREL_VERSION := $(KESTREL_PIN)
  endif
endif

KESTREL_DEPENDENCIES = ffmpeg cairo libdrm freetype pixman libpng rockchip-mpp fpvos-vendor-libs
# The GL stack kestrel's CMake looks for (egl, glesv2, gbm): Mesa's or libmali's,
# whichever provides them - built before kestrel either way.
KESTREL_DEPENDENCIES += libegl libgles libgbm
# The baseband client library: ar-libre's when the image has it, the vendor's
# (through fpvos-vendor-libs) otherwise. Same API and name either way.
ifeq ($(BR2_PACKAGE_AR_LIBRE),y)
KESTREL_DEPENDENCIES += ar-libre
endif

# The AR8030 baseband client library is proprietary and extracted from device
# firmware into vendor/. kestrel links it at runtime; the CMake build tolerates
# its absence (find_library warns) so CI builds without vendor blobs.
KESTREL_CONF_OPTS = -DUSE_RKMPP=ON
# The download is a tarball without .git, so tell the build which revision it
# is - the pin, a tag from the first release on - for its version stamp.
ifeq ($(KESTREL_OVERRIDE_SRCDIR),)
KESTREL_CONF_OPTS += -DKESTREL_GND_GIT_HASH_FALLBACK=$(KESTREL_VERSION)
endif
# The version the menu shows is the image's: fpvOS's VERSION, which
# scripts/release.sh writes before it builds a release.
# Env-mislabel guard (round15 L12): KESTREL_VERSION / KESTREL_BRANCH /
# KESTREL_OVERRIDE_SRCDIR build something other than the pin, so the
# label must follow the actual revision instead of wearing the release
# VERSION alone. Pinned builds keep the bare VERSION (release.sh sets
# KESTREL_VERSION to the pin's commit, which equals KESTREL_PIN until
# the pin becomes a tag - then the suffix names that commit, still
# truthful). An override checkout is named by its HEAD, +dirty when the
# working tree differs from it.
KESTREL_ACTUAL_REV := $(KESTREL_VERSION)
ifneq ($(KESTREL_OVERRIDE_SRCDIR),)
KESTREL_ACTUAL_REV := $(shell git -C $(KESTREL_OVERRIDE_SRCDIR) rev-parse HEAD 2>/dev/null)
KESTREL_ACTUAL_DIRTY := $(if $(shell git -C $(KESTREL_OVERRIDE_SRCDIR) status --porcelain 2>/dev/null),+dirty)
endif
KESTREL_VERSION_LABEL := $(shell cat $(BR2_EXTERNAL_FPVOS_PATH)/../VERSION)
ifneq ($(KESTREL_ACTUAL_REV),$(KESTREL_PIN))
KESTREL_VERSION_LABEL := $(KESTREL_VERSION_LABEL)+gnd.$(if $(KESTREL_ACTUAL_REV),$(shell echo $(KESTREL_ACTUAL_REV) | cut -c1-8),unknown)$(KESTREL_ACTUAL_DIRTY)
endif
KESTREL_CONF_OPTS += -DKESTREL_GND_VERSION_LABEL=$(KESTREL_VERSION_LABEL)

$(eval $(cmake-package))
