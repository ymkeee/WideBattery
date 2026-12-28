ARCHS = arm64 arm64e
TARGET = iphone:clang:16.5:16.0
THEOS_PACKAGE_SCHEME = roothide
INSTALL_TARGET_PROCESSES = SpringBoard Preferences

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WideBattery
WideBattery_FILES = Tweak.x
WideBattery_CFLAGS = -fobjc-arc
WideBattery_FRAMEWORKS = UIKit QuartzCore Foundation CoreFoundation

BUNDLE_NAME = WideBatteryPrefs
WideBatteryPrefs_FILES = Settings.m
WideBatteryPrefs_CFLAGS = -fobjc-arc
WideBatteryPrefs_FRAMEWORKS = UIKit QuartzCore Foundation CoreFoundation
WideBatteryPrefs_PRIVATE_FRAMEWORKS = Preferences
WideBatteryPrefs_INSTALL_PATH = /Library/PreferenceBundles
WideBatteryPrefs_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/bundle.mk
