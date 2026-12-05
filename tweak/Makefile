TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
INSTALL_PATH = @executable_path/Frameworks
DEBUG = 0
FINALPACKAGE = 1
STRIP = 1
STRIPFLAGS = -x
ADDITIONAL_CFLAGS = -fobjc-arc -O2 -fvisibility=hidden -fvisibility-inlines-hidden
ADDITIONAL_LDFLAGS = -Wl,-dead_strip -Wl,-S
TWEAK_NAME = RobloxSupport
RobloxSupport_FILES = Tweak.xm
RobloxSupport_FRAMEWORKS = UIKit Foundation
RobloxSupport_LIBRARIES = substrate
include $(THEOS)/makefiles/common.mk
include $(THEOS_MAKE_PATH)/tweak.mk
