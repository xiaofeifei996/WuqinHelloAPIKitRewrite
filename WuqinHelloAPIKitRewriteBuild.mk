DEBUG ?= 0
FINALPACKAGE ?= 1
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
ARCHS = arm64e
else
ARCHS = arm64 arm64e
endif
TARGET = iphone:clang:16.5:16.0
