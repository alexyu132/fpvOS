################################################################################
#
# kestrel-air  (fpvOS air-unit application)
#
################################################################################

# Pinned to a commit, never a branch (see ../kestrel/kestrel.mk for why); a
# new pin needs its tarball's hash in the .hash file beside this one.
# KESTREL_AIR_OVERRIDE_SRCDIR=/path/to/kestrel-air builds a local checkout instead,
# KESTREL_AIR_SITE another copy of the repository.
KESTREL_AIR_SITE ?= https://github.com/alexyu132/kestrel-air.git
KESTREL_AIR_SITE_METHOD = git
# The pin lives in its own variable: Buildroot clobbers
# KESTREL_AIR_VERSION to "custom" for override-srcdir builds,
# which is exactly how run97 shipped a stale commit under a
# new pin without anything noticing.
KESTREL_AIR_PIN = 3dfc7d7e053e32b89b1cc7d9bdadfe029459446b
KESTREL_AIR_VERSION ?= $(KESTREL_AIR_PIN)
# Single source + env-mislabel guard (round15 L12): the pin above is the
# only statement of the kestrel-air version. Everything else derives from
# it (KESTREL_AIR_VERSION_TEXT below, build.sh's post-build version-file
# check) or hard-fails on mismatch. An environment/command-line
# KESTREL_AIR_VERSION naming anything else would download that revision
# while the image still stamps the pin (KA_VERSION and kestrel-air.version
# are pin-derived) - commanded != running at build level - so it is a
# hard error, not a silent override. To build another revision, move
# KESTREL_AIR_PIN (and the .hash beside this file) in the tree.
# KESTREL_AIR_OVERRIDE_SRCDIR is the one sanctioned local path and is
# already guarded below: HEAD must equal the pin and the tree be clean.
ifeq ($(origin KESTREL_AIR_PIN),command line)
$(error kestrel-air: KESTREL_AIR_PIN on the make command line would diverge from the pin stated in kestrel-air.mk; edit the pin in the tree instead)
endif
ifneq ($(KESTREL_AIR_VERSION),$(KESTREL_AIR_PIN))
$(error kestrel-air: KESTREL_AIR_VERSION '$(KESTREL_AIR_VERSION)' != KESTREL_AIR_PIN '$(KESTREL_AIR_PIN)'; the image version text is pin-derived, so building another revision under it would mislabel the image - move KESTREL_AIR_PIN in kestrel-air.mk instead)
endif
KESTREL_AIR_LICENSE = GPL-3.0 with an additional permission
KESTREL_AIR_LICENSE_FILES = LICENSE LICENSE.exception
KESTREL_AIR_DEPENDENCIES = ar-libre
ifeq ($(BR2_PACKAGE_KESTREL_AIR_AR9311),y)
KESTREL_AIR_DEPENDENCIES += ar9311-camera-control ar9311-capture
KESTREL_AIR_BACKEND = ar9311

define KESTREL_AIR_BUILD_SUPERVISOR
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -Wextra -Werror $(TARGET_LDFLAGS) \
		$(KESTREL_AIR_PKGDIR)/../kestrel-common/supervise.c -o $(@D)/kestrel-air-supervise
endef
KESTREL_AIR_POST_BUILD_HOOKS += KESTREL_AIR_BUILD_SUPERVISOR
else
KESTREL_AIR_DEPENDENCIES += hi3516cv610-sdk
KESTREL_AIR_BACKEND = hisilicon
endif

# The toolchain and ar_libre's client library (ar-libre stages it with its
# headers); hi3516cv610-sdk puts the libraries kestrel-air runs with on the
# unit. KA_VERSION: what
# kestrel-air logs and shows, since the source here has no git history to
# describe.
KESTREL_AIR_MAKE_OPTS = \
	CROSS_COMPILE=$(TARGET_CROSS) \
	BACKEND=$(KESTREL_AIR_BACKEND) \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	ARLIBRE=$(STAGING_DIR)/usr/share/ar-libre \
	KA_VERSION=$(KESTREL_AIR_VERSION_TEXT)

# Run99 air image truth: the version text is always the pin,
# never a describe of whatever checkout happens to be there.
# An override checkout must be exactly the pinned commit,
# clean, or the build stops loud - run97 shipped b9b82d6
# under a 703731e pin because override stamps key on "custom"
# and never noticed HEAD move.
KESTREL_AIR_VERSION_TEXT = $(shell echo $(KESTREL_AIR_PIN) | cut -c1-8)
ifneq ($(KESTREL_AIR_OVERRIDE_SRCDIR),)
KESTREL_AIR_OVERRIDE_HEAD := $(shell git -C $(KESTREL_AIR_OVERRIDE_SRCDIR) rev-parse HEAD 2>/dev/null)
KESTREL_AIR_OVERRIDE_DIRTY := $(shell git -C $(KESTREL_AIR_OVERRIDE_SRCDIR) status --porcelain 2>/dev/null)
ifneq ($(KESTREL_AIR_OVERRIDE_HEAD),$(KESTREL_AIR_PIN))
$(error kestrel-air override HEAD $(KESTREL_AIR_OVERRIDE_HEAD) != pin $(KESTREL_AIR_PIN); checkout the pin or update KESTREL_AIR_PIN)
endif
ifneq ($(KESTREL_AIR_OVERRIDE_DIRTY),)
$(error kestrel-air override tree is dirty; commit or clean before building the pinned image)
endif
endif
# Stamp truth: rsync records the pin it synced; a build dir
# synced from another commit (or before this check existed)
# fails loud at build time instead of shipping stale objects.
define KESTREL_AIR_RECORD_SYNCED_PIN
	echo "$(KESTREL_AIR_PIN)" > $(@D)/.kestrel-air-synced-pin
endef
KESTREL_AIR_POST_RSYNC_HOOKS += KESTREL_AIR_RECORD_SYNCED_PIN
define KESTREL_AIR_VERIFY_SYNCED_PIN
	@test "$$(cat $(@D)/.kestrel-air-synced-pin 2>/dev/null)" = "$(KESTREL_AIR_PIN)" || { echo "kestrel-air build dir synced from '$$(cat $(@D)/.kestrel-air-synced-pin 2>/dev/null)', pin is $(KESTREL_AIR_PIN): run make kestrel-air-dirclean and rebuild" >&2; exit 1; }
endef
KESTREL_AIR_PRE_BUILD_HOOKS += KESTREL_AIR_VERIFY_SYNCED_PIN

define KESTREL_AIR_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) $(KESTREL_AIR_MAKE_OPTS)
endef

define KESTREL_AIR_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/kestrel-air $(TARGET_DIR)/usrdata/fpv/air/kestrel-air
	echo "$(KESTREL_AIR_VERSION_TEXT)" > $(TARGET_DIR)/usrdata/fpv/air/kestrel-air.version
endef

ifeq ($(BR2_PACKAGE_KESTREL_AIR_AR9311),y)
define KESTREL_AIR_INSTALL_LAUNCHER
	$(INSTALL) -D -m 0755 $(KESTREL_AIR_PKGDIR)/ar9311-run $(TARGET_DIR)/usr/bin/kestrel-air-run
	$(INSTALL) -D -m 0755 $(KESTREL_AIR_PKGDIR)/ar9311-camera-load $(TARGET_DIR)/usr/bin/ar9311-camera-load
	$(INSTALL) -D -m 0644 $(KESTREL_AIR_PKGDIR)/ar9311-camera-env $(TARGET_DIR)/usr/lib/ar9311-camera-env
	$(INSTALL) -D -m 0755 $(@D)/kestrel-air-supervise $(TARGET_DIR)/usr/sbin/kestrel-air-supervise
	$(INSTALL) -D -m 0755 $(KESTREL_AIR_PKGDIR)/S60kestrel-air $(TARGET_DIR)/etc/init.d/S60kestrel-air
endef
KESTREL_AIR_POST_INSTALL_TARGET_HOOKS += KESTREL_AIR_INSTALL_LAUNCHER
endif

$(eval $(generic-package))
