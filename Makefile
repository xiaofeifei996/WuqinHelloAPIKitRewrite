# All source files use Objective-C ARC; no Preferences bundle.
include WuqinHelloAPIKitRewriteBuild.mk
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WuqinHelloAPIKitRewrite
WuqinHelloAPIKitRewrite_FILES = $(wildcard Hooks/*.xm Sources/*.m)
WuqinHelloAPIKitRewrite_CFLAGS = -fobjc-arc -I./Headers -I./Sources
WuqinHelloAPIKitRewrite_FRAMEWORKS = UIKit Foundation
WuqinHelloAPIKitRewrite_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
# A Debian architecture label is not proof of an arm64e Mach-O slice.
before-package::
	@python3 tests/check_macho.py arm64e dylib --stage "$(THEOS_STAGING_DIR)"
endif
